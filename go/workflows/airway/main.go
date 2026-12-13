// The airway study (Himes et al. 2014): which genes does the steroid
// dexamethasone switch on or off in human airway smooth muscle cells? Four cell
// lines, each untreated and treated, so the design is ~ cell + dex.
//
// A negative binomial model of the counts (nb_fit), and a linear model of their
// logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
// below 0.05.
package main

import (
	"fmt"
	"math"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// reads is the total of one gene's counts; column 0 is its name.
func reads(gene []any) int64 {
	var total int64
	for _, x := range gene[1:] {
		total += x.(int64)
	}
	return total
}

// total is the reads of all the genes.
func total(counts biolang.Table) (sum int64) {
	for _, gene := range counts.Rows {
		sum += reads(gene)
	}
	return sum
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	all := sample.Must(s.ReadTsv(sample.Path("data", "airway_counts.tsv")))
	samples := sample.Must(s.ReadTsv(sample.Path("data", "airway_samples.tsv")))
	design := sample.Must(s.ModelMatrix(samples, "~ cell + dex",
		map[string]any{"rows": "sample", "reference": map[string]any{"dex": "untrt"}}))
	fmt.Printf("genes %d samples %d reads %d\n", len(all.Rows), len(samples.Rows), total(all))

	// Genes with hardly any reads say nothing.
	counts := biolang.Table{Columns: all.Columns}
	for _, gene := range all.Rows {
		if reads(gene) >= 10 {
			counts.Rows = append(counts.Rows, gene)
		}
	}
	fmt.Printf("genes with at least 10 reads %d\n", len(counts.Rows))

	// The count model. Its size factors say how deeply each sample was sequenced.
	fit := sample.Must(s.NbFit(counts, design))
	var factors []float64
	var shown []string
	for _, f := range fit["size_factors"].([]any) {
		factors = append(factors, f.(float64))
		shown = append(shown, sample.Fixed(f.(float64), 4))
	}
	fmt.Println("size factors", strings.Join(shown, " "))
	counted := sample.Must(s.NbTest(fit, "dextrt"))["results"].(biolang.Table).Records()

	// Logarithms of counts per million: a linear model for each gene, with the
	// variances drawn towards a common value. The totals are evened out with the
	// size factors: a few busy genes can make up a large part of a plain total.
	depth := float64(total(counts)) / float64(len(factors))
	logcpm := biolang.Table{Columns: counts.Columns}
	for _, gene := range counts.Rows {
		logs := []any{gene[0]}
		for i, f := range factors {
			logs = append(logs, math.Log2(float64(gene[i+1].(int64))/(f*depth)*1e6+1))
		}
		logcpm.Rows = append(logcpm.Rows, logs)
	}
	linear := sample.Must(s.GeneLmFit(logcpm, design))
	fmt.Printf("linear model: prior variance %.4f with %.3f degrees of freedom\n", linear["prior_variance"], linear["prior_df"])
	res := sample.Must(s.GeneLmTest(linear, "dextrt"))["results"].(biolang.Table).Records()
	sort.Slice(res, func(i, j int) bool { return res[i]["pvalue"].(float64) < res[j]["pvalue"].(float64) })
	hits, up := 0, 0
	for _, r := range res {
		if r["padj"].(float64) < 0.05 {
			hits++
			if r["log2fc"].(float64) > 0 {
				up++
			}
		}
	}
	fmt.Printf("significant %d: up %d down %d\n", hits, up, hits-up)
	fmt.Println("gene log2fc t padj")
	for _, r := range res[:8] {
		fmt.Printf("%s %.4f %.3f %s\n", r["gene"], r["log2fc"], r["stat"], sample.Sci(r["padj"].(float64)))
	}

	// Genes the paper names as answering to the steroid, by both models.
	change := func(table []map[string]any, gene string) any {
		for _, r := range table {
			if r["gene"] == gene {
				return r["log2fc"]
			}
		}
		return math.NaN()
	}
	fmt.Println("gene log2fc by the linear model, by the count model")
	for _, n := range [][2]string{{"DUSP1", "ENSG00000120129"}, {"KLF15", "ENSG00000163884"}, {"PER1", "ENSG00000179094"},
		{"TSC22D3", "ENSG00000157514"}, {"CRISPLD2", "ENSG00000103196"}} {
		fmt.Printf("%s %.1f %.1f\n", n[0], change(res, n[1]), change(counted, n[1]))
	}
}
