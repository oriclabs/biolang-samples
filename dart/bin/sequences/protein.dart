// Protein sequences: length, amino acid composition, and peptide masses on the
// integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
// W 186). peptide_mass() sums that table; it is not a monoisotopic or average
// molecular weight, and BioLang has no builtin for those or for pI.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  const prot = Protein('MQIFVKTLTGKTITLEVEPSDTIENVKAKI');
  print('protein ${prot.seq}');
  print('is_protein ${bl.isProtein(prot)}');
  print('length ${bl.seqLen(prot)}');

  // Composition: residues present, alphabetically, with count and fraction.
  final n = bl.seqLen(prot) as int;
  final composition = bl.frequencies(bl.chars(prot.seq)) as Map<String, Object?>;
  for (final aa in composition.keys.toList()..sort()) {
    final count = composition[aa] as int;
    print('composition $aa $count ${fixed(count / n)}');
  }

  // The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
  print('amino_acid_masses ${bl.aminoAcidMasses()}');

  print('peptide_mass ${prot.seq} ${bl.peptideMass(prot)}');
  print('peptide_mass SKADYEK ${bl.peptideMass(const Protein('SKADYEK'))}');

  // Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
  // piece); the cyclic spectrum adds the pieces that wrap around the end.
  print('linear_spectrum NQEL ${bl.linearSpectrum(const Protein('NQEL'))}');
  print('cyclic_spectrum NQEL ${bl.cyclicSpectrum(const Protein('NQEL'))}');

  bl.close();
}
