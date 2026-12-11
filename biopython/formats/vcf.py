# VCF: read a small call set, count SNPs, indels and multi-allelic sites,
# filter on QUAL and the INFO field DP, and compute the transition /
# transversion ratio.
#
# Biopython has no VCF reader, so the eight fixed columns are split by hand.
# SNPs and indels are counted at biallelic sites; a site with two ALT
# alleles is counted only as multi-allelic. For Ti/Tv every ALT allele that
# is a single-base change counts once, so the A>C,G site adds one
# transversion and one transition. QUAL "." means the caller gave none.

from collections import Counter

PURINES = set("AG")


def parse_info(text):
    info = {}
    for item in text.split(";"):
        key, _, value = item.partition("=")
        info[key] = value
    return info


calls = []
with open("data/sample_calls.vcf") as handle:
    for line in handle:
        if line.startswith("#"):
            continue
        chrom, pos, _id, ref, alt, qual, filt, info = line.rstrip("\n").split("\t")[:8]
        calls.append({
            "chrom": chrom, "pos": int(pos), "ref": ref, "alts": alt.split(","),
            "qual": None if qual == "." else float(qual), "filter": filt, "info": parse_info(info),
        })

print(f"records: {len(calls)}")
filter_counts = Counter(v["filter"] for v in calls)
print(f"filter values: {', '.join(f'{k} {n}' for k, n in sorted(filter_counts.items()))}")
print(f"missing QUAL: {sum(v['qual'] is None for v in calls)}")

biallelic = [v for v in calls if len(v["alts"]) == 1]
print(f"snps: {sum(len(v['ref']) == 1 and len(v['alts'][0]) == 1 for v in biallelic)}")
print(f"indels: {sum(len(v['ref']) != len(v['alts'][0]) for v in biallelic)}")
multi = [v for v in calls if len(v["alts"]) > 1]
print(f"multi-allelic: {len(multi)}")
for v in multi:
    af = ", ".join(f"{float(x):.2f}" for x in v["info"]["AF"].split(","))
    print(f"{v['chrom']}:{v['pos']} {v['ref']}>{','.join(v['alts'])} AF=[{af}]")

kept = [v for v in calls if v["qual"] is not None and v["qual"] >= 30 and int(v["info"]["DP"]) >= 10]
print(f"QUAL >= 30 and DP >= 10: {len(kept)}")
print("kept: " + " ".join(f"{v['chrom']}:{v['pos']}" for v in kept))
per_chrom = Counter(v["chrom"] for v in kept)
print(f"kept per chromosome: {', '.join(f'{k} {n}' for k, n in sorted(per_chrom.items()))}")


def ti_tv(variants):
    """Transitions and transversions over every single-base ALT allele."""
    ti = tv = 0
    for v in variants:
        for alt in v["alts"]:
            if len(v["ref"]) == 1 and len(alt) == 1:
                if (v["ref"] in PURINES) == (alt in PURINES):
                    ti += 1
                else:
                    tv += 1
    return ti, tv


ti, tv = ti_tv(kept)
print(f"kept transitions: {ti}")
print(f"kept transversions: {tv}")
print(f"kept ti/tv: {ti / tv:.4f}")
all_ti, all_tv = ti_tv(calls)
print(f"all records ti/tv: {all_ti / all_tv:.4f}")
