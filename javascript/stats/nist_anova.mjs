// One-way analysis of variance of NIST's SiRstv: the resistance of silicon,
// measured five times on each of five instruments. Do the instruments agree?
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/sirstv/

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();
const data = bl.readCsv("data/nist_sirstv.csv");
const instruments = ["instrument1", "instrument2", "instrument3", "instrument4", "instrument5"];
const result = bl.anova(instruments.map((name) => bl.col(data, name)));

console.log(`degrees of freedom ${result.df_between} and ${result.df_within} NIST 4 and 20`);
console.log(`sum of squares between ${fixed(result.ss_between, 10)} NIST 0.0511462616`);
console.log(`sum of squares within ${fixed(result.ss_within, 10)} NIST 0.21663656`);
console.log(`F ${fixed(result.f_statistic, 8)} NIST 1.18046237440255`);
console.log(`R squared ${fixed(result.eta_squared, 8)} NIST 0.190999039051129`);
// NIST gives no p-value. A large one means the instruments agree.
console.log(`p ${fixed(result.p_value, 4)}`);
bl.dispose();
