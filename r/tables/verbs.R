# The table verbs on a small gene table: filter, mutate, group_by +
# summarize, arrange / sort_by and select. An R data.frame goes in as a
# BioLang table and every table comes back as a data.frame. group_by, arrange
# and select are SDK methods. filter, mutate and summarize take a BioLang
# function, which an R function is not, so those steps are plain R here; the
# same verbs as one BioLang pipeline are in core/biolang_code.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")

# count is an R integer (L suffix), so BioLang sees Int as in the .bl version.
genes <- data.frame(
  gene = c("TP53", "MYC", "EGFR", "KRAS", "BRCA1"),
  tissue = c("tumor", "normal", "tumor", "normal", "tumor"),
  count = c(120L, 45L, 300L, 80L, 15L),
  length_kb = c(2.5, 1.5, 4.0, 1.2, 7.1)
)
cat(sprintf("rows %d columns %s\n", bl$nrow(genes), show(bl$colnames(genes))))

# filter and mutate: the genes with count > 50, and a computed column.
expressed <- genes[genes$count > 50, ]
expressed$per_kb <- expressed$count / expressed$length_kb
cat("filter count > 50, mutate per_kb = count / length_kb\n")
cat(sprintf("%s %s %d %.4f\n", expressed$gene, expressed$tissue, expressed$count,
            expressed$per_kb), sep = "")

# group_by gives a named list, tissue to that tissue's rows; one line per
# group is the summarize step.
cat("group_by tissue, summarize\n")
groups <- bl$group_by(genes, "tissue")
for (tissue in sort(names(groups))) {
  rows <- groups[[tissue]]
  cat(sprintf("%s %d %d %.4f\n", tissue, bl$nrow(rows), bl$sum(rows$count), bl$mean(rows$length_kb)))
}

# arrange sorts by columns; a leading - sorts that column descending.
cat("arrange by tissue, then count descending\n")
sorted <- bl$arrange(genes, "tissue", "-count")
cat(sprintf("%s %s %d\n", sorted$tissue, sorted$gene, sorted$count), sep = "")

# Sorting by one column is arrange again; select keeps columns.
shortest <- bl$select(bl$arrange(genes, "length_kb"), "gene", "length_kb")
cat(sprintf("sort_by length_kb, select gene and length_kb: columns %s\n", show(names(shortest))))
cat(sprintf("%s %.1f\n", shortest$gene, shortest$length_kb), sep = "")
