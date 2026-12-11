# The table verbs on a small gene table with dplyr: filter, mutate,
# group_by + summarise, arrange and select. Bioconductor itself works on
# data frames and DataFrames; dplyr is the usual way to reshape them.

suppressPackageStartupMessages(library(dplyr))

genes <- data.frame(
  gene = c("TP53", "MYC", "EGFR", "KRAS", "BRCA1"),
  tissue = c("tumor", "normal", "tumor", "normal", "tumor"),
  count = c(120L, 45L, 300L, 80L, 15L),
  length_kb = c(2.5, 1.5, 4.0, 1.2, 7.1)
)
cat(sprintf("rows %d columns [%s]\n", nrow(genes), paste(names(genes), collapse = ", ")))

expressed <- genes |>
  filter(count > 50) |>
  mutate(per_kb = count / length_kb)
cat("filter count > 50, mutate per_kb = count / length_kb\n")
cat(sprintf("%s %s %d %.4f\n", expressed$gene, expressed$tissue, expressed$count, expressed$per_kb), sep = "")

# summarise returns the groups sorted by tissue.
by_tissue <- genes |>
  group_by(tissue) |>
  summarise(n_genes = n(), total_count = sum(count), mean_length_kb = mean(length_kb)) |>
  arrange(tissue)
cat("group_by tissue, summarize\n")
cat(sprintf("%s %d %d %.4f\n", by_tissue$tissue, by_tissue$n_genes, by_tissue$total_count,
            by_tissue$mean_length_kb), sep = "")

cat("arrange by tissue, then count descending\n")
sorted <- genes |> arrange(tissue, desc(count))
cat(sprintf("%s %s %d\n", sorted$tissue, sorted$gene, sorted$count), sep = "")

shortest <- genes |> arrange(length_kb) |> select(gene, length_kb)
cat(sprintf("sort_by length_kb, select gene and length_kb: columns [%s]\n",
            paste(names(shortest), collapse = ", ")))
cat(sprintf("%s %.1f\n", shortest$gene, shortest$length_kb), sep = "")
