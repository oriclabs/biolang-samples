// Ported from dart/bin/workflows/structures.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Protein structures: the backbone angles, disulfide bonds, contacts and
// surface of crambin, and how closely two crystal structures of it agree.
//
// 1CRN is a PDB file; the other, 3NIR at 0.48 Angstrom, is the first 13
// residues of an mmCIF file. Where 3NIR has two positions for an atom, the one
// labelled A is used. A helix is counted as residues with phi and psi within 30
// degrees of -60 and -45. The surface is what a 1.4 Angstrom probe can touch
// (Shrake and Rupley, 960 points an atom).

import '../support.dart';

/// The atoms of one name, such as CA.
var printed = StringBuffer();

BlTable named(BlTable atoms, String name) {
  final column = atoms.columns.indexOf('atom');
  return BlTable(atoms.columns, [for (final row in atoms.rows) if (row[column] == name) row]);
}

/// Degrees; the first residue has no phi, which is NaN.
String angle(Object? x) => (x as double).isNaN ? 'NA' : fixed(x, 1);

bool near(Object? x, double degrees) => ((x as double) - degrees).abs() <= 30;

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final atoms = bl.readStructure(repo('data/crambin_1crn.pdb'));
  final alphas = named(atoms, 'CA');
  printed.writeln('1CRN ${alphas.length} residues ${atoms.length} atoms');

  final angles = bl.torsionAngles(atoms).toRecords();
  printed.writeln('residue phi psi');
  for (final r in angles.take(8)) {
    printed.writeln('${r['resname']}${r['resseq']} ${angle(r['phi'])} ${angle(r['psi'])}');
  }
  final helix = angles.where((r) => near(r['phi'], -60) && near(r['psi'], -45)).length;
  printed.writeln('residues with helix angles $helix');

  // contactMap() gives each pair as two positions in the table, from 0.
  final sulfurs = named(atoms, 'SG');
  final residue = sulfurs.column('resseq');
  for (final bond in bl.contactMap(sulfurs, 2.5).toRecords()) {
    printed.writeln('disulfide ${residue[bond['i'] as int]}-${residue[bond['j'] as int]} ${fixed(bond['distance'], 2)}');
  }
  final contacts =
      bl.contactMap(alphas, 8.0).toRecords().where((c) => (c['j'] as int) - (c['i'] as int) >= 4).length;
  printed.writeln('CA pairs within 8 Angstrom, 4 or more residues apart $contacts');

  final surface = bl.solventAccessibility(atoms).toRecords()
    ..sort((a, b) => (b['sasa'] as double).compareTo(a['sasa'] as double));
  for (final r in surface.take(3)) {
    printed.writeln('exposed ${r['resname']}${r['resseq']} ${fixed(r['sasa'], 1)}');
  }
  printed.writeln('residues with no surface ${surface.where((r) => r['sasa'] == 0.0).length}');

  final finer = bl.readStructure(repo('data/crambin_3nir_part.cif'));
  final fit = bl.superpose(alphas, named(finer, 'CA'), {'pair': 'residue'});
  printed.writeln('1CRN on 3NIR ${fit['pairs']} CA atoms RMSD ${fixed(fit['rmsd'], 3)}');

  bl.close();
  return printed.toString();
}
