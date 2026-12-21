// Ported from javascript/sequences/hello_genomics.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Hello Genomics: the ten steps of the first BioLang tutorial, from JavaScript.
// https://biolang.dev/docs/tutorials/hello-genomics.html

import { BioLang } from '@biolang/react-native';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // Step 1: a DNA sequence
  const seq = bl.dna("ATGCGATCGATCGATCG");
  print(`sequence ${seq}`);
  print(`length ${bl.len(seq)}`);
  print(`type ${bl.type(seq)}`);

  // Step 2: base composition and GC content
  const counts = bl.baseCounts(seq);
  print(`base_counts A ${counts.A} C ${counts.C} G ${counts.G} T ${counts.T}`);
  const gc = bl.gcContent(seq);
  print(`gc_content ${gc.toFixed(4)}`);
  print(`at_content ${(1 - gc).toFixed(4)}`);

  // Step 3: reverse complement, and back again
  const forward = bl.dna("ATGCGATCG");
  const revcomp = bl.reverseComplement(forward);
  print(`reverse_complement ${revcomp}`);
  print(`round_trip ${String(bl.reverseComplement(revcomp)) === String(forward)}`);

  // Step 4: transcription, DNA to RNA
  const rna = bl.transcribe(forward);
  print(`transcription ${rna}`);
  print(`type ${bl.type(rna)}`);

  // Step 5: translation, up to the first stop codon
  const short = bl.translate(bl.transcribe(bl.dna("ATGGCTAGCAAATGA")));
  print(`translation ${short}`);
  print(`type ${bl.type(short)}`);

  // Step 6: slices, counted from 0, the end left out
  print(`first_five ${bl.slice(seq, 0, 5)}`);
  print(`rest ${bl.slice(seq, 5, bl.len(seq))}`);
  print(`first_codon ${bl.slice(seq, 0, 3)}`);

  // Step 7: classifying
  const gcForward = bl.gcContent(forward);
  const gcClass = gcForward > 0.6 ? "high GC" : gcForward > 0.4 ? "medium GC" : "low GC";
  print(`class ${gcClass}`);
  const startsWithAtg = (s) => String(bl.slice(s, 0, 3)) === "ATG";
  print(`starts_with_ATG ${startsWithAtg(forward)}`);

  // Step 8: a small report
  const gene = bl.dna("ATGGCTAGCAAATTTCCCGGGATCGATCGATCGATGA");
  const protein = bl.translate(bl.transcribe(gene));
  const starts = bl.findMotif(gene, bl.dna("ATG"));
  print(`report length ${bl.len(gene)} bp`);
  print(`report GC ${(bl.gcContent(gene) * 100).toFixed(2)}%`);
  print(`report protein ${protein} (${bl.len(protein)} aa)`);
  print(`report ATG sites [${starts.join(", ")}]`);
  const bases = bl.baseCounts(gene);
  for (const base of ["A", "T", "G", "C"]) {
    print(`${base} ${"#".repeat(Number(bases[base]))} (${bases[base]})`);
  }

  // Step 9: joining sequences
  let result = bl.dna("ATG");
  for (const codon of ["GCT", "TAA"]) result = bl.concat(result, bl.dna(codon));
  print(`joined ${result}`);

  // Step 10: a function of your own
  function classifyGc(s) {
    const value = bl.gcContent(s);
    return value >= 0.6 ? "high" : value >= 0.4 ? "medium" : "low";
  }
  for (const letters of ["ATGCCCGGGAAATTT", "GGCGCGCGCGCGCGC", "AAATTTAAATTTAAAT"]) {
    const s = bl.dna(letters);
    print(`summary length ${bl.len(s)} GC ${classifyGc(s)} start ${startsWithAtg(s)}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
