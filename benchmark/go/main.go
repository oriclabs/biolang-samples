// The benchmark with the Go SDK: go run . <data folder> <repeats>
package main

import (
	"bufio"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	biolang "github.com/oriclabs/biolang/sdk/go"
)

const warmup = 2

func data(name string) string { return filepath.Join(os.Args[1], name) }

func must[T any](value T, err error) T {
	if err != nil {
		log.Fatal(err)
	}
	return value
}

func lines(name string) []string {
	file := must(os.Open(data(name)))
	defer file.Close()
	var all []string
	for scan := bufio.NewScanner(file); scan.Scan(); {
		all = append(all, scan.Text())
	}
	return all
}

func column(t biolang.Table, name string) []any {
	values, found := t.Column(name)
	if !found {
		log.Fatalf("no column %s", name)
	}
	return values
}

func total(values []any) (sum int64) {
	for _, value := range values {
		sum += value.(int64)
	}
	return sum
}

func joined(values []any, with string) string {
	texts := make([]string, len(values))
	for i, value := range values {
		texts[i] = fmt.Sprint(value)
	}
	return strings.Join(texts, with)
}

func main() {
	repeats := must(strconv.Atoi(os.Args[2]))
	lib := must(biolang.Open(os.Getenv("BIOLANG_LIBRARY")))
	s := must(lib.Session())
	defer s.Close()

	genome := func() biolang.DNA {
		return column(must(s.ReadFasta(data("genome.fa"))), "seq")[0].(biolang.DNA)
	}
	words := lines("words.txt")
	var numbers []float64
	for _, line := range lines("numbers.txt") {
		numbers = append(numbers, must(strconv.ParseFloat(line, 64)))
	}
	type shares map[string]float64
	model := map[string]any{
		"states": []string{"A", "B"}, "symbols": []string{"x", "y", "z"},
		"transition": map[string]shares{"A": {"A": 0.641, "B": 0.359}, "B": {"A": 0.729, "B": 0.271}},
		"emission":   map[string]shares{"A": {"x": 0.117, "y": 0.691, "z": 0.192}, "B": {"x": 0.097, "y": 0.42, "z": 0.483}},
	}
	pairs := [][2][]int{
		{{1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, {3, 1, 5, 2, 7, 4, 9, 6, 10, 8}},
		{{3, 10, 8, 2, 5, 4, 7, 1, 6, 9}, {5, 2, 3, 1, 7, 4, 10, 8, 6, 9}},
		{{8, 6, 7, 9, 4, 1, 3, 10, 2, 5}, {8, 2, 7, 6, 9, 1, 5, 3, 10, 4}},
	}

	jobs := []struct {
		name string
		run  func() string
	}{
		{"reverse_complement", func() string {
			return string(must(s.ReverseComplement(genome())).(biolang.DNA))[:12]
		}},
		{"gc_content", func() string { return fmt.Sprintf("%.6f", must(s.GcContent(genome()))) }},
		{"translate", func() string {
			// Without to_stop it ends at the first stop codon.
			protein := must(s.Translate(genome(), map[string]any{"to_stop": false}))
			return fmt.Sprintf("%d %s", len(protein), protein[:12])
		}},
		{"edit_distance", func() string {
			g := string(genome())
			return fmt.Sprint(must(s.EditDistance(g[:2000], g[5000:7000])))
		}},
		{"fasta", func() string {
			reads := column(must(s.ReadFasta(data("reads.fa"))), "seq")
			bases := 0
			for _, seq := range reads {
				bases += len(seq.(biolang.DNA))
			}
			return fmt.Sprintf("%d %d", len(reads), bases)
		}},
		{"fastq", func() string {
			lengths := column(must(s.ReadFastq(data("reads.fastq"))), "length")
			return fmt.Sprintf("%d %d", len(lengths), total(lengths))
		}},
		{"kmers", func() string { return fmt.Sprint(len(must(s.KmerCount(genome(), 8)).(biolang.Table).Rows)) }},
		{"intervals", func() string {
			merged := must(s.BedMerge(must(s.ReadBed(data("intervals.bed")))))
			return fmt.Sprintf("%d %d", len(merged.Rows), total(column(merged, "end"))-total(column(merged, "start")))
		}},
		{"viterbi", func() string {
			observed := strings.TrimSpace(string(must(os.ReadFile(data("observed.txt")))))
			return joined(must(s.Viterbi(observed, model))[:12], "")
		}},
		{"suffix_array", func() string { return joined(must(s.SuffixArray(string(genome())[:200_000]))[:4], ",") }},
		{"reversal_distance", func() string {
			var distances []any
			for _, pair := range pairs {
				distances = append(distances, must(s.ReversalDistance(pair[0], pair[1])))
			}
			return joined(distances, " ")
		}},
		// 10,000 calls, each with little to do: what is measured is the way into BioLang and back.
		{"small_calls", func() string {
			var sum int64
			for i, word := range words[1:] {
				sum += must(s.HammingDistance(words[i], word))
			}
			return fmt.Sprint(sum)
		}},
		// A million numbers of Go's own, handed to BioLang.
		{"numbers", func() string { return fmt.Sprintf("%.6f", must(s.Mean(numbers))) }},
	}
	for _, job := range jobs {
		var times []string
		answer := ""
		for i := 0; i < warmup+repeats; i++ {
			start := time.Now()
			answer = job.run()
			took := time.Since(start)
			if i >= warmup {
				times = append(times, fmt.Sprintf("%.4f", float64(took.Nanoseconds())/1e6))
			}
		}
		fmt.Printf("%s\t%s\t%s\n", job.name, answer, strings.Join(times, " "))
	}
}
