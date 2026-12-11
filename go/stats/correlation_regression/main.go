// Correlation and linear regression with the Go SDK on ten samples held as
// []float64: response against dose, with patient age as a second predictor.
// Pearson's p-value is the t test on n - 2 degrees of freedom, computed here
// from cor() and pt(); Spearman's and Kendall's p-values are BioLang's
// large-sample approximations.
package main

import (
	"fmt"
	"math"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	dose := []float64{0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0}
	age := []float64{34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0}
	response := []float64{2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9}
	n := len(dose)

	_, s := sample.Open()
	defer s.Close()
	f := func(v any) string { return sample.Fixed(v.(float64), 4) }
	p := func(v any) string { return sample.Sci(v.(float64)) }

	// cor gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)).
	r := sample.Must(s.Cor(dose, response)).(float64)
	t := r * math.Sqrt(float64(n-2)/(1-r*r))
	pPearson := 2 * sample.Must(s.Pt(-math.Abs(t), n-2)).(float64)
	fmt.Printf("pearson r=%s t=%s p=%s\n", f(r), f(t), p(pPearson))

	rho := sample.Must(s.Spearman(dose, response)).(map[string]any)
	fmt.Printf("spearman rho=%s p=%s\n", f(rho["coefficient"]), p(rho["p_value"]))
	tau := sample.Must(s.Kendall(dose, response)).(map[string]any)
	fmt.Printf("kendall tau=%s p=%s\n", f(tau["coefficient"]), p(tau["p_value"]))
	fmt.Printf("pearson age r=%s\n", f(sample.Must(s.Cor(age, response))))

	// Simple linear regression: lm(x, y).
	fit := sample.Must(s.Lm(dose, response)).(map[string]any)
	fmt.Printf("lm response ~ dose slope=%s intercept=%s r2=%s se_slope=%s p_slope=%s\n",
		f(fit["slope"]), f(fit["intercept"]), f(fit["r_squared"]), f(fit["std_error"]), p(fit["p_value"]))

	// Multiple regression: a formula over a table, coefficients in formula order.
	samples := biolang.Table{Columns: []string{"dose", "age", "response"}}
	for i := range dose {
		samples.Rows = append(samples.Rows, []any{dose[i], age[i], response[i]})
	}
	multi := sample.Must(s.Lm("response ~ dose + age", samples)).(map[string]any)
	coefficients := multi["coefficients"].([]any)
	stdErrors := multi["std_errors"].([]any)
	pValues := multi["p_values"].([]any)
	for i, term := range []string{"(Intercept)", "dose", "age"} {
		fmt.Printf("lm response ~ dose + age %s estimate=%s se=%s p=%s\n", term, f(coefficients[i]), f(stdErrors[i]), p(pValues[i]))
	}
	fmt.Printf("lm response ~ dose + age r2=%s adj_r2=%s F=%s p=%s\n",
		f(multi["r_squared"]), f(multi["adj_r_squared"]), f(multi["f_statistic"]), p(multi["f_p_value"]))
}
