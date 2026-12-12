// The table verbs with the Go SDK on a small gene table held as Go structs:
// filter, mutate, group_by + summarize, arrange, sort_by and select.
// The SDK refuses structs, so toTable() turns them into a biolang.Table.
// group_by, arrange and select are SDK methods. filter, mutate and summarize
// take a BioLang function, which a Go function is not, so those steps are
// plain Go here; the same verbs as one BioLang pipeline are in
// core/biolang_code.
package main

import (
	"fmt"
	"sort"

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
	fmt.Printf("rows %v columns %s\n", sample.Must(s.Nrow(table)), sample.List(sample.Must(s.Colnames(table))))

	// filter and mutate: the genes with count > 50, and a computed column.
	fmt.Println("filter count > 50, mutate per_kb = count / length_kb")
	for _, g := range genes {
		if g.count > 50 {
			fmt.Printf("%s %s %d %s\n", g.name, g.tissue, g.count, sample.Fixed(float64(g.count)/g.lengthKb, 4))
		}
	}

	// group_by gives a Map from tissue to that tissue's rows; one line per
	// group is the summarize step.
	fmt.Println("group_by tissue, summarize")
	groups := sample.Must(s.GroupBy(table, "tissue")).(map[string]any)
	tissues := make([]string, 0, len(groups))
	for tissue := range groups {
		tissues = append(tissues, tissue)
	}
	sort.Strings(tissues)
	for _, tissue := range tissues {
		rows := groups[tissue].(biolang.Table)
		total := sample.Must(s.Sum(sample.Must(s.Col(rows, "count"))))
		mean := sample.Must(s.Mean(sample.Must(s.Col(rows, "length_kb"))))
		fmt.Printf("%s %d %v %s\n", tissue, len(rows.Rows), total, sample.Fixed(mean, 4))
	}

	// arrange sorts by columns; a leading - sorts that column descending.
	fmt.Println("arrange by tissue, then count descending")
	for _, r := range rows(sample.Must(s.Arrange(table, "tissue", "-count"))) {
		fmt.Printf("%v %v %v\n", r["tissue"], r["gene"], r["count"])
	}

	// Sorting by one column is arrange again; select keeps columns.
	sorted := sample.Must(s.Arrange(table, "length_kb"))
	shortest := sample.Must(s.Select(sorted, "gene", "length_kb"))
	fmt.Printf("sort_by length_kb, select gene and length_kb: columns %s\n", sample.List(sample.Must(s.Colnames(shortest))))
	for _, r := range rows(shortest) {
		fmt.Printf("%v %s\n", r["gene"], sample.Fixed(r["length_kb"].(float64), 1))
	}
}
