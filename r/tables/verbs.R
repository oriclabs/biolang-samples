# The table verbs on a small gene table: filter, mutate, group_by +
# summarize, arrange / sort_by and select. An R data.frame goes in as a
# BioLang table and every result comes back as a data.frame. Verbs that take
# a lambda run in a session with bl_eval(); the others are called directly.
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

s <- bl_session()
bl_assign("genes", genes, session = s)

# filter keeps the rows the lambda accepts; mutate adds a computed column.
expressed <- bl_eval('genes
  |> filter(|r| r.count > 50)
  |> mutate("per_kb", |r| r.count / r.length_kb)', session = s)
cat("filter count > 50, mutate per_kb = count / length_kb\n")
cat(sprintf("%s %s %d %.4f\n", expressed$gene, expressed$tissue, expressed$count,
            expressed$per_kb), sep = "")

# group_by makes one group per tissue; summarize turns each into one row.
by_tissue <- bl_eval('genes
  |> group_by("tissue")
  |> summarize(|tissue, rows| {
      tissue: tissue,
      n_genes: nrow(rows),
      total_count: sum(col(rows, "count")),
      mean_length_kb: mean(col(rows, "length_kb")),
  })
  |> arrange("tissue")', session = s)
cat("group_by tissue, summarize\n")
cat(sprintf("%s %d %d %.4f\n", by_tissue$tissue, by_tissue$n_genes, by_tissue$total_count,
            by_tissue$mean_length_kb), sep = "")

# arrange sorts by columns; a leading - sorts that column descending.
cat("arrange by tissue, then count descending\n")
sorted <- bl$arrange(genes, "tissue", "-count")
cat(sprintf("%s %s %d\n", sorted$tissue, sorted$gene, sorted$count), sep = "")

# sort_by sorts by a key computed from each row; select keeps columns.
shortest <- bl$select(bl_eval("genes |> sort_by(|r| r.length_kb)", session = s),
                      "gene", "length_kb")
cat(sprintf("sort_by length_kb, select gene and length_kb: columns %s\n", show(names(shortest))))
cat(sprintf("%s %.1f\n", shortest$gene, shortest$length_kb), sep = "")
invisible(bl_close(s))
