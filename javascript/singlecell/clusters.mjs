// Which cells belong together? 200 cells of four kinds, described by ten numbers
// each, put into groups by the Leiden method and drawn in two dimensions by UMAP.

import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const cells = bl.readTsv("data/cell_embedding.tsv");
const kinds = cells.column("kind");
const points = cells.rows.map(([kind, ...numbers]) => numbers); // a list of ten numbers per cell

const groups = bl.leidenCluster(points, 15); // each cell is linked to its 15 nearest
const names = [...new Set(groups)].sort((a, b) => a - b);
console.log(`${names.length} groups`);
for (const group of names) {
  const inside = kinds.filter((_, i) => groups[i] === group);
  console.log(`group of ${inside.length} cells, all of kind ${inside[0]}: ${inside.every((kind) => kind === inside[0])}`);
}

// UMAP starts at random, so no two programs draw the same picture. What has to
// be the same: the nearest cell in the picture is one of the same kind.
const picture = bl.umap(points, 2);
const apart = (i, j) => Math.hypot(picture.at(i, 0) - picture.at(j, 0), picture.at(i, 1) - picture.at(j, 1));
const all = points.map((_, i) => i);
const right = all.filter((i) => {
  const others = all.filter((j) => j !== i);
  const nearest = others.reduce((best, j) => (apart(i, j) < apart(i, best) ? j : best));
  return kinds[nearest] === kinds[i];
});
console.log(`nearest in the picture is of the same kind: ${right.length} of ${points.length}`);
