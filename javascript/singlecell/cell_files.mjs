// The same counts as two kinds of file: a folder that 10x Genomics' Cell Ranger
// writes, and an .h5ad file of AnnData, with what is known about each cell.

import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const tenx = bl.read10x("data/sc_10x"); // its matrix has one list per cell
console.log(`10x folder: ${tenx.n_cells} cells, ${tenx.n_genes} genes`);
for (let i = 0; i < 3; i++) {
  const counts = tenx.matrix[i];
  console.log(`${tenx.barcodes[i]} ${bl.sum(counts)} counts of ${counts.filter((n) => n > 0).length} genes`);
}

const h5ad = bl.readH5ad("data/sc_cells.h5ad"); // here the matrix is sparse: only counts that are not 0
console.log(`h5ad file: ${h5ad.n_cells} cells, ${h5ad.n_genes} genes, ${bl.nnz(h5ad.matrix)} counts that are not 0`);
const totals = bl.sparseRowSums(h5ad.matrix);
h5ad.obs.toRows().slice(0, 3).forEach((cell, i) => {
  console.log(`${cell.barcode} sample ${cell.sample} group ${cell.group} ${totals[i]} counts`);
});
const mitochondrial = h5ad.var.toRows().filter((g) => g.mitochondrial);
console.log(`mitochondrial ${mitochondrial.map((g) => g.gene).join(" ")}`);

const dense = bl.toDense(h5ad.matrix);
const same = tenx.matrix.every((counts, i) => counts.every((n, j) => n === dense.at(i, j)));
console.log(`the same counts in both: ${same}`);
