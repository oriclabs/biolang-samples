"""Writes the files of the tumour lesson: two patients, each with a tumour and
a normal sample. All of it is made up.

    python data/make_tumor.py

data/tumor_reference.fa   short pieces of reference, each with one repeat
data/tumor_{a,b}.bam      reads of the tumours over the repeats
data/normal_{a,b}.bam     reads of the same patients' blood
data/tumor_panel.bed      the 1.1 million bases a gene panel reads
data/tumor_mutations.maf  the mutations found in the two tumours

The repair of copying errors is broken in patient A's tumour: many of its
repeats changed length and it has many mutations. Patient B's works.
"""

import random
import re
import struct
import zlib
from pathlib import Path

DATA = Path(__file__).resolve().parent
READ = 100
rng = random.Random(20261214)


def bases(n):
    """Random letters without a repeat of their own."""
    while True:
        text = "".join(rng.choice("ACGT") for _ in range(n))
        if not re.search(r"([ACGT])\1{7}|([ACGT]{2,5})\2{3}", text):
            return text


# ── The reference: 30 pieces, a repeat in the middle of each ──
UNITS = ["A"] * 8 + ["T"] * 6 + ["CA"] * 7 + ["GT"] * 4 + ["AAT"] * 2 + ["AGAT"] * 3
pieces = []  # name, sequence, start of the repeat, its length, length of its unit
for i, unit in enumerate(UNITS, 1):
    copies = rng.randint(12, 20) if len(unit) == 1 else rng.randint(6, 12) if len(unit) == 2 else rng.randint(5, 7)
    before, after = bases(150), bases(150)
    # The letters beside the repeat must not continue it.
    before = before[:-1] + next(c for c in "GCTA" if c != unit[-1])
    after = next(c for c in "GCTA" if c != unit[0]) + after[1:]
    pieces.append((f"repeat{i:02d}", before + unit * copies + after, len(before), copies * len(unit), len(unit)))

with open(DATA / "tumor_reference.fa", "w", newline="\n") as out:
    for name, sequence, *_ in pieces:
        out.write(f">{name}\n")
        out.writelines(sequence[i : i + 60] + "\n" for i in range(0, len(sequence), 60))


# ── Reads ──
def reads(sample, unstable):
    """Reads over each repeat, sorted: name, piece, start, CIGAR, sequence."""
    made = []
    for p, (_, sequence, start, length, unit) in enumerate(pieces):
        for n in range(rng.randint(40, 60)):
            slip = -unit if rng.random() < 0.05 else 0  # copying errors of the laboratory
            if p in unstable and rng.random() < 0.6:  # 60 in 100 cells are the tumour's
                slip = -unit * rng.choice([1, 2, 2, 3])
            before = rng.randint(10, READ - length - 10)
            at = start - before
            if slip:
                cigar = [(before, "M"), (-slip, "D"), (READ - before, "M")]
                letters = sequence[at:start] + sequence[start - slip : start - slip + READ - before]
            else:
                cigar, letters = [(READ, "M")], sequence[at : at + READ]
            made.append((f"{sample}_{p + 1}_{n + 1}", p, at, cigar, letters))
    return sorted(made, key=lambda read: read[1:3])


def write_bam(path, made):
    text = "@HD\tVN:1.6\tSO:coordinate\n" + "".join(f"@SQ\tSN:{p[0]}\tLN:{len(p[1])}\n" for p in pieces)
    data = b"BAM\1" + struct.pack("<i", len(text)) + text.encode() + struct.pack("<i", len(pieces))
    for name, sequence, *_ in pieces:
        data += struct.pack("<i", len(name) + 1) + name.encode() + b"\0" + struct.pack("<i", len(sequence))
    for name, piece, start, cigar, letters in made:
        codes = ["=ACMGRSVTWYHKDBN".index(c) for c in letters]
        body = struct.pack("<iiBBHHHiiii", piece, start, len(name) + 1, 60, 4680, len(cigar), 0, len(letters), -1, -1, 0)
        body += name.encode() + b"\0" + b"".join(struct.pack("<I", n << 4 | "MIDNSHP=X".index(op)) for n, op in cigar)
        body += bytes(codes[i] << 4 | codes[i + 1] for i in range(0, len(codes), 2)) + b"\x1e" * len(letters)
        data += struct.pack("<i", len(body)) + body
    with open(path, "wb") as out:  # BGZF: gzip in blocks, and an empty one at the end
        for i in [*range(0, len(data), 60000), len(data)]:
            block = data[i : i + 60000]
            squeeze = zlib.compressobj(9, zlib.DEFLATED, -15)
            packed = squeeze.compress(block) + squeeze.flush()
            out.write(b"\x1f\x8b\x08\x04\0\0\0\0\0\xff\x06\0BC\x02\0" + struct.pack("<H", len(packed) + 25) + packed)
            out.write(struct.pack("<II", zlib.crc32(block), len(block)))


changed = set(rng.sample(range(len(pieces)), 13))
write_bam(DATA / "tumor_a.bam", reads("tumor_a", changed))
write_bam(DATA / "normal_a.bam", reads("normal_a", set()))
write_bam(DATA / "tumor_b.bam", reads("tumor_b", set()))
write_bam(DATA / "normal_b.bam", reads("normal_b", set()))

# ── The panel: 22 regions of 50,000 bases and one that lies within another ──
regions = [(f"chr{c}", start, start + 50_000) for c in range(1, 12) for start in (1_000_000, 5_000_000)]
with open(DATA / "tumor_panel.bed", "w", newline="\n") as out:
    for chrom, start, end in [*regions[:3], ("chr2", 1_010_000, 1_020_000), *regions[3:]]:
        out.write(f"{chrom}\t{start}\t{end}\n")

# ── Mutations ──
KINDS = ["Missense_Mutation"] * 11 + ["Silent"] * 4 + ["Nonsense_Mutation"] * 2 + ["Frame_Shift_Del"] * 2 + ["Intron"]
COLUMNS = ["Tumor_Sample_Barcode", "Chromosome", "Start_Position", "Reference_Allele",
           "Tumor_Seq_Allele2", "Variant_Classification", "t_depth", "t_alt_count"]
rows = []
for sample, count in (("A", 80), ("B", 8)):
    for n in range(count):
        chrom, start, end = rng.choice(regions)
        # The last of each lies outside the panel.
        position = rng.randint(start + 1, end) if n < count - 1 else end + rng.randint(1, 500)
        kind = rng.choice(KINDS)
        ref = rng.choice("ACGT")
        alt = "-" if kind == "Frame_Shift_Del" else rng.choice([c for c in "ACGT" if c != ref])
        depth = rng.randint(15, 24) if n % 10 == 3 else rng.randint(60, 300)
        share = rng.uniform(0.01, 0.04) if n % 10 == 7 else rng.uniform(0.15, 0.45)
        rows.append((sample, chrom, position, ref, alt, kind, depth, max(2, round(depth * share))))
rows.sort(key=lambda row: (row[0], int(row[1][3:]), row[2]))
with open(DATA / "tumor_mutations.maf", "w", newline="\n") as out:
    out.write("\t".join(COLUMNS) + "\n")
    out.writelines("\t".join(map(str, row)) + "\n" for row in rows)
