# Three questions to public databases: a record by its number, a gene by its
# Ensembl name, and what a data set at GEO is about. With Biopython's Entrez
# and SeqIO; Biopython has no reader for Ensembl, so that is its web address.
import json
from urllib.request import Request, urlopen

from Bio import Entrez, SeqIO

Entrez.tool = "biolang-samples"
Entrez.email = "samples@example.com"

# NCBI: the messenger RNA of human beta-globin, as FASTA text.
with Entrez.efetch(db="nucleotide", id="NM_000518.5", rettype="fasta", retmode="text") as answer:
    record = SeqIO.read(answer, "fasta")
print(record.description)
print(f"{len(record)} bases, starting {record.seq[:30]}")

# Ensembl: where the gene is.
address = "https://rest.ensembl.org/lookup/id/ENSG00000244734"
with urlopen(Request(address, headers={"Accept": "application/json"})) as answer:
    gene = json.load(answer)
print(f"{gene['display_name']} {gene['biotype']} on chromosome {gene['seq_region_name']}, "
      f"strand {gene['strand']}, {gene['canonical_transcript'].split('.')[0]}")

# GEO: the data set behind the airway samples.
with Entrez.esearch(db="gds", term="GSE52778[ACCN] AND gse[ETYP]") as answer:
    found = Entrez.read(answer)["IdList"]
with Entrez.esummary(db="gds", id=found[0]) as answer:
    series = Entrez.read(answer)[0]
print(f"{series['Accession']} {series['taxon']}, {int(series['n_samples'])} samples on GPL{series['GPL']}")
print(series["title"])
