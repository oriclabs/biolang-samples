// Repeated measurements: 24 patients seen five times, on a drug or a placebo.
// Each patient has a level and a trend of their own, which a mixed model
// separates from what the drug does.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()
	visits := sample.Must(s.ReadTsv(sample.Path("data", "clinic_visits.tsv")))

	// A number: the score, with a level and a slope for each patient.
	score := sample.Must(s.Lmer("score ~ arm * visit + (visit | patient)", visits))
	show(score, 3)
	for _, v := range score["variance_components"].(biolang.Table).Records() {
		name := v["effect"]
		if name == "" {
			name = v["group"]
		}
		fmt.Printf("spread of %v %.3f\n", name, v["sd"])
	}
	fmt.Printf("REML log-likelihood %.3f\n", score["log_likelihood"])

	// Yes or no: whether the patient responded.
	response := sample.Must(s.Glmer("responded ~ arm * visit + (1 | patient)", visits, "binomial"))
	show(response, 2)
	fmt.Printf("AIC %.2f\n", response["aic"])

	// A count: relapses since the visit before.
	relapses := sample.Must(s.Glmer("relapses ~ arm + (1 | patient)", visits, "poisson"))
	show(relapses, 2)
	fmt.Printf("AIC %.2f\n", relapses["aic"])
}

// show prints the formula, and each term with its standard error.
func show(fit map[string]any, digits int) {
	fmt.Println(fit["formula"])
	coefficients, errors := fit["coefficients"].([]any), fit["standard_errors"].([]any)
	for i, term := range fit["terms"].([]any) {
		fmt.Printf("%v %.*f se %.*f\n", term, digits, coefficients[i], digits, errors[i])
	}
}
