// Ported from javascript/tables/verbs.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// The table verbs on a small gene table: filter, mutate, group_by +
// summarize, arrange / sort_by and select. Each verb takes a table and
// returns a new one, so they chain with |>.
//
// The table starts as an array of JavaScript objects. Verbs that take no
// lambda are called directly (bl.arrange, bl.select); a pipeline with
// lambdas is BioLang code, so it runs with evalValue on a variable set
// with setValue. Tables come back as BioTableValue; toRows() gives objects.

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  const print = (line) => printed.push(line);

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
  bl.setValue("genes", genes);

  // filter keeps the rows the lambda accepts; mutate adds a computed column.
  const expressed = bl.evalValue(`
    genes
      |> filter(|r| r.count > 50)
      |> mutate("per_kb", |r| r.count / r.length_kb)
  `);
  print("filter count > 50, mutate per_kb = count / length_kb");
  for (const r of expressed.toRows()) print(`${r.gene} ${r.tissue} ${r.count} ${fixed(r.per_kb, 4)}`);

  // group_by makes one group per tissue; summarize turns each into one row.
  // Groups come back keyed by tissue, so sort them before printing.
  const byTissue = bl.evalValue(`
    genes
      |> group_by("tissue")
      |> summarize(|tissue, rows| {
          tissue: tissue,
          n_genes: nrow(rows),
          total_count: sum(col(rows, "count")),
          mean_length_kb: mean(col(rows, "length_kb")),
      })
      |> arrange("tissue")
  `);
  print("group_by tissue, summarize");
  for (const r of byTissue.toRows()) print(`${r.tissue} ${r.n_genes} ${r.total_count} ${fixed(r.mean_length_kb, 4)}`);

  // arrange sorts by columns; a leading - sorts that column descending.
  print("arrange by tissue, then count descending");
  for (const r of bl.arrange(genes, "tissue", "-count").toRows()) print(`${r.tissue} ${r.gene} ${r.count}`);

  // sort_by sorts by a key computed from each row; select keeps columns.
  const shortest = bl.select(bl.evalValue("genes |> sort_by(|r| r.length_kb)"), "gene", "length_kb");
  print(`sort_by length_kb, select gene and length_kb: columns ${list(bl.colnames(shortest))}`);
  for (const r of shortest.toRows()) print(`${r.gene} ${fixed(r.length_kb, 1)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
