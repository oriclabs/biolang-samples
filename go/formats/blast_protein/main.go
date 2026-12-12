// BLAST results, a protein's properties and primer melting temperatures with
// the Go SDK. The search is blastn's, of two pieces of phage phiX174, saved as
// XML. Each row is one alignment (HSP); the best of a query is the one with the
// highest bit score. Positions are 1-based with both ends included, and BLAST
// gives the subject's start after its end on the minus strand. Melting
// temperatures are by the nearest-neighbour model (SantaLucia & Hicks 2004
// values) at 50 mM sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each
// strand.
package main

import (
	"fmt"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type named struct{ name, seq string }

func main() {
	_, s := sample.Open()
	defer s.Close()

	// The alignments of each query, the queries in the order of the file.
	var queries []string
	hsps := map[string][]map[string]any{}
	for _, h := range sample.Must(s.ReadBlast(sample.Path("data", "phage_blastn.xml"))).Records() {
		query := h["qseqid"].(string)
		if hsps[query] == nil {
			queries = append(queries, query)
		}
		hsps[query] = append(hsps[query], h)
	}
	fmt.Println("query length hsps best_hit identity aligned covered evalue bits strand")
	for _, query := range queries {
		rows := hsps[query]
		sort.Slice(rows, func(i, j int) bool { return rows[i]["bitscore"].(float64) > rows[j]["bitscore"].(float64) })
		best := rows[0]
		low, high, strand := best["sstart"].(int64), best["send"].(int64), "+"
		if low > high {
			low, high, strand = high, low, "-"
		}
		length := best["qlen"].(int64)
		covered := 100 * float64(best["qend"].(int64)-best["qstart"].(int64)+1) / float64(length)
		fmt.Printf("%s %d %d %s:%d-%d %.2f %v %.1f %s %.1f %s\n", query, length, len(rows),
			strings.Split(best["sseqid"].(string), "|")[3], low, high, best["pident"], best["length"], covered,
			sample.Sci(best["evalue"].(float64)), best["bitscore"], strand)
	}

	proteins := []named{
		{"ubiquitin", "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG"},
		{"lysozyme", "KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPC" +
			"SALLSSDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL"},
	}
	fmt.Println("protein residues daltons pI charge_pH7 gravy instability extinction")
	for _, item := range proteins {
		p := sample.Must(s.ProteinProperties(biolang.Protein(item.seq)))
		fmt.Printf("%s %v %.1f %.2f %.2f %.3f %.2f %v\n", item.name, p["length"], p["molecular_weight"],
			p["isoelectric_point"], p["charge"], p["gravy"], p["instability_index"], p["extinction_cystines"])
	}

	primers := []named{{"M13 forward", "GTAAAACGACGGCCAGT"}, {"M13 reverse", "CAGGAAACAGCTATGAC"}}
	conditions := map[string]any{"method": "nn", "table": "santalucia_2004", "conc": 250, "template_conc": 250,
		"mg": 1.5, "dntps": 0.2}
	fmt.Println("primer bases wallace nearest_neighbour")
	for _, primer := range primers {
		seq := biolang.DNA(primer.seq)
		wallace := sample.Must(s.Tm(seq, map[string]any{"method": "wallace"}))
		fmt.Printf("%s %d %.0f %.2f\n", primer.name, len(seq), wallace, sample.Must(s.Tm(seq, conditions)))
	}
}
