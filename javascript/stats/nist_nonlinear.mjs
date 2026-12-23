// Nonlinear regression of NIST's Misra1a: fits y = b1 * (1 - exp(-b2 * x)) from
// the two starting points NIST gives, one far from the answer and one near it.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/misra1a/

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();
const data = bl.readCsv("data/nist_misra1a.csv");
const x = bl.col(data, "x");
const y = bl.col(data, "y");
const model = (x, b) => b[0] * (1 - Math.exp(-b[1] * x));

for (const start of [[500, 0.0001], [250, 0.0005]]) {
  const fit = bl.nls(x, y, model, start);
  console.log(`start ${start[0]} ${fixed(start[1], 4)}`);
  console.log(`b1 ${fixed(fit.params[0], 4)} NIST 238.94212918`);
  console.log(`b2 ${fixed(fit.params[1], 10)} NIST 0.00055015643181`);
  console.log(`b1 error ${fixed(fit.std_errors[0], 6)} NIST 2.7070075241`);
  console.log(`b2 error ${fixed(fit.std_errors[1], 12)} NIST 0.0000072668688436`);
  console.log(`sum of squares ${fixed(fit.rss, 8)} NIST 0.12455138894`);
}
bl.dispose();
