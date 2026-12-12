// Variant annotation with the Go SDK: the gene each variant falls in, its
// type, and for SNPs whether it is a transition or a transversion; then
// counts per gene. Variant positions are 1-based (VCF); gene intervals are
// 0-based, half-open (BED), so the variant at POS covers [POS - 1, POS).
// variant() makes a Variant value, which stays in the session: Go gets a
// handle to it, a biolang.Opaque that goes back as an argument as it is. Each
// handle is released once its row is done, so they do not pile up.
package main

import (
	"fmt"
	"log"
	"sort"
	"strings"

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

	var all []annotated
	for _, r := range sample.Must(s.ReadTsv(sample.Path("data", "va_variants.tsv"))).Records() {
		a := annotated{chrom: r["chrom"].(string), pos: r["pos"].(int64), ref: r["ref"].(string), alt: r["alt"].(string), gene: "intergenic", change: "-"}
		hits := sample.Must(s.QueryOverlaps(tree, a.chrom, a.pos-1, a.pos))
		if len(hits.Rows) > 0 {
			names, _ := hits.Column("name")
			a.gene = names[0].(string)
		}
		v := sample.Must(s.Variant(a.chrom, a.pos, a.ref, a.alt)).(biolang.Opaque)
		a.kind = strings.ToLower(sample.Must(s.VariantType(v)))
		if a.kind == "snp" {
			a.change = "transversion"
			if sample.Must(s.IsTransition(v)) {
				a.change = "transition"
			}
		}
		if err := s.Release(v); err != nil {
			log.Fatal(err)
		}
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
