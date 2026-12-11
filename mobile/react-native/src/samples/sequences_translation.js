// Ported from javascript/sequences/translation.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Translation in detail: stopping at the first stop codon, translating
// through stop codons, the six reading frames, codon usage, and what happens
// to a TTG start codon. translate() uses the standard genetic code only.

import { BioLang } from '@biolang/react-native';

export async function run() {
  const printed = [];
  const print = (line) => printed.push(line);

  const bl = await BioLang.create();

  const seq = bl.dna("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC");
  print(`sequence ${seq}`);

  // translate() ends at the first stop codon and leaves the stop out.
  print(`translation_to_stop ${bl.translate(seq)}`);

  // There is no option to read on past a stop, so translate codon by codon:
  // chunk() gives an array of DNA codons; a stop codon translates to an empty
  // protein, written here as "*". The last, incomplete codon is dropped.
  const through = bl.chunk(seq, 3)
    .filter((codon) => bl.seqLen(codon) === 3)
    .map((codon) => String(bl.translate(codon)) || "*")
    .join("");
  print(`translation_through_stops ${through}`);

  // six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
  // its reverse complement, each translated up to its first stop codon.
  for (const frame of bl.sixFrameTranslate(seq)) {
    print(`frame ${frame.frame} ${frame.protein}`);
  }

  // codon_usage() counts the codons of frame +1, stop codons included.
  const usage = bl.codonUsage(seq);
  for (const codon of Object.keys(usage).sort()) {
    print(`codon ${codon} ${usage[codon]}`);
  }

  // TTG can start translation in many organisms, but translate() reads it with
  // the standard table as leucine; there is no start-codon or table option.
  print(`ttg_start ${bl.translate(bl.dna("TTGAAACTGTAA"))}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
