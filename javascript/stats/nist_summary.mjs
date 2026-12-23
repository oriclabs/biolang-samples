// Mean and standard deviation of NIST's NumAcc4: 1001 numbers near ten million
// that differ only in the first decimal. NIST certifies the exact answers.
// Each line ends with NIST's certified value. https://conformance.biolang.dev/1.9.2/nist/numacc4/

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();
const y = bl.col(bl.readCsv("data/nist_numacc4.csv"), "y");

console.log(`values ${y.length}`);
console.log(`mean ${fixed(bl.mean(y), 4)} NIST 10000000.2`);
console.log(`standard deviation ${fixed(bl.stdev(y), 8)} NIST 0.1`);
bl.dispose();
