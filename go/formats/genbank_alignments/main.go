// GenBank and alignment files with the Go SDK: the features of a yeast gene
// record and the proteins of its coding sequences, then an RNA family's
// alignment. Each file is written in another format (EMBL, Clustal) and read
// back. Records and alignments come to Go as maps. Positions are 1-based with
// both ends included, as in the GenBank file.
package main

import (
	"fmt"
	"log"
	"os"
	"reflect"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// coding is the CDS features of a record, in the order of the file.
func coding(record map[string]any) []map[string]any {
	var out []map[string]any
	for _, f := range record["features"].([]any) {
		if f := f.(map[string]any); f["type"] == "CDS" {
			out = append(out, f)
		}
	}
	return out
}

// proteins translates each CDS; FeatureTranslate starts at /codon_start.
func proteins(s *biolang.Session, record map[string]any) []string {
	var out []string
	for _, f := range coding(record) {
		out = append(out, string(sample.Must(s.FeatureTranslate(record, f))))
	}
	return out
}

// qualifier is the first value of a feature's qualifier.
func qualifier(feature map[string]any, name string) string {
	return feature["qualifiers"].(map[string]any)[name].([]any)[0].(string)
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	record := sample.Must(s.ReadGenbank(sample.Path("data", "yeast_axl2.gb")))[0].(map[string]any)
	fmt.Printf("record %v %v bases of %v\n", record["id"], record["length"], record["organism"])
	counts := map[string]int{}
	for _, f := range record["features"].([]any) {
		counts[f.(map[string]any)["type"].(string)]++
	}
	var types []string
	for t, n := range counts {
		types = append(types, fmt.Sprintf("%s %d", t, n))
	}
	sort.Strings(types)
	fmt.Println("features", strings.Join(types, ", "))
	made := proteins(s, record)
	for i, f := range coding(record) {
		bases := string(sample.Must(s.FeatureSeq(record, f)).(biolang.DNA))
		fmt.Printf("CDS %s %v..%v %v %d bases %d residues %s as the file says: %t\n", qualifier(f, "product"),
			f["start"], f["end"], f["strand"], len(bases), len(made[i]), made[i][:10], made[i] == qualifier(f, "translation"))
	}

	if err := os.MkdirAll(sample.Path("out", "go", "formats"), 0o755); err != nil {
		log.Fatal(err)
	}
	embl := sample.Path("out", "go", "formats", "yeast_axl2.embl")
	sample.Must(s.WriteGenbank(record, embl))
	back := sample.Must(s.ReadGenbank(embl))[0].(map[string]any)
	fmt.Printf("read back from EMBL: %v %d features\n", back["id"], len(back["features"].([]any)))
	same := back["seq"] == record["seq"] && reflect.DeepEqual(proteins(s, back), made)
	fmt.Printf("same sequence and proteins: %t\n", same)

	aln := sample.Must(s.ReadAlignment(sample.Path("data", "tcv_hairpin.sto")))
	fmt.Printf("alignment %v sequences %v columns\n", aln["n_seqs"], aln["length"])
	for i, name := range aln["names"].([]any) {
		row := aln["sequences"].([]any)[i].(string)
		fmt.Printf("%v %d bases\n", name, len(strings.ReplaceAll(row, "-", "")))
	}
	alike := 0
	for _, score := range sample.Must(s.ConservationScores(aln)) {
		if score.(float64) == 1 {
			alike++
		}
	}
	fmt.Printf("columns where every base is the same: %d\n", alike)
	pairs := aln["column_annotations"].(map[string]any)["SS_cons"].(string)
	fmt.Printf("base pairs in the consensus structure: %d\n", strings.Count(pairs, "<"))

	clustal := sample.Path("out", "go", "formats", "tcv_hairpin.aln")
	sample.Must(s.WriteAlignment(aln, clustal))
	again := sample.Must(s.ReadAlignment(clustal))
	same = reflect.DeepEqual(again["names"], aln["names"]) && reflect.DeepEqual(again["sequences"], aln["sequences"])
	fmt.Printf("read back from Clustal, the same: %t\n", same)
}
