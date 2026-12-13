// The airway study (Himes et al. 2014): which genes does the steroid
// dexamethasone switch on or off in human airway smooth muscle cells? Four cell
// lines, each untreated and treated, so the design is ~ cell + dex.
//
// A negative binomial model of the counts (nb_fit), and a linear model of their
// logarithms for each gene (gene_lm_fit). Significant means an adjusted p-value
// below 0.05.

import { BioLang } from "biolang";
import { fixed, sci } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const sum = (numbers) => numbers.reduce((a, b) => a + b, 0);

/** A table's rows. A table over 1 MB stays in BioLang's memory, and is read 1000 rows at a time. */
function rows(table) {
  if (!table.page) return table.toRows();
  const out = [];
  while (out.length < table.rows) out.push(...table.page({ offset: out.length, limit: 1000 }).toRows());
  return out;
}

const all = rows(bl.readTsv("data/airway_counts.tsv"));
const samples = bl.readTsv("data/airway_samples.tsv");
const names = samples.column("sample");
const design = bl.modelMatrix(samples, "~ cell + dex", { rows: "sample", reference: { dex: "untrt" } });
const reads = (gene) => sum(names.map((s) => gene[s]));
console.log(`genes ${all.length} samples ${names.length} reads ${sum(all.map(reads))}`);

// Genes with hardly any reads say nothing.
const counts = all.filter((gene) => reads(gene) >= 10);
console.log(`genes with at least 10 reads ${counts.length}`);

// The count model. Its size factors say how deeply each sample was sequenced.
const fit = bl.nbFit(bl.table(counts), design);
const factors = [...fit.size_factors];
console.log(`size factors ${factors.map((f) => fixed(f, 4)).join(" ")}`);
const counted = rows(bl.nbTest(fit, "dextrt").results);

// Logarithms of counts per million: a linear model for each gene, with the
// variances drawn towards a common value. The totals are evened out with the
// size factors: a few busy genes can make up a large part of a plain total.
const depth = sum(counts.map(reads)) / names.length;
const logcpm = bl.table(counts.map((gene) => ({
  gene: gene.gene,
  ...Object.fromEntries(names.map((s, i) => [s, Math.log2((gene[s] / (factors[i] * depth)) * 1e6 + 1)])),
})));
const linear = bl.geneLmFit(logcpm, design);
console.log(`linear model: prior variance ${fixed(linear.prior_variance, 4)} `
  + `with ${fixed(linear.prior_df, 3)} degrees of freedom`);
const res = rows(bl.geneLmTest(linear, "dextrt").results).sort((a, b) => a.pvalue - b.pvalue);
const hits = res.filter((r) => r.padj < 0.05);
const up = hits.filter((r) => r.log2fc > 0).length;
console.log(`significant ${hits.length}: up ${up} down ${hits.length - up}`);
console.log("gene log2fc t padj");
for (const r of res.slice(0, 8)) console.log(`${r.gene} ${fixed(r.log2fc, 4)} ${fixed(r.stat, 3)} ${sci(r.padj)}`);

// Genes the paper names as answering to the steroid, by both models.
const named = { DUSP1: "ENSG00000120129", KLF15: "ENSG00000163884", PER1: "ENSG00000179094",
  TSC22D3: "ENSG00000157514", CRISPLD2: "ENSG00000103196" };
const change = (table, gene) => fixed(table.find((r) => r.gene === gene).log2fc, 1);
console.log("gene log2fc by the linear model, by the count model");
for (const [name, gene] of Object.entries(named)) {
  console.log(`${name} ${change(res, gene)} ${change(counted, gene)}`);
}
