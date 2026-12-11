// Joins, reshaping and missing values with the Go SDK, on two small tables
// held as Go structs: expression in long form (one row per gene and sample,
// one value missing as a nil *float64, one row absent) and a gene annotation.
// nil becomes BioLang's nil and comes back as nil; missing values print as NA.
package main

import (
	"fmt"
	"sort"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type expression struct {
	gene, sample string
	tpm          *float64 // nil when missing
}

type annotation struct{ gene, chrom string }

func tpm(x float64) *float64 { return &x }

func rows(table any) []map[string]any { return table.(biolang.Table).Records() }

// na1 prints a number with one decimal, or NA for nil.
func na1(x any) string {
	if x == nil {
		return "NA"
	}
	return sample.Fixed(x.(float64), 1)
}

func na(x any) string {
	if x == nil {
		return "NA"
	}
	return fmt.Sprint(x)
}

func main() {
	expression := []expression{
		{"TP53", "S1", tpm(12.5)},
		{"TP53", "S2", nil},
		{"MYC", "S1", tpm(30.1)},
		{"MYC", "S2", tpm(28.4)},
		{"EGFR", "S1", tpm(7.2)},
	}
	annotations := []annotation{{"TP53", "chr17"}, {"MYC", "chr8"}, {"KRAS", "chr12"}}

	expr := biolang.Table{Columns: []string{"gene", "sample", "tpm"}}
	for _, e := range expression {
		var value any // stays nil for a missing value
		if e.tpm != nil {
			value = *e.tpm
		}
		expr.Rows = append(expr.Rows, []any{e.gene, e.sample, value})
	}
	annot := biolang.Table{Columns: []string{"gene", "chrom"}}
	for _, a := range annotations {
		annot.Rows = append(annot.Rows, []any{a.gene, a.chrom})
	}

	_, s := sample.Open()
	defer s.Close()

	// Joins match rows on the key column; sort the result to print it.
	fmt.Println("inner_join on gene")
	for _, r := range rows(sample.Must(s.Arrange(sample.Must(s.InnerJoin(expr, annot, "gene")), "gene", "sample"))) {
		fmt.Printf("%v %v %s %v\n", r["gene"], r["sample"], na1(r["tpm"]), r["chrom"])
	}
	fmt.Println("left_join on gene")
	for _, r := range rows(sample.Must(s.Arrange(sample.Must(s.LeftJoin(expr, annot, "gene")), "gene", "sample"))) {
		fmt.Printf("%v %v %s %s\n", r["gene"], r["sample"], na1(r["tpm"]), na(r["chrom"]))
	}
	fmt.Println("anti_join: annotated genes with no expression rows")
	for _, r := range rows(sample.Must(s.AntiJoin(annot, expr, "gene"))) {
		fmt.Printf("%v %v\n", r["gene"], r["chrom"])
	}

	// Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
	wide := sample.Must(s.Arrange(sample.Must(s.PivotWider(expr, "sample", "tpm")), "gene"))
	fmt.Printf("pivot_wider sample/tpm: columns %s\n", sample.List(wide.(biolang.Table).Columns))
	for _, r := range rows(wide) {
		fmt.Printf("%v %s %s\n", r["gene"], na1(r["S1"]), na1(r["S2"]))
	}

	// Wide back to long: every gene now has a row for every sample.
	long := sample.Must(s.Arrange(sample.Must(s.PivotLonger(wide, []string{"S1", "S2"}, "sample", "tpm")), "gene", "sample"))
	fmt.Printf("pivot_longer S1, S2: rows %d\n", len(rows(long)))
	missing := 0
	for _, r := range rows(long) {
		fmt.Printf("%v %v %s\n", r["gene"], r["sample"], na1(r["tpm"]))
		if r["tpm"] == nil {
			missing++
		}
	}

	// Missing values: count them, drop the rows that have them, or fill them.
	fmt.Printf("missing tpm %d of %d\n", missing, len(rows(long)))
	fmt.Printf("mean tpm without missing %s\n", sample.Fixed(sample.Must(s.ColMean(long, "tpm")).(float64), 4))
	fmt.Printf("drop_null rows %v\n", sample.Must(s.Nrow(sample.Must(s.DropNull(long)))))
	filled := sample.Must(s.FillNull(long, 0.0))
	stillMissing := 0
	for _, r := range rows(filled) {
		if r["tpm"] == nil {
			stillMissing++
		}
	}
	total := sample.Must(s.Sum(sample.Must(s.Col(filled, "tpm")))).(float64)
	fmt.Printf("fill_null 0: sum tpm %s missing %d\n", sample.Fixed(total, 4), stillMissing)

	// distinct keeps the first row of each gene; count_by counts rows per
	// gene as {key, count} records, most frequent first.
	fmt.Printf("distinct genes %v\n", sample.Must(s.Nrow(sample.Must(s.Distinct(expr, "gene")))))
	fmt.Println("rows per gene")
	counts := sample.Must(s.CountBy(expr, "gene")).([]any)
	sort.Slice(counts, func(i, j int) bool {
		return counts[i].(map[string]any)["key"].(string) < counts[j].(map[string]any)["key"].(string)
	})
	for _, c := range counts {
		m := c.(map[string]any)
		fmt.Printf("%v %v\n", m["key"], m["count"])
	}
}
