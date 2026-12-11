# The small utilities, one or two lines each: strings, regular expressions,
# hashes, base64, dates, JSON, records, type checks, maths, lists, sets,
# genomic coordinate systems and ICD-10 codes, in R (base, jsonlite, openssl).
# Dates are fixed (never "now"); month and day names use the C locale.
# Rounding avoids ties. substr() counts from 1, so BioLang's 0-based start 2
# is R's 3.

invisible(Sys.setlocale("LC_TIME", "C"))
show <- function(x) {
  # A value as BioLang prints it: lists in brackets, true/false, no quotes.
  if (is.list(x)) return(paste0("[", paste(vapply(x, show, ""), collapse = ", "), "]"))
  if (is.logical(x)) return(tolower(as.character(x)))
  as.character(x)
}
show_vec <- function(x) show(as.list(x))
say <- function(...) cat(..., "\n", sep = "")
pad <- function(s, width, ch) strrep(ch, max(0, width - nchar(s)))

# Strings
say("upper ", toupper(trimws("  brca1 exon 11  ")))
say("pad ", pad("42", 6, "0"), "42", " ", "ab", pad("ab", 5, "."))
say("replace ", gsub(":", "_", "chr1:100:200", fixed = TRUE))
say("split ", show_vec(strsplit("chr1:100-200", ":", fixed = TRUE)[[1]]))
say("substr ", substr("ATGCGTAC", 3, 3 + 3 - 1))

# Regular expressions
region <- "^chr[0-9XY]+:[0-9]+-[0-9]+$"
say("regex match ", show(grepl(region, "chr12:1500-2600")), " ", show(grepl(region, "chr12:1500")))
say("regex find_all ", show_vec(regmatches("rs123 and rs4567, rs89", gregexpr("rs[0-9]+", "rs123 and rs4567, rs89"))[[1]]))
say("regex replace ", gsub("[0-9]+", "#", "a1b22c333"))
parts <- regmatches("chr12:1500-2600", regexec("^(chr[0-9XY]+):([0-9]+)-([0-9]+)$", "chr12:1500-2600"))[[1]]
say("regex captures ", parts[2], " ", parts[3], " ", parts[4])

# Hashes and base64 of the UTF-8 bytes of a string
say("md5 ", openssl::md5("ACGTACGT"))
say("sha256 ", openssl::sha256("ACGTACGT"))
say("base64 ", jsonlite::base64_enc("BioLang"), " ", rawToChar(jsonlite::base64_dec("QmlvTGFuZw==")))

# Dates
day <- as.Date("11/03/2026", format = "%d/%m/%Y")
say("date ", format(day, "%Y-%m-%d"), " plus 30 days ", format(day + 30, "%Y-%m-%d"))
say("date days to 2026-12-25 ", as.integer(as.Date("2026-12-25") - day))
say("date weekday ", format(day, "%A"), " format ", format(day, "%d %B %Y"))

# JSON
record <- jsonlite::fromJSON('{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}')
say("json keys ", show_vec(sort(names(record), method = "radix")))
say("json gene ", record$gene, " exons ", show_vec(record$exons), " score ", sprintf("%.4f", record$score), " ok ", show(record$ok))
say(jsonlite::toJSON(list(chrom = "chr17", gene = "TP53", start = 7668402L), auto_unbox = TRUE, pretty = TRUE))

# Records (named lists)
gene <- list(gene = "TP53", chrom = "chr17")
placed <- modifyList(gene, list(chrom = "17", start = 7668402L))
say("record merge ", show_vec(sort(names(placed), method = "radix")), " chrom ", placed$chrom, " start ", placed$start)
say("record has_key gene ", show("gene" %in% names(gene)), " start ", show("start" %in% names(gene)))

# Type checks (R numbers are doubles unless written 42L)
kind <- function(v) {
  if (is.null(v)) "nil" else if (is.list(v) && !is.null(names(v))) "record" else if (is.list(v)) "list"
  else if (is.logical(v)) "bool" else if (is.integer(v)) "int" else if (is.double(v)) "float"
  else if (is.character(v)) "str" else "other"
}
say("types ", show_vec(sapply(list(42L, 4.2, "x", TRUE, NULL, list(1), list(a = 1)), kind)))

# Maths
say(sprintf("math floor %d ceil %d floor %d ceil %d", floor(2.7), ceiling(2.1), floor(-2.5), ceiling(-2.5)))
say(sprintf("math log %.4f log10 %.4f log2 %.4f exp %.4f sqrt %.4f", log(10), log10(1000), log2(8), exp(1), sqrt(2)))
say(sprintf("math round %.2f %.1f %.2f", round(3.14159, 2), round(-2.71828, 1), round(1234.5678, 2)))

# Lists and higher-order functions
xs <- c(5, 3, 8, 1, 9, 2)
odd <- Filter(function(x) x %% 2 == 1, xs)
say("list map ", show_vec(sapply(xs, function(x) x * 2)), " filter ", show_vec(odd),
    " reduce ", Reduce(`+`, xs, 0))
letters3 <- c("a", "b", "c")
say("list zip ", show(Map(list, letters3, 1:3, USE.NAMES = FALSE)),
    " enumerate ", show(Map(list, seq_along(letters3) - 1, letters3, USE.NAMES = FALSE)))
say("list flatten ", show_vec(unlist(list(c(1, 2), 3, c(), c(4, 5)))), " unique ", show_vec(unique(c(3, 1, 3, 2, 1))))
fruit <- c("kiwi", "fig", "banana")
say("list sort ", show_vec(sort(xs)), " sort_by length ", show_vec(fruit[order(nchar(fruit))]))

# Sets, printed sorted: a set has no order.
a <- c("TP53", "BRCA1", "EGFR")
b <- c("EGFR", "MYC", "TP53")
sorted <- function(s) show_vec(sort(s, method = "radix"))
say("set union ", sorted(union(a, b)), " intersection ", sorted(intersect(a, b)), " difference ", sorted(setdiff(a, b)))

# Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
# 1-based closed [s, e] is 0-based half-open [s - 1, e); a VCF POS p is [p - 1, p).
say("coord gff 1001-2000 to bed ", 1001 - 1, "-", 2000)
say("coord bed 1000-2000 to gff ", 1000 + 1, "-", 2000)
say("coord vcf pos 1001 to bed ", 1001 - 1, "-", 1001)

# ICD-10 codes: the chapter is found from the first code of each chapter.
starts <- c(A00 = 1, C00 = 2, D50 = 3, E00 = 4, F00 = 5, G00 = 6, H00 = 7, H60 = 8, I00 = 9,
            J00 = 10, K00 = 11, L00 = 12, M00 = 13, N00 = 14, O00 = 15, P00 = 16, Q00 = 17,
            R00 = 18, S00 = 19, U00 = 22, V01 = 20, Z00 = 21)  # WHO ICD-10, in code order
for (code in c("E11.9", "I21.0", "J45.9", "Z00.0")) {
  chapter <- starts[[max(which(names(starts) <= substr(code, 1, 3)))]]
  say("icd ", code, " chapter ", chapter, " ", as.character(as.roman(chapter)))
}
raw <- toupper(trimws("e119"))
say("icd normalize e119 ", if (nchar(raw) > 3) paste0(substr(raw, 1, 3), ".", substring(raw, 4)) else raw)
