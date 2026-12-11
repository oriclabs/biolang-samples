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
// read_vcf returns Variant values, which stay in the engine: JavaScript gets
// an array with a handle to each. Handles are passed back to builtins as they
// are, so the array's own filter() works with a builtin method as the test.
// Lambdas over variants can also run as BioLang code with evalValue.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  const print = (line) => printed.push(line);

  const bl = await BioLang.create();
  const byKey = (a, b) => (a.key < b.key ? -1 : a.key > b.key ? 1 : 0);

  const calls = bl.readVcf(repo("data/sample_calls.vcf"));
  print(`records: ${bl.len(calls)}`);
  const filterCounts = bl.countBy(calls, "filter").sort(byKey).map((r) => `${r.key} ${r.count}`);
  print(`filter values: ${filterCounts.join(", ")}`);

  bl.setValue("calls", calls);
  print(`missing QUAL: ${bl.evalValue("calls |> filter(|v| v.qual == nil) |> len()")}`);

  const biallelic = bl.evalValue("calls |> filter(|v| !is_multiallelic(v))");
  print(`snps: ${biallelic.filter((v) => bl.isSnp(v)).length}`);
  print(`indels: ${biallelic.filter((v) => bl.isIndel(v)).length}`);
  const multi = calls.filter((v) => bl.isMultiallelic(v));
  print(`multi-allelic: ${bl.len(multi)}`);
  // to_table gives plain rows, but with INFO as text; the parsed INFO record
  // is read in BioLang.
  bl.setValue("multi", multi);
  const sites = bl.evalValue("multi |> map(|v| {chrom: v.chrom, pos: v.pos, ref: v.ref, alt: v.alt, af: v.info.AF})");
  for (const v of sites) {
    print(`${v.chrom}:${v.pos} ${v.ref}>${v.alt} AF=[${v.af.map((x) => fixed(x, 2)).join(", ")}]`);
  }

  const kept = bl.evalValue("calls |> filter(|v| v.qual >= 30 && v.info.DP >= 10)");
  print(`QUAL >= 30 and DP >= 10: ${bl.len(kept)}`);
  const keptRows = bl.toTable(kept).toRows();
  print(`kept: ${keptRows.map((v) => `${v.chrom}:${v.pos}`).join(" ")}`);
  const perChrom = bl.countBy(kept, "chrom").sort(byKey).map((r) => `${r.key} ${r.count}`);
  print(`kept per chromosome: ${perChrom.join(", ")}`);

  // variant_stats takes a table of the calls.
  const stats = bl.variantStats(bl.toTable(kept));
  print(`kept transitions: ${stats.transitions}`);
  print(`kept transversions: ${stats.transversions}`);
  print(`kept ti/tv: ${fixed(bl.tstvRatio(kept), 4)}`);
  print(`all records ti/tv: ${fixed(bl.tstvRatio(calls), 4)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
