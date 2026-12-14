"""Writes the files of formats/alignment_files: the same 240 made-up reads as a
BAM and a CRAM file, and their coverage as a bigWig file.

    pip install pysam pyBigWig numpy      # Linux or macOS: neither has Windows wheels
    python data/make_alignment_files.py   # pysam 0.24.1, pyBigWig 0.3.30

data/small_reference.fa        two sequences (and .fai)
data/small_reads.bam           sorted, with its index (.bai)
data/small_reads.cram          CRAM 3.0 against small_reference.fa (and .crai)
data/small_coverage.bw         reads over each base, as steps
"""

import random
import shutil
from pathlib import Path

import pyBigWig
import pysam

DATA = Path(__file__).resolve().parent
REFERENCE = str(DATA / "small_reference.fa")
BAM, CRAM = str(DATA / "small_reads.bam"), str(DATA / "small_reads.cram")
rng = random.Random(12)

genome = {name: "".join(rng.choice("ACGT") for _ in range(size)) for name, size in (("chr1", 4000), ("chr2", 2500))}
with open(REFERENCE, "w", newline="\n") as out:
    for name, bases in genome.items():
        out.write(f">{name}\n")
        out.writelines(bases[i:i + 60] + "\n" for i in range(0, len(bases), 60))
pysam.faidx(REFERENCE)

header = pysam.AlignmentHeader.from_dict({
    "HD": {"VN": "1.6", "SO": "coordinate"},
    "SQ": [{"SN": name, "LN": len(bases)} for name, bases in genome.items()]})
reads = []
for i in range(240):
    chrom = rng.choice(["chr1", "chr1", "chr2"])
    bases = genome[chrom]
    start = rng.randrange(0, len(bases) - 120)
    shape = rng.random()
    if shape < 0.12:    # two bases missing
        seq, cigar = bases[start:start + 40] + bases[start + 42:start + 77], "40M2D35M"
    elif shape < 0.24:  # one base more
        seq, cigar = bases[start:start + 30] + rng.choice("ACGT") + bases[start + 30:start + 74], "30M1I44M"
    elif shape < 0.36:  # the first five bases are an adapter's
        seq, cigar = "GATCG" + bases[start:start + 70], "5S70M"
    else:
        seq, cigar = bases[start:start + 75], "75M"
    seq = "".join(rng.choice("ACGT") if rng.random() < 0.01 else base for base in seq)
    read = pysam.AlignedSegment(header)
    read.query_name = f"read{i + 1:03d}"
    read.flag = rng.choice([0, 16]) | (1024 if rng.random() < 0.05 else 0)
    read.reference_name, read.reference_start = chrom, start
    read.mapping_quality = rng.choice([60, 60, 60, 37, 12, 0])
    read.cigarstring, read.query_sequence = cigar, seq
    read.query_qualities = pysam.qualitystring_to_array("".join(chr(33 + rng.randint(18, 40)) for _ in seq))
    reads.append(read)
reads.sort(key=lambda read: (read.reference_id, read.reference_start))

with pysam.AlignmentFile(BAM, "wb", header=header) as out:
    for read in reads:
        out.write(read)
pysam.index(BAM)
# A CRAM file names the genome it was packed against, with its whole path: so
# from a place that is the same on every computer.
genome_file = shutil.copy(REFERENCE, "/tmp/small_reference.fa")
with pysam.AlignmentFile(CRAM, "wc", header=header, reference_filename=genome_file) as out:
    for read in reads:
        out.write(read)
pysam.index(CRAM)

with pyBigWig.open(str(DATA / "small_coverage.bw"), "w") as out:
    out.addHeader([(name, len(bases)) for name, bases in genome.items()])
    for name, bases in genome.items():
        depth = [0] * len(bases)
        for read in reads:
            if read.reference_name == name:
                for at in read.get_reference_positions():
                    depth[at] += 1
        steps, start = [], 0
        for at in range(1, len(bases) + 1):
            if at == len(bases) or depth[at] != depth[start]:
                steps.append((start, at, float(depth[start])))
                start = at
        out.addEntries([name] * len(steps), [s for s, _, _ in steps], ends=[e for _, e, _ in steps],
                       values=[v for _, _, v in steps])
