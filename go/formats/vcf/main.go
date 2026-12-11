// VCF with the Go SDK: read a small call set, count SNPs, indels and
// multi-allelic sites, filter on QUAL and the INFO field DP, and compute the
// transition / transversion ratio.
// read_vcf() gives Variant values, which have no wire form: they come out of
// the SDK as biolang.Opaque, which cannot be sent back. So the variants stay
// in the session, the BioLang steps run there with Eval, and only plain
// values (counts, records, a table) come out to Go.
// SNPs and indels are counted at biallelic sites; for Ti/Tv every ALT allele
// that is a single-base change counts once.
package main

import (
	"fmt"
	"log"
	"sort"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// counts prints count_by()'s {key, count} records sorted by key.
func counts(value any) string {
	records := value.([]any)
	sort.Slice(records, func(i, j int) bool {
		return records[i].(map[string]any)["key"].(string) < records[j].(map[string]any)["key"].(string)
	})
	var parts []string
	for _, r := range records {
		m := r.(map[string]any)
		parts = append(parts, fmt.Sprintf("%v %v", m["key"], m["count"]))
	}
	return strings.Join(parts, ", ")
}

func main() {
	_, s := sample.Open()
	defer s.Close()
	eval := func(code string) any { return sample.Must(s.Eval(code)) }

	if err := s.Set("path", sample.Path("data", "sample_calls.vcf")); err != nil {
		log.Fatal(err)
	}
	eval("let calls = read_vcf(path)")
	fmt.Printf("records: %v\n", eval("len(calls)"))
	fmt.Printf("filter values: %s\n", counts(eval(`count_by(calls, "filter")`)))
	// QUAL "." means the caller gave none.
	fmt.Printf("missing QUAL: %v\n", eval("calls |> filter(|v| v.qual == nil) |> len()"))

	eval("let biallelic = calls |> filter(|v| !is_multiallelic(v))")
	fmt.Printf("snps: %v\n", eval("biallelic |> filter(|v| is_snp(v)) |> len()"))
	fmt.Printf("indels: %v\n", eval("biallelic |> filter(|v| is_indel(v)) |> len()"))
	multi := eval(`calls |> filter(|v| is_multiallelic(v))
		|> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})`).([]any)
	fmt.Printf("multi-allelic: %d\n", len(multi))
	for _, item := range multi {
		v := item.(map[string]any)
		var af []string
		for _, x := range v["af"].([]any) {
			af = append(af, sample.Fixed(x.(float64), 2))
		}
		fmt.Printf("%v:%v %v>%v AF=%s\n", v["chrom"], v["pos"], v["ref"], v["alt"], sample.List(af))
	}

	eval("let kept = calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)")
	var kept []string
	for _, site := range eval(`kept |> map(|v| f"{v.chrom}:{v.pos}")`).([]any) {
		kept = append(kept, site.(string))
	}
	fmt.Printf("QUAL >= 30 and DP >= 10: %d\n", len(kept))
	fmt.Printf("kept: %s\n", strings.Join(kept, " "))
	fmt.Printf("kept per chromosome: %s\n", counts(eval(`count_by(kept, "chrom")`)))

	// to_table() turns the variants into a plain table, which can leave the
	// session and go back in as an argument.
	table := eval("to_table(kept)").(biolang.Table)
	stats := sample.Must(s.VariantStats(table)).(map[string]any)
	fmt.Printf("kept transitions: %v\n", stats["transitions"])
	fmt.Printf("kept transversions: %v\n", stats["transversions"])
	fmt.Printf("kept ti/tv: %s\n", sample.Fixed(eval("tstv_ratio(kept)").(float64), 4))
	fmt.Printf("all records ti/tv: %s\n", sample.Fixed(eval("tstv_ratio(calls)").(float64), 4))
}
