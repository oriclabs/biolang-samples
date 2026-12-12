// Protein structures with the Go SDK: the backbone angles, disulfide bonds,
// contacts and surface of crambin, and how closely two crystal structures of it
// agree. 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13
// residues of an mmCIF file. Where 3NIR has two positions for an atom, the one
// labelled A is used. A helix is counted as residues with phi and psi within 30
// degrees of -60 and -45. The surface is what a 1.4 Angstrom probe can touch
// (Shrake and Rupley, 960 points an atom).
package main

import (
	"fmt"
	"math"
	"sort"

	"github.com/oriclabs/biolang-samples/go/internal/sample"
	biolang "github.com/oriclabs/biolang/sdk/go"
)

// named keeps the atoms of one name, such as CA.
func named(atoms biolang.Table, name string) biolang.Table {
	out := biolang.Table{Columns: atoms.Columns}
	names, _ := atoms.Column("atom")
	for i, row := range atoms.Rows {
		if names[i] == name {
			out.Rows = append(out.Rows, row)
		}
	}
	return out
}

// angle prints degrees; the first residue has no phi, which is NaN.
func angle(x any) string {
	if math.IsNaN(x.(float64)) {
		return "NA"
	}
	return sample.Fixed(x.(float64), 1)
}

func near(x any, degrees float64) bool { return math.Abs(x.(float64)-degrees) <= 30 }

func main() {
	_, s := sample.Open()
	defer s.Close()

	atoms := sample.Must(s.ReadStructure(sample.Path("data", "crambin_1crn.pdb"))).(biolang.Table)
	alphas := named(atoms, "CA")
	fmt.Printf("1CRN %d residues %d atoms\n", len(alphas.Rows), len(atoms.Rows))

	fmt.Println("residue phi psi")
	helix := 0
	for i, r := range sample.Must(s.TorsionAngles(atoms)).Records() {
		if i < 8 {
			fmt.Printf("%v%v %s %s\n", r["resname"], r["resseq"], angle(r["phi"]), angle(r["psi"]))
		}
		if near(r["phi"], -60) && near(r["psi"], -45) {
			helix++
		}
	}
	fmt.Printf("residues with helix angles %d\n", helix)

	// ContactMap gives each pair as two positions in the table, from 0.
	sulfurs := named(atoms, "SG")
	residue, _ := sulfurs.Column("resseq")
	for _, bond := range sample.Must(s.ContactMap(sulfurs, 2.5)).Records() {
		fmt.Printf("disulfide %v-%v %.2f\n", residue[bond["i"].(int64)], residue[bond["j"].(int64)], bond["distance"])
	}
	contacts := 0
	for _, c := range sample.Must(s.ContactMap(alphas, 8.0)).Records() {
		if c["j"].(int64)-c["i"].(int64) >= 4 {
			contacts++
		}
	}
	fmt.Printf("CA pairs within 8 Angstrom, 4 or more residues apart %d\n", contacts)

	surface := sample.Must(s.SolventAccessibility(atoms)).Records()
	sort.Slice(surface, func(i, j int) bool { return surface[i]["sasa"].(float64) > surface[j]["sasa"].(float64) })
	for _, r := range surface[:3] {
		fmt.Printf("exposed %v%v %.1f\n", r["resname"], r["resseq"], r["sasa"])
	}
	buried := 0
	for _, r := range surface {
		if r["sasa"].(float64) == 0 {
			buried++
		}
	}
	fmt.Printf("residues with no surface %d\n", buried)

	finer := sample.Must(s.ReadStructure(sample.Path("data", "crambin_3nir_part.cif"))).(biolang.Table)
	fit := sample.Must(s.Superpose(alphas, named(finer, "CA"), map[string]any{"pair": "residue"})).(map[string]any)
	fmt.Printf("1CRN on 3NIR %v CA atoms RMSD %.3f\n", fit["pairs"], fit["rmsd"])
}
