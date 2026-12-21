// Ported from javascript/formats/vcf.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// VCF: read a small call set, count SNPs, indels and multi-allelic sites,
// filter on QUAL and the INFO field DP, and compute the transition /
// transversion ratio.
//
// SNPs and indels are counted at biallelic sites; a site with two ALT
// alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
// is a single-base change counts once, so the A>C,G site adds one
// transversion and one transition. QUAL "." means the caller gave none.
//
// read_vcf returns a list of Variants, each a handle: they go back to
// builtins as they are, and to_table() gives their rows.
// INFO is text there, which parse_vcf_info() reads. variant() makes a handle
// to one Variant, here one for each ALT allele, for the builtins that take one.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

  const calls = bl.readVcf(repo("data/sample_calls.vcf"));
  const rows = bl.toTable(calls).toRows().map((r) => ({
    ...r,
    info: bl.parseVcfInfo(r.info),
    variants: r.alt.split(",").map((alt) => bl.variant(r.chrom, r.pos, r.ref, alt)),
  }));
  print(`records: ${rows.length}`);
  const filterCounts = bl.countBy(calls, "filter").sort(byKey).map((r) => `${r.key} ${r.count}`);
  print(`filter values: ${filterCounts.join(", ")}`);

  print(`missing QUAL: ${rows.filter((r) => r.qual === null).length}`);

  const biallelic = rows.filter((r) => r.variants.length === 1);
  print(`snps: ${biallelic.filter((r) => bl.isSnp(r.variants[0])).length}`);
  print(`indels: ${biallelic.filter((r) => bl.isIndel(r.variants[0])).length}`);
  const multi = rows.filter((r) => r.variants.length > 1);
  print(`multi-allelic: ${multi.length}`);
  for (const r of multi) {
    print(`${r.chrom}:${r.pos} ${r.ref}>${r.alt} AF=[${r.info.AF.map((x) => fixed(x, 2)).join(", ")}]`);
  }

  // A missing QUAL is null, which the QUAL filter leaves out.
  const kept = rows.filter((r) => r.qual !== null && r.qual >= 30 && r.info.DP >= 10);
  print(`QUAL >= 30 and DP >= 10: ${kept.length}`);
  print(`kept: ${kept.map((r) => `${r.chrom}:${r.pos}`).join(" ")}`);
  const perChrom = bl.countBy(bl.table(kept.map((r) => ({ chrom: r.chrom }))), "chrom").sort(byKey).map((r) => `${r.key} ${r.count}`);
  print(`kept per chromosome: ${perChrom.join(", ")}`);

  // variant_stats takes a table of the calls.
  const stats = bl.variantStats(bl.toTable(kept.flatMap((r) => r.variants)));
  print(`kept transitions: ${stats.transitions}`);
  print(`kept transversions: ${stats.transversions}`);
  print(`kept ti/tv: ${fixed(bl.tstvRatio(kept.flatMap((r) => r.variants)), 4)}`);
  print(`all records ti/tv: ${fixed(bl.tstvRatio(calls), 4)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
