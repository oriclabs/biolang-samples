// Two questions about genotypes: are they in Hardy-Weinberg proportions, and
// how far apart are two populations?
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	// People with two, one and no reference alleles, at three places.
	for _, place := range []struct {
		name       string
		aa, ab, bb int
	}{{"rs1", 298, 489, 213}, {"rs2", 1469, 138, 5}, {"rs3", 120, 60, 20}} {
		t := sample.Must(s.HweTest(place.aa, place.ab, place.bb)).Records()[0]
		fmt.Printf("%s p=%.4f expected %.2f %.2f %.2f chi2=%.4f pvalue=%.4e\n", place.name, t["p_ref"],
			t["expected_aa"], t["expected_ab"], t["expected_bb"], t["chi2"], t["pvalue"])
	}

	// Reference alleles and all alleles at five places, in each population.
	north := [][]int{{10, 40}, {25, 40}, {38, 40}, {3, 40}, {20, 38}}
	south := [][]int{{22, 36}, {24, 36}, {30, 36}, {9, 34}, {18, 36}}
	fmt.Printf("fst %.6f\n", sample.Must(s.FstWeirCockerham(north, south)))
	fmt.Printf("fst with itself %.6f\n", sample.Must(s.FstWeirCockerham(north, north)))
}
