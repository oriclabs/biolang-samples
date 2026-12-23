// Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
// the two starting points NIST gives, one far from the answer and one near it.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final data = bl.readCsv(repo('data/nist_misra1a.csv'));
  final x = bl.col(data, 'x');
  final y = bl.col(data, 'y');
  // The model is written in BioLang: the engine calls it for every point.
  final model = bl.eval('|x, b| b[0] * (1 - exp(-b[1] * x))');

  for (final start in [[500.0, 0.0001], [250.0, 0.0005]]) {
    final fit = bl.nls(x, y, model, start);
    final b = fit['params'] as List, errors = fit['std_errors'] as List;
    print('start ${fixed(start[0], 0)} ${fixed(start[1], 4)}');
    print('b1 ${fixed(b[0], 4)} NIST 238.94212918');
    print('b2 ${fixed(b[1], 10)} NIST 0.00055015643181');
    print('b1 error ${fixed(errors[0], 6)} NIST 2.7070075241');
    print('b2 error ${fixed(errors[1], 12)} NIST 0.0000072668688436');
    print('sum of squares ${fixed(fit['rss'], 8)} NIST 0.12455138894');
  }

  bl.close();
}
