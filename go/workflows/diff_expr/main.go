// Differential expression with the Go SDK, gene by gene: counts per million,
// then a Welch t-test per gene with Benjamini-Hochberg adjustment
// (diff_expr). log2 fold change = log2((mean treated CPM + 1) / (mean
// control CPM + 1)). The CPM step is a reduce with lambdas, so it runs as
// BioLang code with Eval; the group labels and the ranking are Go code.
package main

import (
	"fmt"
	"log"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type result struct {
	gene                 string
	log2fc, pvalue, padj float64
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	counts := sample.Must(s.ReadTsv(sample.Path("data", "de_counts.tsv"))).(biolang.Table)
	var samples []string
	for _, c := range counts.Columns {
		if c != "gene" {
			samples = append(samples, c)
		}
	}

	// Counts per million: each count over its sample's total, times one million.
	if err := s.Set("counts", counts); err != nil {
		log.Fatal(err)
	}
	if err := s.Set("samples", samples); err != nil {
		log.Fatal(err)
	}
	cpm := sample.Must(s.Eval(`
		samples |> reduce(counts, |t, s| {
		    let total = sum(col(t, s))
		    t |> mutate(s, |r| r[s] / total * 1000000.0)
		})`))

	// Groups: 0 = control, 1 = treated, one label per sample column.
	groups := make([]int, len(samples))
	for i, name := range samples {
		if strings.HasPrefix(name, "treat") {
			groups[i] = 1
		}
	}
	var results []result
	for _, r := range sample.Must(s.DiffExpr(cpm, groups)).(biolang.Table).Records() {
		results = append(results, result{r["gene"].(string), r["log2fc"].(float64), r["pvalue"].(float64), r["padj"].(float64)})
	}
	sort.Slice(results, func(i, j int) bool {
		if results[i].padj != results[j].padj {
			return results[i].padj < results[j].padj
		}
		return results[i].gene < results[j].gene
	})

	fmt.Println("gene log2fc pvalue padj")
	var hits []string
	for _, r := range results {
		fmt.Printf("%s %s %s %s\n", r.gene, sample.Fixed(r.log2fc, 4), sample.Sci(r.pvalue), sample.Sci(r.padj))
		if r.padj < 0.05 {
			hits = append(hits, r.gene)
		}
	}
	fmt.Printf("significant at padj < 0.05: %d %s\n", len(hits), sample.List(hits))
}
