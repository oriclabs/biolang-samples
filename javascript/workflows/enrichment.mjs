// Over-representation analysis: is each gene set over-represented in the
// query genes, against a background of every gene that could have been picked?
// p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
// then Benjamini-Hochberg across all sets, those with no overlap included.

import { BioLang } from "biolang";
import { sci } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const background = bl.readLines("data/ora_background.txt");
const query = bl.readLines("data/ora_query.txt");
const sets = bl.readGmt("data/ora_sets.gmt"); // a Map: term -> array of genes

const results = bl.enrich(query, sets, background.length).toRows();
results.sort((a, b) => a.fdr - b.fdr || (a.term < b.term ? -1 : 1));

console.log(`background ${background.length} query ${query.length} sets ${sets.size}`);
console.log("term size overlap pvalue padj");
for (const r of results) {
  console.log(`${r.term} ${sets.get(r.term).length} ${r.overlap} ${sci(r.p_value)} ${sci(r.fdr)}`);
}
