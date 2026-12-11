// The table verbs with the Go SDK on a small gene table held as Go structs:
// filter, mutate, group_by + summarize, arrange, sort_by and select.
// The SDK refuses structs, so toTable() turns them into a biolang.Table.
// Verbs that take a lambda run as BioLang code with Eval on the table put in
// the session with Set; arrange and select are plain methods.
package main

import (
	"fmt"
	"log"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type gene struct {
	name, tissue string
	count        int64
	lengthKb     float64
}

func toTable(genes []gene) biolang.Table {
	t := biolang.Table{Columns: []string{"gene", "tissue", "count", "length_kb"}}
	for _, g := range genes {
		t.Rows = append(t.Rows, []any{g.name, g.tissue, g.count, g.lengthKb})
	}
	return t
}

func rows(table any) []map[string]any { return table.(biolang.Table).Records() }

func main() {
	genes := []gene{
		{"TP53", "tumor", 120, 2.5},
		{"MYC", "normal", 45, 1.5},
		{"EGFR", "tumor", 300, 4.0},
		{"KRAS", "normal", 80, 1.2},
		{"BRCA1", "tumor", 15, 7.1},
	}

	_, s := sample.Open()
	defer s.Close()
	table := toTable(genes)
	fmt.Printf("rows %v columns %s\n", sample.Must(s.Nrow(table)), sample.List(sample.Must(s.Colnames(table)).([]any)))
	if err := s.Set("genes", table); err != nil {
		log.Fatal(err)
	}

	// filter keeps the rows the lambda accepts; mutate adds a computed column.
	expressed := sample.Must(s.Eval(`
		genes
		    |> filter(|r| r.count > 50)
		    |> mutate("per_kb", |r| r.count / r.length_kb)`))
	fmt.Println("filter count > 50, mutate per_kb = count / length_kb")
	for _, r := range rows(expressed) {
		fmt.Printf("%v %v %v %s\n", r["gene"], r["tissue"], r["count"], sample.Fixed(r["per_kb"].(float64), 4))
	}

	// group_by makes one group per tissue; summarize turns each into one row.
	byTissue := sample.Must(s.Eval(`
		genes
		    |> group_by("tissue")
		    |> summarize(|tissue, rows| {
		        tissue: tissue,
		        n_genes: nrow(rows),
		        total_count: sum(col(rows, "count")),
		        mean_length_kb: mean(col(rows, "length_kb")),
		    })
		    |> arrange("tissue")`))
	fmt.Println("group_by tissue, summarize")
	for _, r := range rows(byTissue) {
		fmt.Printf("%v %v %v %s\n", r["tissue"], r["n_genes"], r["total_count"], sample.Fixed(r["mean_length_kb"].(float64), 4))
	}

	// arrange sorts by columns; a leading - sorts that column descending.
	fmt.Println("arrange by tissue, then count descending")
	for _, r := range rows(sample.Must(s.Arrange(table, "tissue", "-count"))) {
		fmt.Printf("%v %v %v\n", r["tissue"], r["gene"], r["count"])
	}

	// sort_by sorts by a key computed from each row; select keeps columns.
	sorted := sample.Must(s.Eval("genes |> sort_by(|r| r.length_kb)"))
	shortest := sample.Must(s.Select(sorted, "gene", "length_kb"))
	fmt.Printf("sort_by length_kb, select gene and length_kb: columns %s\n", sample.List(sample.Must(s.Colnames(shortest)).([]any)))
	for _, r := range rows(shortest) {
		fmt.Printf("%v %s\n", r["gene"], sample.Fixed(r["length_kb"].(float64), 1))
	}
}
