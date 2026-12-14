// Sequencing reads that were placed on a genome, from a BAM and a CRAM file,
// and how many reads lie over each base, from a bigWig file.

import 'dart:math' as math;

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  void describe(String name, BlTable table) {
    final reads = table.toRecords();
    print('$name: ${reads.length} reads');
    for (final chrom in ['chr1', 'chr2']) {
      // 16 in the flag: the read is on the other strand.
      final here = reads.where((r) => r['rname'] == chrom);
      final reverse = here.where((r) => (r['flag'] as int) & 16 != 0);
      final quality = bl.mean([for (final r in here) r['mapq']]);
      print('$chrom ${here.length} reads, ${reverse.length} on the reverse strand, '
          'mean quality ${fixed(quality, 3)}');
    }
    for (final r in reads.take(3)) {
      print('${r['qname']} ${r['flag']} ${r['rname']}:${r['pos']} ${r['mapq']} ${r['cigar']} ${r['seq']} ${r['qual']}');
    }
  }

  describe('BAM', bl.readBam(repo('data/small_reads.bam')));
  // CRAM files are smaller, as they leave out what the genome already says.
  describe('CRAM', bl.readCram(repo('data/small_reads.cram'), {'reference': repo('data/small_reference.fa')}));

  // Only the reads over a place: the index says where in the file they are.
  final over = bl.readBam(repo('data/small_reads.bam'), 'chr1:1500-1520');
  print('over chr1:1500-1520 ${over.column('qname').join(' ')}');

  // Each step is a stretch of bases with as many reads. The first and the last
  // one reach over the ends of the region.
  var bases = 0.0, highest = 0.0;
  for (final s in bl.readBigwig(repo('data/small_coverage.bw'), 'chr1:1501-1600').toRecords()) {
    final start = math.max(s['start'] as int, 1500), end = math.min(s['end'] as int, 1600);
    final value = s['value'] as double;
    bases += (end - start) * value;
    highest = math.max(highest, value);
  }
  print('coverage of chr1:1501-1600 ${fixed(bases / 100, 2)}, at most ${fixed(highest, 0)}');

  bl.close();
}
