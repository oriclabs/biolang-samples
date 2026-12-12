# Protein structures: the backbone angles, disulfide bonds, contacts and surface
# of crambin, and how closely two crystal structures of it agree.
#
# 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13 residues
# of an mmCIF file. Where 3NIR has two positions for an atom, the one labelled A
# is used. A helix is counted as residues with phi and psi within 30 degrees of
# -60 and -45. The surface is what a 1.4 Angstrom probe can touch (Shrake and
# Rupley, 960 points an atom).
#
# The atoms become a pandas DataFrame, and parts of it go back to BioLang.

import math

import biolang as bl


def angle(x):
    """The first residue has no phi, which is NaN."""
    return "NA" if math.isnan(x) else f"{x:.1f}"


atoms = bl.read_structure("data/crambin_1crn.pdb").to_pandas()
alphas = atoms[atoms["atom"] == "CA"]
print(f"1CRN {len(alphas)} residues {len(atoms)} atoms")

angles = bl.torsion_angles(atoms).to_pandas()
print("residue phi psi")
for r in angles.head(8).itertuples():
    print(f"{r.resname}{r.resseq} {angle(r.phi)} {angle(r.psi)}")
helix = angles[((angles["phi"] + 60).abs() <= 30) & ((angles["psi"] + 45).abs() <= 30)]
print(f"residues with helix angles {len(helix)}")

# contact_map() gives each pair as two positions in the table, from 0.
sulfurs = atoms[atoms["atom"] == "SG"]
for bond in bl.contact_map(sulfurs, 2.5):
    a, b = (sulfurs.iloc[bond[end]]["resseq"] for end in "ij")
    print(f"disulfide {a}-{b} {bond['distance']:.2f}")
contacts = bl.contact_map(alphas, 8.0).to_pandas()
print(f"CA pairs within 8 Angstrom, 4 or more residues apart {(contacts['j'] - contacts['i'] >= 4).sum()}")

surface = bl.solvent_accessibility(atoms).to_pandas()
for r in surface.nlargest(3, "sasa").itertuples():
    print(f"exposed {r.resname}{r.resseq} {r.sasa:.1f}")
print(f"residues with no surface {(surface['sasa'] == 0).sum()}")

finer = bl.read_structure("data/crambin_3nir_part.cif").to_pandas()
fit = bl.superpose(alphas, finer[finer["atom"] == "CA"], {"pair": "residue"})
print(f"1CRN on 3NIR {fit['pairs']} CA atoms RMSD {fit['rmsd']:.3f}")
