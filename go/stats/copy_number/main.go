// Where does a chromosome's copy number change? Log2 ratios of tumour to
// normal, cut into segments by circular binary segmentation.
package main

import (
	"fmt"
	"os"
	"strconv"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	text := sample.Must(os.ReadFile(sample.Path("data", "log2_ratios.txt")))
	var ratios []float64
	for _, word := range strings.Fields(string(text)) {
		ratios = append(ratios, sample.Must(strconv.ParseFloat(word, 64)))
	}
	fmt.Printf("%d bins\n", len(ratios))

	_, s := sample.Open()
	defer s.Close()
	segments := sample.Must(s.CbsSegment(ratios))
	for _, r := range sample.Must(s.CnCall(segments, 2)).Records() {
		fmt.Printf("bins %d to %d: mean %.3f, copies %d\n",
			r["start"].(int64)+1, r["end"], r["mean_ratio"], r["copy_number"])
	}
}
