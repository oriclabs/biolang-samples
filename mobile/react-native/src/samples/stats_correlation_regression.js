// Ported from javascript/stats/correlation_regression.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Correlation and linear regression on ten samples: response against dose,
// with patient age as a second predictor. Pearson's p-value is the usual t
// test on n - 2 degrees of freedom; Spearman's and Kendall's p-values are the
// large-sample approximations (R cor.test exact = FALSE, scipy's defaults /
// method="asymptotic"), so all versions use the same ones.

import { BioLang } from '@biolang/react-native';
import { fixed, sci } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const dose = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0];
  const age = [34.0, 51.0, 29.0, 62.0, 45.0, 38.0, 57.0, 41.0, 66.0, 49.0];
  const response = [2.3, 3.1, 3.0, 4.6, 4.4, 4.9, 6.2, 5.8, 7.4, 6.9];
  const n = dose.length;

  // cor() gives the coefficient; its test statistic is r * sqrt((n - 2) / (1 - r^2)).
  const r = bl.cor(dose, response);
  const t = r * Math.sqrt((n - 2) / (1 - r * r));
  const pPearson = 2 * bl.pt(-Math.abs(t), n - 2);
  print(`pearson r=${fixed(r, 4)} t=${fixed(t, 4)} p=${sci(pPearson)}`);

  const rho = bl.spearman(dose, response);
  print(`spearman rho=${fixed(rho.coefficient, 4)} p=${sci(rho.p_value)}`);
  const tau = bl.kendall(dose, response);
  print(`kendall tau=${fixed(tau.coefficient, 4)} p=${sci(tau.p_value)}`);
  print(`pearson age r=${fixed(bl.cor(age, response), 4)}`);

  // Simple linear regression: lm(x, y).
  const fit = bl.lm(dose, response);
  print(`lm response ~ dose slope=${fixed(fit.slope, 4)} intercept=${fixed(fit.intercept, 4)} r2=${fixed(fit.r_squared, 4)} se_slope=${fixed(fit.std_error, 4)} p_slope=${sci(fit.p_value)}`);

  // Multiple regression: a formula over a table, coefficients in formula order.
  // table() turns an object of equal-length arrays into a table, one column each.
  const samples = bl.table({ dose, age, response });
  const multi = bl.lm("response ~ dose + age", samples);
  ["(Intercept)", "dose", "age"].forEach((term, i) => {
    print(`lm response ~ dose + age ${term} estimate=${fixed(multi.coefficients[i], 4)} se=${fixed(multi.std_errors[i], 4)} p=${sci(multi.p_values[i])}`);
  });
  print(`lm response ~ dose + age r2=${fixed(multi.r_squared, 4)} adj_r2=${fixed(multi.adj_r_squared, 4)} F=${fixed(multi.f_statistic, 4)} p=${sci(multi.f_p_value)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
