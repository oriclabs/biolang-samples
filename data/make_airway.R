# Writes data/airway_counts.tsv and data/airway_samples.tsv from the
# Bioconductor package airway (read counts by Michael Love, LGPL):
#
#   BiocManager::install("airway")
#   Rscript data/make_airway.R
#
# The study: Himes et al. (2014), "RNA-Seq Transcriptome Profiling Identifies
# CRISPLD2 as a Glucocorticoid Responsive Gene that Modulates Cytokine Function
# in Airway Smooth Muscle Cells", PLoS ONE 9(6): e99625, GEO series GSE52778.
# Four human airway smooth muscle cell lines, each untreated ("untrt") and
# treated with dexamethasone ("trt").

suppressPackageStartupMessages(library(SummarizedExperiment))
data(airway, package = "airway")

save <- function(table, path) {
  file <- file(path, "wb") # the same line ends on every system
  write.table(table, file, sep = "\t", quote = FALSE, row.names = FALSE)
  close(file)
}
save(data.frame(gene = rownames(airway), assay(airway)), "data/airway_counts.tsv")
samples <- colData(airway)
save(data.frame(sample = rownames(samples), cell = samples$cell, dex = samples$dex), "data/airway_samples.tsv")
