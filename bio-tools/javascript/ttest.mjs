// Do two groups of measurements differ? Welch's t-test.
import { BioLang } from "biolang";

const bl = await BioLang.create();
const control = [5.1, 4.9, 5.6, 5.3, 5.0];
const treated = [6.2, 6.8, 6.5, 5.9, 6.4];
const result = bl.ttest(control, treated);

console.log(`mean of control: ${bl.mean(control).toFixed(2)}`);
console.log(`mean of treated: ${bl.mean(treated).toFixed(2)}`);
console.log(`t = ${result.statistic.toFixed(3)}, df = ${result.df.toFixed(2)}, p = ${result.p_value.toFixed(5)}`);
