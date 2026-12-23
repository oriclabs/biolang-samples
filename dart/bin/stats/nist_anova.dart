// One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
// measured five times on each of five instruments. Do the instruments agree?
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();
  final data = bl.readCsv(repo('data/nist_sirstv.csv'));
  const instruments = ['instrument1', 'instrument2', 'instrument3', 'instrument4', 'instrument5'];
  final result = bl.anova([for (final name in instruments) bl.col(data, name)]);

  print('degrees of freedom ${fixed(result['df_between'], 0)} and ${fixed(result['df_within'], 0)} NIST 4 and 20');
  print('sum of squares between ${fixed(result['ss_between'], 10)} NIST 0.0511462616');
  print('sum of squares within ${fixed(result['ss_within'], 10)} NIST 0.21663656');
  print('F ${fixed(result['f_statistic'], 8)} NIST 1.18046237440255');
  print('R squared ${fixed(result['eta_squared'], 8)} NIST 0.190999039051129');
  // NIST gives no p-value. A large one means the instruments agree.
  print('p ${fixed(result['p_value'], 4)}');

  bl.close();
}
