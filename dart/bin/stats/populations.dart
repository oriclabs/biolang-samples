// Two questions about genotypes: are they in Hardy-Weinberg proportions, and
// how far apart are two populations?

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  // People with two, one and no reference alleles, at three places.
  for (final (name, aa, ab, bb) in [('rs1', 298, 489, 213), ('rs2', 1469, 138, 5), ('rs3', 120, 60, 20)]) {
    final t = bl.hweTest(aa, ab, bb).toRecords().first;
    print('$name p=${fixed(t['p_ref'])} expected ${fixed(t['expected_aa'], 2)} ${fixed(t['expected_ab'], 2)} '
        '${fixed(t['expected_bb'], 2)} chi2=${fixed(t['chi2'])} pvalue=${sci(t['pvalue'])}');
  }

  // Reference alleles and all alleles at five places, in each population.
  const north = [[10, 40], [25, 40], [38, 40], [3, 40], [20, 38]];
  const south = [[22, 36], [24, 36], [30, 36], [9, 34], [18, 36]];
  print('fst ${fixed(bl.fstWeirCockerham(north, south), 6)}');
  print('fst with itself ${fixed(bl.fstWeirCockerham(north, north), 6)}');

  bl.close();
}
