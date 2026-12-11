// Text and file handling with the Go SDK on a small tab-separated run log:
// lines, word counts, grep (plain, inverted, ignoring case, with line
// numbers), cutting fields, counting values, pasting lists together, path
// parts, and finally writing a file, appending to it and reading it back.
// The log is read as a Go string and handed to the Session methods.
//
// cut numbers fields from 0. uniq_count counts every occurrence (not only
// adjacent ones, unlike Unix uniq -c), most first, ties in order of first
// appearance. paste pads the shorter list with empty strings.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

type record = map[string]any

func main() {
	// Relative paths, here and in BioLang, are from the repository root.
	if err := os.Chdir(sample.Root()); err != nil {
		log.Fatal(err)
	}
	_, s := sample.Open()
	defer s.Close()
	m := func(v any, err error) any { return sample.Must(v, err) }
	raw, err := os.ReadFile("data/run_log.tsv")
	if err != nil {
		log.Fatal(err)
	}
	text := string(raw)

	// Lines and counts.
	fmt.Printf("lines %d\n", len(m(s.Lines(text)).([]any)))
	w := m(s.Wc(text)).(record)
	fmt.Printf("wc lines %v words %v chars %v bytes %v\n", w["lines"], w["words"], w["chars"], w["bytes"])

	// grep: regular expressions over lines; options are a map.
	records := strs(m(s.Grep(text, "^#", record{"invert": true})))
	fmt.Printf("grep -v ^# %d\n", len(records))
	fmt.Printf("grep_count PASS %v\n", m(s.GrepCount(text, "PASS")))
	failed := strs(m(s.Grep(text, "fail", record{"ignore_case": true})))
	failedSamples := strs(m(s.Cut(strings.Join(failed, "\n"), "\t", 1)))
	fmt.Printf("grep -i fail %d %s\n", len(failed), sample.List(failedSamples))
	var numbered []any
	for _, p := range m(s.Grep(text, "TP53", record{"line_numbers": true})).([]any) {
		numbered = append(numbered, p.([]any)[0])
	}
	fmt.Printf("grep -n TP53 %s\n", sample.List(numbered))

	// cut: fields of the data lines, numbered from 0. One field gives a list
	// of strings, several give a list of lists.
	body := strings.Join(records, "\n")
	genes := strs(m(s.Cut(body, "\t", 2)))
	fmt.Printf("cut field 2 %s\n", sample.List(genes))
	var samples, statuses []string
	for _, p := range m(s.Cut(body, "\t", []int{1, 3})).([]any) {
		pair := strs(p)
		samples = append(samples, pair[0])
		statuses = append(statuses, pair[1])
	}
	last := len(samples) - 1
	fmt.Printf("cut fields 1,3 first %s %s last %s %s\n", samples[0], statuses[0], samples[last], statuses[last])

	// Value counts: a list of {value, count} records.
	fmt.Println("uniq_count gene " + countsText(m(s.UniqCount(genes))))
	fmt.Println("uniq_count status " + countsText(m(s.UniqCount(statuses))))

	// paste: element by element.
	fmt.Printf("paste %s\n", sample.List(strs(m(s.Paste(samples[:3], statuses[:3], ":")))))
	fmt.Printf("paste unequal %s\n", sample.List(strs(m(s.Paste([]string{"a", "b", "c"}, []string{"x"}, "-")))))

	// Paths: path_join uses the platform's separator; printed with "/".
	slash := func(p any) string { return strings.ReplaceAll(p.(string), "\\", "/") }
	joined := m(s.PathJoin("data", "run_log.tsv"))
	fmt.Printf("path_join %s exists %v\n", slash(joined), m(s.FileExists(joined)))
	fmt.Printf("path_join three %s\n", slash(m(s.PathJoin("out", "core", "notes.txt"))))
	fmt.Printf("basename %v %v\n", m(s.Basename("data/sc_cells.tsv")), m(s.Basename("a/b/reads.fastq.gz")))
	var exts []string
	for _, p := range []string{"a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"} {
		exts = append(exts, fmt.Sprintf("%q", m(s.Extension(p))))
	}
	fmt.Println("extension " + strings.Join(exts, " "))
	fmt.Printf("file_exists missing %v\n", m(s.FileExists("data/no_such_file.txt")))

	// Files: write the passing samples, append one line, read them back.
	outDir := "out/go/core"
	m(s.Mkdir(outDir))
	path := m(s.PathJoin(outDir, "pass_samples.txt"))
	var passing []string
	for i, status := range statuses {
		if status == "PASS" {
			passing = append(passing, samples[i])
		}
	}
	m(s.WriteLines(path, passing))
	fmt.Printf("file written %v exists %v\n", m(s.Basename(path)), m(s.FileExists(path)))
	m(s.AppendText(path, "S99\n"))
	back := strs(m(s.ReadLines(path)))
	fmt.Printf("file read back %d %s\n", len(back), sample.List(back))
	fmt.Printf("file count_lines %v bytes %v\n", m(s.CountLines(path)), m(s.Wc(path)).(record)["bytes"])
}

func strs(v any) []string {
	var out []string
	for _, x := range v.([]any) {
		out = append(out, x.(string))
	}
	return out
}

func countsText(counts any) string {
	var parts []string
	for _, c := range counts.([]any) {
		r := c.(record)
		parts = append(parts, fmt.Sprintf("%v=%v", r["value"], r["count"]))
	}
	return strings.Join(parts, " ")
}
