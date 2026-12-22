# The length and GC content of each sequence in a FASTA file.
import biolang as bl

print("id length gc")
for r in bl.read_fasta("sequences.fasta").to_dicts():
    print(f"{r['id']} {bl.seq_len(r['seq'])} {bl.gc_content(r['seq']):.4f}")
