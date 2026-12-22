// Ported from javascript/tables/verbs.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// The table verbs on a small gene table: filter, mutate, group_by +
// summarize, arrange / sort_by and select. Each verb takes a table and
// returns a new one, so they chain with |>.
//
// The table starts as an array of JavaScript objects. Tables come back as
// BioTableValue; toRows() gives objects. group_by, arrange and select are SDK
// methods. filter, mutate and summarize take a BioLang function, which a
// JavaScript function is not here, so those steps are plain JavaScript; the
// same verbs as one BioLang pipeline are in core/biolang_code.

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const list = (xs) => `[${xs.join(", ")}]`;

  const genes = bl.table([
    { gene: "TP53", tissue: "tumor", count: 120, length_kb: 2.5 },
    { gene: "MYC", tissue: "normal", count: 45, length_kb: 1.5 },
    { gene: "EGFR", tissue: "tumor", count: 300, length_kb: 4.0 },
    { gene: "KRAS", tissue: "normal", count: 80, length_kb: 1.2 },
    { gene: "BRCA1", tissue: "tumor", count: 15, length_kb: 7.1 },
  ]);
  print(`rows ${bl.nrow(genes)} columns ${list(bl.colnames(genes))}`);

  // filter and mutate: the genes with count > 50, and a computed column.
  const expressed = genes.toRows().filter((r) => r.count > 50)
    .map((r) => ({ ...r, per_kb: r.count / r.length_kb }));
  print("filter count > 50, mutate per_kb = count / length_kb");
  for (const r of expressed) print(`${r.gene} ${r.tissue} ${r.count} ${fixed(r.per_kb, 4)}`);

  // group_by gives a Map from tissue to that tissue's rows; one line per group
  // is the summarize step.
  const groups = bl.groupBy(genes, "tissue");
  print("group_by tissue, summarize");
  for (const tissue of [...groups.keys()].sort()) {
    const rows = groups.get(tissue);
    print(`${tissue} ${bl.nrow(rows)} ${bl.sum(bl.col(rows, "count"))} ${fixed(bl.mean(bl.col(rows, "length_kb")), 4)}`);
  }

  // arrange sorts by columns; a leading - sorts that column descending.
  print("arrange by tissue, then count descending");
  for (const r of bl.arrange(genes, "tissue", "-count").toRows()) print(`${r.tissue} ${r.gene} ${r.count}`);

  // Sorting by one column is arrange again; select keeps columns.
  const shortest = bl.select(bl.arrange(genes, "length_kb"), "gene", "length_kb");
  print(`sort_by length_kb, select gene and length_kb: columns ${list(bl.colnames(shortest))}`);
  for (const r of shortest.toRows()) print(`${r.gene} ${fixed(r.length_kb, 1)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
