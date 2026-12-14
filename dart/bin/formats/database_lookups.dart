// Three questions to public databases: a record by its number, a gene by its
// Ensembl name, and what a data set at GEO is about. It needs the internet.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  // NCBI: the messenger RNA of human beta-globin, as FASTA text.
  final lines = bl.ncbiFetch('NM_000518.5', 'nucleotide').trim().split('\n');
  final bases = lines.skip(1).join();
  print(lines.first.substring(1));
  print('${bases.length} bases, starting ${bases.substring(0, 30)}');

  // Ensembl: where the gene is.
  final gene = bl.ensemblGene('ENSG00000244734');
  print('${gene['symbol']} ${gene['biotype']} on chromosome ${gene['chromosome']}, '
      'strand ${gene['strand']}, ${gene['canonical_transcript']}');

  // GEO: the data set behind the airway samples.
  final series = bl.geoSeries('GSE52778');
  print('${series['accession']} ${series['organism']}, ${series['n_samples']} samples on ${series['platform']}');
  print(series['title']);

  bl.close();
}
