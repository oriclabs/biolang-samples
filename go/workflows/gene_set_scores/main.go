// Which gene sets sit at the top or at the bottom of a ranking? Gene set
// enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.
package main

import (
	"fmt"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	ranking := sample.Must(s.ReadTsv(sample.Path("data", "gene_ranking.tsv")))
	sets := sample.Must(s.ReadGmt(sample.Path("data", "ranking_sets.gmt")))

	results := sample.Must(s.Gsea(ranking, sets)).Records()
	sort.Slice(results, func(i, j int) bool { return results[i]["term"].(string) < results[j]["term"].(string) })
	for _, r := range results {
		edge := strings.Split(r["leading_edge"].(string), ",")
		// The p-value comes from shuffled scores, so it is not the same to the
		// last digit everywhere; on which side of 0.05 it is does not change.
		found := "not enriched"
		if r["p_value"].(float64) < 0.05 {
			found = "enriched"
		}
		fmt.Printf("%v score %.4f, leading edge %d, %s\n", r["term"], r["es"], len(edge), found)
	}
}
