// VCF with the Go SDK: read a small call set, count SNPs, indels and
// multi-allelic sites, filter on QUAL and the INFO field DP, and compute the
// transition / transversion ratio.
// read_vcf() gives Variant values, which stay in the session: Go gets a
// handle to each (a biolang.Opaque), whose Fields can be read here and which
// goes back to is_snp(), tstv_ratio() and the rest as it is.
// SNPs and indels are counted at biallelic sites; for Ti/Tv every ALT allele
// that is a single-base change counts once.
package main

import (
	"fmt"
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

// fields are a variant's fields, as a map.
func fields(v any) map[string]any { return v.(biolang.Opaque).Fields }

// keep returns the variants that test accepts.
func keep(variants []any, test func(v any) bool) []any {
	var out []any
	for _, v := range variants {
		if test(v) {
			out = append(out, v)
		}
	}
	return out
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	calls := sample.Must(s.ReadVcf(sample.Path("data", "sample_calls.vcf")))
	fmt.Printf("records: %d\n", len(calls))
	fmt.Printf("filter values: %s\n", counts(sample.Must(s.CountBy(calls, "filter"))))
	// QUAL "." means the caller gave none.
	noQual := keep(calls, func(v any) bool { return fields(v)["qual"] == nil })
	fmt.Printf("missing QUAL: %d\n", len(noQual))

	multi := keep(calls, func(v any) bool { return sample.Must(s.IsMultiallelic(v)) })
	biallelic := keep(calls, func(v any) bool { return !sample.Must(s.IsMultiallelic(v)) })
	snps := keep(biallelic, func(v any) bool { return sample.Must(s.IsSnp(v)) })
	indels := keep(biallelic, func(v any) bool { return sample.Must(s.IsIndel(v)) })
	fmt.Printf("snps: %d\n", len(snps))
	fmt.Printf("indels: %d\n", len(indels))
	fmt.Printf("multi-allelic: %d\n", len(multi))
	for _, item := range multi {
		v := fields(item)
		var af []string
		for _, x := range v["info"].(map[string]any)["AF"].([]any) {
			af = append(af, sample.Fixed(x.(float64), 2))
		}
		fmt.Printf("%v:%v %v>%v AF=%s\n", v["chrom"], v["pos"], v["ref"], v["alt"], sample.List(af))
	}

	// A missing QUAL is nil, which the QUAL filter leaves out.
	kept := keep(calls, func(v any) bool {
		qual, ok := fields(v)["qual"].(float64)
		return ok && qual >= 30 && fields(v)["info"].(map[string]any)["DP"].(int64) >= 10
	})
	var sites []string
	for _, v := range kept {
		sites = append(sites, fmt.Sprintf("%v:%v", fields(v)["chrom"], fields(v)["pos"]))
	}
	fmt.Printf("QUAL >= 30 and DP >= 10: %d\n", len(kept))
	fmt.Printf("kept: %s\n", strings.Join(sites, " "))
	fmt.Printf("kept per chromosome: %s\n", counts(sample.Must(s.CountBy(kept, "chrom"))))

	stats := sample.Must(s.VariantStats(sample.Must(s.ToTable(kept))))
	fmt.Printf("kept transitions: %v\n", stats["transitions"])
	fmt.Printf("kept transversions: %v\n", stats["transversions"])
	fmt.Printf("kept ti/tv: %s\n", sample.Fixed(sample.Must(s.TstvRatio(kept)), 4))
	fmt.Printf("all records ti/tv: %s\n", sample.Fixed(sample.Must(s.TstvRatio(calls)), 4))
}
