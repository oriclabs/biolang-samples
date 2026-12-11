// FASTA with the Go SDK: read a multi-record file into structs, report
// length, GC and N bases per record, file totals and N50, keep the long
// GC-rich records, write them out and read the written file back.
// GC is G+C over the bases whose GC state is known, so the N run in contig05
// is left out of its denominator. read_fasta uppercases soft-masked bases.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type contig struct {
	id, description string
	seq             biolang.DNA
	length          int64
	gc              float64
}

// contigs reads read_fasta()'s table into structs.
func contigs(table any) []contig {
	var out []contig
	for _, r := range table.(biolang.Table).Records() {
		out = append(out, contig{
			id:          r["id"].(string),
			description: r["description"].(string),
			seq:         r["seq"].(biolang.DNA),
			length:      r["length"].(int64),
		})
	}
	return out
}

// toTable is the table write_fasta() takes: id, description and seq columns.
func toTable(cs []contig) biolang.Table {
	t := biolang.Table{Columns: []string{"id", "description", "seq", "length"}}
	for _, c := range cs {
		t.Rows = append(t.Rows, []any{c.id, c.description, c.seq, c.length})
	}
	return t
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	path := sample.Path("data", "assembly_contigs.fa")
	all := contigs(sample.Must(s.ReadFasta(path)))
	fmt.Printf("records: %d\n", len(all))
	for i := range all {
		c := &all[i]
		c.gc = sample.Must(s.GcContent(c.seq)).(float64)
		n := sample.Must(s.BaseCounts(c.seq)).(map[string]any)["N"]
		fmt.Printf("%s length=%d gc=%s n=%v\n", c.id, c.length, sample.Fixed(c.gc, 4), n)
	}

	stats := sample.Must(s.FastaStats(path)).(map[string]any)
	fmt.Printf("total_bp: %v\n", stats["total_bp"])
	fmt.Printf("min_length: %v\n", stats["min_length"])
	fmt.Printf("max_length: %v\n", stats["max_length"])
	fmt.Printf("mean_length: %s\n", sample.Fixed(stats["mean_length"].(float64), 4))
	fmt.Printf("median_length: %s\n", sample.Fixed(stats["median_length"].(float64), 4))
	lengths := make([]int64, len(all))
	for i, c := range all {
		lengths[i] = c.length
	}
	fmt.Printf("n50: %v\n", sample.Must(s.N50(lengths)))
	fmt.Printf("mean_gc: %s\n", sample.Fixed(stats["mean_gc"].(float64), 4))

	var kept []contig
	var ids []string
	for _, c := range all {
		if c.length >= 300 && c.gc >= 0.45 {
			kept = append(kept, c)
			ids = append(ids, c.id)
		}
	}
	fmt.Println("filter: length >= 300 and gc >= 0.45")
	fmt.Printf("kept: %d [%s]\n", len(kept), strings.Join(ids, ", "))

	if err := os.MkdirAll(sample.Path("out", "go", "formats"), 0o755); err != nil {
		log.Fatal(err)
	}
	output := sample.Path("out", "go", "formats", "filtered.fa")
	sample.Must(s.WriteFasta(toTable(kept), output))
	fmt.Printf("read back: %d\n", len(contigs(sample.Must(s.ReadFasta(output)))))
}
