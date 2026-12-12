# BLAST results, a protein's properties and primer melting temperatures.
#
# The search is blastn's, of two pieces of phage phiX174, saved as XML. Each row
# is one alignment (HSP); the best of a query is the one with the highest bit
# score. Positions are 1-based with both ends included, and BLAST gives the
# subject's start after its end on the minus strand. Melting temperatures are
# by the nearest-neighbour model (SantaLucia & Hicks 2004 values) at 50 mM
# sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each strand.

import biolang as bl

# read_blast() returns a bl.Table, which pandas takes over here.
hits = bl.read_blast("data/phage_blastn.xml").to_pandas()
print("query length hsps best_hit identity aligned covered evalue bits strand")
for query, hsps in hits.groupby("qseqid"):
    best = hsps.loc[hsps["bitscore"].idxmax()]
    low, high = sorted([best.sstart, best.send])
    covered = 100 * (best.qend - best.qstart + 1) / best.qlen
    strand = "+" if best.sstart < best.send else "-"
    print(f"{query} {best.qlen} {len(hsps)} {best.sseqid.split('|')[3]}:{low}-{high} {best.pident:.2f} "
          f"{best.length} {covered:.1f} {best.evalue:.3e} {best.bitscore:.1f} {strand}")

proteins = {
    "ubiquitin": "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG",
    "lysozyme": "KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPCSALLS"
                "SDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL",
}
print("protein residues daltons pI charge_pH7 gravy instability extinction")
for name, letters in proteins.items():
    p = bl.protein_properties(bl.Protein(letters))
    print(f"{name} {p['length']} {p['molecular_weight']:.1f} {p['isoelectric_point']:.2f} {p['charge']:.2f} "
          f"{p['gravy']:.3f} {p['instability_index']:.2f} {p['extinction_cystines']}")

primers = {"M13 forward": "GTAAAACGACGGCCAGT", "M13 reverse": "CAGGAAACAGCTATGAC"}
conditions = {"method": "nn", "table": "santalucia_2004", "conc": 250, "template_conc": 250,
              "mg": 1.5, "dntps": 0.2}
print("primer bases wallace nearest_neighbour")
for name, letters in primers.items():
    seq = bl.DNA(letters)
    print(f"{name} {len(letters)} {bl.tm(seq, {'method': 'wallace'}):.0f} {bl.tm(seq, conditions):.2f}")
