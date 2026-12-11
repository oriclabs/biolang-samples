// Intervals with the Go SDK: overlaps between two BED files, merging,
// nearest feature and covered bases; then a GFF3 file: features per type,
// gene lengths, and the genes as BED intervals overlapped with the peaks.
// BED is 0-based and half-open: intervals that only touch do not overlap.
// GFF is 1-based with both ends included: the BED interval for a GFF feature
// is [start - 1, end). bed_merge joins intervals that overlap or touch.
package main

import (
	"fmt"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type gene struct {
	chrom, name          string
	start, end, gffStart int64
}

func rows(table any) []map[string]any { return table.(biolang.Table).Records() }

// width is the bases covered by a list of intervals, overlaps counted twice.
func width(intervals []map[string]any) int64 {
	var total int64
	for _, r := range intervals {
		total += r["end"].(int64) - r["start"].(int64)
	}
	return total
}

// orNA prints nil as NA.
func orNA(v any) string {
	if v == nil {
		return "NA"
	}
	return fmt.Sprint(v)
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	peaks := sample.Must(s.ReadBed(sample.Path("data", "chip_peaks.bed")))
	targets := sample.Must(s.ReadBed(sample.Path("data", "target_regions.bed")))
	fmt.Printf("peaks: %d\n", len(rows(peaks)))
	fmt.Printf("targets: %d\n", len(rows(targets)))

	// bed_intersect() keeps A's columns and adds the overlap.
	hits := rows(sample.Must(s.BedIntersect(peaks, targets)))
	fmt.Printf("overlapping pairs: %d\n", len(hits))
	names := map[string]bool{}
	for _, h := range hits {
		fmt.Printf("%v %v:%v-%v %vbp\n", h["name"], h["chrom"], h["overlap_start"], h["overlap_end"], h["overlap_length"])
		names[h["name"].(string)] = true
	}
	fmt.Printf("peaks overlapping a target: %d\n", len(names))

	merged := sample.Must(s.BedMerge(peaks))
	fmt.Printf("merged peaks: %d\n", len(rows(merged)))
	var spans []string
	for _, m := range rows(merged) {
		spans = append(spans, fmt.Sprintf("%v:%v-%v", m["chrom"], m["start"], m["end"]))
	}
	fmt.Println(strings.Join(spans, " "))

	fmt.Printf("peak bases: %d\n", width(rows(peaks)))
	fmt.Printf("peak bases after merge: %d\n", width(rows(merged)))
	depth := rows(sample.Must(s.Coverage(sample.Must(s.IntervalTree(peaks)))))
	var maxDepth int64
	var deep []map[string]any
	for _, r := range depth {
		d := r["depth"].(int64)
		maxDepth = max(maxDepth, d)
		if d >= 2 {
			deep = append(deep, r)
		}
	}
	fmt.Printf("max depth: %d\n", maxDepth)
	fmt.Printf("bases at depth >= 2: %d\n", width(deep))
	var inside int64
	for _, r := range rows(sample.Must(s.BedIntersect(merged, sample.Must(s.BedMerge(targets))))) {
		inside += r["overlap_length"].(int64)
	}
	fmt.Printf("peak bases inside targets: %d\n", inside)

	// peak9 is on a chromosome with no targets: its nearest is nil.
	fmt.Println("nearest target:")
	for _, c := range rows(sample.Must(s.BedClosest(peaks, targets))) {
		fmt.Printf("%v %s %s\n", c["name"], orNA(c["b_name"]), orNA(c["distance"]))
	}

	features := sample.Must(s.ReadGff(sample.Path("data", "gene_models.gff3")))
	types := sample.Must(s.CountBy(features, "type")).([]any)
	sort.Slice(types, func(i, j int) bool {
		return types[i].(map[string]any)["key"].(string) < types[j].(map[string]any)["key"].(string)
	})
	var typeCounts []string
	for _, t := range types {
		m := t.(map[string]any)
		typeCounts = append(typeCounts, fmt.Sprintf("%v %v", m["key"], m["count"]))
	}
	fmt.Printf("features by type: %s\n", strings.Join(typeCounts, ", "))

	var genes []gene
	bed := biolang.Table{Columns: []string{"chrom", "start", "end", "name"}}
	for _, f := range rows(features) {
		if f["type"] != "gene" {
			continue
		}
		name := sample.Must(s.ParseAttr(f["attributes"], "Name")).(string)
		g := gene{f["seqid"].(string), name, f["start"].(int64) - 1, f["end"].(int64), f["start"].(int64)}
		genes = append(genes, g)
		bed.Rows = append(bed.Rows, []any{g.chrom, g.start, g.end, g.name})
	}
	geneHits := rows(sample.Must(s.BedIntersect(bed, peaks)))
	fmt.Println("genes (GFF 1-based closed -> BED 0-based half-open):")
	for _, g := range genes {
		n := 0
		for _, h := range geneHits {
			if h["name"] == g.name {
				n++
			}
		}
		fmt.Printf("%s gff=%s:%d-%d bed=%s:%d-%d length=%d peaks=%d\n", g.name, g.chrom, g.gffStart, g.end, g.chrom, g.start, g.end, g.end-g.start, n)
	}
}
