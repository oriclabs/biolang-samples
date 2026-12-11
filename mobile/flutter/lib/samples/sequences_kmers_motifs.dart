// Ported from dart/bin/sequences/kmers_motifs.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// K-mer counts, motif positions, restriction sites and open reading frames.
// Positions are 0-based; an end is exclusive (Python slice convention).

import '../support.dart';

/// Sorts records by count, highest first, then by k-mer.
var printed = StringBuffer();

int byCountThenKmer(Map<String, Object?> a, Map<String, Object?> b) {
  final c = (b['count'] as int).compareTo(a['count'] as int);
  return c != 0 ? c : (a['kmer'] as String).compareTo(b['kmer'] as String);
}

String run() {
  printed = StringBuffer();
  final bl = openSession();

  const seq = Dna(
      'CCATGGCTGGATCCAAACTGGAATTCCGTACCTAAGTATGAAATAGACGAATTCATTCAACCTTCGCACTGCAAAGGTTGATCGCTCATTTGGTCCAGG');
  printed.writeln('length ${bl.seqLen(seq)}');

  // Every overlapping 3-mer read off this strand, counted; top 5 by count, then k-mer.
  final counts = bl.frequencies(bl.kmers(seq, 3)) as Map<String, Object?>;
  final ranked = [
    for (final e in counts.entries) {'kmer': e.key, 'count': e.value}
  ]..sort(byCountThenKmer);
  printed.writeln('kmers_distinct ${ranked.length}');
  for (final r in ranked.take(5)) {
    printed.writeln('kmer ${r['kmer']} ${r['count']}');
  }

  // kmer_count() counts canonical k-mers: a k-mer and its reverse complement are
  // one k-mer, named by whichever sorts first. It returns a table.
  final canonical = (bl.kmerCount(seq, 3) as BlTable).toRecords()..sort(byCountThenKmer);
  printed.writeln('canonical_distinct ${canonical.length}');
  for (final r in canonical.take(5)) {
    printed.writeln('canonical ${r['kmer']} ${r['count']}');
  }

  // Overlapping matches on this strand only.
  printed.writeln('motif GATC ${bl.findMotif(seq, 'GATC')}');
  final iupac = [for (final m in bl.motifFind(seq, 'CTGNAA') as List) m['start']];
  printed.writeln('motif CTGNAA $iupac');

  // Where each recognition site starts. Both sites are palindromes, so the
  // reverse strand gives the same positions.
  for (final enzyme in ['EcoRI', 'BamHI']) {
    final sites = bl.restrictionSites(seq, enzyme) as List;
    final starts = [for (final s in sites) s['pos']];
    printed.writeln('restriction $enzyme ${sites[0]['site']} $starts');
  }

  // ORFs: ATG to the first in-frame stop (TAA, TAG, TGA), stop included, at least
  // 30 nt. find_orfs() reads the three frames of the strand it is given, so the
  // reverse strand is its reverse complement, mapped back to forward coordinates.
  final n = seq.length;
  final orfs = [
    for (final o in bl.findOrfs(seq, 30) as List)
      (start: o['start'] as int, end: o['end'] as int, strand: '+', protein: '${o['protein']}'),
    for (final o in bl.findOrfs(bl.reverseComplement(seq), 30) as List)
      (start: n - (o['end'] as int), end: n - (o['start'] as int), strand: '-', protein: '${o['protein']}'),
  ]..sort((a, b) => a.start != b.start ? a.start.compareTo(b.start) : a.strand.compareTo(b.strand));
  for (final o in orfs) {
    printed.writeln('orf ${o.strand} ${o.start} ${o.end} ${o.protein}');
  }

  bl.close();
  return printed.toString();
}
