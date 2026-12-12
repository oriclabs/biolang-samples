// SAM with the Go SDK: read a small alignment file, count mapped and
// unmapped records, decode the FLAG bits, filter on MAPQ, and count
// alignments per chromosome.
// aligned_read() makes an AlignedRead from a row of read_sam()'s table. It
// stays in the session: Go gets a handle (a biolang.Opaque), whose Fields can
// be read here and which goes back to flagstat() as it is.
// As samtools flagstat does, the pair counts are over primary records only.
// SAM POS is 1-based; the BED interval of an alignment is
// [POS - 1, POS - 1 + aligned length).
package main

import (
	"fmt"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

var flagNames = []string{
	"PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
	"READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY",
}

// keep returns the reads that test accepts, by their fields.
func keep(reads []biolang.Opaque, test func(f map[string]any) bool) []biolang.Opaque {
	var out []biolang.Opaque
	for _, r := range reads {
		if test(r.Fields) {
			out = append(out, r)
		}
	}
	return out
}

func main() {
	_, s := sample.Open()
	defer s.Close()
	path := sample.Path("data", "small_alignments.sam")

	var sq []string
	// sam_header gives a list of {tag, fields} records.
	for _, item := range sample.Must(s.SamHeader(path)) {
		h := item.(map[string]any)
		if h["tag"] == "SQ" {
			fields := h["fields"].(map[string]any)
			sq = append(sq, fmt.Sprintf("%v %v", fields["SN"], fields["LN"]))
		}
	}
	fmt.Printf("reference sequences: %s\n", strings.Join(sq, ", "))

	var reads []biolang.Opaque
	for _, r := range sample.Must(s.ReadSam(path)).Records() {
		reads = append(reads, sample.Must(s.AlignedRead(r)).(biolang.Opaque))
	}
	primary := keep(reads, func(f map[string]any) bool { return f["is_primary"].(bool) })
	qcFail := keep(reads, func(f map[string]any) bool { return f["flag"].(int64)&512 != 0 })
	all := sample.Must(s.Flagstat(reads))
	pairs := sample.Must(s.Flagstat(primary))
	fmt.Printf("records: %v\n", all["total"])
	fmt.Printf("mapped: %v\n", all["mapped"])
	fmt.Printf("unmapped: %d\n", all["total"].(int64)-all["mapped"].(int64))
	fmt.Printf("primary: %v\n", len(primary))
	fmt.Printf("secondary: %v\n", all["secondary"])
	fmt.Printf("supplementary: %v\n", all["supplementary"])
	fmt.Printf("duplicates: %v\n", all["duplicates"])
	fmt.Printf("qc fail: %v\n", len(qcFail))
	fmt.Printf("paired (primary): %v\n", pairs["paired"])
	fmt.Printf("properly paired (primary): %v\n", pairs["proper_pair"])
	fmt.Printf("read1 (primary): %v\n", pairs["read1"])
	fmt.Printf("read2 (primary): %v\n", pairs["read2"])

	// An unmapped read can carry its mate's RNAME, so count mapped reads only.
	var mapped []map[string]any
	for _, r := range keep(reads, func(f map[string]any) bool { return f["is_mapped"].(bool) }) {
		mapped = append(mapped, map[string]any{"chrom": r.Fields["rname"]})
	}
	perChrom := sample.Must(s.CountBy(mapped, "chrom")).([]any)
	sort.Slice(perChrom, func(i, j int) bool {
		return perChrom[i].(map[string]any)["key"].(string) < perChrom[j].(map[string]any)["key"].(string)
	})
	var chroms []string
	for _, r := range perChrom {
		m := r.(map[string]any)
		chroms = append(chroms, fmt.Sprintf("%v %v", m["key"], m["count"]))
	}
	fmt.Printf("mapped per chromosome: %s\n", strings.Join(chroms, ", "))
	good := keep(primary, func(f map[string]any) bool { return f["is_mapped"].(bool) && f["mapq"].(int64) >= 30 })
	unique := keep(good, func(f map[string]any) bool { return !f["is_duplicate"].(bool) })
	fmt.Printf("primary mapped, MAPQ >= 30: %d\n", len(good))
	fmt.Printf("primary mapped, MAPQ >= 30, not duplicate: %d\n", len(unique))

	first := reads[0].Fields
	bed := first["interval"].(map[string]any)
	fmt.Printf("%v SAM POS %v CIGAR %v -> BED %v:%v-%v\n", first["qname"], first["pos"], first["cigar"], bed["chrom"], bed["start"], bed["end"])

	// The FLAG bits, decoded in Go.
	fmt.Println("flags:")
	seen := map[int64]bool{}
	var flags []int64
	for _, r := range reads {
		if flag := r.Fields["flag"].(int64); !seen[flag] {
			seen[flag] = true
			flags = append(flags, flag)
		}
	}
	sort.Slice(flags, func(i, j int) bool { return flags[i] < flags[j] })
	for _, flag := range flags {
		var set []string
		for bit, name := range flagNames {
			if flag&(1<<bit) != 0 {
				set = append(set, name)
			}
		}
		fmt.Printf("%d %s\n", flag, strings.Join(set, ","))
	}
}
