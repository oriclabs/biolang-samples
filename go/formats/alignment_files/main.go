// Sequencing reads that were placed on a genome, from a BAM and a CRAM file,
// and how many reads lie over each base, from a bigWig file.
package main

import (
	"fmt"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	bam := sample.Path("data", "small_reads.bam")
	describe(s, "BAM", sample.Must(s.ReadBam(bam)))
	// CRAM files are smaller, as they leave out what the genome already says.
	genome := map[string]any{"reference": sample.Path("data", "small_reference.fa")}
	describe(s, "CRAM", sample.Must(s.ReadCram(sample.Path("data", "small_reads.cram"), genome)))

	// Only the reads over a place: the index says where in the file they are.
	fmt.Print("over chr1:1500-1520")
	for _, r := range sample.Must(s.ReadBam(bam, "chr1:1500-1520")).Records() {
		fmt.Printf(" %s", r["qname"])
	}
	fmt.Println()

	// Each step is a stretch of bases with as many reads. The first and the
	// last one reach over the ends of the region.
	bases, highest := 0.0, 0.0
	for _, r := range sample.Must(s.ReadBigwig(sample.Path("data", "small_coverage.bw"), "chr1:1501-1600")).Records() {
		start, end, value := max(r["start"].(int64), 1500), min(r["end"].(int64), 1600), r["value"].(float64)
		bases += float64(end-start) * value
		highest = max(highest, value)
	}
	fmt.Printf("coverage of chr1:1501-1600 %.2f, at most %.0f\n", bases/100, highest)
}

func describe(s *biolang.Session, name string, table biolang.Table) {
	reads := table.Records()
	fmt.Printf("%s: %d reads\n", name, len(reads))
	for _, chrom := range []string{"chr1", "chr2"} {
		var quality []any
		reverse := 0
		for _, r := range reads {
			if r["rname"] != chrom {
				continue
			}
			quality = append(quality, r["mapq"])
			// 16 in the flag: the read is on the other strand.
			if r["flag"].(int64)&16 != 0 {
				reverse++
			}
		}
		fmt.Printf("%s %d reads, %d on the reverse strand, mean quality %.3f\n",
			chrom, len(quality), reverse, sample.Must(s.Mean(quality)))
	}
	for _, r := range reads[:3] {
		fmt.Printf("%v %v %v:%v %v %v %v %v\n",
			r["qname"], r["flag"], r["rname"], r["pos"], r["mapq"], r["cigar"], r["seq"], r["qual"])
	}
}
