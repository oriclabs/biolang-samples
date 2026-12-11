// Differential expression, gene by gene: counts per million, then a Welch
// t-test per gene with Benjamini-Hochberg adjustment (diff_expr).
// log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).

import { BioLang } from "biolang";
import { fixed, sci } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

// read_tsv() fails in the WebAssembly build ("operation not supported on this
// platform"); read_csv() reads the same file, taking the tab separator as an option.
const counts = bl.readCsv("data/de_counts.tsv", { sep: "\t" });
const samples = bl.columns(counts).filter((c) => c !== "gene");

// Counts per million, computed in JavaScript on the rows: each count over its
// sample's total, times one million.
const totals = Object.fromEntries(samples.map((s) => [s, bl.sum(bl.col(counts, s))]));
const cpm = bl.table(counts.toRows().map((r) => {
  const row = { gene: r.gene };
  for (const s of samples) row[s] = (r[s] / totals[s]) * 1000000.0;
  return row;
}));

// Groups: 0 = control, 1 = treated, one label per sample column.
const groups = samples.map((s) => (s.startsWith("treat") ? 1 : 0));
// Sorted by adjusted p-value, then gene.
const results = bl.diffExpr(cpm, groups).toRows()
  .sort((a, b) => a.padj - b.padj || (a.gene < b.gene ? -1 : a.gene > b.gene ? 1 : 0));

console.log("gene log2fc pvalue padj");
for (const r of results) console.log(`${r.gene} ${fixed(r.log2fc, 4)} ${sci(r.pvalue)} ${sci(r.padj)}`);
const hits = results.filter((r) => r.padj < 0.05).map((r) => r.gene);
console.log(`significant at padj < 0.05: ${hits.length} [${hits.join(", ")}]`);
