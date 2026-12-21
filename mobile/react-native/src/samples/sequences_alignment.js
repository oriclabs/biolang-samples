// Ported from javascript/sequences/alignment.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Pairwise alignment: global (Needleman-Wunsch) and local (Smith-Waterman),
// with a linear and an affine gap cost, a protein alignment on BLOSUM62, and
// the edit and Hamming distances. Each pair has a single optimal alignment, so
// the aligned strings cannot depend on how ties are broken.
//
// align(a, b, mode, match, mismatch, gap, gap_open, matrix): a gap of length L
// scores gap_open + L * gap. gap_open = 0 is a linear gap cost.

import { BioLang } from '@biolang/react-native';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const a = bl.dna("ACACGTCAGCACGA");
  const b = bl.dna("AACGTCATGCCTA");

  // align() returns a plain object: score, aligned_a, aligned_b, ...
  function show(label, al) {
    print(`${label} score ${al.score}`);
    print(`${label} a ${al.aligned_a}`);
    print(`${label} b ${al.aligned_b}`);
  }

  // match 1, mismatch -1, every gap position -2
  show("global_linear", bl.align(a, b, "global", 1, -1, -2, 0));
  // match 1, mismatch -1, a gap costs 4 to open plus 1 per position
  show("global_affine", bl.align(a, b, "global", 1, -1, -1, -4));
  // match 2, mismatch -1, every gap position -3
  show("local_linear", bl.align(a, b, "local", 2, -1, -3, 0));

  // BLOSUM62 scores the residue pairs; a gap costs 9 to open plus 1 per position
  // (so a one-residue gap costs 10). match and mismatch are unused here.
  show("local_blosum62", bl.align(bl.protein("HEAGAWGHEE"), bl.protein("PAWHEAE"), "local", 0, 0, -1, -9, "blosum62"));

  // Levenshtein distance: substitutions, insertions and deletions each count 1.
  print(`edit_distance ${bl.editDistance(a, b)}`);
  // Hamming distance needs sequences of equal length.
  print(`hamming_distance GATTACA GACTATA ${bl.hammingDistance(bl.dna("GATTACA"), bl.dna("GACTATA"))}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
