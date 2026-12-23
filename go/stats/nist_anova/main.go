// One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
// measured five times on each of five instruments. Do the instruments agree?
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	data := sample.Must(s.ReadCsv(sample.Path("data", "nist_sirstv.csv")))
	var groups []any
	for _, name := range []string{"instrument1", "instrument2", "instrument3", "instrument4", "instrument5"} {
		groups = append(groups, sample.Must(s.Col(data, name)))
	}
	result := sample.Must(s.Anova(groups))

	fmt.Printf("degrees of freedom %v and %v NIST 4 and 20\n", result["df_between"], result["df_within"])
	fmt.Printf("sum of squares between %.10f NIST 0.0511462616\n", result["ss_between"])
	fmt.Printf("sum of squares within %.10f NIST 0.21663656\n", result["ss_within"])
	fmt.Printf("F %.8f NIST 1.18046237440255\n", result["f_statistic"])
	fmt.Printf("R squared %.8f NIST 0.190999039051129\n", result["eta_squared"])
	// NIST gives no p-value. A large one means the instruments agree.
	fmt.Printf("p %.4f\n", result["p_value"])
}
