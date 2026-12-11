// Descriptive statistics of one sample of log2 expression values.
// Definitions shared by all versions: variance and sd divide by n - 1;
// quantiles interpolate linearly between order statistics (R type 7, numpy
// "linear"); mad is scaled by 1.4826; the trimmed mean drops 10% from each
// end; skewness and excess kurtosis are the bias-adjusted type 2 estimators
// (SAS / SPSS, scipy bias=False).

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();

// A plain JavaScript array is a BioLang list of numbers.
const x = [7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95];

console.log(`n ${bl.len(x)}`);
console.log(`mean ${fixed(bl.mean(x), 4)}`);
console.log(`median ${fixed(bl.median(x), 4)}`);
console.log(`sd ${fixed(bl.stdev(x), 4)}`);
console.log(`variance ${fixed(bl.variance(x), 4)}`);
console.log(`min ${fixed(bl.min(x), 4)} max ${fixed(bl.max(x), 4)}`);
for (const q of [0.1, 0.25, 0.75, 0.9]) {
  console.log(`quantile ${fixed(q, 2)} ${fixed(bl.quantile(x, q), 4)}`);
}
console.log(`iqr ${fixed(bl.iqr(x), 4)}`);
console.log(`mad ${fixed(bl.mad(x), 4)}`);
console.log(`trimmed_mean 0.1 ${fixed(bl.trimmedMean(x, 0.1), 4)}`);
console.log(`skewness ${fixed(bl.skewness(x), 4)}`);
console.log(`kurtosis ${fixed(bl.kurtosis(x), 4)}`);

// summary() collects the usual numbers in one object.
const s = bl.summary(x);
console.log(`summary count ${s.count} min ${fixed(s.min, 4)} median ${fixed(s.median, 4)} mean ${fixed(s.mean, 4)} max ${fixed(s.max, 4)} sd ${fixed(s.sd, 4)}`);
