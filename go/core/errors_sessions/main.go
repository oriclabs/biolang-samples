// Errors and sessions with the Go SDK: a failed call returns a
// *biolang.Error; each Session has its own names, so what session a defines
// is not seen by session b; and functions from a .bl file, run in a session,
// are called by name with Go values. core/biolang_code shows how to send data
// to BioLang code and get it back.
package main

import (
	"errors"
	"fmt"
	"log"
	"os"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func outcome(_ any, err error) string {
	var blErr *biolang.Error
	if errors.As(err, &blErr) {
		return "caught"
	}
	return "not caught"
}

func main() {
	lib, a := sample.Open()
	defer a.Close()
	b := sample.Must(lib.Session())
	defer b.Close()

	// 1. Errors: an undefined name, a wrong argument type, an index out of range.
	fmt.Printf("error undefined name: %s\n", outcome(a.Eval("undefined_name + 1")))
	fmt.Printf("error wrong type: %s\n", outcome(a.GcContent(42)))
	fmt.Printf("error index out of range: %s\n", outcome(a.Eval("[1, 2, 3][10]")))

	// 2. Session a keeps threshold and a function that reads it.
	if err := a.Set("threshold", 30); err != nil {
		log.Fatal(err)
	}
	sample.Must(a.Eval("fn above(xs) { xs |> filter(|x| x > threshold) }"))
	xs := []int{10, 35, 50}
	fmt.Printf("session a above: %s\n", sample.List(sample.Must(a.Call("above", xs)).([]any)))
	if err := a.Set("threshold", 40); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("session a above after change: %s\n", sample.List(sample.Must(a.Call("above", xs)).([]any)))

	// Session b has names of its own: Get fails there.
	seen := "yes"
	if _, err := b.Get("threshold"); err != nil {
		seen = "no"
	}
	fmt.Printf("session b sees threshold: %s\n", seen)

	// 3. Functions from data/gc_tools.bl, run in session a and called by name.
	sample.Must(a.Eval(string(sample.Must(os.ReadFile(sample.Path("data", "gc_tools.bl"))))))
	for _, seq := range []string{"GCGCGGCCAT", "ATATTAAGCA", "ATGCAGCATC"} {
		percent := sample.Must(a.Call("gc_percent", biolang.DNA(seq))).(float64)
		label := sample.Must(a.Call("classify", biolang.DNA(seq)))
		fmt.Printf("classify %s %s %v\n", seq, sample.Fixed(percent, 1), label)
	}
}
