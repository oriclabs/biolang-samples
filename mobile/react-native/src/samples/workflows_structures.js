// Ported from javascript/workflows/structures.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Protein structures: the backbone angles, disulfide bonds, contacts and
// surface of crambin, and how closely two crystal structures of it agree.
//
// 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13
// residues of an mmCIF file. Where 3NIR has two positions for an atom, the one
// labelled A is used. A helix is counted as residues with phi and psi within 30
// degrees of -60 and -45. The surface is what a 1.4 Angstrom probe can touch
// (Shrake and Rupley, 960 points an atom).

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // The first residue has no phi, which is NaN.
  const angle = (x) => (Number.isNaN(x) ? "NA" : fixed(x, 1));
  // The atoms of one name, such as CA, as a table to give back to BioLang.
  const named = (atoms, name) => bl.table(atoms.toRows().filter((a) => a.atom === name));

  const atoms = bl.readStructure(repo("data/crambin_1crn.pdb"));
  const alphas = named(atoms, "CA");
  print(`1CRN ${alphas.length} residues ${atoms.length} atoms`);

  const angles = bl.torsionAngles(atoms).toRows();
  print("residue phi psi");
  for (const r of angles.slice(0, 8)) print(`${r.resname}${r.resseq} ${angle(r.phi)} ${angle(r.psi)}`);
  const helix = angles.filter((r) => Math.abs(r.phi + 60) <= 30 && Math.abs(r.psi + 45) <= 30);
  print(`residues with helix angles ${helix.length}`);

  // contactMap() gives each pair as two positions in the table, from 0.
  const sulfurs = named(atoms, "SG");
  const residue = sulfurs.column("resseq");
  for (const bond of bl.contactMap(sulfurs, 2.5).toRows()) {
    print(`disulfide ${residue[bond.i]}-${residue[bond.j]} ${fixed(bond.distance, 2)}`);
  }
  const contacts = bl.contactMap(alphas, 8.0).toRows().filter((c) => c.j - c.i >= 4);
  print(`CA pairs within 8 Angstrom, 4 or more residues apart ${contacts.length}`);

  const surface = bl.solventAccessibility(atoms).toRows();
  for (const r of surface.toSorted((a, b) => b.sasa - a.sasa).slice(0, 3)) {
    print(`exposed ${r.resname}${r.resseq} ${fixed(r.sasa, 1)}`);
  }
  print(`residues with no surface ${surface.filter((r) => r.sasa === 0).length}`);

  const finer = named(bl.readStructure(repo("data/crambin_3nir_part.cif")), "CA");
  const fit = bl.superpose(alphas, finer, { pair: "residue" });
  print(`1CRN on 3NIR ${fit.pairs} CA atoms RMSD ${fixed(fit.rmsd, 3)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
