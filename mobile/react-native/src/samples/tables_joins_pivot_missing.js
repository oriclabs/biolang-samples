// Ported from javascript/tables/joins_pivot_missing.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Joins, reshaping and missing values on two small tables: expression in
// long form (one row per gene and sample, one value missing, one row absent)
// and a gene annotation. A missing value is null in JavaScript and nil in
// BioLang; it prints as NA.

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const list = (xs) => `[${xs.join(", ")}]`;
  const na = (x) => (x === null ? "NA" : `${x}`);
  const na1 = (x) => (x === null ? "NA" : fixed(x, 1));

  const expr = bl.table([
    { gene: "TP53", sample: "S1", tpm: 12.5 },
    { gene: "TP53", sample: "S2", tpm: null },
    { gene: "MYC", sample: "S1", tpm: 30.1 },
    { gene: "MYC", sample: "S2", tpm: 28.4 },
    { gene: "EGFR", sample: "S1", tpm: 7.2 },
  ]);
  const annotation = bl.table([
    { gene: "TP53", chrom: "chr17" },
    { gene: "MYC", chrom: "chr8" },
    { gene: "KRAS", chrom: "chr12" },
  ]);

  // Joins match rows on the key column; sort the result to print it.
  print("inner_join on gene");
  for (const r of bl.arrange(bl.innerJoin(expr, annotation, "gene"), "gene", "sample").toRows()) {
    print(`${r.gene} ${r.sample} ${na1(r.tpm)} ${r.chrom}`);
  }
  print("left_join on gene");
  for (const r of bl.arrange(bl.leftJoin(expr, annotation, "gene"), "gene", "sample").toRows()) {
    print(`${r.gene} ${r.sample} ${na1(r.tpm)} ${na(r.chrom)}`);
  }
  print("anti_join: annotated genes with no expression rows");
  for (const r of bl.antiJoin(annotation, expr, "gene").toRows()) print(`${r.gene} ${r.chrom}`);

  // Long to wide: one column per sample. EGFR has no S2 row, so it gets NA.
  const wide = bl.arrange(bl.pivotWider(expr, "sample", "tpm"), "gene");
  print(`pivot_wider sample/tpm: columns ${list(bl.colnames(wide))}`);
  for (const r of wide.toRows()) print(`${r.gene} ${na1(r.S1)} ${na1(r.S2)}`);

  // Wide back to long: every gene now has a row for every sample.
  const long = bl.arrange(bl.pivotLonger(wide, ["S1", "S2"], "sample", "tpm"), "gene", "sample");
  print(`pivot_longer S1, S2: rows ${bl.nrow(long)}`);
  for (const r of long.toRows()) print(`${r.gene} ${r.sample} ${na1(r.tpm)}`);

  // Missing values: count them, drop the rows that have them, or fill them.
  const nMissing = bl.col(long, "tpm").filter((x) => x === null).length;
  print(`missing tpm ${nMissing} of ${bl.nrow(long)}`);
  print(`mean tpm without missing ${fixed(bl.colMean(long, "tpm"), 4)}`);
  print(`drop_null rows ${bl.nrow(bl.dropNull(long))}`);
  const filled = bl.fillNull(long, 0.0);
  const filledTpm = bl.col(filled, "tpm");
  print(`fill_null 0: sum tpm ${fixed(bl.sum(filledTpm), 4)} missing ${filledTpm.filter((x) => x === null).length}`);

  // distinct keeps the first row of each gene; count_by counts rows per gene
  // as a list of {key, count} records, most frequent first.
  print(`distinct genes ${bl.nrow(bl.distinct(expr, "gene"))}`);
  print("rows per gene");
  const perGene = bl.countBy(expr, "gene").sort((a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0));
  for (const r of perGene) print(`${r.key} ${r.count}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
