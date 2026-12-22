// Ported from javascript/stats/tests.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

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
// Options are passed as a plain object, which BioLang receives as a record.

import { BioLang } from '@biolang/react-native';
import { fixed, sci } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const control = [5.1, 4.9, 5.6, 5.8, 6.0, 5.4, 5.2];
  const treated = [6.2, 6.8, 7.1, 6.9, 7.4, 6.0];
  const before = [12.1, 10.4, 11.8, 13.0, 9.9, 12.6, 11.1, 10.7];
  const after = [11.2, 10.0, 10.6, 12.3, 10.2, 11.5, 10.9, 10.1];
  const low = [1.8, 2.4, 3.1, 2.9, 2.2];
  const high = [3.5, 2.7, 4.2, 3.9, 4.8, 3.3];

  const welch = bl.ttest(control, treated);
  print(`welch_t t=${fixed(welch.statistic, 4)} df=${fixed(welch.df, 4)} p=${sci(welch.p_value)}`);
  const student = bl.ttest(control, treated, { variance: "pooled" });
  print(`student_t t=${fixed(student.statistic, 4)} df=${fixed(student.df, 4)} p=${sci(student.p_value)}`);
  const paired = bl.ttestPaired(before, after);
  print(`paired_t t=${fixed(paired.statistic, 4)} df=${fixed(paired.df, 4)} p=${sci(paired.p_value)}`);

  const mwNormal = bl.wilcoxon(control, treated, { method: "normal", continuity: true });
  print(`mann_whitney normal+continuity U=${fixed(mwNormal.u_statistic, 1)} p=${sci(mwNormal.p_value)}`);
  const mwExact = bl.wilcoxon(low, high, { method: "exact" });
  print(`mann_whitney exact U=${fixed(mwExact.u_statistic, 1)} p=${sci(mwExact.p_value)}`);
  const signedRank = bl.wilcoxonPaired(before, after, { method: "exact" });
  print(`signed_rank exact V=${fixed(signedRank.v_statistic, 1)} p=${sci(signedRank.p_value)}`);

  // Goodness of fit: observed counts against expected counts with the same total.
  const gof = bl.chiSquare([18, 55, 27], [25, 50, 25]);
  print(`chi_square_gof chi2=${fixed(gof.chi2, 4)} df=${gof.df} p=${sci(gof.p_value)}`);
  // Rows: mutation yes / no; columns: responder yes / no.
  const table2 = [[12, 5], [7, 15]];
  const yates = bl.chiSquareContingency(table2);
  print(`chi_square_2x2 yates chi2=${fixed(yates.chi2, 4)} df=${yates.df} p=${sci(yates.p_value)}`);
  const plain = bl.chiSquareContingency(table2, { correct: false });
  print(`chi_square_2x2 no_correction chi2=${fixed(plain.chi2, 4)} df=${plain.df} p=${sci(plain.p_value)}`);
  const wide = bl.chiSquareContingency([[12, 5, 9], [7, 15, 4]]);
  print(`chi_square_2x3 chi2=${fixed(wide.chi2, 4)} df=${wide.df} p=${sci(wide.p_value)}`);

  const fisher = bl.fisherExact(12, 5, 7, 15);
  print(`fisher_exact p=${sci(fisher.p_value)} sample_or=${fixed(fisher.odds_ratio, 4)} conditional_or=${fixed(fisher.conditional_odds_ratio, 4)}`);

  // Adjusted p-values keep the input order.
  const pvalues = [0.001, 0.008, 0.039, 0.041, 0.042, 0.06, 0.074, 0.205];
  const sciList = (ps) => `[${ps.map(sci).join(", ")}]`;
  print(`p_adjust bonferroni ${sciList(bl.pAdjust(pvalues, "bonferroni"))}`);
  print(`p_adjust holm ${sciList(bl.pAdjust(pvalues, "holm"))}`);
  print(`p_adjust BH ${sciList(bl.pAdjust(pvalues, "BH"))}`);

  print(`pnorm(1.5) ${fixed(bl.pnorm(1.5), 4)} qnorm(0.975) ${fixed(bl.qnorm(0.975), 4)}`);
  print(`pt(2.1, 9) ${fixed(bl.pt(2.1, 9), 4)} qt(0.975, 9) ${fixed(bl.qt(0.975, 9), 4)}`);
  print(`pchisq(5.2, 2) ${fixed(bl.pchisq(5.2, 2), 4)} qchisq(0.95, 3) ${fixed(bl.qchisq(0.95, 3), 4)}`);
  print(`pbinom(3, 10, 0.2) ${fixed(bl.pbinom(3, 10, 0.2), 4)} dbinom(3, 10, 0.2) ${fixed(bl.dbinom(3, 10, 0.2), 4)}`);
  print(`ppois(2, 4.5) ${fixed(bl.ppois(2, 4.5), 4)} pf(3.1, 2, 12) ${fixed(bl.pf(3.1, 2, 12), 4)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
