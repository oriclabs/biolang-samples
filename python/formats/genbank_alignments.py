# GenBank and alignment files: the features of a yeast gene record and the
# proteins of its coding sequences, then an RNA family's alignment. Each file is
# written in another format (EMBL, Clustal) and read back.
#
# Records and alignments come to Python as plain dicts. Positions are 1-based
# with both ends included, as in the GenBank file.

from collections import Counter
from pathlib import Path

import biolang as bl


def proteins(record):
    """The protein of each CDS. feature_translate() starts at /codon_start."""
    return [bl.feature_translate(record, f) for f in record["features"] if f["type"] == "CDS"]


out = Path("out/python/formats")
out.mkdir(parents=True, exist_ok=True)

record = bl.read_genbank("data/yeast_axl2.gb")[0]
print(f"record {record['id']} {record['length']} bases of {record['organism']}")
types = Counter(f["type"] for f in record["features"])
print("features " + ", ".join(f"{t} {types[t]}" for t in sorted(types)))
coding = [f for f in record["features"] if f["type"] == "CDS"]
for f, protein in zip(coding, map(str, proteins(record))):
    q = f["qualifiers"]
    print(f"CDS {q['product'][0]} {f['start']}..{f['end']} {f['strand']} "
          f"{len(bl.feature_seq(record, f))} bases {len(protein)} residues {protein[:10]} "
          f"as the file says: {str(protein == q['translation'][0]).lower()}")

embl = (out / "yeast_axl2.embl").as_posix()
bl.write_genbank(record, embl)
back = bl.read_genbank(embl)[0]
print(f"read back from EMBL: {back['id']} {len(back['features'])} features")
same = back["seq"] == record["seq"] and proteins(back) == proteins(record)
print(f"same sequence and proteins: {str(same).lower()}")

aln = bl.read_alignment("data/tcv_hairpin.sto")
print(f"alignment {aln['n_seqs']} sequences {aln['length']} columns")
for name, row in zip(aln["names"], aln["sequences"]):
    print(f"{name} {len(row.replace('-', ''))} bases")
print(f"columns where every base is the same: {bl.conservation_scores(aln).count(1.0)}")
pairs = aln["column_annotations"]["SS_cons"]
print(f"base pairs in the consensus structure: {pairs.count('<')}")

clustal = (out / "tcv_hairpin.aln").as_posix()
bl.write_alignment(aln, clustal)
again = bl.read_alignment(clustal)
same = all(again[key] == aln[key] for key in ("names", "sequences"))
print(f"read back from Clustal, the same: {str(same).lower()}")
