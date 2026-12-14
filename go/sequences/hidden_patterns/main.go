// Patterns that are not written out in a sequence: a binding site, the states
// behind a series, and which letters of related proteins belong together.
package main

import (
	"fmt"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	// A site is known from six examples; where else does it look like that?
	sites := []string{"TATAAT", "TATGAT", "TACAAT", "TATACT", "GATAAT", "TAAAAT"}
	profile := sample.Must(s.Pwm(sites))
	for _, h := range sample.Must(s.PwmScan("GCTATAATGCGTACGATAATCCTACTATAGTT", profile, 2.0)).([]any) {
		hit := h.(map[string]any)
		fmt.Printf("site at %d score %.4f\n", hit["pos"].(int64)+1, hit["score"])
	}

	// A casino changes between a fair die and a loaded one (Durbin et al. 1998).
	type chances = map[string]float64
	die := func(other, six float64) chances {
		return chances{"1": other, "2": other, "3": other, "4": other, "5": other, "6": six}
	}
	casino := map[string]any{
		"states":     []string{"fair", "loaded"},
		"symbols":    []string{"1", "2", "3", "4", "5", "6"},
		"initial":    chances{"fair": 0.5, "loaded": 0.5},
		"transition": map[string]chances{"fair": {"fair": 0.95, "loaded": 0.05}, "loaded": {"fair": 0.1, "loaded": 0.9}},
		"emission":   map[string]chances{"fair": die(1.0/6, 1.0/6), "loaded": die(0.1, 0.5)},
	}
	rolls := "315116246446644245311321631164152133625144543631656626566666651166453132651245636664631636663162326455236266666625151631"
	fmt.Println("rolls " + rolls)
	fmt.Print("state ")
	for _, state := range sample.Must(s.Viterbi(rolls, casino)) {
		fmt.Print(strings.ToUpper(state.(string)[:1]))
	}
	fmt.Println()

	// The same dice learnt from the rolls, in five rounds.
	learnt := sample.Must(s.HmmBaumWelch(rolls, casino, 5))
	chance := func(part, state, key string) any {
		return learnt[part].(map[string]any)[state].(map[string]any)[key]
	}
	fmt.Printf("a six from the loaded die %.4f, from the fair one %.4f\n",
		chance("emission", "loaded", "6"), chance("emission", "fair", "6"))
	fmt.Printf("stays loaded %.4f, stays fair %.4f\n",
		chance("transition", "loaded", "loaded"), chance("transition", "fair", "fair"))

	// The first 30 letters of haemoglobin alpha in four versions, two of them
	// a letter short.
	family := []string{
		"MVLSPADKTNVKAAWGKVGAHAGEYGAEAL", "MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL",
		"MVLSAADKTNVKAAWSKVGGHAGEYGEAL", "MVLSANDKSNVKAAWGKVGNHAGEYGEAL",
	}
	for _, row := range sample.Must(s.Msa(family))["sequences"].([]any) {
		fmt.Println(row)
	}
}
