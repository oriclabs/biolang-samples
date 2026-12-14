# Where does a chromosome's copy number change? Log2 ratios of tumour to
# normal, cut into segments by circular binary segmentation.

from pathlib import Path

import biolang as bl

ratios = [float(line) for line in Path("data/log2_ratios.txt").read_text().splitlines()]
print(f"{len(ratios)} bins")
segments = bl.cbs_segment(ratios)
for s in bl.cn_call(segments, 2).to_dicts():  # people have two copies of a chromosome
    print(f"bins {s['start'] + 1} to {s['end']}: mean {s['mean_ratio']:.3f}, copies {s['copy_number']}")
