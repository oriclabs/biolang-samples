# Three questions to public databases: a record by its number, a gene by its
# Ensembl name, and what a data set at GEO is about.
suppressPackageStartupMessages(library(biolang))

# NCBI: the messenger RNA of human beta-globin, as FASTA text.
lines <- strsplit(bl$ncbi_fetch("NM_000518.5", "nucleotide"), "\n")[[1]]
bases <- paste(lines[-1], collapse = "")
cat(sub("^>", "", lines[1]), "\n", sep = "")
cat(sprintf("%d bases, starting %s\n", nchar(bases), substr(bases, 1, 30)))

# Ensembl: where the gene is.
gene <- bl$ensembl_gene("ENSG00000244734")
cat(sprintf("%s %s on chromosome %s, strand %d, %s\n", gene$symbol, gene$biotype,
            gene$chromosome, gene$strand, gene$canonical_transcript))

# GEO: the data set behind the airway samples.
series <- bl$geo_series("GSE52778")
cat(sprintf("%s %s, %d samples on %s\n", series$accession, series$organism, series$n_samples,
            series$platform))
cat(series$title, "\n", sep = "")
