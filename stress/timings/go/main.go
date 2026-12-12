// The table job of stress/timings/timings.py, in Go:
//
//	go -C stress/timings/go build -o timings.exe . && stress/timings/go/timings.exe [rows ...]
//
// from the repository root, with BIOLANG_LIBRARY naming the released library.
package main

import (
	"fmt"
	"log"
	"math"
	"os"
	"sort"
	"strconv"
	"time"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

type gene struct {
	name, tissue string
	count        int64
	lengthKb     float64
}

type summary struct {
	tissue string
	genes  int64
	mean   float64
}

func must[T any](v T, err error) T {
	if err != nil {
		log.Fatal(err)
	}
	return v
}

func table(n int) []gene {
	tissues := []string{"brain", "kidney", "liver", "lung"}
	genes := make([]gene, n)
	for i := range genes {
		genes[i] = gene{fmt.Sprintf("G%d", i), tissues[i%4], int64(i) * 7919 % 301, 0.5 + float64(i%97)/8}
	}
	return genes
}

func byMethods(s *biolang.Session, genes []gene) []summary {
	kept := biolang.Table{Columns: []string{"gene", "tissue", "per_kb"}}
	for _, g := range genes {
		if g.count > 20 {
			kept.Rows = append(kept.Rows, []any{g.name, g.tissue, float64(g.count) / g.lengthKb})
		}
	}
	var all []summary
	for tissue, rows := range must(s.GroupBy(kept, "tissue")).(map[string]any) {
		all = append(all, summary{tissue, must(s.Nrow(rows)), must(s.Mean(must(s.Col(rows, "per_kb"))))})
	}
	sort.Slice(all, func(i, j int) bool { return all[i].tissue < all[j].tissue })
	return all
}

func byCode(s *biolang.Session, genes []gene) []summary {
	t := biolang.Table{Columns: []string{"gene", "tissue", "count", "length_kb"}}
	for _, g := range genes {
		t.Rows = append(t.Rows, []any{g.name, g.tissue, g.count, g.lengthKb})
	}
	var all []summary
	for _, r := range must(s.Call("per_kb_by_tissue", t)).(biolang.Table).Records() {
		all = append(all, summary{r["tissue"].(string), r["genes"].(int64), r["mean_per_kb"].(float64)})
	}
	return all
}

func timed(job func(*biolang.Session, []gene) []summary, s *biolang.Session, genes []gene, runs int) (float64, []summary) {
	answer := job(s, genes)
	times := make([]float64, runs)
	for i := range times {
		start := time.Now()
		job(s, genes)
		times[i] = float64(time.Since(start).Microseconds()) / 1000
	}
	sort.Float64s(times)
	return times[runs/2], answer
}

func same(a, b []summary) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i].tissue != b[i].tissue || a[i].genes != b[i].genes || math.Abs(a[i].mean-b[i].mean) > 1e-9*math.Abs(a[i].mean) {
			return false
		}
	}
	return true
}

func main() {
	s := must(must(biolang.Open(os.Getenv("BIOLANG_LIBRARY"))).Session())
	defer s.Close()
	must(s.Eval(string(must(os.ReadFile("stress/timings/functions.bl")))))
	sizes := []int{1_000, 100_000, 1_000_000}
	if len(os.Args) > 1 {
		sizes = nil
		for _, a := range os.Args[1:] {
			sizes = append(sizes, must(strconv.Atoi(a)))
		}
	}
	for _, n := range sizes {
		genes := table(n)
		runs := 5
		if n >= 1_000_000 {
			runs = 3
		}
		m, a := timed(byMethods, s, genes, runs)
		c, b := timed(byCode, s, genes, runs)
		if !same(a, b) {
			log.Fatalf("%d rows: the two answers differ", n)
		}
		fmt.Printf("table %d methods %.1f ms code %.1f ms same answer\n", n, m, c)
	}
}
