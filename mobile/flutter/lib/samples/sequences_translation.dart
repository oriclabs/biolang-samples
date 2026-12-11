// Ported from dart/bin/sequences/translation.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Translation in detail: stopping at the first stop codon, translating
// through stop codons, the six reading frames, codon usage, and what happens
// to a TTG start codon. translate() uses the standard genetic code only.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  const seq = Dna('ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC');
  printed.writeln('sequence ${seq.seq}');

  // translate() ends at the first stop codon and leaves the stop out.
  printed.writeln('translation_to_stop ${bl.translate(seq)}');

  // There is no option to read on past a stop, so translate codon by codon:
  // a stop codon translates to an empty protein, written here as "*".
  // The last, incomplete codon is dropped.
  final through = StringBuffer();
  for (var i = 0; i + 3 <= seq.length; i += 3) {
    final aa = '${bl.translate(Dna(seq.seq.substring(i, i + 3)))}';
    through.write(aa.isEmpty ? '*' : aa);
  }
  printed.writeln('translation_through_stops $through');

  // six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
  // its reverse complement, each translated up to its first stop codon.
  for (final frame in bl.sixFrameTranslate(seq) as List) {
    printed.writeln('frame ${frame['frame']} ${frame['protein']}');
  }

  // codon_usage() counts the codons of frame +1, stop codons included.
  final usage = bl.codonUsage(seq) as Map<String, Object?>;
  for (final codon in usage.keys.toList()..sort()) {
    printed.writeln('codon $codon ${usage[codon]}');
  }

  // TTG can start translation in many organisms, but translate() reads it with
  // the standard table as leucine; there is no start-codon or table option.
  printed.writeln('ttg_start ${bl.translate(const Dna('TTGAAACTGTAA'))}');

  bl.close();
  return printed.toString();
}
