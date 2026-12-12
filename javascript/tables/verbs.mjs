// The table verbs on a small gene table: filter, mutate, group_by +
// summarize, arrange / sort_by and select. Each verb takes a table and
// returns a new one, so they chain with |>.
//
// The table starts as an array of JavaScript objects. A JavaScript function
// can stand for the function a verb takes: filter, mutate and sort_by call it
// with a row, summarize with a group's key and its rows. Tables come back as
// BioTableValue; toRows() gives objects. The same verbs as one BioLang
// pipeline are in core/biolang_code.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();
const list = (xs) => `[${xs.join(", ")}]`;

const genes = bl.table([
  { gene: "TP53", tissue: "tumor", count: 120, length_kb: 2.5 },
  { gene: "MYC", tissue: "normal", count: 45, length_kb: 1.5 },
  { gene: "EGFR", tissue: "tumor", count: 300, length_kb: 4.0 },
  { gene: "KRAS", tissue: "normal", count: 80, length_kb: 1.2 },
  { gene: "BRCA1", tissue: "tumor", count: 15, length_kb: 7.1 },
]);
console.log(`rows ${bl.nrow(genes)} columns ${list(bl.colnames(genes))}`);

// filter keeps the rows the function accepts; mutate adds a computed column.
const expressed = bl.mutate(bl.filter(genes, (r) => r.count > 50), "per_kb", (r) => r.count / r.length_kb);
console.log("filter count > 50, mutate per_kb = count / length_kb");
for (const r of expressed.toRows()) console.log(`${r.gene} ${r.tissue} ${r.count} ${fixed(r.per_kb, 4)}`);

// group_by makes one group per tissue; summarize turns each into one row.
// Groups come back keyed by tissue, so sort them before printing.
const byTissue = bl.arrange(bl.summarize(bl.groupBy(genes, "tissue"), (tissue, rows) => ({
  tissue,
  n_genes: rows.toRows().length,
  total_count: rows.toRows().reduce((sum, r) => sum + r.count, 0),
  mean_length_kb: rows.toRows().reduce((sum, r) => sum + r.length_kb, 0) / rows.toRows().length,
})), "tissue");
console.log("group_by tissue, summarize");
for (const r of byTissue.toRows()) console.log(`${r.tissue} ${r.n_genes} ${r.total_count} ${fixed(r.mean_length_kb, 4)}`);

// arrange sorts by columns; a leading - sorts that column descending.
console.log("arrange by tissue, then count descending");
for (const r of bl.arrange(genes, "tissue", "-count").toRows()) console.log(`${r.tissue} ${r.gene} ${r.count}`);

// sort_by sorts by a key computed from each row; select keeps columns.
const shortest = bl.select(bl.sortBy(genes, (r) => r.length_kb), "gene", "length_kb");
console.log(`sort_by length_kb, select gene and length_kb: columns ${list(bl.colnames(shortest))}`);
for (const r of shortest.toRows()) console.log(`${r.gene} ${fixed(r.length_kb, 1)}`);
