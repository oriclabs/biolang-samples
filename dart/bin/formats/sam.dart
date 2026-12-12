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

import 'package:biolang_samples/samples.dart';

const flagNames = [
  'PAIRED', 'PROPER_PAIR', 'UNMAP', 'MUNMAP', 'REVERSE', 'MREVERSE', //
  'READ1', 'READ2', 'SECONDARY', 'QCFAIL', 'DUP', 'SUPPLEMENTARY',
];

void main() {
  final bl = openSession();
  final path = repo('data/small_alignments.sam');

  // sam_header gives a list of {tag, fields} records.
  final header = bl.samHeader(path).cast<Map<String, Object?>>();
  final sq = [
    for (final h in header)
      if (h['tag'] == 'SQ') '${(h['fields'] as Map)['SN']} ${(h['fields'] as Map)['LN']}'
  ];
  print('reference sequences: ${sq.join(', ')}');

  final reads = [for (final r in bl.readSam(path).toRecords()) bl.alignedRead(r) as Opaque];
  final records = [for (final r in reads) r.fields!];
  final primary = records.where((r) => r['is_primary'] == true).toList();
  final all = bl.flagstat(reads);
  final pairs = bl.flagstat([for (final r in reads) if (r.fields!['is_primary'] == true) r]);

  print('records: ${all['total']}');
  print('mapped: ${all['mapped']}');
  print('unmapped: ${(all['total'] as int) - (all['mapped'] as int)}');
  print('primary: ${primary.length}');
  print('secondary: ${all['secondary']}');
  print('supplementary: ${all['supplementary']}');
  print('duplicates: ${all['duplicates']}');
  print('qc fail: ${records.where((r) => (r['flag'] as int) & 512 != 0).length}');
  print('paired (primary): ${pairs['paired']}');
  print('properly paired (primary): ${pairs['proper_pair']}');
  print('read1 (primary): ${pairs['read1']}');
  print('read2 (primary): ${pairs['read2']}');

  final mapped = records.where((r) => r['is_mapped'] == true).toList();
  final perChrom = (bl.countBy([for (final r in mapped) {'chrom': r['rname']}], 'chrom') as List)
      .cast<Map<String, Object?>>().toList()
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  print('mapped per chromosome: ${perChrom.map((r) => '${r['key']} ${r['count']}').join(', ')}');
  final good = primary.where((r) => r['is_mapped'] == true && (r['mapq'] as int) >= 30).toList();
  print('primary mapped, MAPQ >= 30: ${good.length}');
  print('primary mapped, MAPQ >= 30, not duplicate: ${good.where((r) => r['is_duplicate'] != true).length}');

  final first = records.first;
  final bed = first['interval'] as Map;
  print('${first['qname']} SAM POS ${first['pos']} CIGAR ${first['cigar']} '
      '-> BED ${bed['chrom']}:${bed['start']}-${bed['end']}');

  print('flags:');
  final flags = records.map((r) => r['flag'] as int).toSet().toList()..sort();
  for (final flag in flags) {
    final set = [
      for (var bit = 0; bit < 12; bit++)
        if (flag & (1 << bit) != 0) flagNames[bit]
    ];
    print('$flag ${set.join(',')}');
  }

  bl.close();
}
