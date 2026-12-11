// Translation in detail with the Go SDK: stopping at the first stop codon,
// translating through stop codons, the six reading frames, codon usage, and
// a TTG start codon. Translating through stops is a pipeline with lambdas, so
// it runs as BioLang code with Eval on a sequence put in the session with Set.
package main

import (
	"fmt"
	"log"
	"sort"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	seq := biolang.DNA("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC")
	fmt.Printf("sequence %s\n", seq)

	// translate() ends at the first stop codon and leaves the stop out.
	fmt.Printf("translation_to_stop %v\n", sample.Must(s.Translate(seq)))

	// Codon by codon: a stop codon translates to an empty protein, written
	// as "*"; the last, incomplete codon is dropped.
	if err := s.Set("seq", seq); err != nil {
		log.Fatal(err)
	}
	through := sample.Must(s.Eval(`
		seq
		    |> chunk(3)
		    |> filter(|c| seq_len(c) == 3)
		    |> map(|c| {
		        let aa = str(translate(c))
		        if aa == "" then "*" else aa
		    })
		    |> join("")`))
	fmt.Printf("translation_through_stops %v\n", through)

	// Frames +1..+3 on the sequence and -1..-3 on its reverse complement,
	// each translated up to its first stop codon.
	for _, f := range sample.Must(s.SixFrameTranslate(seq)).([]any) {
		frame := f.(map[string]any)
		fmt.Printf("frame %v %v\n", frame["frame"], frame["protein"])
	}

	// codon_usage() counts the codons of frame +1, stop codons included.
	usage := sample.Must(s.CodonUsage(seq)).(map[string]any)
	codons := make([]string, 0, len(usage))
	for codon := range usage {
		codons = append(codons, codon)
	}
	sort.Strings(codons)
	for _, codon := range codons {
		fmt.Printf("codon %s %v\n", codon, usage[codon])
	}

	// translate() reads TTG with the standard table as leucine.
	fmt.Printf("ttg_start %v\n", sample.Must(s.Translate(biolang.DNA("TTGAAACTGTAA"))))
}
