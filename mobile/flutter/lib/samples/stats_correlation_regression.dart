// Ported from dart/bin/stats/correlation_regression.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Correlation and linear regression on ten samples: response against dose,
// with patient age as a second predictor. Pearson's p-value is the usual t
// test on n - 2 degrees of freedom; Spearman's and Kendall's p-values are the
// large-sample approximations (R cor.test exact = FALSE, scipy's defaults /
// method="asymptotic"), so all versions use the same ones.

import 'dart:math' as math;

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  const dose = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0];
  const age = [34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0];
  const response = [2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9];
  final n = dose.length;

  // cor gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)).
  final r = bl.cor(dose, response) as double;
  final t = r * math.sqrt((n - 2) / (1 - r * r));
  final pPearson = 2 * (bl.pt(-t.abs(), n - 2) as double);
  printed.writeln('pearson r=${fixed(r)} t=${fixed(t)} p=${sci(pPearson)}');

  final rho = bl.spearman(dose, response) as Map<String, Object?>;
  printed.writeln('spearman rho=${fixed(rho['coefficient'])} p=${sci(rho['p_value'])}');
  final tau = bl.kendall(dose, response) as Map<String, Object?>;
  printed.writeln('kendall tau=${fixed(tau['coefficient'])} p=${sci(tau['p_value'])}');
  printed.writeln('pearson age r=${fixed(bl.cor(age, response))}');

  // Simple linear regression: lm(x, y).
  final fit = bl.lm(dose, response) as Map<String, Object?>;
  printed.writeln('lm response ~ dose slope=${fixed(fit['slope'])} intercept=${fixed(fit['intercept'])} '
      'r2=${fixed(fit['r_squared'])} se_slope=${fixed(fit['std_error'])} p_slope=${sci(fit['p_value'])}');

  // Multiple regression: a formula over a table, coefficients in formula order.
  final samples = BlTable(['dose', 'age', 'response'], [
    for (var i = 0; i < n; i++) [dose[i], age[i], response[i]]
  ]);
  final multi = bl.lm('response ~ dose + age', samples) as Map<String, Object?>;
  final coefficients = multi['coefficients'] as List;
  final errors = multi['std_errors'] as List;
  final pValues = multi['p_values'] as List;
  const terms = ['(Intercept)', 'dose', 'age'];
  for (var i = 0; i < 3; i++) {
    printed.writeln('lm response ~ dose + age ${terms[i]} estimate=${fixed(coefficients[i])} '
        'se=${fixed(errors[i])} p=${sci(pValues[i])}');
  }
  printed.writeln('lm response ~ dose + age r2=${fixed(multi['r_squared'])} adj_r2=${fixed(multi['adj_r_squared'])} '
      'F=${fixed(multi['f_statistic'])} p=${sci(multi['f_p_value'])}');

  bl.close();
  return printed.toString();
}
