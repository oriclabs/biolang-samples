// Which gene sets sit at the top or at the bottom of a ranking? Gene set
// enrichment analysis (Subramanian et al. 2005) of 400 genes and five sets.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const ranking = bl.readTsv("data/gene_ranking.tsv"); // columns gene and score
const sets = bl.readGmt("data/ranking_sets.gmt"); // the genes of each set

const results = bl.gsea(ranking, sets).toRows();
results.sort((a, b) => (a.term < b.term ? -1 : 1));
for (const row of results) {
  const edge = row.leading_edge.split(",");
  // The p-value comes from shuffled scores, so it is not the same to the last
  // digit everywhere; on which side of 0.05 it is does not change.
  const verdict = row.p_value < 0.05 ? "enriched" : "not enriched";
  console.log(`${row.term} score ${fixed(row.es, 4)}, leading edge ${edge.length}, ${verdict}`);
}
