# GenBank and alignment files: the features of a yeast gene record and the
# proteins of its coding sequences, then an RNA family's alignment. Each file is
# written in another format (EMBL, Clustal) and read back.
#
# Positions are 1-based with both ends included, as in the GenBank file.
# SeqFeature counts from 0 with the end left out, so 1 is added to the start.

import os
from collections import Counter

from Bio import AlignIO, SeqIO


def coding(record):
    """(product, location, bases, protein, the file's own protein) of each CDS."""
    for f in record.features:
        if f.type != "CDS":
            continue
        q = f.qualifiers
        bases = f.extract(record.seq)
        # /codon_start says where the first whole codon of a partial gene begins.
        whole = bases[int(q["codon_start"][0]) - 1 :]
        protein = whole[: len(whole) // 3 * 3].translate(to_stop=True)
        strand = "+" if f.location.strand == 1 else "-"
        place = f"{int(f.location.start) + 1}..{int(f.location.end)} {strand}"
        yield q["product"][0], place, len(bases), str(protein), q["translation"][0]


out = "out/biopython/formats"
os.makedirs(out, exist_ok=True)

record = SeqIO.read("data/yeast_axl2.gb", "genbank")
print(f"record {record.id} {len(record)} bases of {record.annotations['organism']}")
types = Counter(f.type for f in record.features)
print("features " + ", ".join(f"{t} {types[t]}" for t in sorted(types)))
for product, place, bases, protein, stated in coding(record):
    print(f"CDS {product} {place} {bases} bases {len(protein)} residues {protein[:10]} "
          f"as the file says: {str(protein == stated).lower()}")

SeqIO.write(record, f"{out}/yeast_axl2.embl", "embl")
back = SeqIO.read(f"{out}/yeast_axl2.embl", "embl")
print(f"read back from EMBL: {back.id} {len(back.features)} features")
same = back.seq == record.seq and list(coding(back)) == list(coding(record))
print(f"same sequence and proteins: {str(same).lower()}")

aln = AlignIO.read("data/tcv_hairpin.sto", "stockholm")
print(f"alignment {len(aln)} sequences {aln.get_alignment_length()} columns")
for row in aln:
    print(f"{row.id} {len(row.seq.replace('-', ''))} bases")
columns = [set(aln[:, i]) - {"-"} for i in range(aln.get_alignment_length())]
print(f"columns where every base is the same: {sum(len(c) == 1 for c in columns)}")
pairs = aln.column_annotations["secondary_structure"]
print(f"base pairs in the consensus structure: {pairs.count('<')}")

AlignIO.write(aln, f"{out}/tcv_hairpin.aln", "clustal")
again = AlignIO.read(f"{out}/tcv_hairpin.aln", "clustal")
same = [(r.id, r.seq) for r in again] == [(r.id, r.seq) for r in aln]
print(f"read back from Clustal, the same: {str(same).lower()}")
