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

  // variant() makes a Variant, which stays in the session: Dart gets an
  // Opaque, which goes back as an argument as it is. Each one is released once
  // its row is done, so they do not pile up.
  final annotated = [
    for (final r in (bl.readTsv(repo('data/va_variants.tsv')) as BlTable).toRecords())
      () {
        final pos = r['pos'] as int;
        final hits = bl.queryOverlaps(tree, r['chrom'], pos - 1, pos) as BlTable;
        final gene = hits.length > 0 ? hits.column('name')[0] : 'intergenic';
        final v = bl.variant(r['chrom'], pos, r['ref'], r['alt']) as Opaque;
        final kind = bl.variantType(v).toLowerCase();
        final change = kind != 'snp' ? '-' : (bl.isTransition(v) ? 'transition' : 'transversion');
        bl.release(v);
        return {...r, 'gene': gene, 'kind': kind, 'change': change};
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
