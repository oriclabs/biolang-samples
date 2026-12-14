"""Writes the made-up data of five samples that compare BioLang with R packages.

    python data/make_comparison_data.py

data/clinic_visits.tsv  24 patients seen five times (stats/mixed_models)
data/log2_ratios.txt    a chromosome's log2 ratios in 240 bins (stats/copy_number)
data/gene_ranking.tsv   400 genes with a score (workflows/gene_set_scores)
data/ranking_sets.gmt   five sets of them
"""

import math
import random
from pathlib import Path

DATA = Path(__file__).resolve().parent


def write(name, lines):
    (DATA / name).write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


# Patients differ in where they start and in how fast they change; the drug
# makes the score rise faster and responses likelier.
rng = random.Random(7)
rows = ["patient\tarm\tvisit\tscore\tresponded\trelapses"]
for patient in range(1, 25):
    drug = patient % 2 == 1
    start, speed = rng.gauss(0, 4), rng.gauss(0, 0.8)
    for visit in range(5):
        score = 50 + start + (1 + speed + (1.5 if drug else 0)) * visit + rng.gauss(0, 2)
        chance = 1 / (1 + math.exp(1 - 0.25 * start - (0.6 if drug else 0.1) * visit))
        relapses = min(6, int(rng.expovariate(0.9 if drug else 0.5)))
        rows.append(f"p{patient:02d}\t{'drug' if drug else 'placebo'}\t{visit}\t{score:.1f}\t"
                    f"{int(rng.random() < chance)}\t{relapses}")
write("clinic_visits.tsv", rows)

# A gain of one copy, then a loss; the rest has two copies.
rng = random.Random(4)
parts = [(70, 0), (40, 0.58), (60, 0), (20, -1), (50, 0)]
write("log2_ratios.txt", [f"{rng.gauss(mean, 0.18):.3f}" for bins, mean in parts for _ in range(bins)])

# The first 30 genes lean to the top and the 51st to the 80th to the bottom.
rng = random.Random(11)
genes = [f"gene{i:03d}" for i in range(1, 401)]
write("gene_ranking.tsv", ["gene\tscore"] + [
    f"{gene}\t{rng.gauss(1.2 if i < 30 else -0.9 if 50 <= i < 80 else 0, 1):.4f}" for i, gene in enumerate(genes)])
sets = {"raised": genes[:30], "lowered": genes[50:80], "half_raised": genes[15:45],
        "unrelated_a": genes[100:140], "unrelated_b": genes[200:225]}
write("ranking_sets.gmt", ["\t".join([name, "made up", *members]) for name, members in sets.items()])
