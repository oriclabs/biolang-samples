// Descriptive statistics of one sample of log2 expression values.
// Definitions shared by all versions: variance and sd divide by n - 1;
// quantiles interpolate linearly between order statistics (R type 7, numpy
// "linear"); mad is scaled by 1.4826; the trimmed mean drops 10% from each
// end; skewness and excess kurtosis are the bias-adjusted type 2 estimators
// (SAS / SPSS, scipy bias=False).

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  const x = [7.21, 8.05, 6.43, 9.87, 7.66, 8.92, 5.98, 7.34, 10.41, 8.17, 6.89, 7.95];

  print('n ${x.length}');
  print('mean ${fixed(bl.mean(x))}');
  print('median ${fixed(bl.median(x))}');
  print('sd ${fixed(bl.stdev(x))}');
  print('variance ${fixed(bl.variance(x))}');
  print('min ${fixed(bl.min(x))} max ${fixed(bl.max(x))}');
  for (final q in [0.1, 0.25, 0.75, 0.9]) {
    print('quantile ${fixed(q, 2)} ${fixed(bl.quantile(x, q))}');
  }
  print('iqr ${fixed(bl.iqr(x))}');
  print('mad ${fixed(bl.mad(x))}');
  print('trimmed_mean 0.1 ${fixed(bl.trimmedMean(x, 0.1))}');
  print('skewness ${fixed(bl.skewness(x))}');
  print('kurtosis ${fixed(bl.kurtosis(x))}');

  // summary collects the usual numbers in one record.
  final s = bl.summary(x) as Map<String, Object?>;
  print('summary count ${s['count']} min ${fixed(s['min'])} median ${fixed(s['median'])} '
      'mean ${fixed(s['mean'])} max ${fixed(s['max'])} sd ${fixed(s['sd'])}');

  bl.close();
}
