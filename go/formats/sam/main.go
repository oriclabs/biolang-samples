// SAM with the Go SDK: read a small alignment file, count mapped and
// unmapped records, decode the FLAG bits, filter on MAPQ, and count
// alignments per chromosome.
// read_sam() gives a plain table, which Go can hold; flagstat() and the
// is_mapped / is_primary / interval fields need AlignedRead values, which
// have no wire form. So the table goes back into the session with Set, the
// AlignedRead steps run there with Eval, and plain values come out.
// As samtools flagstat does, the pair counts are over primary records only.
// SAM POS is 1-based; the BED interval of an alignment is
// [POS - 1, POS - 1 + aligned length).
package main

import (
	"fmt"
	"log"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

var flagNames = []string{
	"PAIRED", "PROPER_PAIR", "UNMAP", "MUNMAP", "REVERSE", "MREVERSE",
	"READ1", "READ2", "SECONDARY", "QCFAIL", "DUP", "SUPPLEMENTARY",
}

func main() {
	_, s := sample.Open()
	defer s.Close()
	eval := func(code string) any { return sample.Must(s.Eval(code)) }
	path := sample.Path("data", "small_alignments.sam")

	var sq []string
	// sam_header gives a list of records, though its metadata says Table, so
	// the typed SamHeader method refuses the result; Call returns it as it is.
	for _, item := range sample.Must(s.Call("sam_header", path)).([]any) {
		h := item.(map[string]any)
		if h["tag"] == "SQ" {
			fields := h["fields"].(map[string]any)
			sq = append(sq, fmt.Sprintf("%v %v", fields["SN"], fields["LN"]))
		}
	}
	fmt.Printf("reference sequences: %s\n", strings.Join(sq, ", "))

	records := sample.Must(s.ReadSam(path))
	if err := s.Set("records", records); err != nil {
		log.Fatal(err)
	}
	eval("let reads = records |> map(|r| aligned_read(r))")
	eval("let primary = reads |> filter(|r| r.is_primary)")
	all := eval("flagstat(reads)").(map[string]any)
	pairs := eval("flagstat(primary)").(map[string]any)
	fmt.Printf("records: %v\n", all["total"])
	fmt.Printf("mapped: %v\n", all["mapped"])
	fmt.Printf("unmapped: %d\n", all["total"].(int64)-all["mapped"].(int64))
	fmt.Printf("primary: %v\n", eval("len(primary)"))
	fmt.Printf("secondary: %v\n", all["secondary"])
	fmt.Printf("supplementary: %v\n", all["supplementary"])
	fmt.Printf("duplicates: %v\n", all["duplicates"])
	fmt.Printf("qc fail: %v\n", eval("reads |> filter(|r| (r.flag & 512) != 0) |> len()"))
	fmt.Printf("paired (primary): %v\n", pairs["paired"])
	fmt.Printf("properly paired (primary): %v\n", pairs["proper_pair"])
	fmt.Printf("read1 (primary): %v\n", pairs["read1"])
	fmt.Printf("read2 (primary): %v\n", pairs["read2"])

	// An unmapped read can carry its mate's RNAME, so count mapped reads only.
	mapped := eval("reads |> filter(|r| r.is_mapped) |> map(|r| {chrom: r.rname}) |> table()")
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
	eval("let good = primary |> filter(|r| r.is_mapped && r.mapq >= 30)")
	fmt.Printf("primary mapped, MAPQ >= 30: %v\n", eval("len(good)"))
	fmt.Printf("primary mapped, MAPQ >= 30, not duplicate: %v\n", eval("good |> filter(|r| !r.is_duplicate) |> len()"))

	first := eval(`
		let r = reads[0]
		{qname: r.qname, pos: r.pos, cigar: r.cigar, chrom: r.interval.chrom, start: r.interval.start, end: r.interval.end}`).(map[string]any)
	fmt.Printf("%v SAM POS %v CIGAR %v -> BED %v:%v-%v\n", first["qname"], first["pos"], first["cigar"], first["chrom"], first["start"], first["end"])

	// The FLAG bits, decoded in Go from the plain table.
	fmt.Println("flags:")
	column, _ := records.Column("flag")
	seen := map[int64]bool{}
	var flags []int64
	for _, f := range column {
		if flag := f.(int64); !seen[flag] {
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
