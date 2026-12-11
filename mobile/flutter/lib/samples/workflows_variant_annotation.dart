// Ported from dart/bin/workflows/variant_annotation.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Annotate variants with the gene they fall in, their type, and for SNPs
// whether they are transitions or transversions; then count per gene.
// Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
// (BED), so the variant at POS covers the BED interval [POS - 1, POS).
// Only the POS base is looked up, also for indels.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final genes = bl.readBed(repo('data/va_genes.bed'));
  final tree = bl.intervalTree(genes);

  // variant() makes a Variant, which has no Dart form (it comes out as an
  // Opaque, which cannot be sent back), so its type and change are worked
  // out by a BioLang function defined in the session and called from Dart.
  bl.eval('''
    fn classify(chrom, pos, ref, alt) {
      let v = variant(chrom, pos, ref, alt)
      let kind = lower(variant_type(v))
      let change = if kind != "snp" { "-" } else if is_transition(v) { "transition" } else { "transversion" }
      {kind: kind, change: change}
    }''');

  final annotated = [
    for (final r in (bl.readTsv(repo('data/va_variants.tsv')) as BlTable).toRecords())
      () {
        final pos = r['pos'] as int;
        final hits = bl.queryOverlaps(tree, r['chrom'], pos - 1, pos) as BlTable;
        final gene = hits.length > 0 ? hits.column('name')[0] : 'intergenic';
        final c = bl.call('classify', [r['chrom'], pos, r['ref'], r['alt']]) as Map;
        return {...r, 'gene': gene, 'kind': c['kind'], 'change': c['change']};
      }()
  ];

  printed.writeln('chrom pos ref alt gene type change');
  for (final a in annotated) {
    printed.writeln('${a['chrom']} ${a['pos']} ${a['ref']} ${a['alt']} ${a['gene']} ${a['kind']} ${a['change']}');
  }

  printed.writeln('gene variants snp indel');
  final names = annotated.map((a) => a['gene'] as String).toSet().toList()..sort();
  for (final gene in names) {
    final rows = annotated.where((a) => a['gene'] == gene);
    printed.writeln('$gene ${rows.length} ${rows.where((a) => a['kind'] == 'snp').length} '
        '${rows.where((a) => a['kind'] == 'indel').length}');
  }

  final ti = annotated.where((a) => a['change'] == 'transition').length;
  final tv = annotated.where((a) => a['change'] == 'transversion').length;
  printed.writeln('transitions $ti transversions $tv ti/tv ${fixed(ti / tv)}');

  bl.close();
  return printed.toString();
}
