// Hypothesis tests with the Go SDK on small samples held as []float64:
// Welch and Student t tests and the paired t test; Mann-Whitney (normal
// approximation with tie and continuity correction, and exact); the exact
// Wilcoxon signed-rank test; chi-square goodness of fit and independence
// (2x2 with and without Yates' correction, 2x3); Fisher's exact test;
// p-value adjustment; and some distribution functions (lower tail).
// Options records go in as a map[string]any.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

type opts = map[string]any

func main() {
	control := []float64{5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2}
	treated := []float64{6.2, 6.8, 7.1, 6.9, 7.4, 6.0}
	before := []float64{12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7}
	after := []float64{11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1}
	low := []float64{1.8, 2.4, 3.1, 2.9, 2.2}
	high := []float64{3.5, 2.7, 4.2, 3.9, 4.8, 3.3}

	_, s := sample.Open()
	defer s.Close()
	rec := func(v any, err error) map[string]any { return sample.Must(v, err).(map[string]any) }
	f := func(v any, d int) string { return sample.Fixed(v.(float64), d) }
	p := func(v any) string { return sample.Sci(v.(float64)) }
	g := func(v any, err error) string { return f(sample.Must(v, err), 4) }

	welch := rec(s.Ttest(control, treated))
	fmt.Printf("welch_t t=%s df=%s p=%s\n", f(welch["statistic"], 4), f(welch["df"], 4), p(welch["p_value"]))
	student := rec(s.Ttest(control, treated, opts{"variance": "pooled"}))
	fmt.Printf("student_t t=%s df=%s p=%s\n", f(student["statistic"], 4), f(student["df"], 4), p(student["p_value"]))
	paired := rec(s.TtestPaired(before, after))
	fmt.Printf("paired_t t=%s df=%s p=%s\n", f(paired["statistic"], 4), f(paired["df"], 4), p(paired["p_value"]))

	mwNormal := rec(s.Wilcoxon(control, treated, opts{"method": "normal", "continuity": true}))
	fmt.Printf("mann_whitney normal+continuity U=%s p=%s\n", f(mwNormal["u_statistic"], 1), p(mwNormal["p_value"]))
	mwExact := rec(s.Wilcoxon(low, high, opts{"method": "exact"}))
	fmt.Printf("mann_whitney exact U=%s p=%s\n", f(mwExact["u_statistic"], 1), p(mwExact["p_value"]))
	signedRank := rec(s.WilcoxonPaired(before, after, opts{"method": "exact"}))
	fmt.Printf("signed_rank exact V=%s p=%s\n", f(signedRank["v_statistic"], 1), p(signedRank["p_value"]))

	// Goodness of fit: observed counts against expected counts with the same total.
	gof := rec(s.ChiSquare([]int{18, 55, 27}, []int{25, 50, 25}))
	fmt.Printf("chi_square_gof chi2=%s df=%v p=%s\n", f(gof["chi2"], 4), gof["df"], p(gof["p_value"]))
	// Rows: mutation yes / no; columns: responder yes / no.
	table2 := [][]int{{12, 5}, {7, 15}}
	yates := rec(s.ChiSquareContingency(table2))
	fmt.Printf("chi_square_2x2 yates chi2=%s df=%v p=%s\n", f(yates["chi2"], 4), yates["df"], p(yates["p_value"]))
	plain := rec(s.ChiSquareContingency(table2, opts{"correct": false}))
	fmt.Printf("chi_square_2x2 no_correction chi2=%s df=%v p=%s\n", f(plain["chi2"], 4), plain["df"], p(plain["p_value"]))
	wide := rec(s.ChiSquareContingency([][]int{{12, 5, 9}, {7, 15, 4}}))
	fmt.Printf("chi_square_2x3 chi2=%s df=%v p=%s\n", f(wide["chi2"], 4), wide["df"], p(wide["p_value"]))

	fisher := rec(s.FisherExact(12, 5, 7, 15))
	fmt.Printf("fisher_exact p=%s sample_or=%s conditional_or=%s\n", p(fisher["p_value"]), f(fisher["odds_ratio"], 4), f(fisher["conditional_odds_ratio"], 4))

	// Adjusted p-values keep the input order.
	pvalues := []float64{0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205}
	for _, method := range []string{"bonferroni", "holm", "BH"} {
		var adjusted []string
		for _, v := range sample.Must(s.PAdjust(pvalues, method)).([]any) {
			adjusted = append(adjusted, p(v))
		}
		fmt.Printf("p_adjust %s %s\n", method, sample.List(adjusted))
	}

	fmt.Printf("pnorm(1.5) %s qnorm(0.975) %s\n", g(s.Pnorm(1.5)), g(s.Qnorm(0.975)))
	fmt.Printf("pt(2.1, 9) %s qt(0.975, 9) %s\n", g(s.Pt(2.1, 9)), g(s.Qt(0.975, 9)))
	fmt.Printf("pchisq(5.2, 2) %s qchisq(0.95, 3) %s\n", g(s.Pchisq(5.2, 2)), g(s.Qchisq(0.95, 3)))
	fmt.Printf("pbinom(3, 10, 0.2) %s dbinom(3, 10, 0.2) %s\n", g(s.Pbinom(3, 10, 0.2)), g(s.Dbinom(3, 10, 0.2)))
	fmt.Printf("ppois(2, 4.5) %s pf(3.1, 2, 12) %s\n", g(s.Ppois(2, 4.5)), g(s.Pf(3.1, 2, 12)))
}
