// Intervals: overlaps between two BED files, merging, nearest feature and
// covered bases; then a GFF3 file: features per type, gene lengths, and the
// genes as BED intervals overlapped with the peaks.
//
// BED is 0-based and half-open: [start, end) has end - start bases, and
// intervals that only touch (end == next start) do not overlap. GFF is
// 1-based with both ends included: length is end - start + 1, and the BED
// interval for a GFF feature is [start - 1, end). bed_merge joins
// intervals that overlap or touch.

import 'package:biolang_samples/samples.dart';

/// Total bases of a table of intervals: the sum of end - start.
int width(BlTable t) =>
    t.toRecords().fold(0, (sum, r) => sum + (r['end'] as int) - (r['start'] as int));

void main() {
  final bl = openSession();

  final peaks = bl.readBed(repo('data/chip_peaks.bed')) as BlTable;
  final targets = bl.readBed(repo('data/target_regions.bed')) as BlTable;
  print('peaks: ${peaks.length}');
  print('targets: ${targets.length}');

  final hits = bl.bedIntersect(peaks, targets) as BlTable;
  print('overlapping pairs: ${hits.length}');
  for (final h in hits.toRecords()) {
    print('${h['name']} ${h['chrom']}:${h['overlap_start']}-${h['overlap_end']} ${h['overlap_length']}bp');
  }
  print('peaks overlapping a target: ${(bl.unique(hits.column('name')) as List).length}');

  final merged = bl.bedMerge(peaks) as BlTable;
  print('merged peaks: ${merged.length}');
  print(merged.toRecords().map((m) => '${m['chrom']}:${m['start']}-${m['end']}').join(' '));

  print('peak bases: ${width(peaks)}');
  print('peak bases after merge: ${width(merged)}');
  final depth = bl.coverage(bl.intervalTree(peaks)) as BlTable;
  print('max depth: ${bl.max(depth.column('depth'))}');
  final deep = BlTable.fromRecords(
      depth.toRecords().where((r) => (r['depth'] as int) >= 2).toList());
  print('bases at depth >= 2: ${width(deep)}');
  final inside = bl.bedIntersect(merged, bl.bedMerge(targets)) as BlTable;
  print('peak bases inside targets: ${bl.sum(inside.column('overlap_length'))}');

  print('nearest target:');
  for (final c in (bl.bedClosest(peaks, targets) as BlTable).toRecords()) {
    print('${c['name']} ${c['b_name'] ?? 'NA'} ${c['distance'] ?? 'NA'}');
  }

  final features = bl.readGff(repo('data/gene_models.gff3')) as BlTable;
  final types = (bl.countBy(features, 'type') as List).cast<Map<String, Object?>>().toList()
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  print('features by type: ${types.map((r) => '${r['key']} ${r['count']}').join(', ')}');

  // The genes as a BED table, built in Dart from the GFF rows.
  final genes = [
    for (final f in features.toRecords())
      if (f['type'] == 'gene')
        {
          'chrom': f['seqid'],
          'start': (f['start'] as int) - 1,
          'end': f['end'],
          'name': bl.parseAttr(f['attributes'], 'Name'),
          'gff_start': f['start'],
        }
  ];
  final geneHits = bl.bedIntersect(BlTable.fromRecords(genes), peaks) as BlTable;
  print('genes (GFF 1-based closed -> BED 0-based half-open):');
  for (final g in genes) {
    final n = geneHits.column('name').where((name) => name == g['name']).length;
    final start = g['start'] as int, end = g['end'] as int;
    print('${g['name']} gff=${g['chrom']}:${g['gff_start']}-$end '
        'bed=${g['chrom']}:$start-$end length=${end - start} peaks=$n');
  }

  bl.close();
}
