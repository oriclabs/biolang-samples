// Over-representation analysis with the Go SDK: is each gene set
// over-represented in the query genes, against a background of every gene
// that could have been picked? p = P(X >= overlap) for X hypergeometric
// (upper tail, overlap included), then Benjamini-Hochberg across all sets.
// The gene lists are read by Go; read_gmt() reads the sets.
package main

import (
	"fmt"
	"os"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// lines reads a file of one gene id per line.
func lines(path string) []string {
	var out []string
	for _, line := range strings.Split(string(sample.Must(os.ReadFile(path))), "\n") {
		if line = strings.TrimRight(line, "\r"); line != "" {
			out = append(out, line)
		}
	}
	return out
}

func main() {
	background := lines(sample.Path("data", "ora_background.txt"))
	query := lines(sample.Path("data", "ora_query.txt"))

	_, s := sample.Open()
	defer s.Close()
	// read_gmt() gives a Map of term -> genes, a map[string]any in Go.
	sets := sample.Must(s.ReadGmt(sample.Path("data", "ora_sets.gmt"))).(map[string]any)
	results := sample.Must(s.Enrich(query, sets, len(background))).(biolang.Table).Records()
	sort.Slice(results, func(i, j int) bool {
		a, b := results[i], results[j]
		if a["fdr"].(float64) != b["fdr"].(float64) {
			return a["fdr"].(float64) < b["fdr"].(float64)
		}
		return a["term"].(string) < b["term"].(string)
	})

	fmt.Printf("background %d query %d sets %d\n", len(background), len(query), len(sets))
	fmt.Println("term size overlap pvalue padj")
	for _, r := range results {
		size := len(sets[r["term"].(string)].([]any))
		fmt.Printf("%v %d %v %s %s\n", r["term"], size, r["overlap"], sample.Sci(r["p_value"].(float64)), sample.Sci(r["fdr"].(float64)))
	}
}
