// Ported from dart/bin/sequences/protein.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Protein sequences: length, amino acid composition, and peptide masses on the
// integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
// W 186). peptide_mass() sums that table; it is not a monoisotopic or average
// molecular weight, and BioLang has no builtin for those or for pI.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  const prot = Protein('MQIFVKTLTGKTITLEVEPSDTIENVKAKI');
  printed.writeln('protein ${prot.seq}');
  printed.writeln('is_protein ${bl.isProtein(prot)}');
  printed.writeln('length ${bl.seqLen(prot)}');

  // Composition: residues present, alphabetically, with count and fraction.
  final n = bl.seqLen(prot) as int;
  final composition = bl.frequencies(bl.chars(prot.seq)) as Map<String, Object?>;
  for (final aa in composition.keys.toList()..sort()) {
    final count = composition[aa] as int;
    printed.writeln('composition $aa $count ${fixed(count / n)}');
  }

  // The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
  printed.writeln('amino_acid_masses ${bl.aminoAcidMasses()}');

  printed.writeln('peptide_mass ${prot.seq} ${bl.peptideMass(prot)}');
  printed.writeln('peptide_mass SKADYEK ${bl.peptideMass(const Protein('SKADYEK'))}');

  // Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
  // piece); the cyclic spectrum adds the pieces that wrap around the end.
  printed.writeln('linear_spectrum NQEL ${bl.linearSpectrum(const Protein('NQEL'))}');
  printed.writeln('cyclic_spectrum NQEL ${bl.cyclicSpectrum(const Protein('NQEL'))}');

  bl.close();
  return printed.toString();
}
