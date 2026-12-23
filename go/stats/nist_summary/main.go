// Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
// that differ only in the first decimal. NIST certifies the exact answers.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	data := sample.Must(s.ReadCsv(sample.Path("data", "nist_numacc4.csv")))
	y := sample.Must(s.Col(data, "y"))

	fmt.Printf("values %d\n", len(y))
	fmt.Printf("mean %.4f NIST 10000000.2\n", sample.Must(s.Mean(y)))
	fmt.Printf("standard deviation %.8f NIST 0.1\n", sample.Must(s.Stdev(y)))
}
