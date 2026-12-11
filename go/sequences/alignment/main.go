// Pairwise alignment with the Go SDK: global and local, linear and affine gap
// costs, a protein alignment on BLOSUM62, and the edit and Hamming distances.
// align(a, b, mode, match, mismatch, gap, gap_open, matrix): a gap of length
// L scores gap_open + L * gap; gap_open = 0 is a linear gap cost.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func show(label string, result any) {
	al := result.(map[string]any)
	fmt.Printf("%s score %v\n", label, al["score"])
	fmt.Printf("%s a %v\n", label, al["aligned_a"])
	fmt.Printf("%s b %v\n", label, al["aligned_b"])
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	a := biolang.DNA("ACACGTCAGCACGA")
	b := biolang.DNA("AACGTCATGCCTA")

	// match 1, mismatch -1, every gap position -2
	show("global_linear", sample.Must(s.Align(a, b, "global", 1, -1, -2, 0)))
	// match 1, mismatch -1, a gap costs 4 to open plus 1 per position
	show("global_affine", sample.Must(s.Align(a, b, "global", 1, -1, -1, -4)))
	// match 2, mismatch -1, every gap position -3
	show("local_linear", sample.Must(s.Align(a, b, "local", 2, -1, -3, 0)))
	// BLOSUM62 scores the residue pairs; a gap costs 9 to open plus 1 per
	// position. match and mismatch are unused here.
	show("local_blosum62", sample.Must(s.Align(biolang.Protein("HEAGAWGHEE"), biolang.Protein("PAWHEAE"), "local", 0, 0, -1, -9, "blosum62")))

	fmt.Printf("edit_distance %v\n", sample.Must(s.EditDistance(a, b)))
	fmt.Printf("hamming_distance GATTACA GACTATA %v\n", sample.Must(s.HammingDistance(biolang.DNA("GATTACA"), biolang.DNA("GACTATA"))))
}
