# Sequencing reads that were placed on a genome, from a BAM and a CRAM file, and
# how many reads lie over each base, from a bigWig file.

import biolang as bl


def describe(name, table):
    reads = table.to_dicts()
    print(f"{name}: {len(reads)} reads")
    for chrom in ["chr1", "chr2"]:
        here = [r for r in reads if r["rname"] == chrom]
        reverse = [r for r in here if r["is_reverse"]]
        quality = bl.mean([r["mapq"] for r in here])
        print(f"{chrom} {len(here)} reads, {len(reverse)} on the reverse strand, mean quality {quality:.3f}")
    for r in reads[:3]:
        print(r["qname"], r["flag"], f"{r['rname']}:{r['pos']}", r["mapq"], r["cigar"], r["seq"], r["qual"])


describe("BAM", bl.read_bam("data/small_reads.bam"))
# CRAM files are smaller, as they leave out what the genome already says.
describe("CRAM", bl.read_cram("data/small_reads.cram", {"reference": "data/small_reference.fa"}))

# Only the reads over a place: the index says where in the file they are.
over = bl.read_bam("data/small_reads.bam", "chr1:1500-1520")
print("over chr1:1500-1520", " ".join(over["qname"]))

# Each step is a stretch of bases with as many reads. The first and the last one
# reach over the ends of the region.
steps = bl.read_bigwig("data/small_coverage.bw", "chr1:1501-1600").to_dicts()
bases = [(min(s["end"], 1600) - max(s["start"], 1500)) * s["value"] for s in steps]
print(f"coverage of chr1:1501-1600 {sum(bases) / 100:.2f}, at most {max(s['value'] for s in steps):.0f}")
