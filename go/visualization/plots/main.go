// A histogram, box plots, a scatter plot with a fitted line, and a heatmap,
// with the Go SDK. The plot builtins return SVG text, which save_svg() writes
// to out/go/visualization/; what is printed is the data each picture shows,
// so it can be compared with other languages.
//
//	histogram: breaks 60, 65, ..., 100; bins are [left, right), except the
//	           last, which also holds 100.
//	box plot:  type 7 quartiles, whiskers at the most extreme values within
//	           1.5 IQR of the box, outliers beyond.
//	scatter:   least-squares line, response ~ dose.
//	heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.
package main

import (
	"fmt"
	"log"
	"os"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type point struct {
	group          string
	dose, response float64
}

type opts = map[string]any

func f(v any) string { return sample.Fixed(v.(float64), 4) }

// rows reads a table; bins, groups and outliers come back as tables.
func rows(v any) []map[string]any { return v.(biolang.Table).Records() }

func main() {
	_, s := sample.Open()
	defer s.Close()
	out := sample.Path("out", "go", "visualization")
	if err := os.MkdirAll(out, 0o755); err != nil {
		log.Fatal(err)
	}

	// Histogram of read lengths.
	var lengths []int64
	for _, r := range rows(sample.Must(s.ReadFastq(sample.Path("data", "reads.fastq")))) {
		lengths = append(lengths, r["length"].(int64))
	}
	var breaks []int
	for b := 60; b <= 100; b += 5 {
		breaks = append(breaks, b)
	}
	hist := sample.Must(s.HistogramData(lengths, opts{"breaks": breaks, "closed": "left"})).(map[string]any)
	fmt.Printf("histogram read length n %v\n", hist["n_included"])
	for _, b := range rows(hist["bins"]) {
		fmt.Printf("bin %d %d %v\n", int(b["left"].(float64)), int(b["right"].(float64)), b["count"])
	}
	sample.Must(s.SaveSvg(sample.Must(s.Histogram(lengths, opts{"breaks": breaks, "title": "Read length"})), out+"/histogram.svg"))

	// Box plots of response by group.
	table := sample.Must(s.ReadTsv(sample.Path("data", "plot_points.tsv")))
	var points []point
	groupSet := map[string]bool{}
	for _, r := range rows(table) {
		points = append(points, point{r["group"].(string), r["dose"].(float64), r["response"].(float64)})
		groupSet[r["group"].(string)] = true
	}
	var groups []string
	for g := range groupSet {
		groups = append(groups, g)
	}
	sort.Strings(groups)
	for _, g := range groups {
		var values []float64
		for _, p := range points {
			if p.group == g {
				values = append(values, p.response)
			}
		}
		box := sample.Must(s.BoxplotData(values, opts{"method": "type7", "coef": 1.5})).(map[string]any)
		st := rows(box["groups"])[0]
		var outliers []string
		for _, o := range rows(box["outliers"]) {
			outliers = append(outliers, f(o["value"]))
		}
		fmt.Printf("box %s n %v q1 %s median %s q3 %s whiskers %s %s outliers %s\n", g, st["n"], f(st["q1"]), f(st["median"]), f(st["q3"]),
			f(st["whisker_low"]), f(st["whisker_high"]), sample.List(outliers))
	}
	layers := []any{opts{"geom": "boxplot"}}
	sample.Must(s.SaveSvg(sample.Must(s.LayeredPlot(table, opts{"x": "group", "y": "response", "layers": layers})), out+"/boxplot.svg"))

	// Scatter plot with a least-squares line.
	dose := make([]float64, len(points))
	response := make([]float64, len(points))
	for i, p := range points {
		dose[i], response[i] = p.dose, p.response
	}
	fit := sample.Must(s.Lm(dose, response)).(map[string]any)
	fmt.Printf("fit response ~ dose slope %s intercept %s r_squared %s\n", f(fit["slope"]), f(fit["intercept"]), f(fit["r_squared"]))
	scatter := sample.Must(s.StatsRelationshipPlot(dose, response,
		opts{"fit": true, "title": "Response by dose", "x_label": "dose", "y_label": "response", "note": false}))
	sample.Must(s.SaveSvg(scatter, out+"/scatter.svg"))

	// Heatmap of row z-scores of log2(CPM + 1). The CPM step is a reduce with
	// lambdas, run as BioLang code with Eval.
	counts := sample.Must(s.ReadTsv(sample.Path("data", "de_counts.tsv"))).(biolang.Table)
	var samples []string
	for _, c := range counts.Columns {
		if c != "gene" {
			samples = append(samples, c)
		}
	}
	if err := s.Set("counts", counts); err != nil {
		log.Fatal(err)
	}
	if err := s.Set("samples", samples); err != nil {
		log.Fatal(err)
	}
	cpm := rows(sample.Must(s.Eval(`
		samples |> reduce(counts, |t, s| {
		    let total = sum(col(t, s))
		    t |> mutate(s, |r| r[s] / total * 1000000.0)
		})`)))
	var genes []string
	var z [][]float64
	for _, r := range cpm {
		genes = append(genes, r["gene"].(string))
		var logged []float64
		for _, name := range samples {
			logged = append(logged, sample.Must(s.Log2(r[name].(float64)+1.0)).(float64))
		}
		var zs []float64
		for _, v := range sample.Must(s.Normalize(logged, "zscore")).([]any) {
			zs = append(zs, v.(float64))
		}
		z = append(z, zs)
	}
	fmt.Println("heatmap " + strings.Join(samples, " "))
	for i, g := range genes {
		texts := make([]string, len(z[i]))
		for j, v := range z[i] {
			texts[j] = f(v)
		}
		fmt.Println(g + " " + strings.Join(texts, " "))
	}
	heatmap := sample.Must(s.Heatmap(z, opts{"row_labels": genes, "col_labels": samples, "title": "log2(CPM + 1), row z-scores"}))
	sample.Must(s.SaveSvg(heatmap, out+"/heatmap.svg"))
}
