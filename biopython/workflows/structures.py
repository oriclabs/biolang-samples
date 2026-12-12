# Protein structures: the backbone angles, disulfide bonds, contacts and surface
# of crambin, and how closely two crystal structures of it agree.
#
# 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13 residues
# of an mmCIF file. Where 3NIR has two positions for an atom, the one labelled A
# is used. A helix is counted as residues with phi and psi within 30 degrees of
# -60 and -45. The surface is what a 1.4 Angstrom probe can touch (Shrake and
# Rupley, 960 points an atom).

import math

from Bio.PDB import MMCIFParser, PDBParser, PPBuilder, ShrakeRupley, Superimposer

model = PDBParser(QUIET=True).get_structure("1CRN", "data/crambin_1crn.pdb")[0]
residues = list(model.get_residues())
print(f"1CRN {len(residues)} residues {len(list(model.get_atoms()))} atoms")

angles = {}
for chain in PPBuilder().build_peptides(model):
    for residue, (phi, psi) in zip(chain, chain.get_phi_psi_list()):
        angles[residue.id[1]] = [None if a is None else math.degrees(a) for a in (phi, psi)]
print("residue phi psi")
for number in range(1, 9):
    shown = ["NA" if a is None else f"{a:.1f}" for a in angles[number]]
    print(f"{model['A'][number].resname}{number} {' '.join(shown)}")
helix = [n for n, (phi, psi) in angles.items()
         if phi and psi and abs(phi + 60) <= 30 and abs(psi + 45) <= 30]
print(f"residues with helix angles {len(helix)}")

sulfurs = [r["SG"] for r in residues if "SG" in r]
for i, a in enumerate(sulfurs):
    for b in sulfurs[i + 1 :]:
        if a - b < 2.5:
            print(f"disulfide {a.get_parent().id[1]}-{b.get_parent().id[1]} {a - b:.2f}")
alphas = [r["CA"] for r in residues]
contacts = sum(alphas[i] - alphas[j] <= 8 for i in range(len(alphas)) for j in range(i + 4, len(alphas)))
print(f"CA pairs within 8 Angstrom, 4 or more residues apart {contacts}")

ShrakeRupley(n_points=960).compute(model, level="R")
for r in sorted(residues, key=lambda r: -r.sasa)[:3]:
    print(f"exposed {r.resname}{r.id[1]} {r.sasa:.1f}")
print(f"residues with no surface {sum(r.sasa == 0 for r in residues)}")

finer = MMCIFParser(QUIET=True).get_structure("3NIR", "data/crambin_3nir_part.cif")[0]
fixed = []
for residue in finer["A"]:
    atom = residue["CA"]
    if atom.is_disordered():
        atom.disordered_select("A")
        atom = atom.selected_child
    fixed.append(atom)
fit = Superimposer()
fit.set_atoms(fixed, alphas[: len(fixed)])
print(f"1CRN on 3NIR {len(fixed)} CA atoms RMSD {fit.rms:.3f}")
