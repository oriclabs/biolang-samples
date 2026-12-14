// Repeated measurements: 24 patients seen five times, on a drug or a placebo.
// Each patient has a level and a trend of their own, which a mixed model
// separates from what the drug does.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const visits = bl.readTsv("data/clinic_visits.tsv");

function show(fit, digits) {
  console.log(fit.formula);
  fit.terms.forEach((term, i) => {
    console.log(`${term} ${fixed(fit.coefficients[i], digits)} se ${fixed(fit.standard_errors[i], digits)}`);
  });
}

// A number: the score, with a level and a slope for each patient.
const score = bl.lmer("score ~ arm * visit + (visit | patient)", visits);
show(score, 3);
for (const v of score.variance_components.toRows()) {
  console.log(`spread of ${v.effect || v.group} ${fixed(v.sd, 3)}`);
}
console.log(`REML log-likelihood ${fixed(score.log_likelihood, 3)}`);

// Yes or no: whether the patient responded.
const response = bl.glmer("responded ~ arm * visit + (1 | patient)", visits, "binomial");
show(response, 2);
console.log(`AIC ${fixed(response.aic, 2)}`);

// A count: relapses since the visit before.
const relapses = bl.glmer("relapses ~ arm + (1 | patient)", visits, "poisson");
show(relapses, 2);
console.log(`AIC ${fixed(relapses.aic, 2)}`);
