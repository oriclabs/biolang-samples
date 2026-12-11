# Provenance and checkpoints, which only BioLang has: with_provenance wraps a
# value with a record of where it came from, provenance reads that record
# back, provenance_chain follows the parent links, and checkpoint /
# resume_checkpoint save a value under a name and fetch it again.
# A wrapped value is a named list (`__value`, `__provenance`) in R, so it can
# be passed back as another step's parent.
#
# Only deterministic things are printed: with_provenance stamps each record
# with the current time, so the sample checks the timestamp's form, not its
# value. checkpoint writes ~/.biolang/checkpoints/<name>.json.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")
lower <- function(b) tolower(as.character(b))
sorted_names <- function(x) sort(names(x), method = "radix")
operations <- function(chain) vapply(chain, function(p) p$operation, character(1))

counts <- c(12L, 7L, 30L, 5L, 18L)

# Three steps, each wrapping its result and pointing at the step before.
loaded <- bl$with_provenance(counts, list(operation = "load", source = "inline list"))
values <- loaded$`__value`
kept <- bl$with_provenance(values[values >= 10], list(operation = "filter", rule = "x >= 10", parent = loaded))
total <- bl$with_provenance(sum(kept$`__value`), list(operation = "sum", parent = kept))

cat(sprintf("wrapped keys %s\n", show(sorted_names(total))))
cat(sprintf("values load %s filter %s sum %d\n", show(loaded$`__value`), show(kept$`__value`), total$`__value`))

meta <- bl$provenance(total)
meta_keys <- setdiff(sorted_names(meta), "parent")
cat(sprintf("provenance keys %s operation %s\n", show(meta_keys), meta$operation))
rfc3339 <- "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$"
cat(sprintf("provenance timestamp is RFC 3339 %s\n", lower(bl$regex_match(meta$timestamp, rfc3339))))
cat(sprintf("provenance filter rule %s source %s\n", bl$provenance(kept)$rule, bl$provenance(loaded)$source))

# The chain runs from the last step back to the first.
chain <- bl$provenance_chain(total)
cat(sprintf("chain length %d operations %s\n", length(chain), show(operations(chain))))
cat(sprintf("chain from filter %s\n", show(operations(bl$provenance_chain(kept)))))

# A string as the metadata is taken as the operation's name.
scaled <- bl$provenance(bl$with_provenance(2.5, "scale"))
cat(sprintf("string meta keys %s operation %s\n", show(sorted_names(scaled)), scaled$operation))

# Values without provenance: nil comes back as NULL, an empty list as list().
nil_text <- function(x) if (is.null(x)) "nil" else show(x)
cat(sprintf("provenance of a plain list %s of a string %s\n", nil_text(bl$provenance(counts)),
            nil_text(bl$provenance("text"))))
cat(sprintf("chain of a plain list %s\n", show(bl$provenance_chain(counts))))

# Checkpoints: checkpoint returns its value unchanged; resume_checkpoint gives
# back what was saved under the name (its printed text), and NULL for a name
# never saved.
summary <- list(genes = c("TP53", "BRCA1"), kept = length(kept$`__value`), total = total$`__value`)
saved <- bl$checkpoint("biolang_samples_core_provenance", summary)
cat(sprintf("checkpoint returns its value %s\n", lower(identical(saved, summary))))
resumed <- bl$resume_checkpoint("biolang_samples_core_provenance")
cat(sprintf("resume_checkpoint text %s\n", bl$str(resumed)))
cat(sprintf("resume_checkpoint same text as saved %s\n", lower(bl$str(resumed) == bl$str(summary))))
cat(sprintf("resume_checkpoint never saved %s\n",
            nil_text(bl$resume_checkpoint("biolang_samples_core_provenance_never_saved"))))
