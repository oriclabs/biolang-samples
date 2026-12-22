// Ported from javascript/stats/descriptive.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Descriptive statistics of one sample of log2 expression values.
// Definitions shared by all versions: variance and sd divide by n - 1;
// quantiles interpolate linearly between order statistics (R type 7, numpy
// "linear"); mad is scaled by 1.4826; the trimmed mean drops 10% from each
// end; skewness and excess kurtosis are the bias-adjusted type 2 estimators
// (SAS / SPSS, scipy bias=False).

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // A plain JavaScript array is a BioLang list of numbers.
  const x = [7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95];

  print(`n ${bl.len(x)}`);
  print(`mean ${fixed(bl.mean(x), 4)}`);
  print(`median ${fixed(bl.median(x), 4)}`);
  print(`sd ${fixed(bl.stdev(x), 4)}`);
  print(`variance ${fixed(bl.variance(x), 4)}`);
  print(`min ${fixed(bl.min(x), 4)} max ${fixed(bl.max(x), 4)}`);
  for (const q of [0.1, 0.25, 0.75, 0.9]) {
    print(`quantile ${fixed(q, 2)} ${fixed(bl.quantile(x, q), 4)}`);
  }
  print(`iqr ${fixed(bl.iqr(x), 4)}`);
  print(`mad ${fixed(bl.mad(x), 4)}`);
  print(`trimmed_mean 0.1 ${fixed(bl.trimmedMean(x, 0.1), 4)}`);
  print(`skewness ${fixed(bl.skewness(x), 4)}`);
  print(`kurtosis ${fixed(bl.kurtosis(x), 4)}`);

  // summary() collects the usual numbers in one object.
  const s = bl.summary(x);
  print(`summary count ${s.count} min ${fixed(s.min, 4)} median ${fixed(s.median, 4)} mean ${fixed(s.mean, 4)} max ${fixed(s.max, 4)} sd ${fixed(s.sd, 4)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
