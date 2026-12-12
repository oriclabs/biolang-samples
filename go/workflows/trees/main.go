// Trees with the Go SDK: root a primate tree on its outgroup, remove a species,
// measure distances between species, then build a neighbour-joining tree from
// the cytochrome b genes and compare its groups with those of the first tree.
// The branch lengths of data/primates.nwk are ages in millions of years. The
// new root goes half way along the macaque's branch. Distances between the
// genes are Kimura's (1980), and the Robinson-Foulds distance is the number of
// groups that only one of the two trees has. The tree calls take Newick text,
// or the table of nodes that NwParse and the other tree calls return.
package main

import (
	"fmt"
	"log"
	"os"
	"strings"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

func main() {
	_, s := sample.Open()
	defer s.Close()

	text, err := os.ReadFile(sample.Path("data", "primates.nwk"))
	if err != nil {
		log.Fatal(err)
	}
	primates := sample.Must(s.NwParse(strings.TrimSpace(string(text))))
	tips := sample.Must(s.TreeLeaves(primates))
	fmt.Println("tips", strings.Trim(sample.List(tips), "[]"))
	fmt.Printf("human to gibbon %.1f\n", sample.Must(s.PatristicDistance(primates, "human", "gibbon")))
	// rooted puts the root on the macaque's branch, and the smaller branch
	// first at each node.
	rooted := func(tree any) any {
		return sample.Must(s.TreeLadderize(sample.Must(s.TreeReroot(tree, "macaque"))))
	}
	tree := rooted(primates)
	fmt.Println("rooted on the macaque", sample.Must(s.ToNewick(tree)))
	fmt.Println("without the gibbon", sample.Must(s.ToNewick(sample.Must(s.TreePrune(tree, "gibbon")))))

	genes := sample.Must(s.ReadAlignment(sample.Path("data", "primate_cytb.fa")))
	fmt.Printf("genes %v of %v bases\n", genes["n_seqs"], genes["length"])
	distances := sample.Must(s.DistanceMatrix(genes, map[string]any{"model": "k80"})).(biolang.Matrix)
	for i, name := range genes["names"].([]any) {
		if i > 0 {
			fmt.Printf("human to %v %.4f\n", name, distances.At(0, i))
		}
	}
	joined := sample.Must(s.NeighborJoining(distances))
	fmt.Println("neighbour joining", sample.Must(s.ToNewick(rooted(joined))))

	for _, t := range []struct {
		name string
		tree any
	}{
		{"the primate tree", primates},
		{"human beside gorilla", "(((human,gorilla),chimpanzee),orangutan,(gibbon,macaque));"},
	} {
		rf := sample.Must(s.RobinsonFoulds(joined, t.tree)).(map[string]any)
		fmt.Printf("groups shared with %s %v Robinson-Foulds %v\n", t.name, rf["shared"], rf["distance"])
	}
}
