"""Writes data/primate_cytb.fa: the mitochondrial cytochrome b gene of six primates.

    python data/fetch_primate_cytb.py

Plain Python 3, no packages; needs the network. The genes are the CYTB coding
sequences of six RefSeq mitochondrial genomes, read from NCBI E-utilities, with
the species' common name in place of the accession. The gene ends in a bare T
that the cell completes to a TAA stop; it is left off, which leaves 1140 bases
without gaps in every species, so the sequences are aligned as they are. NCBI
places no restrictions on the use of RefSeq records.
"""

import re
import time
from pathlib import Path
from urllib.request import urlopen

URL = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id={}&rettype=fasta_cds_na&retmode=text"
GENOMES = [
    ("human", "NC_012920.1"),
    ("chimpanzee", "NC_001643.1"),
    ("gorilla", "NC_001645.1"),
    ("orangutan", "NC_001646.1"),
    ("gibbon", "NC_002082.1"),
    ("macaque", "NC_005943.1"),
]


def main() -> None:
    lines = []
    for name, accession in GENOMES:
        with urlopen(URL.format(accession)) as reply:
            records = reply.read().decode().split(">")[1:]
        record = next(r for r in records if "[gene=CYTB]" in r)
        header, sequence = record.split("\n", 1)
        gene = "".join(sequence.split())
        assert len(gene) == 1141 and gene.endswith("T"), (name, len(gene))
        place = re.search(r"\[location=([^]]+)\]", header).group(1)
        lines.append(f">{name} {accession}:{place} CYTB")
        lines += [gene[i : min(i + 60, 1140)] for i in range(0, 1140, 60)]
        time.sleep(0.5)  # NCBI asks for at most three requests a second.
    out = Path(__file__).with_name("primate_cytb.fa")
    out.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(f"wrote {out} ({len(GENOMES)} sequences)")


if __name__ == "__main__":
    main()
