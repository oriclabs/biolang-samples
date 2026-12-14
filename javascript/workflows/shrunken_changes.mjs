// Two steps of an RNA-seq analysis that decide what the list of genes looks
// like: how the samples are made comparable, and how far the changes of genes
// with few reads are pulled towards zero.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const counts = bl.readTsv("data/rnaseq_counts.tsv");
const samples = bl.readTsv("data/rnaseq_samples.tsv");

// Trimmed means of M values (Robinson & Oshlack 2010).
console.log(`tmm ${bl.tmmFactors(counts).factors.map((f) => fixed(f, 4)).join(" ")}`);

// A model of the counts, and its changes with and without shrinking (Love et al. 2014).
const design = bl.modelMatrix(samples, "~ batch + condition", { rows: "sample" });
const fit = bl.nbFit(counts, design);
const shrunken = bl.nbShrink(fit, "conditiontreated", { prior: "normal" }).results.toRows();
for (const row of shrunken.slice(0, 6)) {
  console.log(`${row.gene} log2 change ${fixed(row.unshrunk, 2)}, shrunken ${fixed(row.log2fc, 2)}`);
}
