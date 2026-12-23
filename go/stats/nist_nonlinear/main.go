// Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
// the two starting points NIST gives, one far from the answer and one near it.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	data := sample.Must(s.ReadCsv(sample.Path("data", "nist_misra1a.csv")))
	x := sample.Must(s.Col(data, "x"))
	y := sample.Must(s.Col(data, "y"))
	// The model is written in BioLang: the engine calls it for every point.
	model := sample.Must(s.Eval("|x, b| b[0] * (1 - exp(-b[1] * x))"))

	for _, start := range [][]float64{{500, 0.0001}, {250, 0.0005}} {
		fit := sample.Must(s.Nls(x, y, model, start))
		b, errors := fit["params"].([]any), fit["std_errors"].([]any)
		fmt.Printf("start %.0f %.4f\n", start[0], start[1])
		fmt.Printf("b1 %.4f NIST 238.94212918\n", b[0])
		fmt.Printf("b2 %.10f NIST 0.00055015643181\n", b[1])
		fmt.Printf("b1 error %.6f NIST 2.7070075241\n", errors[0])
		fmt.Printf("b2 error %.12f NIST 0.0000072668688436\n", errors[1])
		fmt.Printf("sum of squares %.8f NIST 0.12455138894\n", fit["rss"])
	}
}
