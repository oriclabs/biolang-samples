# The small builtins, one or two lines each, called on R values: strings,
# regular expressions, hashes, base64, dates, JSON, records, type checks,
# maths, lists, sets, genomic coordinate systems and ICD-10 codes.
# Dates are fixed (never "now"). Rounding avoids ties: BioLang rounds halves
# away from zero, R to even. substr and enumerate count from 0.
suppressPackageStartupMessages(library(biolang))

show <- function(x) paste0("[", paste(x, collapse = ", "), "]")
# Nested lists, as BioLang prints them: [[a, 1], [b, 2]].
show_nested <- function(x) show(vapply(x, function(e) show(unlist(e)), character(1)))
lower <- function(b) tolower(as.character(b))

# Strings
cat("upper ", bl$upper(bl$trim("  brca1 exon 11  ")), "\n", sep = "")
cat("pad ", bl$pad_left("42", 6L, "0"), " ", bl$pad_right("ab", 5L, "."), "\n", sep = "")
cat("replace ", bl$str_replace("chr1:100:200", ":", "_"), "\n", sep = "")
cat("split ", show(bl$split("chr1:100-200", ":")), "\n", sep = "")
cat("substr ", bl$substr("ATGCGTAC", 2L, 3L), "\n", sep = "")

# Regular expressions
region <- "^chr[0-9XY]+:[0-9]+-[0-9]+$"
cat(sprintf("regex match %s %s\n", lower(bl$regex_match("chr12:1500-2600", region)),
            lower(bl$regex_match("chr12:1500", region))))
cat("regex find_all ", show(bl$regex_find_all("rs123 and rs4567, rs89", "rs[0-9]+")), "\n", sep = "")
cat("regex replace ", bl$regex_replace("a1b22c333", "[0-9]+", "#"), "\n", sep = "")
# The whole match first, then the groups; R counts from 1.
parts <- bl$regex_captures("chr12:1500-2600", "^(chr[0-9XY]+):([0-9]+)-([0-9]+)$")
cat(sprintf("regex captures %s %s %s\n", parts[2], parts[3], parts[4]))

# Hashes and base64 of the UTF-8 bytes of a string
cat("md5 ", bl$md5("ACGTACGT"), "\n", sep = "")
cat("sha256 ", bl$sha256("ACGTACGT"), "\n", sep = "")
cat("base64 ", bl$base64_encode("BioLang"), " ", bl$base64_decode("QmlvTGFuZw=="), "\n", sep = "")

# Dates (date_parse returns an ISO 8601 date-time string)
day <- bl$date_parse("11/03/2026", "%d/%m/%Y")
later <- bl$date_add(day, 30L, "days")
cat("date ", bl$date_format(day, "%Y-%m-%d"), " plus 30 days ", bl$date_format(later, "%Y-%m-%d"),
    "\n", sep = "")
cat(sprintf("date days to 2026-12-25 %d\n", bl$date_diff("2026-12-25", day, "days")))
cat("date weekday ", bl$weekday(day), " format ", bl$date_format(day, "%d %B %Y"), "\n", sep = "")

# JSON: an object comes back as a named list.
text <- '{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}'
record <- bl$json_parse(text)
cat("json keys ", show(sort(names(record), method = "radix")), "\n", sep = "")
cat(sprintf("json gene %s exons %s score %.4f ok %s\n", record$gene, show(record$exons),
            record$score, lower(record$ok)))
cat(bl$json_stringify(list(chrom = "chr17", gene = "TP53", start = 7668402L)), "\n", sep = "")

# Records are named lists.
gene <- list(gene = "TP53", chrom = "chr17")
placed <- bl$merge(gene, list(chrom = "17", start = 7668402L))
cat(sprintf("record merge %s chrom %s start %d\n", show(sort(names(placed), method = "radix")),
            placed$chrom, placed$start))
cat(sprintf("record has_key gene %s start %s\n", lower(bl$has_key(gene, "gene")),
            lower(bl$has_key(gene, "start"))))

# Type checks. 42L is an Int and 4.2 a Float; NULL is nil; list(1L) is a list
# of one (a bare 1L would be a single Int); a named list is a record.
kind <- function(v) {
  if (bl$is_bool(v)) "bool" else if (bl$is_int(v)) "int" else if (bl$is_float(v)) "float"
  else if (bl$is_str(v)) "str" else if (bl$is_nil(v)) "nil" else if (bl$is_list(v)) "list"
  else if (bl$is_record(v)) "record" else "other"
}
values <- list(42L, 4.2, "x", TRUE, NULL, list(1L), list(a = 1L))
cat("types ", show(vapply(values, kind, character(1))), "\n", sep = "")

# Maths: floor and ceil return integers.
cat(sprintf("math floor %d ceil %d floor %d ceil %d\n", bl$floor(2.7), bl$ceil(2.1),
            bl$floor(-2.5), bl$ceil(-2.5)))
cat(sprintf("math log %.4f log10 %.4f log2 %.4f exp %.4f sqrt %.4f\n", bl$log(10.0),
            bl$log10(1000.0), bl$log2(8.0), bl$exp(1.0), bl$sqrt(2.0)))
cat(sprintf("math round %.2f %.1f %.2f\n", bl$round(3.14159, 2L), bl$round(-2.71828, 1L),
            bl$round(1234.5678, 2L)))

# Lists and higher-order functions. The lambdas are BioLang code, run with
# bl_eval() on R vectors bound as xs.
xs <- c(5L, 3L, 8L, 1L, 9L, 2L)
on_xs <- function(code) bl_eval(code, bindings = list(xs = xs))
cat(sprintf("list map %s filter %s reduce %d\n", show(on_xs("xs |> map(|x| x * 2)")),
            show(on_xs("xs |> filter(|x| x % 2 == 1)")), on_xs("xs |> reduce(0, |a, b| a + b)")))
letters3 <- c("a", "b", "c")
cat(sprintf("list zip %s enumerate %s\n", show_nested(bl$zip(letters3, 1:3)),
            show_nested(bl$enumerate(letters3))))
cat(sprintf("list flatten %s unique %s\n",
            show(bl$flatten(list(c(1L, 2L), I(3L), integer(0), c(4L, 5L)))),
            show(bl$unique(c(3L, 1L, 3L, 2L, 1L)))))
fruit <- c("kiwi", "fig", "banana")
cat(sprintf("list sort %s sort_by length %s\n", show(bl$sort(xs)),
            show(bl_eval("fruit |> sort_by(|s| len(s))", bindings = list(fruit = fruit)))))

# Sets: bl_as_set() makes one; a set has no order, so collect() it to a list
# and sort it before printing. The sort is R's: a one-element list comes back
# as a length-one vector, which BioLang's sort() would receive as a string.
a <- bl_as_set(c("TP53", "BRCA1", "EGFR"))
b <- bl_as_set(c("EGFR", "MYC", "TP53"))
sorted <- function(s) show(sort(bl$collect(s), method = "radix"))
cat(sprintf("set union %s intersection %s difference %s\n", sorted(bl$union(a, b)),
            sorted(bl$intersection(a, b)), sorted(bl$difference(a, b))))

# Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
bed <- bl$coord_convert(bl$coord_gff(list(chrom = "chr1", start = 1001L, end = 2000L)), "bed")
gff <- bl$coord_convert(bl$coord_bed(list(chrom = "chr1", start = 1000L, end = 2000L)), "gff")
site <- bl$coord_convert(bl$coord_vcf(list(chrom = "chr1", pos = 1001L)), "bed")
cat(sprintf("coord gff 1001-2000 to bed %d-%d\n", bed$start, bed$end))
cat(sprintf("coord bed 1000-2000 to gff %d-%d\n", gff$start, gff$end))
cat(sprintf("coord vcf pos 1001 to bed %d-%d\n", site$start, site$end))

# ICD-10 codes: the chapter a code falls in, and a cleaned-up code.
for (code in c("E11.9", "I21.0", "J45.9", "Z00.0")) {
  chapter <- bl$icd_chapter(code)
  cat(sprintf("icd %s chapter %d %s\n", code, chapter$chapter, chapter$roman))
}
cat("icd normalize e119 ", bl$icd_normalize("e119"), "\n", sep = "")
