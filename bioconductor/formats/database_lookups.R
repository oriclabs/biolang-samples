# Three questions to public databases: a record by its number, a gene by its
# Ensembl name, and what a data set at GEO is about. With Biostrings, and the
# web addresses of the databases.
suppressPackageStartupMessages({
  library(Biostrings)
  library(jsonlite)
})
ask <- function(address) fromJSON(url(address, headers = c(Accept = "application/json")), simplifyVector = FALSE)
ncbi <- "https://eutils.ncbi.nlm.nih.gov/entrez/eutils"

# NCBI: the messenger RNA of human beta-globin, as FASTA text.
file <- tempfile(fileext = ".fasta")
download.file(paste0(ncbi, "/efetch.fcgi?db=nucleotide&id=NM_000518.5&rettype=fasta&retmode=text"), file, quiet = TRUE)
record <- readDNAStringSet(file)
cat(names(record), "\n")
cat(sprintf("%d bases, starting %s\n", width(record), subseq(record, 1, 30)))

# Ensembl: where the gene is.
gene <- ask("https://rest.ensembl.org/lookup/id/ENSG00000244734")
cat(sprintf("%s %s on chromosome %s, strand %d, %s\n", gene$display_name, gene$biotype, gene$seq_region_name,
            gene$strand, sub("[.].*", "", gene$canonical_transcript)))

# GEO: the data set behind the airway samples.
term <- URLencode("GSE52778[ACCN] AND gse[ETYP]", reserved = TRUE)
found <- ask(paste0(ncbi, "/esearch.fcgi?db=gds&retmode=json&term=", term))$esearchresult$idlist[[1]]
series <- ask(paste0(ncbi, "/esummary.fcgi?db=gds&retmode=json&id=", found))$result[[found]]
cat(sprintf("%s %s, %d samples on GPL%s\n", series$accession, series$taxon, series$n_samples, series$gpl))
cat(series$title, "\n")
