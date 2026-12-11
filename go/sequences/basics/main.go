// Sequence basics with the Go SDK: validation, length, base counts, GC
// content, complement, reverse complement, transcription and translation.
// Each builtin is a method of *Session returning (any, error); a sequence is
// a biolang.DNA going in and a biolang.DNA (or RNA, Protein) coming out.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	seq := biolang.DNA("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG")
	fmt.Printf("sequence %s\n", seq)
	fmt.Printf("length %v\n", sample.Must(s.SeqLen(seq)))
	fmt.Printf("valid %v\n", sample.Must(s.ValidateSeq(seq)))

	// dna() checks every letter against the IUPAC DNA codes and returns an
	// error for anything else.
	verdict := "accepted"
	if _, err := s.Dna("ACGTX"); err != nil {
		verdict = "rejected"
	}
	fmt.Printf("invalid ACGTX: %s\n", verdict)

	counts := sample.Must(s.BaseCounts(seq)).(map[string]any)
	fmt.Printf("base_counts A %v C %v G %v T %v\n", counts["A"], counts["C"], counts["G"], counts["T"])
	gc := sample.Must(s.GcContent(seq)).(float64)
	fmt.Printf("gc_content %s\n", sample.Fixed(gc, 4))

	// N has no known GC state, so gc_content() leaves it out of the denominator.
	gapped := sample.Must(s.GcContent(biolang.DNA("GATTACANNGC"))).(float64)
	fmt.Printf("gc_content GATTACANNGC %s\n", sample.Fixed(gapped, 4))

	fmt.Printf("complement %v\n", sample.Must(s.Complement(seq)))
	fmt.Printf("reverse_complement %v\n", sample.Must(s.ReverseComplement(seq)))
	fmt.Printf("transcription %v\n", sample.Must(s.Transcribe(seq)))
	// translate() stops at the first stop codon and leaves the stop out.
	fmt.Printf("translation %v\n", sample.Must(s.Translate(seq)))
}
