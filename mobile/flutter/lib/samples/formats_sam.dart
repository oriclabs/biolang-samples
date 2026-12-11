// Ported from dart/bin/formats/sam.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// SAM: read a small alignment file, count mapped and unmapped records,
// decode the FLAG bits, filter on MAPQ, and count alignments per chromosome.
//
// Every line is a record: secondary (flag 256) and supplementary (2048)
// alignments are extra records for a read already counted. As samtools
// flagstat does, the pair counts are over primary records only. An unmapped
// read can still carry its mate's RNAME and POS, so per-chromosome counts
// use mapped records only. SAM POS is 1-based; the BED interval of an
// alignment is [POS - 1, POS - 1 + aligned length).
//
// flagstat() and the is_mapped / is_primary / interval fields need
// AlignedRead values, made from read_sam()'s rows with aligned_read(). An
// AlignedRead has no Dart form (it comes out as an Opaque, which cannot be
// sent back), so the reads stay in the session as the variable `reads`;
// Dart gets plain records of the fields it prints.

import '../support.dart';

var printed = StringBuffer();

const flagNames = [
  'PAIRED', 'PROPER_PAIR', 'UNMAP', 'MUNMAP', 'REVERSE', 'MREVERSE', //
  'READ1', 'READ2', 'SECONDARY', 'QCFAIL', 'DUP', 'SUPPLEMENTARY',
];

String run() {
  printed = StringBuffer();
  final bl = openSession();
  final path = repo('data/small_alignments.sam');

  // sam_header gives a list of records, though its metadata says Table, so the
  // typed samHeader method refuses the result; call() returns it as it is.
  final header = (bl.call('sam_header', [path]) as List).cast<Map<String, Object?>>();
  final sq = [
    for (final h in header)
      if (h['tag'] == 'SQ') '${(h['fields'] as Map)['SN']} ${(h['fields'] as Map)['LN']}'
  ];
  printed.writeln('reference sequences: ${sq.join(', ')}');

  bl['path'] = path;
  bl.eval('let reads = read_sam(path) |> map(|r| aligned_read(r))');
  bl.eval('let primary = reads |> filter(|r| r.is_primary)');
  final all = bl.eval('flagstat(reads)') as Map<String, Object?>;
  final pairs = bl.eval('flagstat(primary)') as Map<String, Object?>;
  final records = (bl.eval('reads |> map(|r| {qname: r.qname, flag: r.flag, rname: r.rname, '
          'mapq: r.mapq, primary: r.is_primary, mapped: r.is_mapped, duplicate: r.is_duplicate})') as List)
      .cast<Map<String, Object?>>();
  final primary = records.where((r) => r['primary'] == true).toList();

  printed.writeln('records: ${all['total']}');
  printed.writeln('mapped: ${all['mapped']}');
  printed.writeln('unmapped: ${(all['total'] as int) - (all['mapped'] as int)}');
  printed.writeln('primary: ${primary.length}');
  printed.writeln('secondary: ${all['secondary']}');
  printed.writeln('supplementary: ${all['supplementary']}');
  printed.writeln('duplicates: ${all['duplicates']}');
  printed.writeln('qc fail: ${records.where((r) => (r['flag'] as int) & 512 != 0).length}');
  printed.writeln('paired (primary): ${pairs['paired']}');
  printed.writeln('properly paired (primary): ${pairs['proper_pair']}');
  printed.writeln('read1 (primary): ${pairs['read1']}');
  printed.writeln('read2 (primary): ${pairs['read2']}');

  final mapped = records.where((r) => r['mapped'] == true).toList();
  final perChrom = (bl.countBy([for (final r in mapped) {'chrom': r['rname']}], 'chrom') as List)
      .cast<Map<String, Object?>>().toList()
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  printed.writeln('mapped per chromosome: ${perChrom.map((r) => '${r['key']} ${r['count']}').join(', ')}');
  final good = primary.where((r) => r['mapped'] == true && (r['mapq'] as int) >= 30).toList();
  printed.writeln('primary mapped, MAPQ >= 30: ${good.length}');
  printed.writeln('primary mapped, MAPQ >= 30, not duplicate: ${good.where((r) => r['duplicate'] != true).length}');

  final first = bl.eval('let r = reads[0]\n'
      '{qname: r.qname, pos: r.pos, cigar: r.cigar, chrom: r.interval.chrom, '
      'start: r.interval.start, end: r.interval.end}') as Map<String, Object?>;
  printed.writeln('${first['qname']} SAM POS ${first['pos']} CIGAR ${first['cigar']} '
      '-> BED ${first['chrom']}:${first['start']}-${first['end']}');

  printed.writeln('flags:');
  final flags = records.map((r) => r['flag'] as int).toSet().toList()..sort();
  for (final flag in flags) {
    final set = [
      for (var bit = 0; bit < 12; bit++)
        if (flag & (1 << bit) != 0) flagNames[bit]
    ];
    printed.writeln('$flag ${set.join(',')}');
  }

  bl.close();
  return printed.toString();
}
