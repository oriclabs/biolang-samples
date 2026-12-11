# The small builtins, one or two lines each, called with Python values:
# strings, regular expressions, hashes, base64, dates, JSON, records, type
# checks, maths, lists, sets, genomic coordinate systems and ICD-10 codes.
# Dates are fixed (never "now"). Rounding avoids ties: BioLang rounds halves
# away from zero, Python and R to even. substr and enumerate count from 0.
# The list functions that take a lambda run as BioLang code with bl.eval().

import biolang as bl


def show(v):
    """Print a value the way BioLang does: [a, 1], true, nil."""
    if isinstance(v, bool):
        return str(v).lower()
    if v is None:
        return "nil"
    if isinstance(v, (list, tuple)):
        return "[" + ", ".join(show(x) for x in v) + "]"
    return str(v)


# Strings
print("upper " + bl.upper(bl.trim("  brca1 exon 11  ")))
print("pad " + bl.pad_left("42", 6, "0") + " " + bl.pad_right("ab", 5, "."))
print("replace " + bl.str_replace("chr1:100:200", ":", "_"))
print("split " + show(bl.split("chr1:100-200", ":")))
print("substr " + bl.substr("ATGCGTAC", 2, 3))

# Regular expressions
region = "^chr[0-9XY]+:[0-9]+-[0-9]+$"
print(f"regex match {show(bl.regex_match('chr12:1500-2600', region))} {show(bl.regex_match('chr12:1500', region))}")
print("regex find_all " + show(bl.regex_find_all("rs123 and rs4567, rs89", "rs[0-9]+")))
print("regex replace " + bl.regex_replace("a1b22c333", "[0-9]+", "#"))
parts = bl.regex_captures("chr12:1500-2600", "^(chr[0-9XY]+):([0-9]+)-([0-9]+)$")
print(f"regex captures {parts[1]} {parts[2]} {parts[3]}")

# Hashes and base64 of the UTF-8 bytes of a string
print("md5 " + bl.md5("ACGTACGT"))
print("sha256 " + bl.sha256("ACGTACGT"))
print("base64 " + bl.base64_encode("BioLang") + " " + bl.base64_decode("QmlvTGFuZw=="))

# Dates (date_parse returns an ISO 8601 date-time string)
day = bl.date_parse("11/03/2026", "%d/%m/%Y")
later = bl.date_add(day, 30, "days")
print("date " + bl.date_format(day, "%Y-%m-%d") + " plus 30 days " + bl.date_format(later, "%Y-%m-%d"))
print("date days to 2026-12-25 " + str(bl.date_diff("2026-12-25", day, "days")))
print("date weekday " + bl.weekday(day) + " format " + bl.date_format(day, "%d %B %Y"))

# JSON: json_parse gives a dict; json_stringify takes one.
text = '{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}'
record = bl.json_parse(text)
print("json keys " + show(bl.sort(bl.keys(record))))
print(f"json gene {record['gene']} exons {show(record['exons'])} score {record['score']:.4f} ok {show(record['ok'])}")
print(bl.json_stringify({"chrom": "chr17", "gene": "TP53", "start": 7668402}))

# Records are dicts in Python.
gene = {"gene": "TP53", "chrom": "chr17"}
placed = bl.merge(gene, {"chrom": "17", "start": 7668402})
print(f"record merge {show(bl.sort(bl.keys(placed)))} chrom {placed['chrom']} start {placed['start']}")
print(f"record has_key gene {show(bl.has_key(gene, 'gene'))} start {show(bl.has_key(gene, 'start'))}")


# Type checks on Python values as BioLang receives them
def kind(v):
    checks = [("bool", bl.is_bool), ("int", bl.is_int), ("float", bl.is_float), ("str", bl.is_str),
              ("nil", bl.is_nil), ("list", bl.is_list), ("record", bl.is_record)]
    return next((name for name, check in checks if check(v)), "other")


print("types " + show([kind(v) for v in [42, 4.2, "x", True, None, [1], {"a": 1}]]))

# Maths
print(f"math floor {bl.floor(2.7)} ceil {bl.ceil(2.1)} floor {bl.floor(-2.5)} ceil {bl.ceil(-2.5)}")
print(f"math log {bl.log(10.0):.4f} log10 {bl.log10(1000.0):.4f} log2 {bl.log2(8.0):.4f} "
      f"exp {bl.exp(1.0):.4f} sqrt {bl.sqrt(2.0):.4f}")
print(f"math round {bl.round(3.14159, 2):.2f} {bl.round(-2.71828, 1):.1f} {bl.round(1234.5678, 2):.2f}")

# Lists and higher-order functions: the lambdas are BioLang code, run in a
# session that holds the Python list.
xs = [5, 3, 8, 1, 9, 2]
with bl.Session() as s:
    s["xs"] = xs
    doubled = s.eval("xs |> map(|x| x * 2)")
    odd = s.eval("xs |> filter(|x| x % 2 == 1)")
    total = s.eval("xs |> reduce(0, |a, b| a + b)")
    by_length = s.eval('["kiwi", "fig", "banana"] |> sort_by(|s| len(s))')
print(f"list map {show(doubled)} filter {show(odd)} reduce {total}")
letters = ["a", "b", "c"]
print(f"list zip {show(bl.zip(letters, [1, 2, 3]))} enumerate {show(bl.enumerate(letters))}")
print(f"list flatten {show(bl.flatten([[1, 2], [3], [], [4, 5]]))} unique {show(bl.unique([3, 1, 3, 2, 1]))}")
print(f"list sort {show(bl.sort(xs))} sort_by length {show(by_length)}")

# Sets come back as Python sets, which have no order: sort before printing.
a = bl.set(["TP53", "BRCA1", "EGFR"])
b = bl.set(["EGFR", "MYC", "TP53"])
print(f"set union {show(sorted(bl.union(a, b)))} intersection {show(sorted(bl.intersection(a, b)))} "
      f"difference {show(sorted(bl.difference(a, b)))}")

# Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
bed = bl.coord_convert(bl.coord_gff({"chrom": "chr1", "start": 1001, "end": 2000}), "bed")
gff = bl.coord_convert(bl.coord_bed({"chrom": "chr1", "start": 1000, "end": 2000}), "gff")
site = bl.coord_convert(bl.coord_vcf({"chrom": "chr1", "pos": 1001}), "bed")
print(f"coord gff 1001-2000 to bed {bed['start']}-{bed['end']}")
print(f"coord bed 1000-2000 to gff {gff['start']}-{gff['end']}")
print(f"coord vcf pos 1001 to bed {site['start']}-{site['end']}")

# ICD-10 codes: the chapter a code falls in, and a cleaned-up code.
for code in ["E11.9", "I21.0", "J45.9", "Z00.0"]:
    chapter = bl.icd_chapter(code)
    print(f"icd {code} chapter {chapter['chapter']} {chapter['roman']}")
print("icd normalize e119 " + bl.icd_normalize("e119"))
