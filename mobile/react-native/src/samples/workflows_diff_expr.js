// Ported from javascript/workflows/diff_expr.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Differential expression, gene by gene: counts per million, then a Welch
// t-test per gene with Benjamini-Hochberg adjustment (diff_expr).
// log2 fold change = log2((mean treated CPM + 1) / (mean control CPM + 1)).

import { BioLang } from '@biolang/react-native';
import { fixed, repo, sci } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const counts = bl.readTsv(repo("data/de_counts.tsv"));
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

  print("gene log2fc pvalue padj");
  for (const r of results) print(`${r.gene} ${fixed(r.log2fc, 4)} ${sci(r.pvalue)} ${sci(r.padj)}`);
  const hits = results.filter((r) => r.padj < 0.05).map((r) => r.gene);
  print(`significant at padj < 0.05: ${hits.length} [${hits.join(", ")}]`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
