// Ported from javascript/sequences/kmers_motifs.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// K-mer counts, motif positions, restriction sites and open reading frames.
// Positions are 0-based; an end is exclusive (JavaScript slice convention).

import { BioLang } from '@biolang/react-native';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const seq = bl.dna("CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG");
  print(`length ${bl.seqLen(seq)}`);

  // Most frequent first, ties by k-mer.
  const byCount = (a, b) => b.count - a.count || (a.kmer < b.kmer ? -1 : a.kmer > b.kmer ? 1 : 0);

  // Every overlapping 3-mer read off this strand, counted; top 5 by count, then k-mer.
  // frequencies() returns an object keyed by k-mer.
  const counts = bl.frequencies(bl.kmers(seq, 3));
  const ranked = Object.entries(counts).map(([kmer, count]) => ({ kmer, count })).sort(byCount);
  print(`kmers_distinct ${ranked.length}`);
  for (const r of ranked.slice(0, 5)) print(`kmer ${r.kmer} ${r.count}`);

  // kmer_count() counts canonical k-mers: a k-mer and its reverse complement are
  // one k-mer, named by whichever sorts first. It returns a table.
  const canonical = bl.kmerCount(seq, 3).toRows().sort(byCount);
  print(`canonical_distinct ${canonical.length}`);
  for (const r of canonical.slice(0, 5)) print(`canonical ${r.kmer} ${r.count}`);

  // Overlapping matches on this strand only.
  const list = (xs) => `[${xs.join(", ")}]`;
  print(`motif GATC ${list(bl.findMotif(seq, "GATC"))}`);
  print(`motif CTGNAA ${list(bl.motifFind(seq, "CTGNAA").map((m) => m.start))}`);

  // Where each recognition site starts. Both sites are palindromes, so the
  // reverse strand gives the same positions.
  for (const enzyme of ["EcoRI", "BamHI"]) {
    const sites = bl.restrictionSites(seq, enzyme);
    print(`restriction ${enzyme} ${sites[0].site} ${list(sites.map((s) => s.pos))}`);
  }

  // ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
  // 30 nt. find_orfs() reads the three frames of the strand it is given, so the
  // reverse strand is its reverse complement, mapped back to forward coordinates.
  const n = bl.seqLen(seq);
  const forward = bl.findOrfs(seq, 30)
    .map((o) => ({ start: o.start, end: o.end, strand: "+", protein: String(o.protein) }));
  const reverse = bl.findOrfs(bl.reverseComplement(seq), 30)
    .map((o) => ({ start: n - o.end, end: n - o.start, strand: "-", protein: String(o.protein) }));
  const orfs = [...forward, ...reverse]
    .sort((a, b) => a.start - b.start || (a.strand < b.strand ? -1 : a.strand > b.strand ? 1 : 0));
  for (const o of orfs) print(`orf ${o.strand} ${o.start} ${o.end} ${o.protein}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
