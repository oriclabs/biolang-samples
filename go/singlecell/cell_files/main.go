// The same counts as two kinds of file: a folder that 10x Genomics' Cell
// Ranger writes, and an .h5ad file of AnnData, with what is known about each
// cell. The sparse matrix of the .h5ad file stays in the session: Go gets a
// handle to it (a biolang.Opaque), which goes back to each method as it is.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	// One row of counts for each cell.
	tenx := sample.Must(s.Read10x(sample.Path("data", "sc_10x")))
	counts := tenx["matrix"].([]any)
	fmt.Printf("10x folder: %d cells, %d genes\n", tenx["n_cells"], tenx["n_genes"])
	for i := range 3 {
		total, found := 0.0, 0
		for _, n := range counts[i].([]any) {
			total += n.(float64)
			if n.(float64) > 0 {
				found++
			}
		}
		fmt.Printf("%v %.0f counts of %d genes\n", tenx["barcodes"].([]any)[i], total, found)
	}

	h5ad := sample.Must(s.ReadH5ad(sample.Path("data", "sc_cells.h5ad")))
	matrix := h5ad["matrix"]
	fmt.Printf("h5ad file: %d cells, %d genes, %d counts that are not 0\n",
		h5ad["n_cells"], h5ad["n_genes"], sample.Must(s.Nnz(matrix)))
	totals := sample.Must(s.SparseRowSums(matrix))
	for i, cell := range h5ad["obs"].(biolang.Table).Records()[:3] {
		fmt.Printf("%v sample %v group %v %.0f counts\n", cell["barcode"], cell["sample"], cell["group"], totals[i])
	}
	fmt.Print("mitochondrial")
	for _, gene := range h5ad["var"].(biolang.Table).Records() {
		if gene["mitochondrial"].(bool) {
			fmt.Printf(" %v", gene["gene"])
		}
	}
	fmt.Println()

	dense := sample.Must(s.ToDense(matrix)).(biolang.Matrix)
	same := dense.NRow == len(counts)
	for i := range dense.NRow {
		for j := range dense.NCol {
			same = same && dense.At(i, j) == counts[i].([]any)[j].(float64)
		}
	}
	fmt.Printf("the same counts in both: %t\n", same)
}
