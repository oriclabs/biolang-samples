// How long did leukaemia stay away? Weeks in remission of 42 children, half on
// 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
// An event of 0 means that the child was still in remission when last seen.
package main

import (
	"fmt"
	"slices"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	drugWeeks := []int{6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35}
	drugEvents := []int{1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0}
	placeboWeeks := []int{1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23}
	placeboEvents := fill(1, len(placeboWeeks))

	_, s := sample.Open()
	defer s.Close()

	// The share still in remission after each relapse on the drug.
	k := sample.Must(s.KaplanMeier(drugWeeks, drugEvents)).(map[string]any)
	survival, atRisk := k["survival"].([]any), k["at_risk"].([]any)
	for i, week := range k["times"].([]any) {
		fmt.Printf("week %.0f: %.4f of %d\n", week, survival[i], atRisk[i])
	}

	// Are the two curves the same?
	test := sample.Must(s.LogRankTest(drugWeeks, drugEvents, placeboWeeks, placeboEvents))
	fmt.Printf("log-rank chi2=%.4f p=%.3e\n", test["chi2"], test["p_value"])

	// By how much does the drug lower the risk? Many relapses fall in the same
	// week, so how ties are treated matters.
	weeks := slices.Concat(drugWeeks, placeboWeeks)
	events := slices.Concat(drugEvents, placeboEvents)
	onDrug := slices.Concat(fill(1, len(drugWeeks)), fill(0, len(placeboWeeks)))
	for _, ties := range []string{"efron", "breslow"} {
		cox := sample.Must(s.CoxPh(weeks, events, onDrug, map[string]any{"ties": ties}))
		first := func(field string) any { return cox[field].([]any)[0] }
		fmt.Printf("%s hazard ratio %.4f (%.4f to %.4f) p=%.3e concordance %.4f\n", ties, first("hazard_ratios"),
			first("hazard_ratio_lower"), first("hazard_ratio_upper"), first("pvalues"), cox["concordance"])
	}
}

// fill returns a list of n times the same number.
func fill(x, n int) []int {
	list := make([]int, n)
	for i := range list {
		list[i] = x
	}
	return list
}
