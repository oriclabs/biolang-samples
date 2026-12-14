// Three questions to public databases: a record by its number, a gene by its
// Ensembl name, and what a data set at GEO is about. It needs the internet.
package main

import (
	"fmt"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	// NCBI: the messenger RNA of human beta-globin, as FASTA text.
	lines := strings.Split(strings.TrimSpace(sample.Must(s.NcbiFetch("NM_000518.5", "nucleotide"))), "\n")
	bases := strings.Join(lines[1:], "")
	fmt.Println(lines[0][1:])
	fmt.Printf("%d bases, starting %s\n", len(bases), bases[:30])

	// Ensembl: where the gene is.
	gene := sample.Must(s.EnsemblGene("ENSG00000244734"))
	fmt.Printf("%v %v on chromosome %v, strand %v, %v\n",
		gene["symbol"], gene["biotype"], gene["chromosome"], gene["strand"], gene["canonical_transcript"])

	// GEO: the data set behind the airway samples.
	series := sample.Must(s.GeoSeries("GSE52778"))
	fmt.Printf("%v %v, %v samples on %v\n", series["accession"], series["organism"], series["n_samples"], series["platform"])
	fmt.Println(series["title"])
}
