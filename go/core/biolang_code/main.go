// Running BioLang code from Go. The other samples call BioLang's builtins as
// methods and need none of this; code is for what those cannot do, or do more
// slowly (see "SDK methods or BioLang code?" in the README).
// Data always goes in as a variable or an argument, never pasted into the code
// with fmt.Sprintf: it then arrives as it is, whatever quotes it holds, and
// text from a file or a user can never run as code.
// Errors and sessions have a sample of their own: core/errors_sessions.
package main

import (
	"errors"
	"fmt"
	"log"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type gene struct {
	name, tissue string
	count        int64
	lengthKb     float64
}

type tissueSummary struct {
	tissue    string
	genes     int64
	meanPerKb float64
}

const functions = `
fn reads_per_kb(count, length_kb) {
    if length_kb <= 0.0 { error("length_kb must be above 0") }
    count / length_kb
}

fn per_kb_by_tissue(genes) {
    genes
        |> filter(|g| g.count > 20)
        |> mutate("per_kb", |g| g.count / g.length_kb)
        |> group_by("tissue")
        |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, "per_kb"))})
        |> arrange("tissue")
}
`

func toTable(genes []gene) biolang.Table {
	t := biolang.Table{Columns: []string{"gene", "tissue", "count", "length_kb"}}
	for _, g := range genes {
		t.Rows = append(t.Rows, []any{g.name, g.tissue, g.count, g.lengthKb})
	}
	return t
}

// readsPerKb is an ordinary Go function around the BioLang one: its callers
// see no BioLang code.
func readsPerKb(s *biolang.Session, count int64, lengthKb float64) (float64, error) {
	value, err := s.Call("reads_per_kb", count, lengthKb)
	if err != nil {
		return 0, err
	}
	return value.(float64), nil
}

// byMethods does the job with SDK methods. The steps that take a function are
// Go, and every step sends the table over again.
func byMethods(s *biolang.Session, genes []gene) []tissueSummary {
	kept := biolang.Table{Columns: []string{"gene", "tissue", "per_kb"}}
	for _, g := range genes {
		if g.count > 20 {
			kept.Rows = append(kept.Rows, []any{g.name, g.tissue, float64(g.count) / g.lengthKb})
		}
	}
	var all []tissueSummary
	for tissue, rows := range sample.Must(s.GroupBy(kept, "tissue")).(map[string]any) {
		all = append(all, tissueSummary{tissue, sample.Must(s.Nrow(rows)), sample.Must(s.Mean(sample.Must(s.Col(rows, "per_kb"))))})
	}
	sort.Slice(all, func(i, j int) bool { return all[i].tissue < all[j].tissue })
	return all
}

// byPipeline gives the table to the BioLang function once; it does every step.
func byPipeline(s *biolang.Session, genes []gene) []tissueSummary {
	var all []tissueSummary
	for _, r := range sample.Must(s.Call("per_kb_by_tissue", toTable(genes))).(biolang.Table).Records() {
		all = append(all, tissueSummary{r["tissue"].(string), r["genes"].(int64), r["mean_per_kb"].(float64)})
	}
	return all
}

func show(way string, all []tissueSummary) {
	fmt.Println(way)
	for _, t := range all {
		fmt.Printf("%s %d %s\n", t.tissue, t.genes, sample.Fixed(t.meanPerKb, 4))
	}
}

func main() {
	genes := []gene{
		{"TP53", "tumor", 120, 2.5},
		{"MYC", "normal", 45, 1.5},
		{"EGFR", "tumor", 300, 4.0},
		{"KRAS", "normal", 80, 1.25},
		{"BRCA1", "tumor", 15, 7.1},
	}
	_, s := sample.Open()
	defer s.Close()
	eval := func(code string) any { return sample.Must(s.Eval(code)) }
	set := func(name string, value any) {
		if err := s.Set(name, value); err != nil {
			log.Fatal(err)
		}
	}

	// 1. Eval runs code; the result is the value of its last expression.
	fmt.Println("1. run BioLang code")
	fmt.Printf("gc content of GGCCATTA %v\n", eval(`gc_content(dna"GGCCATTA")`))

	// 2. Set makes a BioLang variable from a Go value. A map with string keys
	//    becomes a Record, nil stays nil, and a biolang.Table is a Table.
	fmt.Println("2. send data in")
	set("count", 42)
	set("ratio", 0.5)
	set("name", `O'Brien said "hi" {1 + 1}`)
	set("scores", []float64{5.1, 4.8, 6.2})
	set("gene", map[string]any{"name": "TP53", "start": 7668402})
	set("missing", nil)
	set("genes", toTable(genes))
	fmt.Printf("count %v\n", eval("typeof(count)"))
	fmt.Printf("ratio %v\n", eval("typeof(ratio)"))
	fmt.Printf("name %v, %v characters\n", eval("typeof(name)"), eval("len(name)"))
	fmt.Printf("scores %v\n", eval("typeof(scores)"))
	fmt.Printf("gene %v\n", eval("typeof(gene)"))
	fmt.Printf("missing %v\n", eval("typeof(missing)"))
	fmt.Printf("genes %v\n", eval("typeof(genes)"))

	// 3. Results come back as float64, int64, string, []any, map[string]any,
	//    nil and biolang.Table, for a type assertion to pick up.
	fmt.Println("3. get data out")
	fmt.Printf("number %s\n", sample.Fixed(eval("mean(scores)").(float64), 4))
	fmt.Printf("text %s\n", eval("gene.name").(string))
	fmt.Printf("list %s\n", sample.List(eval("sort(scores)").([]any)))
	longer := eval("{name: gene.name, end: gene.start + 19149}").(map[string]any)
	fmt.Printf("record %s %d\n", longer["name"], longer["end"].(int64))
	fmt.Printf("missing %t\n", eval("missing") == nil)
	rows := eval("genes").(biolang.Table).Records()
	fmt.Printf("table %d rows, first %s %d\n", len(rows), rows[0]["gene"], rows[0]["count"])

	// 4. Functions defined once stay in the session; Call runs one by name
	//    with Go values.
	eval(functions)
	fmt.Println("4. define a BioLang function once")
	fmt.Printf("reads_per_kb(120, 2.5) %s\n", sample.Fixed(sample.Must(s.Call("reads_per_kb", 120, 2.5)).(float64), 4))

	// 5. The Go function around it, readsPerKb, is above.
	fmt.Println("5. wrap it in a function")
	for _, g := range genes {
		fmt.Printf("%s %s\n", g.name, sample.Fixed(sample.Must(readsPerKb(s, g.count, g.lengthKb)), 4))
	}

	// 6. A Variant has no Go type. It stays in the engine; Go gets a
	//    biolang.Opaque, a handle with the value's fields, which goes back to
	//    code or to a builtin as it is. Release lets the engine forget it
	//    before the session closes. An interval tree is a table, so it comes
	//    out as one and goes back in as one.
	fmt.Println("6. values that stay in the engine")
	v := eval(`variant("chr1", 150, "A", "G")`).(biolang.Opaque)
	set("v", v)
	chrom, pos := v.Fields["chrom"].(string), v.Fields["pos"].(int64)
	fmt.Printf("variant %s %d snp %v transition %v\n", chrom, pos, eval("is_snp(v)"), sample.Must(s.Call("is_transition", v)))
	tree := sample.Must(s.Call("interval_tree", biolang.Table{
		Columns: []string{"chrom", "start", "end", "name"},
		Rows:    [][]any{{"chr1", 100, 200, "GENE_A"}, {"chr1", 400, 900, "GENE_B"}},
	}))
	hits := sample.Must(s.Call("query_overlaps", tree, chrom, pos-1, pos)).(biolang.Table)
	fmt.Printf("interval tree %v\n", hits.Records()[0]["name"])
	if err := s.Release(v); err != nil {
		log.Fatal(err)
	}

	// 7. An error in the code is a *biolang.Error, with Kind and Message.
	fmt.Println("7. an error in the code")
	_, err := readsPerKb(s, 120, 0)
	var blErr *biolang.Error
	if errors.As(err, &blErr) {
		fmt.Printf("caught: %t\n", strings.Contains(blErr.Message, "length_kb must be above 0"))
	}

	// 8. One job twice: reads per kb of the genes with count > 20, averaged
	//    for each tissue.
	fmt.Println("8. one job, two ways")
	show("methods", byMethods(s, genes))
	show("pipeline", byPipeline(s, genes))
}
