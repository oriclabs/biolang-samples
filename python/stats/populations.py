# Two questions about genotypes: are they in Hardy-Weinberg proportions, and
# how far apart are two populations?

import biolang as bl

# People with two, one and no reference alleles, at three places.
for name, aa, ab, bb in [("rs1", 298, 489, 213), ("rs2", 1469, 138, 5), ("rs3", 120, 60, 20)]:
    t = bl.hwe_test(aa, ab, bb).to_dicts()[0]
    print(f"{name} p={t['p_ref']:.4f} expected {t['expected_aa']:.2f} {t['expected_ab']:.2f} "
          f"{t['expected_bb']:.2f} chi2={t['chi2']:.4f} pvalue={t['pvalue']:.4e}")

# Reference alleles and all alleles at five places, in each population.
north = [[10, 40], [25, 40], [38, 40], [3, 40], [20, 38]]
south = [[22, 36], [24, 36], [30, 36], [9, 34], [18, 36]]
print(f"fst {bl.fst_weir_cockerham(north, south):.6f}")
print(f"fst with itself {bl.fst_weir_cockerham(north, north):.6f}")
