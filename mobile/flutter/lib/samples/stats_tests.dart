// Ported from dart/bin/stats/tests.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Hypothesis tests on small samples, with the variant of each stated:
// - t tests: Welch (unequal variances, the default) and Student (pooled);
//   paired t on before/after pairs.
// - Mann-Whitney rank-sum: normal approximation with tie correction and
//   continuity correction on tied data, and the exact test on untied data.
//   U is the statistic of the first group (R's W).
// - Wilcoxon signed-rank on the pairs: exact (no ties, no zero differences).
// - Chi-square: goodness of fit, and independence on a 2x2 table with and
//   without Yates' continuity correction, and on a 2x3 table (no correction).
// - Fisher's exact test, two-sided, with the sample odds ratio ad/bc and the
//   conditional maximum-likelihood one (R's estimate).
// - p-value adjustment (Bonferroni, Holm, Benjamini-Hochberg) and some
//   distribution functions (lower tail).

import '../support.dart';

var printed = StringBuffer();

Map<String, Object?> rec(Object? value) => value as Map<String, Object?>;

String sciList(Object? xs) => '[${(xs as List).map(sci).join(', ')}]';

String run() {
  printed = StringBuffer();
  final bl = openSession();

  const control = [5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2];
  const treated = [6.2, 6.8, 7.1, 6.9, 7.4, 6.0];
  const before = [12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7];
  const after = [11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1];
  const low = [1.8, 2.4, 3.1, 2.9, 2.2];
  const high = [3.5, 2.7, 4.2, 3.9, 4.8, 3.3];

  final welch = rec(bl.ttest(control, treated));
  printed.writeln('welch_t t=${fixed(welch['statistic'])} df=${fixed(welch['df'])} p=${sci(welch['p_value'])}');
  final student = rec(bl.ttest(control, treated, {'variance': 'pooled'}));
  printed.writeln('student_t t=${fixed(student['statistic'])} df=${fixed(student['df'])} p=${sci(student['p_value'])}');
  final paired = rec(bl.ttestPaired(before, after));
  printed.writeln('paired_t t=${fixed(paired['statistic'])} df=${fixed(paired['df'])} p=${sci(paired['p_value'])}');

  final mwNormal = rec(bl.wilcoxon(control, treated, {'method': 'normal', 'continuity': true}));
  printed.writeln('mann_whitney normal+continuity U=${fixed(mwNormal['u_statistic'], 1)} p=${sci(mwNormal['p_value'])}');
  final mwExact = rec(bl.wilcoxon(low, high, {'method': 'exact'}));
  printed.writeln('mann_whitney exact U=${fixed(mwExact['u_statistic'], 1)} p=${sci(mwExact['p_value'])}');
  final signedRank = rec(bl.wilcoxonPaired(before, after, {'method': 'exact'}));
  printed.writeln('signed_rank exact V=${fixed(signedRank['v_statistic'], 1)} p=${sci(signedRank['p_value'])}');

  // Goodness of fit: observed counts against expected counts with the same total.
  final gof = rec(bl.chiSquare([18, 55, 27], [25, 50, 25]));
  printed.writeln('chi_square_gof chi2=${fixed(gof['chi2'])} df=${gof['df']} p=${sci(gof['p_value'])}');
  // Rows: mutation yes / no; columns: responder yes / no.
  const table2 = [
    [12, 5],
    [7, 15],
  ];
  final yates = rec(bl.chiSquareContingency(table2));
  printed.writeln('chi_square_2x2 yates chi2=${fixed(yates['chi2'])} df=${yates['df']} p=${sci(yates['p_value'])}');
  final plain = rec(bl.chiSquareContingency(table2, {'correct': false}));
  printed.writeln('chi_square_2x2 no_correction chi2=${fixed(plain['chi2'])} df=${plain['df']} p=${sci(plain['p_value'])}');
  final wide = rec(bl.chiSquareContingency([
    [12, 5, 9],
    [7, 15, 4],
  ]));
  printed.writeln('chi_square_2x3 chi2=${fixed(wide['chi2'])} df=${wide['df']} p=${sci(wide['p_value'])}');

  final fisher = rec(bl.fisherExact(12, 5, 7, 15));
  printed.writeln('fisher_exact p=${sci(fisher['p_value'])} sample_or=${fixed(fisher['odds_ratio'])} '
      'conditional_or=${fixed(fisher['conditional_odds_ratio'])}');

  // Adjusted p-values keep the input order.
  const pvalues = [0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205];
  printed.writeln('p_adjust bonferroni ${sciList(bl.pAdjust(pvalues, 'bonferroni'))}');
  printed.writeln('p_adjust holm ${sciList(bl.pAdjust(pvalues, 'holm'))}');
  printed.writeln('p_adjust BH ${sciList(bl.pAdjust(pvalues, 'BH'))}');

  printed.writeln('pnorm(1.5) ${fixed(bl.pnorm(1.5))} qnorm(0.975) ${fixed(bl.qnorm(0.975))}');
  printed.writeln('pt(2.1, 9) ${fixed(bl.pt(2.1, 9))} qt(0.975, 9) ${fixed(bl.qt(0.975, 9))}');
  printed.writeln('pchisq(5.2, 2) ${fixed(bl.pchisq(5.2, 2))} qchisq(0.95, 3) ${fixed(bl.qchisq(0.95, 3))}');
  printed.writeln('pbinom(3, 10, 0.2) ${fixed(bl.pbinom(3, 10, 0.2))} dbinom(3, 10, 0.2) ${fixed(bl.dbinom(3, 10, 0.2))}');
  printed.writeln('ppois(2, 4.5) ${fixed(bl.ppois(2, 4.5))} pf(3.1, 2, 12) ${fixed(bl.pf(3.1, 2, 12))}');

  bl.close();
  return printed.toString();
}
