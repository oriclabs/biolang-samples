// Ported from javascript/workflows/rnaseq_models.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Differential expression with a batch in the design: negative binomial models
// of the counts (nb_fit) and moderated linear models of their logarithms
// (gene_lm_fit), both for ~ batch + condition.
//
// The two methods see the same 300 genes; 65 of them were simulated with a
// change. Significant means an adjusted p-value below 0.05.

import { BioLang } from '@biolang/react-native';
import { fixed, repo, sci } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const counts = bl.readTsv(repo("data/rnaseq_counts.tsv"));
  const samples = bl.readTsv(repo("data/rnaseq_samples.tsv"));
  const design = bl.modelMatrix(samples, "~ batch + condition", { rows: "sample" });
  print(`genes ${counts.length} samples ${samples.length}`);

  /** A test's table of genes, the smallest p-value first. */
  const genes = (test) => test.results.toRows().sort((a, b) => a.pvalue - b.pvalue);

  // Counts: size factors, dispersions, and a Wald test of the treatment.
  const fit = bl.nbFit(counts, design);
  print(`size factors ${fit.size_factors.map((s) => fixed(s, 4)).join(" ")}`);
  const res = genes(bl.nbTest(fit, "conditiontreated"));
  const hits = res.filter((r) => r.padj < 0.05);
  const up = hits.filter((r) => r.log2fc > 0);
  print(`negative binomial: up ${up.length} down ${hits.length - up.length}`);
  print("gene log2fc se");
  for (const r of res.slice(0, 8)) print(`${r.gene} ${fixed(r.log2fc, 2)} ${fixed(r.se, 2)}`);

  // Variance-stabilised counts, on a log2 scale, for plots and clustering.
  const top = res[0].gene;
  const stable = bl.vst(fit);
  const values = stable.row(stable.rowNames.indexOf(top));
  const mean = (condition) => bl.mean([...values].filter((_, i) => samples.column("condition")[i] === condition));
  print(`${top} stabilised: control ${fixed(mean("control"), 1)} treated ${fixed(mean("treated"), 1)}`);

  // Logarithms of counts per million: a linear model for each gene, with the
  // variances drawn towards a common value.
  const names = samples.column("sample");
  const totals = Object.fromEntries(names.map((s) => [s, bl.sum(counts.column(s))]));
  const logcpm = bl.table(counts.toRows().map((r) => ({
    gene: r.gene,
    ...Object.fromEntries(names.map((s) => [s, Math.log2((r[s] / totals[s]) * 1e6 + 1)])),
  })));
  const linear = bl.geneLmFit(logcpm, design);
  print(`linear model: prior variance ${fixed(linear.prior_variance, 4)} `
    + `with ${fixed(linear.prior_df, 3)} degrees of freedom`);
  const moderated = genes(bl.geneLmTest(linear, "conditiontreated"));
  const found = moderated.filter((r) => r.padj < 0.05).map((r) => r.gene);
  const counted = new Set(hits.map((r) => r.gene));
  print(`significant ${found.length}, also by the count model ${found.filter((g) => counted.has(g)).length}`);
  print("gene log2fc t padj");
  for (const r of moderated.slice(0, 5)) {
    print(`${r.gene} ${fixed(r.log2fc, 4)} ${fixed(r.stat, 3)} ${sci(r.padj)}`);
  }
  const batch = genes(bl.geneLmTest(linear, "batchb"));
  print(`genes that differ between the batches ${batch.filter((r) => r.padj < 0.05).length}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
