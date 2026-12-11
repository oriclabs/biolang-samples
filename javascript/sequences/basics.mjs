// Sequence basics: a DNA value, validation, length, base counts, GC content,
// complement, reverse complement, transcription and translation.
// translate() stops at the first stop codon and leaves the stop out.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();

// bl.dna() makes a DNA value; sequences come back as BioSequenceValue, whose
// String() is the bare letters.
const seq = bl.dna("ATGGCCATTGTAATGGGCCGCTGAAAGGGTGCCCGATAG");
console.log(`sequence ${seq}`);
console.log(`length ${bl.seqLen(seq)}`);
console.log(`valid ${bl.validateSeq(seq)}`);

// dna() checks every letter against the IUPAC DNA codes and throws for
// anything else.
let verdict;
try {
  bl.dna("ACGTX");
  verdict = "accepted";
} catch {
  verdict = "rejected";
}
console.log(`invalid ACGTX: ${verdict}`);

const counts = bl.baseCounts(seq);
console.log(`base_counts A ${counts.A} C ${counts.C} G ${counts.G} T ${counts.T}`);
console.log(`gc_content ${fixed(bl.gcContent(seq), 4)}`);

// N has no known GC state, so gc_content() leaves it out of the denominator.
const gapped = bl.dna("GATTACANNGC");
console.log(`gc_content GATTACANNGC ${fixed(bl.gcContent(gapped), 4)}`);

console.log(`complement ${bl.complement(seq)}`);
console.log(`reverse_complement ${bl.reverseComplement(seq)}`);
console.log(`transcription ${bl.transcribe(seq)}`);
console.log(`translation ${bl.translate(seq)}`);
