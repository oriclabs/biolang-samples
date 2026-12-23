// Linear regression of NIST's Longley data: employment in the United States from
// 1947 to 1962, explained by six measurements that rise and fall together.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/longley/

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final data = bl.readCsv(repo('data/nist_longley.csv'));
  final fit = bl.lm('employed ~ deflator + gnp + unemployed + armed_forces + population + year', data);
  final coefficients = fit['coefficients'] as List, stdErrors = fit['std_errors'] as List;

  const terms = ['(Intercept)', 'deflator', 'gnp', 'unemployed', 'armed_forces', 'population', 'year'];
  const estimates = [
    -3482258.63459582, 15.0618722713733, -0.0358191792925910, -2.02022980381683,
    -1.03322686717359, -0.0511041056535807, 1829.15146461355
  ];
  const errors = [
    890420.383607373, 84.9149257747669, 0.0334910077722432, 0.488399681651699,
    0.214274163161675, 0.226073200069370, 455.478499142212
  ];
  for (var i = 0; i < terms.length; i++) {
    final estimate = '${fixed(coefficients[i], 6)} NIST ${fixed(estimates[i], 6)}';
    print('${terms[i]} $estimate error ${fixed(stdErrors[i], 6)} NIST ${fixed(errors[i], 6)}');
  }
  print('R squared ${fixed(fit['r_squared'], 10)} NIST 0.995479004577296');
  print('F ${fixed(fit['f_statistic'], 6)} NIST 330.285339234588');

  bl.close();
}
