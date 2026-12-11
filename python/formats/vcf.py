# VCF: read a small call set, count SNPs, indels and multi-allelic sites,
# filter on QUAL and the INFO field DP, and compute the transition /
# transversion ratio.
#
# read_vcf() returns a list of BioLang Variant values, which reach Python as
# opaque bl.Value objects: they go back to builtins such as is_snp() and
# tstv_ratio() unchanged, but their fields cannot be read from Python. For
# the fields, to_table() turns the list into a bl.Table (one row per variant,
# same order, INFO as its raw text) and parse_vcf_info() parses INFO.
#
# SNPs and indels are counted at biallelic sites; a site with two ALT
# alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
# is a single-base change counts once, so the A>C,G site adds one
# transversion and one transition. QUAL "." means the caller gave none.

from collections import Counter

import biolang as bl

calls = bl.read_vcf("data/sample_calls.vcf")        # list of bl.Value (Variant)
rows = bl.to_table(calls).to_dicts()                 # list of dicts, same order
for row in rows:
    row["info"] = bl.parse_vcf_info(row["info"])     # {"DP": 45, "AF": [0.3, 0.15]}

print(f"records: {len(calls)}")
filters = Counter(row["filter"] for row in rows)
print(f"filter values: {', '.join(f'{k} {filters[k]}' for k in sorted(filters))}")
print(f"missing QUAL: {sum(1 for row in rows if row['qual'] is None)}")

pairs = list(zip(calls, rows))
biallelic = [v for v, _ in pairs if not bl.is_multiallelic(v)]
print(f"snps: {sum(1 for v in biallelic if bl.is_snp(v))}")
print(f"indels: {sum(1 for v in biallelic if bl.is_indel(v))}")
multi = [row for v, row in pairs if bl.is_multiallelic(v)]
print(f"multi-allelic: {len(multi)}")
for row in multi:
    af = ", ".join(f"{x:.2f}" for x in row["info"]["AF"])
    print(f"{row['chrom']}:{row['pos']} {row['ref']}>{row['alt']} AF=[{af}]")

# A missing QUAL is None, which the QUAL filter leaves out.
kept = [(v, row) for v, row in pairs
        if row["qual"] is not None and row["qual"] >= 30 and row["info"]["DP"] >= 10]
print(f"QUAL >= 30 and DP >= 10: {len(kept)}")
print("kept: " + " ".join(f"{row['chrom']}:{row['pos']}" for _, row in kept))
per_chrom = Counter(row["chrom"] for _, row in kept)
print(f"kept per chromosome: {', '.join(f'{k} {per_chrom[k]}' for k in sorted(per_chrom))}")

kept_calls = [v for v, _ in kept]
stats = bl.variant_stats(bl.to_table(kept_calls))
print(f"kept transitions: {stats['transitions']}")
print(f"kept transversions: {stats['transversions']}")
print(f"kept ti/tv: {bl.tstv_ratio(kept_calls):.4f}")
print(f"all records ti/tv: {bl.tstv_ratio(calls):.4f}")
