# Annotate variants with the gene they fall in, their type, and for SNPs
# whether they are transitions or transversions; then count per gene.
# Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
# (BED). GRanges are 1-based and closed, so a BED interval becomes
# start + 1 .. end. Only the POS base is looked up, also for indels.

suppressPackageStartupMessages(library(GenomicRanges))

bed <- read.delim("data/va_genes.bed", header = FALSE, col.names = c("chrom", "start", "end", "name"))
genes <- GRanges(bed$chrom, IRanges(bed$start + 1, bed$end), name = bed$name)
v <- read.delim("data/va_variants.tsv")
sites <- GRanges(v$chrom, IRanges(v$pos, width = 1))

hit <- findOverlaps(sites, genes, select = "first")
v$gene <- ifelse(is.na(hit), "intergenic", genes$name[hit])
v$kind <- ifelse(nchar(v$ref) == 1 & nchar(v$alt) == 1, "snp",
                 ifelse(nchar(v$ref) != nchar(v$alt), "indel", "mnp"))
transition <- paste0(v$ref, v$alt) %in% c("AG", "GA", "CT", "TC")
v$change <- ifelse(v$kind != "snp", "-", ifelse(transition, "transition", "transversion"))

cat("chrom pos ref alt gene type change\n")
cat(sprintf("%s %d %s %s %s %s %s\n", v$chrom, v$pos, v$ref, v$alt, v$gene, v$kind, v$change), sep = "")

cat("gene variants snp indel\n")
for (g in sort(unique(v$gene), method = "radix")) {
  rows <- v[v$gene == g, ]
  cat(sprintf("%s %d %d %d\n", g, nrow(rows), sum(rows$kind == "snp"), sum(rows$kind == "indel")))
}

ti <- sum(v$change == "transition")
tv <- sum(v$change == "transversion")
cat(sprintf("transitions %d transversions %d ti/tv %.4f\n", ti, tv, ti / tv))
