// A histogram, box plots, a scatter plot with a fitted line, and a heatmap.
// The pictures go to out/javascript/visualization/; what is printed is the
// data each picture shows, so it can be compared with other languages.
//   histogram: explicit breaks 60, 65, ..., 100; bins are [left, right),
//              except the last, which also holds 100.
//   box plot:  type 7 quartiles (R's default quantile), whiskers at the most
//              extreme values within 1.5 IQR of the box, outliers beyond.
//   scatter:   least-squares line, response ~ dose.
//   heatmap:   row z-scores (sample SD) of log2(CPM + 1), genes in file order.
//
// The plot builtins return the SVG as a string. WebAssembly cannot write
// files (save_svg fails with "operation not supported on this platform"), so
// Node writes the string BioLang returned.

import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const out = join(root(), "out/javascript/visualization");
mkdirSync(out, { recursive: true });
const saveSvg = (svg, name) => writeFileSync(join(out, name), svg);
const fmtList = (xs) => `[${xs.map((x) => fixed(x, 4)).join(", ")}]`;

// Histogram of read lengths.
const lengths = bl.col(bl.readFastq("data/reads.fastq"), "length");
const breaks = bl.range(60, 105, 5);
const hist = bl.histogramData(lengths, { breaks, closed: "left" });
console.log(`histogram read length n ${hist.n_included}`);
for (const b of hist.bins.toRows()) console.log(`bin ${Math.trunc(b.left)} ${Math.trunc(b.right)} ${b.count}`);
saveSvg(bl.histogram(lengths, { breaks, title: "Read length" }), "histogram.svg");

// Box plots of response by group. read_csv() takes the tab separator from
// the .tsv extension (read_tsv() fails in the WebAssembly build).
const points = bl.readCsv("data/plot_points.tsv");
const rows = points.toRows();
const groups = [...new Set(rows.map((r) => r.group))].sort();
for (const g of groups) {
  const values = rows.filter((r) => r.group === g).map((r) => r.response);
  const box = bl.boxplotData(values, { method: "type7", coef: 1.5 });
  const s = box.groups.toRows()[0];
  const outliers = box.outliers.column("value");
  console.log(`box ${g} n ${s.n} q1 ${fixed(s.q1, 4)} median ${fixed(s.median, 4)} q3 ${fixed(s.q3, 4)} whiskers ${fixed(s.whisker_low, 4)} ${fixed(s.whisker_high, 4)} outliers ${fmtList(outliers)}`);
}
saveSvg(bl.layeredPlot(points, { x: "group", y: "response", layers: [{ geom: "boxplot" }] }), "boxplot.svg");

// Scatter plot with a least-squares line.
const dose = points.column("dose");
const response = points.column("response");
const fit = bl.lm(dose, response);
console.log(`fit response ~ dose slope ${fixed(fit.slope, 4)} intercept ${fixed(fit.intercept, 4)} r_squared ${fixed(fit.r_squared, 4)}`);
saveSvg(bl.statsRelationshipPlot(dose, response, { fit: true, title: "Response by dose", x_label: "dose", y_label: "response", note: false }), "scatter.svg");

// Heatmap of row z-scores of log2(CPM + 1); CPM is computed on the rows here.
const counts = bl.readCsv("data/de_counts.tsv", { sep: "\t" });
const samples = bl.columns(counts).filter((c) => c !== "gene");
const totals = Object.fromEntries(samples.map((s) => [s, bl.sum(bl.col(counts, s))]));
const cpm = counts.toRows().map((r) => ({ gene: r.gene, ...Object.fromEntries(samples.map((s) => [s, (r[s] / totals[s]) * 1000000.0])) }));
const genes = cpm.map((r) => r.gene);
const z = cpm.map((r) => bl.normalize(samples.map((s) => bl.log2(r[s] + 1.0)), "zscore"));
console.log(`heatmap ${samples.join(" ")}`);
genes.forEach((gene, i) => console.log(`${gene} ${z[i].map((x) => fixed(x, 4)).join(" ")}`));
saveSvg(bl.heatmap(z, { row_labels: genes, col_labels: samples, title: "log2(CPM + 1), row z-scores" }), "heatmap.svg");
