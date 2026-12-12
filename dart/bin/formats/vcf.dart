// VCF: read a small call set, count SNPs, indels and multi-allelic sites,
// filter on QUAL and the INFO field DP, and compute the transition /
// transversion ratio.
//
// SNPs and indels are counted at biallelic sites; a site with two ALT
// alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
// is a single-base change counts once, so the A>C,G site adds one
// transversion and one transition. QUAL "." means the caller gave none.
//
// read_vcf() returns Variant values, which stay in the session: Dart gets an
// Opaque for each, whose fields can be read here and which goes back to
// is_snp(), tstv_ratio() and the rest as it is.

import 'package:biolang_samples/samples.dart';

/// count_by's [{key, count}] records as "key count, key count", sorted by key.
String byKey(Object? counts) {
  final rows = (counts as List).cast<Map<String, Object?>>().toList()
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  return rows.map((r) => '${r['key']} ${r['count']}').join(', ');
}

void main() {
  final bl = openSession();
  final calls = bl.readVcf(repo('data/sample_calls.vcf')).cast<Opaque>();

  print('records: ${calls.length}');
  print('filter values: ${byKey(bl.countBy(calls, 'filter'))}');
  print('missing QUAL: ${calls.where((v) => v.fields!['qual'] == null).length}');

  final biallelic = calls.where((v) => !bl.isMultiallelic(v)).toList();
  print('snps: ${biallelic.where(bl.isSnp).length}');
  print('indels: ${biallelic.where(bl.isIndel).length}');
  final multi = [for (final v in calls) if (bl.isMultiallelic(v)) v.fields!];
  print('multi-allelic: ${multi.length}');
  for (final v in multi) {
    final af = ((v['info'] as Map)['AF'] as List).map((x) => fixed(x, 2)).join(', ');
    print('${v['chrom']}:${v['pos']} ${v['ref']}>${v['alt']} AF=[$af]');
  }

  // A missing QUAL is null, which the QUAL filter leaves out.
  final kept = [
    for (final v in calls)
      if ((v.fields!['qual'] as double? ?? 0) >= 30 && ((v.fields!['info'] as Map)['DP'] as int) >= 10) v
  ];
  print('QUAL >= 30 and DP >= 10: ${kept.length}');
  print('kept: ${kept.map((v) => '${v.fields!['chrom']}:${v.fields!['pos']}').join(' ')}');
  print('kept per chromosome: ${byKey(bl.countBy(kept, 'chrom'))}');

  final stats = bl.variantStats(bl.toTable(kept));
  print('kept transitions: ${stats['transitions']}');
  print('kept transversions: ${stats['transversions']}');
  print('kept ti/tv: ${fixed(bl.tstvRatio(kept))}');
  print('all records ti/tv: ${fixed(bl.tstvRatio(calls))}');

  bl.close();
}
