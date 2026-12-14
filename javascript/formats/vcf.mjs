// VCF: read a small call set, count SNPs, indels and multi-allelic sites,
// filter on QUAL and the INFO field DP, and compute the transition /
// transversion ratio.
//
// SNPs and indels are counted at biallelic sites; a site with two ALT
// alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
// is a single-base change counts once, so the A>C,G site adds one
// transversion and one transition. QUAL "." means the caller gave none.
//
// read_vcf returns a list of Variants, which stays in the engine as one
// handle: it goes back to builtins as it is, and to_table() gives its rows.
// INFO is text there, which parse_vcf_info() reads. variant() makes a handle
// to one Variant, here one for each ALT allele, for the builtins that take one.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

const calls = bl.readVcf("data/sample_calls.vcf");
const rows = bl.toTable(calls).toRows().map((r) => ({
  ...r,
  info: bl.parseVcfInfo(r.info),
  variants: r.alt.split(",").map((alt) => bl.variant(r.chrom, r.pos, r.ref, alt)),
}));
console.log(`records: ${rows.length}`);
const filterCounts = bl.countBy(calls, "filter").sort(byKey).map((r) => `${r.key} ${r.count}`);
console.log(`filter values: ${filterCounts.join(", ")}`);

console.log(`missing QUAL: ${rows.filter((r) => r.qual === null).length}`);

const biallelic = rows.filter((r) => r.variants.length === 1);
console.log(`snps: ${biallelic.filter((r) => bl.isSnp(r.variants[0])).length}`);
console.log(`indels: ${biallelic.filter((r) => bl.isIndel(r.variants[0])).length}`);
const multi = rows.filter((r) => r.variants.length > 1);
console.log(`multi-allelic: ${multi.length}`);
for (const r of multi) {
  console.log(`${r.chrom}:${r.pos} ${r.ref}>${r.alt} AF=[${r.info.AF.map((x) => fixed(x, 2)).join(", ")}]`);
}

// A missing QUAL is null, which the QUAL filter leaves out.
const kept = rows.filter((r) => r.qual !== null && r.qual >= 30 && r.info.DP >= 10);
console.log(`QUAL >= 30 and DP >= 10: ${kept.length}`);
console.log(`kept: ${kept.map((r) => `${r.chrom}:${r.pos}`).join(" ")}`);
const perChrom = bl.countBy(bl.table(kept.map((r) => ({ chrom: r.chrom }))), "chrom").sort(byKey).map((r) => `${r.key} ${r.count}`);
console.log(`kept per chromosome: ${perChrom.join(", ")}`);

const stats = bl.variantStats(bl.toTable(kept.flatMap((r) => r.variants)));
console.log(`kept transitions: ${stats.transitions}`);
console.log(`kept transversions: ${stats.transversions}`);
console.log(`kept ti/tv: ${fixed(bl.tstvRatio(kept.flatMap((r) => r.variants)), 4)}`);
console.log(`all records ti/tv: ${fixed(bl.tstvRatio(calls), 4)}`);
