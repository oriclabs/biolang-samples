// Where does a chromosome's copy number change? Log2 ratios of tumour to
// normal, cut into segments by circular binary segmentation.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const ratios = bl.readText("data/log2_ratios.txt").trim().split("\n").map(Number);
console.log(`${ratios.length} bins`);
const segments = bl.cbsSegment(ratios);
for (const s of bl.cnCall(segments, 2).toRows()) { // people have two copies of a chromosome
  console.log(`bins ${s.start + 1} to ${s.end}: mean ${fixed(s.mean_ratio, 3)}, copies ${s.copy_number}`);
}
