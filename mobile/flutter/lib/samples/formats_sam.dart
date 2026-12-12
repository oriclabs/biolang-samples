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
// flagstat() takes AlignedRead values, made from read_sam()'s rows with
// aligned_read(). They stay in the session: Dart gets an Opaque for each,
// whose fields can be read here and which goes back to flagstat() as it is.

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

  // sam_header gives a list of {tag, fields} records.
  final header = bl.samHeader(path).cast<Map<String, Object?>>();
  final sq = [
    for (final h in header)
      if (h['tag'] == 'SQ') '${(h['fields'] as Map)['SN']} ${(h['fields'] as Map)['LN']}'
  ];
  printed.writeln('reference sequences: ${sq.join(', ')}');

  final reads = [for (final r in bl.readSam(path).toRecords()) bl.alignedRead(r) as Opaque];
  final records = [for (final r in reads) r.fields!];
  final primary = records.where((r) => r['is_primary'] == true).toList();
  final all = bl.flagstat(reads);
  final pairs = bl.flagstat([for (final r in reads) if (r.fields!['is_primary'] == true) r]);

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

  final mapped = records.where((r) => r['is_mapped'] == true).toList();
  final perChrom = (bl.countBy([for (final r in mapped) {'chrom': r['rname']}], 'chrom') as List)
      .cast<Map<String, Object?>>().toList()
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  printed.writeln('mapped per chromosome: ${perChrom.map((r) => '${r['key']} ${r['count']}').join(', ')}');
  final good = primary.where((r) => r['is_mapped'] == true && (r['mapq'] as int) >= 30).toList();
  printed.writeln('primary mapped, MAPQ >= 30: ${good.length}');
  printed.writeln('primary mapped, MAPQ >= 30, not duplicate: ${good.where((r) => r['is_duplicate'] != true).length}');

  final first = records.first;
  final bed = first['interval'] as Map;
  printed.writeln('${first['qname']} SAM POS ${first['pos']} CIGAR ${first['cigar']} '
      '-> BED ${bed['chrom']}:${bed['start']}-${bed['end']}');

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
