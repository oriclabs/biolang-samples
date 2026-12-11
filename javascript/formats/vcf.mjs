// VCF: read a small call set, count SNPs, indels and multi-allelic sites,
// filter on QUAL and the INFO field DP, and compute the transition /
// transversion ratio.
//
// SNPs and indels are counted at biallelic sites; a site with two ALT
// alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
// is a single-base change counts once, so the A>C,G site adds one
// transversion and one transition. QUAL "." means the caller gave none.
//
// read_vcf returns Variant values, which stay in the engine: JavaScript gets
// a handle to the list. Handles are passed back to builtins as they are;
// a builtin method works as a predicate (bl.filter(calls, bl.isSnp)), and
// lambdas over variants run as BioLang code with evalValue.
// variant_stats is not in the WebAssembly build, so the transition and
// transversion counts of the BioLang version are left out; tstv_ratio is there.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

const calls = bl.readVcf("data/sample_calls.vcf");
console.log(`records: ${bl.len(calls)}`);
const filterCounts = bl.countBy(calls, "filter").sort(byKey).map((r) => `${r.key} ${r.count}`);
console.log(`filter values: ${filterCounts.join(", ")}`);

bl.setValue("calls", calls);
console.log(`missing QUAL: ${bl.evalValue("calls |> filter(|v| v.qual == nil) |> len()")}`);

const biallelic = bl.evalValue("calls |> filter(|v| !is_multiallelic(v))");
console.log(`snps: ${bl.len(bl.filter(biallelic, bl.isSnp))}`);
console.log(`indels: ${bl.len(bl.filter(biallelic, bl.isIndel))}`);
const multi = bl.filter(calls, bl.isMultiallelic);
console.log(`multi-allelic: ${bl.len(multi)}`);
// to_table gives plain rows, but with INFO as text; the parsed INFO record
// is read in BioLang.
bl.setValue("multi", multi);
const sites = bl.evalValue("multi |> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})");
for (const v of sites) {
  console.log(`${v.chrom}:${v.pos} ${v.ref}>${v.alt} AF=[${v.af.map((x) => fixed(x, 2)).join(", ")}]`);
}

const kept = bl.evalValue("calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)");
console.log(`QUAL >= 30 and DP >= 10: ${bl.len(kept)}`);
const keptRows = bl.toTable(kept).toRows();
console.log(`kept: ${keptRows.map((v) => `${v.chrom}:${v.pos}`).join(" ")}`);
const perChrom = bl.countBy(kept, "chrom").sort(byKey).map((r) => `${r.key} ${r.count}`);
console.log(`kept per chromosome: ${perChrom.join(", ")}`);

console.log(`kept ti/tv: ${fixed(bl.tstvRatio(kept), 4)}`);
console.log(`all records ti/tv: ${fixed(bl.tstvRatio(calls), 4)}`);
