// Ported from dart/bin/sequences/basics.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Sequence basics: a DNA value, validation, length, base counts, GC content,
// complement, reverse complement, transcription and translation.
// translate() stops at the first stop codon and leaves the stop out.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  const seq = Dna('ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG');
  printed.writeln('sequence ${seq.seq}');
  printed.writeln('length ${bl.seqLen(seq)}');
  printed.writeln('valid ${bl.validateSeq(seq)}');

  // dna() checks every letter against the IUPAC DNA codes and throws for
  // anything else; a Dna value is checked the same way when it is sent.
  String verdict;
  try {
    bl.dna('ACGTX');
    verdict = 'accepted';
  } on BioLangException {
    verdict = 'rejected';
  }
  printed.writeln('invalid ACGTX: $verdict');

  final counts = bl.baseCounts(seq) as Map;
  printed.writeln('base_counts A ${counts['A']} C ${counts['C']} G ${counts['G']} T ${counts['T']}');
  printed.writeln('gc_content ${fixed(bl.gcContent(seq))}');

  // N has no known GC state, so gc_content() leaves it out of the denominator.
  printed.writeln('gc_content GATTACANNGC ${fixed(bl.gcContent(const Dna('GATTACANNGC')))}');

  printed.writeln('complement ${bl.complement(seq)}');
  printed.writeln('reverse_complement ${bl.reverseComplement(seq)}');
  printed.writeln('transcription ${bl.transcribe(seq)}');
  printed.writeln('translation ${bl.translate(seq)}');

  bl.close();
  return printed.toString();
}
