// Sequence basics: a DNA value, validation, length, base counts, GC content,
// complement, reverse complement, transcription and translation.
// translate() stops at the first stop codon and leaves the stop out.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  const seq = Dna('ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG');
  print('sequence ${seq.seq}');
  print('length ${bl.seqLen(seq)}');
  print('valid ${bl.validateSeq(seq)}');

  // dna() checks every letter against the IUPAC DNA codes and throws for
  // anything else; a Dna value is checked the same way when it is sent.
  String verdict;
  try {
    bl.dna('ACGTX');
    verdict = 'accepted';
  } on BioLangException {
    verdict = 'rejected';
  }
  print('invalid ACGTX: $verdict');

  final counts = bl.baseCounts(seq) as Map;
  print('base_counts A ${counts['A']} C ${counts['C']} G ${counts['G']} T ${counts['T']}');
  print('gc_content ${fixed(bl.gcContent(seq))}');

  // N has no known GC state, so gc_content() leaves it out of the denominator.
  print('gc_content GATTACANNGC ${fixed(bl.gcContent(const Dna('GATTACANNGC')))}');

  print('complement ${bl.complement(seq)}');
  print('reverse_complement ${bl.reverseComplement(seq)}');
  print('transcription ${bl.transcribe(seq)}');
  print('translation ${bl.translate(seq)}');

  bl.close();
}
