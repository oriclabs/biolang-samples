// Repeated measurements: 24 patients seen five times, on a drug or a placebo.
// Each patient has a level and a trend of their own, which a mixed model
// separates from what the drug does.

import 'package:biolang_samples/samples.dart';

/// Prints the formula, and each term with its standard error.
void show(Map<String, Object?> fit, int digits) {
  print(fit['formula']);
  final terms = fit['terms'] as List;
  final coefficients = fit['coefficients'] as List, errors = fit['standard_errors'] as List;
  for (var i = 0; i < terms.length; i++) {
    print('${terms[i]} ${fixed(coefficients[i], digits)} se ${fixed(errors[i], digits)}');
  }
}

void main() {
  final bl = openSession();
  final visits = bl.readTsv(repo('data/clinic_visits.tsv'));

  // A number: the score, with a level and a slope for each patient.
  final score = bl.lmer('score ~ arm * visit + (visit | patient)', visits);
  show(score, 3);
  for (final v in (score['variance_components'] as BlTable).toRecords()) {
    final name = v['effect'] == '' ? v['group'] : v['effect'];
    print('spread of $name ${fixed(v['sd'], 3)}');
  }
  print('REML log-likelihood ${fixed(score['log_likelihood'], 3)}');

  // Yes or no: whether the patient responded.
  final response = bl.glmer('responded ~ arm * visit + (1 | patient)', visits, 'binomial');
  show(response, 2);
  print('AIC ${fixed(response['aic'], 2)}');

  // A count: relapses since the visit before.
  final relapses = bl.glmer('relapses ~ arm + (1 | patient)', visits, 'poisson');
  show(relapses, 2);
  print('AIC ${fixed(relapses['aic'], 2)}');

  bl.close();
}
