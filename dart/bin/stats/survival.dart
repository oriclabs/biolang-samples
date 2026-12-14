// How long did leukaemia stay away? Weeks in remission of 42 children, half on
// 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
// An event of 0 means that the child was still in remission when last seen.

import 'package:biolang_samples/samples.dart';

void main() {
  const drugWeeks = [6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35];
  const drugEvents = [1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0];
  const placeboWeeks = [1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23];
  final placeboEvents = [for (final _ in placeboWeeks) 1];

  final bl = openSession();

  // The share still in remission after each relapse on the drug.
  final k = bl.kaplanMeier(drugWeeks, drugEvents) as Map;
  for (var i = 0; i < k['times'].length; i++) {
    print('week ${fixed(k['times'][i], 0)}: ${fixed(k['survival'][i])} of ${k['at_risk'][i]}');
  }

  // Are the two curves the same?
  final test = bl.logRankTest(drugWeeks, drugEvents, placeboWeeks, placeboEvents);
  print('log-rank chi2=${fixed(test['chi2'])} p=${sci(test['p_value'])}');

  // By how much does the drug lower the risk? Many relapses fall in the same
  // week, so how ties are treated matters.
  final weeks = [...drugWeeks, ...placeboWeeks];
  final events = [...drugEvents, ...placeboEvents];
  final onDrug = [for (final _ in drugWeeks) 1, for (final _ in placeboWeeks) 0];
  for (final ties in ['efron', 'breslow']) {
    final cox = bl.coxPh(weeks, events, onDrug, {'ties': ties});
    Object? first(String field) => (cox[field] as List).first;
    print('$ties hazard ratio ${fixed(first('hazard_ratios'))} '
        '(${fixed(first('hazard_ratio_lower'))} to ${fixed(first('hazard_ratio_upper'))}) '
        'p=${sci(first('pvalues'))} concordance ${fixed(cox['concordance'])}');
  }

  bl.close();
}
