# VCF: read a small call set, count SNPs, indels and multi-allelic sites,
# filter on QUAL and the INFO field DP, and compute the transition /
# transversion ratio.
#
# read_vcf() returns a list of BioLang Variant values, which stay in the
# session: Python holds a bl.Value for each, whose fields read as attributes
# and which goes back to is_snp(), tstv_ratio() and the rest as it is.
#
# SNPs and indels are counted at biallelic sites; a site with two ALT
# alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
# is a single-base change counts once, so the A>C,G site adds one
# transversion and one transition. QUAL "." means the caller gave none.

from collections import Counter

import biolang as bl

calls = bl.read_vcf("data/sample_calls.vcf")

print(f"records: {len(calls)}")
filters = Counter(v.filter for v in calls)
print(f"filter values: {', '.join(f'{k} {filters[k]}' for k in sorted(filters))}")
print(f"missing QUAL: {sum(1 for v in calls if v.qual is None)}")

biallelic = [v for v in calls if not bl.is_multiallelic(v)]
print(f"snps: {sum(1 for v in biallelic if bl.is_snp(v))}")
print(f"indels: {sum(1 for v in biallelic if bl.is_indel(v))}")
multi = [v for v in calls if bl.is_multiallelic(v)]
print(f"multi-allelic: {len(multi)}")
for v in multi:
    af = ", ".join(f"{x:.2f}" for x in v.info["AF"])
    print(f"{v.chrom}:{v.pos} {v.ref}>{v.alt} AF=[{af}]")

# A missing QUAL is None, which the QUAL filter leaves out.
kept = [v for v in calls if v.qual is not None and v.qual >= 30 and v.info["DP"] >= 10]
print(f"QUAL >= 30 and DP >= 10: {len(kept)}")
print("kept: " + " ".join(f"{v.chrom}:{v.pos}" for v in kept))
per_chrom = Counter(v.chrom for v in kept)
print(f"kept per chromosome: {', '.join(f'{k} {per_chrom[k]}' for k in sorted(per_chrom))}")

stats = bl.variant_stats(bl.to_table(kept))
print(f"kept transitions: {stats['transitions']}")
print(f"kept transversions: {stats['transversions']}")
print(f"kept ti/tv: {bl.tstv_ratio(kept):.4f}")
print(f"all records ti/tv: {bl.tstv_ratio(calls):.4f}")
