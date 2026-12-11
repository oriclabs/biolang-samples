// Protein sequences with the Go SDK: length, amino acid composition, and
// peptide masses on the integer residue-mass table of cyclopeptide sequencing
// (G 57, A 71, ... W 186). peptide_mass() sums that table; it is not a
// monoisotopic or average molecular weight.
package main

import (
	"fmt"
	"sort"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	prot := biolang.Protein("MQIFVKTLTGKTITLEVEPSDTIENVKAKI")
	fmt.Printf("protein %s\n", prot)
	fmt.Printf("is_protein %v\n", sample.Must(s.IsProtein(prot)))
	n := sample.Must(s.SeqLen(prot)).(int64)
	fmt.Printf("length %d\n", n)

	// Composition: residues present, alphabetically, with count and fraction.
	composition := sample.Must(s.Frequencies(sample.Must(s.Chars(string(prot))))).(map[string]any)
	residues := make([]string, 0, len(composition))
	for aa := range composition {
		residues = append(residues, aa)
	}
	sort.Strings(residues)
	for _, aa := range residues {
		count := composition[aa].(int64)
		fmt.Printf("composition %s %d %s\n", aa, count, sample.Fixed(float64(count)/float64(n), 4))
	}

	// The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
	fmt.Printf("amino_acid_masses %s\n", sample.List(sample.Must(s.AminoAcidMasses()).([]any)))

	fmt.Printf("peptide_mass %s %v\n", prot, sample.Must(s.PeptideMass(prot)))
	fmt.Printf("peptide_mass SKADYEK %v\n", sample.Must(s.PeptideMass(biolang.Protein("SKADYEK"))))

	// Masses of every contiguous piece of a peptide; the cyclic spectrum adds
	// the pieces that wrap around the end.
	nqel := biolang.Protein("NQEL")
	fmt.Printf("linear_spectrum NQEL %s\n", sample.List(sample.Must(s.LinearSpectrum(nqel)).([]any)))
	fmt.Printf("cyclic_spectrum NQEL %s\n", sample.List(sample.Must(s.CyclicSpectrum(nqel)).([]any)))
}
