# Annotate variants with the gene they fall in, their type, and for SNPs
# whether they are transitions or transversions; then count per gene.
# Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
# (BED), so the variant at POS covers the BED interval [POS - 1, POS).
# Only the POS base is looked up, also for indels.
suppressPackageStartupMessages(library(biolang))

tree <- bl$interval_tree(bl$read_bed("data/va_genes.bed"))
variants <- bl$read_tsv("data/va_variants.tsv")   # chrom, pos, ref, alt

# variant() makes a Variant, which stays in the session: R holds a bl_value,
# which goes back to variant_type() and is_transition() as it is.
annotate <- function(chrom, pos, ref, alt) {
  v <- bl$variant(chrom, pos, ref, alt)
  hits <- bl$query_overlaps(tree, chrom, pos - 1L, pos)   # a data.frame
  gene <- if (nrow(hits) > 0) hits$name[1] else "intergenic"
  kind <- tolower(bl$variant_type(v))
  change <- if (kind != "snp") "-" else if (bl$is_transition(v)) "transition" else "transversion"
  data.frame(chrom = chrom, pos = pos, ref = ref, alt = alt, gene = gene, kind = kind,
             change = change)
}
annotated <- do.call(rbind, Map(annotate, variants$chrom, variants$pos, variants$ref,
                                variants$alt))

cat("chrom pos ref alt gene type change\n")
cat(sprintf("%s %d %s %s %s %s %s\n", annotated$chrom, annotated$pos, annotated$ref,
            annotated$alt, annotated$gene, annotated$kind, annotated$change), sep = "")

# Genes in byte order (method = "radix"), so intergenic comes after GENE_.
cat("gene variants snp indel\n")
for (gene in sort(unique(annotated$gene), method = "radix")) {
  rows <- annotated[annotated$gene == gene, ]
  cat(sprintf("%s %d %d %d\n", gene, nrow(rows), sum(rows$kind == "snp"),
              sum(rows$kind == "indel")))
}

ti <- sum(annotated$change == "transition")
tv <- sum(annotated$change == "transversion")
cat(sprintf("transitions %d transversions %d ti/tv %.4f\n", ti, tv, ti / tv))
