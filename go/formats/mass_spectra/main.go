// What a mass spectrometer measured, from an mzML file: which spectra there
// are, what was broken into fragments, and the strongest peaks.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	file := sample.Path("data", "small_spectra.mzML")
	spectra := sample.Must(s.ReadMzml(file)).Records()
	fragments := 0
	for _, r := range spectra {
		if r["ms_level"].(int64) == 2 {
			fragments++
		}
	}
	fmt.Printf("%d spectra, %d of fragments\n", len(spectra), fragments)

	for _, r := range spectra {
		mz, intensity := r["mz"].([]any), r["intensity"].([]any)
		at := 0
		for i := range intensity {
			if intensity[i].(float64) > intensity[at].(float64) {
				at = i
			}
		}
		fmt.Printf("%v level %v at %.1f s, %d peaks, strongest %.4f with %.1f\n",
			r["id"], r["ms_level"], r["rt"], len(mz), mz[at], intensity[at])
		if r["ms_level"].(int64) == 2 {
			fmt.Printf("  fragments of %.4f, charge %v\n", r["precursor_mz"], r["precursor_charge"])
		}
	}

	tic := sample.Must(s.MzmlChromatograms(file)).Records()[0]
	fmt.Print("total ion current")
	for i, time := range tic["time"].([]any) {
		fmt.Printf(" %.1f:%.0f", time, tic["intensity"].([]any)[i])
	}
	fmt.Println()
}
