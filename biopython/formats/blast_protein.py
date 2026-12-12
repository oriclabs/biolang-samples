# BLAST results, a protein's properties and primer melting temperatures.
#
# The search is blastn's, of two pieces of phage phiX174, saved as XML. Each row
# is one alignment (HSP); the best of a query is the one with the highest bit
# score. Positions are 1-based with both ends included. Melting temperatures
# are by the nearest-neighbour model (SantaLucia & Hicks 2004 values) at 50 mM
# sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each primer.

from Bio import SearchIO
from Bio.SeqUtils import MeltingTemp as mt
from Bio.SeqUtils.ProtParam import ProteinAnalysis

print("query length hsps best_hit identity aligned covered evalue bits strand")
for query in SearchIO.parse("data/phage_blastn.xml", "blast-xml"):
    best = max(query.hsps, key=lambda h: h.bitscore)
    identity = 100 * best.ident_num / best.aln_span
    covered = 100 * best.query_span / query.seq_len
    accession = best.hit_id.split("|")[3]
    # SearchIO counts from 0 and puts the lower position first.
    place = f"{accession}:{best.hit_start + 1}-{best.hit_end}"
    strand = "+" if best.hit_strand == 1 else "-"
    print(f"{query.id} {query.seq_len} {len(query.hsps)} {place} {identity:.2f} {best.aln_span} "
          f"{covered:.1f} {best.evalue:.3e} {best.bitscore:.1f} {strand}")

proteins = {
    "ubiquitin": "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG",
    "lysozyme": "KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPCSALLS"
                "SDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL",
}
print("protein residues daltons pI charge_pH7 gravy instability extinction")
for name, letters in proteins.items():
    p = ProteinAnalysis(letters)
    cystines = p.molar_extinction_coefficient()[1]
    print(f"{name} {len(letters)} {p.molecular_weight():.1f} {p.isoelectric_point():.2f} "
          f"{p.charge_at_pH(7):.2f} {p.gravy():.3f} {p.instability_index():.2f} {cystines}")

primers = {"M13 forward": "GTAAAACGACGGCCAGT", "M13 reverse": "CAGGAAACAGCTATGAC"}
print("primer bases wallace nearest_neighbour")
for name, seq in primers.items():
    wallace = mt.Tm_Wallace(seq)
    nn = mt.Tm_NN(seq, nn_table=mt.DNA_NN4, dnac1=250, dnac2=250, Na=50, Mg=1.5, dNTPs=0.2)
    print(f"{name} {len(seq)} {wallace:.0f} {nn:.2f}")
