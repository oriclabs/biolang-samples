// Ported from javascript/sequences/basics.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Sequence basics: a DNA value, validation, length, base counts, GC content,
// complement, reverse complement, transcription and translation.
// translate() stops at the first stop codon and leaves the stop out.

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // bl.dna() makes a DNA value; sequences come back as BioSequenceValue, whose
  // String() is the bare letters.
  const seq = bl.dna("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG");
  print(`sequence ${seq}`);
  print(`length ${bl.seqLen(seq)}`);
  print(`valid ${bl.validateSeq(seq)}`);

  // dna() checks every letter against the IUPAC DNA codes and throws for
  // anything else.
  let verdict;
  try {
    bl.dna("ACGTX");
    verdict = "accepted";
  } catch {
    verdict = "rejected";
  }
  print(`invalid ACGTX: ${verdict}`);

  const counts = bl.baseCounts(seq);
  print(`base_counts A ${counts.A} C ${counts.C} G ${counts.G} T ${counts.T}`);
  print(`gc_content ${fixed(bl.gcContent(seq), 4)}`);

  // N has no known GC state, so gc_content() leaves it out of the denominator.
  const gapped = bl.dna("GATTACANNGC");
  print(`gc_content GATTACANNGC ${fixed(bl.gcContent(gapped), 4)}`);

  print(`complement ${bl.complement(seq)}`);
  print(`reverse_complement ${bl.reverseComplement(seq)}`);
  print(`transcription ${bl.transcribe(seq)}`);
  print(`translation ${bl.translate(seq)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
