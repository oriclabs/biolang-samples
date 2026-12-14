// How long did leukaemia stay away? Weeks in remission of 42 children, half on
// 6-mercaptopurine and half on a placebo (Freireich et al. 1963, Blood 21:699).
// An event of 0 means that the child was still in remission when last seen.

import { BioLang } from "biolang";
import { fixed, sci } from "../lib/format.mjs";

const bl = await BioLang.create();

const drugWeeks = [6, 6, 6, 6, 7, 9, 10, 10, 11, 13, 16, 17, 19, 20, 22, 23, 25, 32, 32, 34, 35];
const drugEvents = [1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0];
const placeboWeeks = [1, 1, 2, 2, 3, 4, 4, 5, 5, 8, 8, 8, 8, 11, 11, 12, 12, 15, 17, 22, 23];
const placeboEvents = placeboWeeks.map(() => 1);

// The share still in remission after each relapse on the drug.
const k = bl.kaplanMeier(drugWeeks, drugEvents);
k.times.forEach((week, i) => console.log(`week ${week}: ${fixed(k.survival[i], 4)} of ${k.at_risk[i]}`));

// Are the two curves the same?
const test = bl.logRankTest(drugWeeks, drugEvents, placeboWeeks, placeboEvents);
console.log(`log-rank chi2=${fixed(test.chi2, 4)} p=${sci(test.p_value)}`);

// By how much does the drug lower the risk? Many relapses fall in the same
// week, so how ties are treated matters.
const weeks = [...drugWeeks, ...placeboWeeks];
const events = [...drugEvents, ...placeboEvents];
const onDrug = [...drugWeeks.map(() => 1), ...placeboWeeks.map(() => 0)];
for (const ties of ["efron", "breslow"]) {
  const cox = bl.coxPh(weeks, events, onDrug, { ties });
  // One answer per thing compared, and here there is one: the drug.
  console.log(`${ties} hazard ratio ${fixed(cox.hazard_ratios[0], 4)} `
    + `(${fixed(cox.hazard_ratio_lower[0], 4)} to ${fixed(cox.hazard_ratio_upper[0], 4)}) `
    + `p=${sci(cox.pvalues[0])} concordance ${fixed(cox.concordance, 4)}`);
}
