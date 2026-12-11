// Translation in detail: stopping at the first stop codon, translating
// through stop codons, the six reading frames, codon usage, and what happens
// to a TTG start codon. translate() uses the standard genetic code only.

import { BioLang } from "biolang";

const bl = await BioLang.create();

const seq = bl.dna("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC");
console.log(`sequence ${seq}`);

// translate() ends at the first stop codon and leaves the stop out.
console.log(`translation_to_stop ${bl.translate(seq)}`);

// There is no option to read on past a stop, so translate codon by codon:
// chunk() gives an array of DNA codons; a stop codon translates to an empty
// protein, written here as "*". The last, incomplete codon is dropped.
const through = bl.chunk(seq, 3)
  .filter((codon) => bl.seqLen(codon) === 3)
  .map((codon) => String(bl.translate(codon)) || "*")
  .join("");
console.log(`translation_through_stops ${through}`);

// six_frame_translate() gives frames +1..+3 on the sequence and -1..-3 on
// its reverse complement, each translated up to its first stop codon.
for (const frame of bl.sixFrameTranslate(seq)) {
  console.log(`frame ${frame.frame} ${frame.protein}`);
}

// codon_usage() counts the codons of frame +1, stop codons included.
const usage = bl.codonUsage(seq);
for (const codon of Object.keys(usage).sort()) {
  console.log(`codon ${codon} ${usage[codon]}`);
}

// TTG can start translation in many organisms, but translate() reads it with
// the standard table as leucine; there is no start-codon or table option.
console.log(`ttg_start ${bl.translate(bl.dna("TTGAAACTGTAA"))}`);
