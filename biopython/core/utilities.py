"""The small utilities, one or two lines each: strings, regular expressions,
hashes, base64, dates, JSON, records, type checks, maths, lists, sets,
genomic coordinate systems and ICD-10 codes, in plain Python.
Dates are fixed (never "now"). Rounding avoids ties: Python rounds halves to
even, BioLang away from zero. Slices and enumerate count from 0."""

import base64
import hashlib
import json
import math
import re
from bisect import bisect_right
from datetime import datetime, timedelta
from functools import reduce


def show(x):
    """A value as BioLang prints it: lists in brackets, true/false, no quotes."""
    if isinstance(x, (list, tuple)):
        return "[" + ", ".join(show(i) for i in x) + "]"
    if isinstance(x, bool):
        return "true" if x else "false"
    return str(x)


# Strings
print("upper " + "  brca1 exon 11  ".strip().upper())
print("pad " + "42".rjust(6, "0") + " " + "ab".ljust(5, "."))
print("replace " + "chr1:100:200".replace(":", "_"))
print("split " + show("chr1:100-200".split(":")))
print("substr " + "ATGCGTAC"[2:2 + 3])

# Regular expressions
region = r"^chr[0-9XY]+:[0-9]+-[0-9]+$"
print(f"regex match {show(bool(re.search(region, 'chr12:1500-2600')))} {show(bool(re.search(region, 'chr12:1500')))}")
print("regex find_all " + show(re.findall(r"rs[0-9]+", "rs123 and rs4567, rs89")))
print("regex replace " + re.sub(r"[0-9]+", "#", "a1b22c333"))
parts = re.match(r"^(chr[0-9XY]+):([0-9]+)-([0-9]+)$", "chr12:1500-2600")
print(f"regex captures {parts[1]} {parts[2]} {parts[3]}")

# Hashes and base64 of the UTF-8 bytes of a string
print("md5 " + hashlib.md5("ACGTACGT".encode()).hexdigest())
print("sha256 " + hashlib.sha256("ACGTACGT".encode()).hexdigest())
print("base64 " + base64.b64encode(b"BioLang").decode() + " " + base64.b64decode("QmlvTGFuZw==").decode())

# Dates
day = datetime.strptime("11/03/2026", "%d/%m/%Y")
later = day + timedelta(days=30)
print(f"date {day:%Y-%m-%d} plus 30 days {later:%Y-%m-%d}")
print(f"date days to 2026-12-25 {(datetime(2026, 12, 25) - day).days}")
print(f"date weekday {day:%A} format {day:%d %B %Y}")

# JSON
record = json.loads('{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}')
print("json keys " + show(sorted(record)))
print(f"json gene {record['gene']} exons {show(record['exons'])} score {record['score']:.4f} ok {show(record['ok'])}")
print(json.dumps({"gene": "TP53", "chrom": "chr17", "start": 7668402}, indent=2, sort_keys=True))

# Records (dicts)
gene = {"gene": "TP53", "chrom": "chr17"}
placed = gene | {"chrom": "17", "start": 7668402}
print(f"record merge {show(sorted(placed))} chrom {placed['chrom']} start {placed['start']}")
print(f"record has_key gene {show('gene' in gene)} start {show('start' in gene)}")

# Type checks (bool first: in Python a bool is also an int)
KINDS = [(bool, "bool"), (int, "int"), (float, "float"), (str, "str"), (type(None), "nil"), (list, "list"), (dict, "record")]
kind = lambda v: next((name for t, name in KINDS if isinstance(v, t)), "other")
print("types " + show([kind(v) for v in [42, 4.2, "x", True, None, [1], {"a": 1}]]))

# Maths
print(f"math floor {math.floor(2.7)} ceil {math.ceil(2.1)} floor {math.floor(-2.5)} ceil {math.ceil(-2.5)}")
print(f"math log {math.log(10):.4f} log10 {math.log10(1000):.4f} log2 {math.log2(8):.4f} exp {math.exp(1):.4f} sqrt {math.sqrt(2):.4f}")
print(f"math round {round(3.14159, 2):.2f} {round(-2.71828, 1):.1f} {round(1234.5678, 2):.2f}")

# Lists and higher-order functions
xs = [5, 3, 8, 1, 9, 2]
odd = [x for x in xs if x % 2 == 1]
print(f"list map {show([x * 2 for x in xs])} filter {show(odd)} reduce {reduce(lambda a, b: a + b, xs, 0)}")
letters = ["a", "b", "c"]
print(f"list zip {show(list(zip(letters, [1, 2, 3])))} enumerate {show(list(enumerate(letters)))}")
print(f"list flatten {show([x for part in [[1, 2], [3], [], [4, 5]] for x in part])} unique {show(list(dict.fromkeys([3, 1, 3, 2, 1])))}")
fruit = ["kiwi", "fig", "banana"]
print(f"list sort {show(sorted(xs))} sort_by length {show(sorted(fruit, key=len))}")

# Sets, printed sorted: a set has no order.
a = {"TP53", "BRCA1", "EGFR"}
b = {"EGFR", "MYC", "TP53"}
print(f"set union {show(sorted(a | b))} intersection {show(sorted(a & b))} difference {show(sorted(a - b))}")

# Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
# 1-based closed [s, e] is 0-based half-open [s - 1, e); a VCF POS p is [p - 1, p).
print(f"coord gff 1001-2000 to bed {1001 - 1}-{2000}")
print(f"coord bed 1000-2000 to gff {1000 + 1}-{2000}")
print(f"coord vcf pos 1001 to bed {1001 - 1}-{1001}")

# ICD-10 codes: the chapter is found from the first code of each chapter.
CHAPTER_STARTS = [  # WHO ICD-10, in code order
    ("A00", 1), ("C00", 2), ("D50", 3), ("E00", 4), ("F00", 5), ("G00", 6), ("H00", 7),
    ("H60", 8), ("I00", 9), ("J00", 10), ("K00", 11), ("L00", 12), ("M00", 13), ("N00", 14),
    ("O00", 15), ("P00", 16), ("Q00", 17), ("R00", 18), ("S00", 19), ("U00", 22),
    ("V01", 20), ("Z00", 21),
]
ROMAN = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII",
         "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX", "XXI", "XXII"]
for code in ["E11.9", "I21.0", "J45.9", "Z00.0"]:
    chapter = CHAPTER_STARTS[bisect_right([s for s, _ in CHAPTER_STARTS], code[:3]) - 1][1]
    print(f"icd {code} chapter {chapter} {ROMAN[chapter]}")
raw = "e119".strip().upper()
print("icd normalize e119 " + (raw[:3] + "." + raw[3:] if len(raw) > 3 else raw))
