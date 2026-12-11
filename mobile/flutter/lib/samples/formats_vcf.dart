// Ported from dart/bin/formats/vcf.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// VCF: read a small call set, count SNPs, indels and multi-allelic sites,
// filter on QUAL and the INFO field DP, and compute the transition /
// transversion ratio.
//
// SNPs and indels are counted at biallelic sites; a site with two ALT
// alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
// is a single-base change counts once, so the A>C,G site adds one
// transversion and one transition. QUAL "." means the caller gave none.
//
// read_vcf() returns Variant values. A Variant has no Dart form (it comes
// out as an Opaque, which cannot be sent back), so the calls stay in the
// session as the variable `calls`, and the steps that need Variants
// (is_snp, is_multiallelic, tstv_ratio, the v.info fields) run there.

import '../support.dart';

/// count_by's [{key, count}] records as "key count, key count", sorted by key.
var printed = StringBuffer();

String byKey(Object? counts) {
  final rows = (counts as List).cast<Map<String, Object?>>().toList()
    ..sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
  return rows.map((r) => '${r['key']} ${r['count']}').join(', ');
}

String run() {
  printed = StringBuffer();
  final bl = openSession();
  bl['path'] = repo('data/sample_calls.vcf');
  bl.eval('let calls = read_vcf(path)');

  printed.writeln('records: ${bl.eval('len(calls)')}');
  printed.writeln('filter values: ${byKey(bl.eval('count_by(calls, "filter")'))}');
  printed.writeln('missing QUAL: ${bl.eval('calls |> filter(|v| v.qual == nil) |> len()')}');

  bl.eval('let biallelic = calls |> filter(|v| !is_multiallelic(v))');
  printed.writeln('snps: ${bl.eval('biallelic |> filter(|v| is_snp(v)) |> len()')}');
  printed.writeln('indels: ${bl.eval('biallelic |> filter(|v| is_indel(v)) |> len()')}');
  final multi = bl.eval('calls |> filter(|v| is_multiallelic(v)) '
      '|> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})') as List;
  printed.writeln('multi-allelic: ${multi.length}');
  for (final v in multi) {
    final af = (v['af'] as List).map((x) => fixed(x, 2)).join(', ');
    printed.writeln('${v['chrom']}:${v['pos']} ${v['ref']}>${v['alt']} AF=[$af]');
  }

  bl.eval('let kept = calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)');
  final kept = bl.eval('kept |> map(|v| {chrom: v.chrom, pos: v.pos})') as List;
  printed.writeln('QUAL >= 30 and DP >= 10: ${kept.length}');
  printed.writeln('kept: ${kept.map((v) => '${v['chrom']}:${v['pos']}').join(' ')}');
  printed.writeln('kept per chromosome: ${byKey(bl.countBy(kept, 'chrom'))}');

  // variant_stats takes a table, which does cross into Dart and back.
  final keptTable = bl.eval('to_table(kept)');
  final stats = bl.variantStats(keptTable) as Map<String, Object?>;
  printed.writeln('kept transitions: ${stats['transitions']}');
  printed.writeln('kept transversions: ${stats['transversions']}');
  printed.writeln('kept ti/tv: ${fixed(bl.eval('tstv_ratio(kept)'))}');
  printed.writeln('all records ti/tv: ${fixed(bl.eval('tstv_ratio(calls)'))}');

  bl.close();
  return printed.toString();
}
