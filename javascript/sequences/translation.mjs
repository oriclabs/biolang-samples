// Translation in detail: stopping at the first stop codon, translating
// through stop codons, the six reading frames, codon usage, and what happens
// to a TTG start codon.

import { BioLang } from "biolang";

const bl = await BioLang.create();

const seq = bl.dna("ATGGCCAAAGCCTGAGGTTGCAAATAGCCCAAAGGTTAAGC");
console.log(`sequence ${seq}`);

// translate() ends at the first stop codon and leaves the stop out.
console.log(`translation_to_stop ${bl.translate(seq)}`);

// With to_stop off it reads on: a stop codon is written as "*", and the last,
// incomplete codon is dropped.
console.log(`translation_through_stops ${bl.translate(seq, { to_stop: false })}`);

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
// the standard table as leucine. With cds: true it checks a whole coding
// sequence and reads its start codon as M.
console.log(`ttg_start ${bl.translate(bl.dna("TTGAAACTGTAA"))}`);
