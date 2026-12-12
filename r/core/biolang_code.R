# Running BioLang code from R. The other samples call BioLang's builtins as R
# functions and need none of this; code is for what those cannot do, or do
# more slowly (see "SDK methods or BioLang code?" in the README).
# Data always goes in as a variable or an argument, never pasted into the code
# with paste() or sprintf(): it then arrives as it is, whatever quotes it
# holds, and text from a file or a user can never run as code.
# Errors and sessions have a sample of their own: core/errors_sessions.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")
true_false <- function(x) if (x) "true" else "false"

# 1. bl_eval() runs code and returns the value of its last expression.
cat("1. run BioLang code\n")
cat(sprintf("gc content of GGCCATTA %.1f\n", bl_eval('gc_content(dna"GGCCATTA")')))

# 2. bl_assign() makes a BioLang variable from an R value. A named list
#    becomes a Record, NULL becomes nil and a data.frame a Table. A one-item
#    vector is a single value, and 42L (not 42) is an Int.
cat("2. send data in\n")
genes <- data.frame(
  gene = c("TP53", "MYC", "EGFR", "KRAS", "BRCA1"),
  tissue = c("tumor", "normal", "tumor", "normal", "tumor"),
  count = c(120L, 45L, 300L, 80L, 15L),
  length_kb = c(2.5, 1.5, 4.0, 1.25, 7.1)
)
bl_assign("count", 42L)
bl_assign("ratio", 0.5)
bl_assign("name", "O'Brien said \"hi\" {1 + 1}")
bl_assign("scores", c(5.1, 4.8, 6.2))
bl_assign("gene", list(name = "TP53", start = 7668402L))
bl_assign("missing", NULL)
bl_assign("genes", genes)
cat(sprintf("count %s\n", bl_eval("typeof(count)")))
cat(sprintf("ratio %s\n", bl_eval("typeof(ratio)")))
cat(sprintf("name %s, %d characters\n", bl_eval("typeof(name)"), bl_eval("len(name)")))
cat(sprintf("scores %s\n", bl_eval("typeof(scores)")))
cat(sprintf("gene %s\n", bl_eval("typeof(gene)")))
cat(sprintf("missing %s\n", bl_eval("typeof(missing)")))
cat(sprintf("genes %s\n", bl_eval("typeof(genes)")))

# 3. Results come back as R's own types: numbers, strings, vectors, named
#    lists, NULL, and a data.frame for a Table.
cat("3. get data out\n")
cat(sprintf("number %.4f\n", bl_eval("mean(scores)")))
cat(sprintf("text %s\n", bl_eval("gene.name")))
cat(sprintf("list %s\n", show(bl_eval("sort(scores)"))))
longer <- bl_eval("{name: gene.name, end: gene.start + 19149}")
cat(sprintf("record %s %d\n", longer$name, longer$end))
cat(sprintf("missing %s\n", true_false(is.null(bl_eval("missing")))))
back <- bl_eval("genes")
cat(sprintf("table %d rows, first %s %d\n", nrow(back), back$gene[1], back$count[1]))

# 4. A function defined once stays in the session; bl_call() runs it by name
#    with R values.
invisible(bl_eval('
fn reads_per_kb(count, length_kb) {
    if length_kb <= 0.0 { error("length_kb must be above 0") }
    count / length_kb
}
'))
cat("4. define a BioLang function once\n")
cat(sprintf("reads_per_kb(120, 2.5) %.4f\n", bl_call("reads_per_kb", 120L, 2.5)))

# 5. An ordinary R function around it: its callers see no BioLang code.
reads_per_kb <- function(count, length_kb) bl_call("reads_per_kb", count, length_kb)
cat("5. wrap it in a function\n")
for (i in seq_len(nrow(genes))) {
  cat(sprintf("%s %.4f\n", genes$gene[i], reads_per_kb(genes$count[i], genes$length_kb[i])))
}

# 6. A Variant has no R type. It stays in the engine; R holds a bl_value and
#    passes it back to code or to a builtin, and to_record() gives its fields.
#    R frees it when no variable holds it. An interval tree is a table, so it
#    comes out as a data.frame and goes back in as one.
cat("6. values that stay in the engine\n")
v <- bl_eval('variant("chr1", 150, "A", "G")')
bl_assign("v", v)
fields <- bl_call("to_record", v)
cat(sprintf("variant %s %d snp %s transition %s\n", fields$chrom, fields$pos,
            true_false(bl_eval("is_snp(v)")), true_false(bl_call("is_transition", v))))
regions <- data.frame(chrom = c("chr1", "chr1"), start = c(100L, 400L), end = c(200L, 900L),
                      name = c("GENE_A", "GENE_B"))
tree <- bl_call("interval_tree", regions)
hits <- bl_call("query_overlaps", tree, fields$chrom, fields$pos - 1L, fields$pos)
cat(sprintf("interval tree %s\n", hits$name[1]))
rm(v)

# 7. An error in the code is an R condition of class biolang_error.
cat("7. an error in the code\n")
tryCatch(reads_per_kb(120L, 0), biolang_error = function(e) {
  found <- grepl("length_kb must be above 0", conditionMessage(e), fixed = TRUE)
  cat(sprintf("caught: %s\n", true_false(found)))
})

# 8. One job twice: reads per kb of the genes with count > 20, averaged for
#    each tissue. With methods, the steps that take a function are plain R,
#    and every step sends the table over again. The pipeline gets it once.
cat("8. one job, two ways\n")
by_methods <- function(genes) {
  kept <- genes[genes$count > 20, ]
  kept$per_kb <- kept$count / kept$length_kb
  groups <- bl$group_by(kept, "tissue")
  tissues <- sort(names(groups))
  data.frame(
    tissue = tissues,
    genes = vapply(groups[tissues], function(rows) as.integer(bl$nrow(rows)), integer(1)),
    mean_per_kb = vapply(groups[tissues], function(rows) bl$mean(rows$per_kb), numeric(1))
  )
}

invisible(bl_eval('
fn per_kb_by_tissue(genes) {
    genes
        |> filter(|g| g.count > 20)
        |> mutate("per_kb", |g| g.count / g.length_kb)
        |> group_by("tissue")
        |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, "per_kb"))})
        |> arrange("tissue")
}
'))
by_pipeline <- function(genes) bl_call("per_kb_by_tissue", genes)

print_summary <- function(way, s) {
  cat(way, "\n", sep = "")
  cat(sprintf("%s %d %.4f\n", s$tissue, s$genes, s$mean_per_kb), sep = "")
}
print_summary("methods", by_methods(genes))
print_summary("pipeline", by_pipeline(genes))
