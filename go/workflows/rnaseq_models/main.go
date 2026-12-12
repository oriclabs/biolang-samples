// Differential expression with a batch in the design, with the Go SDK: negative
// binomial models of the counts (nb_fit) and moderated linear models of their
// logarithms (gene_lm_fit), both for ~ batch + condition. The two methods see
// the same 300 genes; 65 of them were simulated with a change. Significant
// means an adjusted p-value below 0.05.
package main

import (
	"fmt"
	"math"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// result is one gene of a test; se is the count model's, stat the t statistic.
type result struct {
	gene                           string
	log2fc, se, stat, pvalue, padj float64
}

// genes is a test's table as structs, the smallest p-value first.
func genes(test map[string]any) []result {
	var out []result
	for _, r := range test["results"].(biolang.Table).Records() {
		number := func(name string) float64 {
			if x, ok := r[name].(float64); ok {
				return x
			}
			return math.NaN() // nil: no p-value for this gene
		}
		out = append(out, result{r["gene"].(string), number("log2fc"), number("se"), number("stat"),
			number("pvalue"), number("padj")})
	}
	sort.SliceStable(out, func(i, j int) bool { return out[i].pvalue < out[j].pvalue })
	return out
}

func significant(rs []result) []result {
	var out []result
	for _, r := range rs {
		if r.padj < 0.05 {
			out = append(out, r)
		}
	}
	return out
}

// logCPM is each count as log2(counts per million + 1). Column 0 is the gene.
func logCPM(counts biolang.Table) biolang.Table {
	totals := make([]float64, len(counts.Columns))
	for _, row := range counts.Rows {
		for c := 1; c < len(row); c++ {
			totals[c] += float64(row[c].(int64))
		}
	}
	out := biolang.Table{Columns: counts.Columns}
	for _, row := range counts.Rows {
		logs := []any{row[0]}
		for c := 1; c < len(row); c++ {
			logs = append(logs, math.Log2(float64(row[c].(int64))/totals[c]*1e6+1))
		}
		out.Rows = append(out.Rows, logs)
	}
	return out
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	counts := sample.Must(s.ReadTsv(sample.Path("data", "rnaseq_counts.tsv")))
	samples := sample.Must(s.ReadTsv(sample.Path("data", "rnaseq_samples.tsv")))
	design := sample.Must(s.ModelMatrix(samples, "~ batch + condition", map[string]any{"rows": "sample"}))
	fmt.Printf("genes %d samples %d\n", len(counts.Rows), len(samples.Rows))

	// Counts: size factors, dispersions, and a Wald test of the treatment.
	fit := sample.Must(s.NbFit(counts, design))
	var factors []string
	for _, f := range fit["size_factors"].([]any) {
		factors = append(factors, sample.Fixed(f.(float64), 4))
	}
	fmt.Println("size factors", strings.Join(factors, " "))
	res := genes(sample.Must(s.NbTest(fit, "conditiontreated")))
	hits := significant(res)
	up, counted := 0, map[string]bool{}
	for _, r := range hits {
		counted[r.gene] = true
		if r.log2fc > 0 {
			up++
		}
	}
	fmt.Printf("negative binomial: up %d down %d\n", up, len(hits)-up)
	fmt.Println("gene log2fc se")
	for _, r := range res[:8] {
		fmt.Printf("%s %.2f %.2f\n", r.gene, r.log2fc, r.se)
	}

	// Variance-stabilised counts, on a log2 scale, for plots and clustering.
	top := res[0].gene
	stable := sample.Must(s.Vst(fit)).(biolang.Matrix)
	row := 0
	for stable.RowNames[row] != top {
		row++
	}
	conditions, _ := samples.Column("condition")
	mean := func(condition string) float64 {
		total, n := 0.0, 0.0
		for i, c := range conditions {
			if c == condition {
				total, n = total+stable.At(row, i), n+1
			}
		}
		return total / n
	}
	fmt.Printf("%s stabilised: control %.1f treated %.1f\n", top, mean("control"), mean("treated"))

	// Logarithms of counts per million: a linear model for each gene, with the
	// variances drawn towards a common value.
	linear := sample.Must(s.GeneLmFit(logCPM(counts), design))
	fmt.Printf("linear model: prior variance %.4f with %.3f degrees of freedom\n", linear["prior_variance"], linear["prior_df"])
	moderated := genes(sample.Must(s.GeneLmTest(linear, "conditiontreated")))
	found, both := significant(moderated), 0
	for _, r := range found {
		if counted[r.gene] {
			both++
		}
	}
	fmt.Printf("significant %d, also by the count model %d\n", len(found), both)
	fmt.Println("gene log2fc t padj")
	for _, r := range moderated[:5] {
		fmt.Printf("%s %.4f %.3f %s\n", r.gene, r.log2fc, r.stat, sample.Sci(r.padj))
	}
	batch := significant(genes(sample.Must(s.GeneLmTest(linear, "batchb"))))
	fmt.Printf("genes that differ between the batches %d\n", len(batch))
}
