// Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
// that differ only in the first decimal. NIST certifies the exact answers.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final y = bl.col(bl.readCsv(repo('data/nist_numacc4.csv')), 'y') as List;

  print('values ${y.length}');
  print('mean ${fixed(bl.mean(y), 4)} NIST 10000000.2');
  print('standard deviation ${fixed(bl.stdev(y), 8)} NIST 0.1');

  bl.close();
}
