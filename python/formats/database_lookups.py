# Three questions to public databases: a record by its number, a gene by its
# Ensembl name, and what a data set at GEO is about.

import biolang as bl

# NCBI: the messenger RNA of human beta-globin, as FASTA text.
lines = bl.ncbi_fetch("NM_000518.5", "nucleotide").splitlines()
bases = "".join(lines[1:])
print(lines[0].removeprefix(">"))
print(f"{len(bases)} bases, starting {bases[:30]}")

# Ensembl: where the gene is.
gene = bl.ensembl_gene("ENSG00000244734")
print(f"{gene['symbol']} {gene['biotype']} on chromosome {gene['chromosome']}, "
      f"strand {gene['strand']}, {gene['canonical_transcript']}")

# GEO: the data set behind the airway samples.
series = bl.geo_series("GSE52778")
print(f"{series['accession']} {series['organism']}, {series['n_samples']} samples on {series['platform']}")
print(series["title"])
