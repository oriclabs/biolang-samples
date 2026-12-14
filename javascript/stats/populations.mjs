// Two questions about genotypes: are they in Hardy-Weinberg proportions, and
// how far apart are two populations?

import { BioLang } from "biolang";
import { fixed, sci } from "../lib/format.mjs";

const bl = await BioLang.create();

// People with two, one and no reference alleles, at three places.
for (const [name, aa, ab, bb] of [["rs1", 298, 489, 213], ["rs2", 1469, 138, 5], ["rs3", 120, 60, 20]]) {
  const [t] = bl.hweTest(aa, ab, bb).toRows();
  const expected = [t.expected_aa, t.expected_ab, t.expected_bb].map((n) => fixed(n, 2));
  console.log(`${name} p=${fixed(t.p_ref, 4)} expected ${expected.join(" ")} chi2=${fixed(t.chi2, 4)} pvalue=${sci(t.pvalue)}`);
}

// Reference alleles and all alleles at five places, in each population.
const north = [[10, 40], [25, 40], [38, 40], [3, 40], [20, 38]];
const south = [[22, 36], [24, 36], [30, 36], [9, 34], [18, 36]];
console.log(`fst ${fixed(bl.fstWeirCockerham(north, south), 6)}`);
console.log(`fst with itself ${fixed(bl.fstWeirCockerham(north, north), 6)}`);
