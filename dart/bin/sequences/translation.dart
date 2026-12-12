// Translation in detail: stopping at the first stop codon, translating
// through stop codons, the six reading frames, codon usage, and what happens
// to a TTG start codon.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  const seq = Dna('ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC');
  print('sequence ${seq.seq}');

  // translate() ends at the first stop codon and leaves the stop out.
  print('translation_to_stop ${bl.translate(seq)}');

  // With to_stop off it reads on: a stop codon is written as "*", and the
  // last, incomplete codon is dropped.
  print('translation_through_stops ${bl.translate(seq, {'to_stop': false})}');

  // six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
  // its reverse complement, each translated up to its first stop codon.
  for (final frame in bl.sixFrameTranslate(seq) as List) {
    print('frame ${frame['frame']} ${frame['protein']}');
  }

  // codon_usage() counts the codons of frame +1, stop codons included.
  final usage = bl.codonUsage(seq) as Map<String, Object?>;
  for (final codon in usage.keys.toList()..sort()) {
    print('codon $codon ${usage[codon]}');
  }

  // TTG can start translation in many organisms, but translate() reads it with
  // the standard table as leucine. With cds: true it checks a whole coding
  // sequence and reads its start codon as M.
  print('ttg_start ${bl.translate(const Dna('TTGAAACTGTAA'))}');

  bl.close();
}
