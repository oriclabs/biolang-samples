// Two steps of an RNA-seq analysis that decide what the list of genes looks
// like: how the samples are made comparable, and how far the changes of genes
// with few reads are pulled towards zero.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	counts := sample.Must(s.ReadTsv(sample.Path("data", "rnaseq_counts.tsv")))
	samples := sample.Must(s.ReadTsv(sample.Path("data", "rnaseq_samples.tsv")))

	// Trimmed means of M values (Robinson & Oshlack 2010).
	fmt.Print("tmm")
	for _, factor := range sample.Must(s.TmmFactors(counts))["factors"].([]any) {
		fmt.Printf(" %.4f", factor)
	}
	fmt.Println()

	// A model of the counts, and its changes with and without shrinking (Love et al. 2014).
	design := sample.Must(s.ModelMatrix(samples, "~ batch + condition", map[string]any{"rows": "sample"}))
	fit := sample.Must(s.NbFit(counts, design))
	shrunken := sample.Must(s.NbShrink(fit, "conditiontreated", map[string]any{"prior": "normal"}))
	// The table has the genes in the order of the counts.
	for _, r := range shrunken["results"].(biolang.Table).Records()[:6] {
		fmt.Printf("%v log2 change %.2f, shrunken %.2f\n", r["gene"], r["unshrunk"], r["log2fc"])
	}
}
