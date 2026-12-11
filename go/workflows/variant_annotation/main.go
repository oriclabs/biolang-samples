// Variant annotation with the Go SDK: the gene each variant falls in, its
// type, and for SNPs whether it is a transition or a transversion; then
// counts per gene. Variant positions are 1-based (VCF); gene intervals are
// 0-based, half-open (BED), so the variant at POS covers [POS - 1, POS).
// variant() makes a Variant value, which has no wire form, so the type and
// change are worked out by a small BioLang function defined in the session
// and called by name for each row; the gene lookup and the counting are Go.
package main

import (
	"fmt"
	"sort"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

type annotated struct {
	chrom, ref, alt, gene, kind, change string
	pos                                 int64
}

func main() {
	_, s := sample.Open()
	defer s.Close()

	tree := sample.Must(s.IntervalTree(sample.Must(s.ReadBed(sample.Path("data", "va_genes.bed")))))
	sample.Must(s.Eval(`
		fn classify(chrom, pos, ref, alt) {
		    let v = variant(chrom, pos, ref, alt)
		    let kind = lower(variant_type(v))
		    let change = if kind != "snp" { "-" } else if is_transition(v) { "transition" } else { "transversion" }
		    {kind: kind, change: change}
		}`))

	var all []annotated
	for _, r := range sample.Must(s.ReadTsv(sample.Path("data", "va_variants.tsv"))).(biolang.Table).Records() {
		a := annotated{chrom: r["chrom"].(string), pos: r["pos"].(int64), ref: r["ref"].(string), alt: r["alt"].(string), gene: "intergenic"}
		hits := sample.Must(s.QueryOverlaps(tree, a.chrom, a.pos-1, a.pos)).(biolang.Table)
		if len(hits.Rows) > 0 {
			names, _ := hits.Column("name")
			a.gene = names[0].(string)
		}
		c := sample.Must(s.Call("classify", a.chrom, a.pos, a.ref, a.alt)).(map[string]any)
		a.kind, a.change = c["kind"].(string), c["change"].(string)
		all = append(all, a)
	}

	fmt.Println("chrom pos ref alt gene type change")
	for _, a := range all {
		fmt.Printf("%s %d %s %s %s %s %s\n", a.chrom, a.pos, a.ref, a.alt, a.gene, a.kind, a.change)
	}

	// Genes in byte order, so intergenic (lower case) comes last.
	type tally struct{ variants, snp, indel int }
	perGene := map[string]*tally{}
	var ti, tv int
	for _, a := range all {
		t := perGene[a.gene]
		if t == nil {
			t = &tally{}
			perGene[a.gene] = t
		}
		t.variants++
		switch a.kind {
		case "snp":
			t.snp++
		case "indel":
			t.indel++
		}
		switch a.change {
		case "transition":
			ti++
		case "transversion":
			tv++
		}
	}
	genes := make([]string, 0, len(perGene))
	for g := range perGene {
		genes = append(genes, g)
	}
	sort.Strings(genes)
	fmt.Println("gene variants snp indel")
	for _, g := range genes {
		t := perGene[g]
		fmt.Printf("%s %d %d %d\n", g, t.variants, t.snp, t.indel)
	}
	fmt.Printf("transitions %d transversions %d ti/tv %s\n", ti, tv, sample.Fixed(float64(ti)/float64(tv), 4))
}
