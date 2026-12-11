// K-mer counts, motif positions, restriction sites and open reading frames
// with the Go SDK. Positions are 0-based and ends exclusive. BioLang does the
// counting and searching; the program ranks and prints the results.
package main

import (
	"fmt"
	"sort"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type kmerCount struct {
	kmer  string
	count int64
}

type orf struct {
	start, end      int64
	strand, protein string
}

// ranked orders k-mer counts by count, highest first, then by k-mer.
func ranked(counts []kmerCount) []kmerCount {
	sort.Slice(counts, func(i, j int) bool {
		if counts[i].count != counts[j].count {
			return counts[i].count > counts[j].count
		}
		return counts[i].kmer < counts[j].kmer
	})
	return counts
}

// orfs reads find_orfs() records; place maps a start and end to forward coordinates.
func orfs(found any, strand string, place func(start, end int64) (int64, int64)) []orf {
	var out []orf
	for _, item := range found.([]any) {
		o := item.(map[string]any)
		start, end := place(o["start"].(int64), o["end"].(int64))
		out = append(out, orf{start, end, strand, string(o["protein"].(biolang.Protein))})
	}
	return out
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	seq := biolang.DNA("CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG")
	n := sample.Must(s.SeqLen(seq)).(int64)
	fmt.Printf("length %d\n", n)

	// Every overlapping 3-mer of this strand, counted; top 5 by count, then k-mer.
	counts := sample.Must(s.Frequencies(sample.Must(s.Kmers(seq, 3)))).(map[string]any)
	var strand []kmerCount
	for k, c := range counts {
		strand = append(strand, kmerCount{k, c.(int64)})
	}
	strand = ranked(strand)
	fmt.Printf("kmers_distinct %d\n", len(strand))
	for _, r := range strand[:5] {
		fmt.Printf("kmer %s %d\n", r.kmer, r.count)
	}

	// kmer_count() counts canonical k-mers (a k-mer and its reverse
	// complement together), as a table of kmer and count.
	var canonical []kmerCount
	for _, r := range sample.Must(s.KmerCount(seq, 3)).(biolang.Table).Records() {
		canonical = append(canonical, kmerCount{r["kmer"].(string), r["count"].(int64)})
	}
	canonical = ranked(canonical)
	fmt.Printf("canonical_distinct %d\n", len(canonical))
	for _, r := range canonical[:5] {
		fmt.Printf("canonical %s %d\n", r.kmer, r.count)
	}

	// Overlapping matches on this strand only; motif_find() reads IUPAC codes.
	fmt.Printf("motif GATC %s\n", sample.List(sample.Must(s.FindMotif(seq, "GATC")).([]any)))
	var starts []any
	for _, m := range sample.Must(s.MotifFind(seq, "CTGNAA")).([]any) {
		starts = append(starts, m.(map[string]any)["start"])
	}
	fmt.Printf("motif CTGNAA %s\n", sample.List(starts))

	// Where each recognition site starts.
	for _, enzyme := range []string{"EcoRI", "BamHI"} {
		sites := sample.Must(s.RestrictionSites(seq, enzyme)).([]any)
		var pos []any
		for _, site := range sites {
			pos = append(pos, site.(map[string]any)["pos"])
		}
		fmt.Printf("restriction %s %v %s\n", enzyme, sites[0].(map[string]any)["site"], sample.List(pos))
	}

	// ORFs of at least 30 nt, ATG to the first in-frame stop. find_orfs()
	// reads the strand it is given, so the reverse strand is its reverse
	// complement, mapped back to forward coordinates.
	all := orfs(sample.Must(s.FindOrfs(seq, 30)), "+", func(start, end int64) (int64, int64) { return start, end })
	revcomp := sample.Must(s.ReverseComplement(seq))
	all = append(all, orfs(sample.Must(s.FindOrfs(revcomp, 30)), "-", func(start, end int64) (int64, int64) { return n - end, n - start })...)
	sort.Slice(all, func(i, j int) bool {
		if all[i].start != all[j].start {
			return all[i].start < all[j].start
		}
		return all[i].strand < all[j].strand
	})
	for _, o := range all {
		fmt.Printf("orf %s %d %d %s\n", o.strand, o.start, o.end, o.protein)
	}
}
