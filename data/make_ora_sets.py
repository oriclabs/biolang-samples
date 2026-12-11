"""Writes the over-representation inputs: data/ora_background.txt (200 gene ids),
data/ora_query.txt (25 genes of interest) and data/ora_sets.gmt (six gene sets).

    python data/make_ora_sets.py

The sets are written out by hand so the overlaps are easy to check: one set
holds most of the query, one holds none of it, and the rest fall between.
Every gene in a set and in the query is in the background.
"""

from pathlib import Path


def ids(first: int, last: int) -> list[str]:
    return [f"G{i:03d}" for i in range(first, last + 1)]


BACKGROUND = ids(1, 200)
QUERY = ids(1, 20) + ids(101, 105)
SETS = [
    ("DNA_REPAIR", "synthetic set", ids(1, 12) + ids(150, 157)),
    ("CELL_CYCLE", "synthetic set", ids(10, 18) + ids(60, 80)),
    ("APOPTOSIS", "synthetic set", ["G019", "G020", "G101", "G102"] + ids(120, 135)),
    ("HYPOXIA", "synthetic set", ids(100, 115)),
    ("IMMUNE_RESPONSE", "synthetic set", ids(160, 199)),
    ("METABOLISM", "synthetic set", ["G003"] + ids(30, 59)),
]


def main() -> None:
    here = Path(__file__).parent
    (here / "ora_background.txt").write_text("\n".join(BACKGROUND) + "\n", encoding="ascii", newline="\n")
    (here / "ora_query.txt").write_text("\n".join(QUERY) + "\n", encoding="ascii", newline="\n")
    gmt = "".join("\t".join([name, desc] + genes) + "\n" for name, desc, genes in SETS)
    (here / "ora_sets.gmt").write_text(gmt, encoding="ascii", newline="\n")
    print(f"wrote {len(BACKGROUND)} background genes, {len(QUERY)} query genes, {len(SETS)} sets")


if __name__ == "__main__":
    main()
