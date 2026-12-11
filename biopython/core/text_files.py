"""Text and file handling on a small tab-separated run log: lines, word
counts, grep (plain, inverted, ignoring case, with line numbers), cutting
fields, counting values, pasting lists together, path parts, and finally
writing a file, appending to it and reading it back.

Plain Python, no BioLang. Definitions used by every implementation:
lines are split on "\\n" and a final newline does not start a new line; words
are runs of non-whitespace; chars are Unicode characters and bytes UTF-8
bytes; fields are numbered from 0; value counts are sorted by count, most
first, ties in order of first appearance; paste pads the shorter list with
empty strings; a written list of lines ends each line, the last one
included, with "\\n".
"""

import os
import re
from pathlib import Path

text = Path("data/run_log.tsv").read_text(encoding="utf-8")


def fmt_list(values) -> str:
    return "[" + ", ".join(str(v) for v in values) + "]"


def value_counts(values):
    counts = {}
    for v in values:
        counts[v] = counts.get(v, 0) + 1
    # sorted() is stable, so ties keep the order of first appearance.
    return sorted(counts.items(), key=lambda kv: -kv[1])


# Lines and counts.
lines = text.splitlines()
print(f"lines {len(lines)}")
print(f"wc lines {len(lines)} words {len(text.split())} chars {len(text)} bytes {len(text.encode('utf-8'))}")

# grep: regular expressions over lines.
records = [line for line in lines if not re.search("^#", line)]
print(f"grep -v ^# {len(records)}")
print(f"grep_count PASS {sum(1 for line in lines if re.search('PASS', line))}")
failed = [line for line in lines if re.search("fail", line, re.IGNORECASE)]
print(f"grep -i fail {len(failed)} {fmt_list(line.split(chr(9))[1] for line in failed)}")
numbered = [i + 1 for i, line in enumerate(lines) if re.search("TP53", line)]
print(f"grep -n TP53 {fmt_list(numbered)}")

# cut: fields of the data lines, numbered from 0.
genes = [line.split("\t")[2] for line in records]
print(f"cut field 2 {fmt_list(genes)}")
pairs = [[line.split("\t")[1], line.split("\t")[3]] for line in records]
print(f"cut fields 1,3 first {pairs[0][0]} {pairs[0][1]} last {pairs[-1][0]} {pairs[-1][1]}")

# Value counts.
print("uniq_count gene " + " ".join(f"{v}={n}" for v, n in value_counts(genes)))
statuses = [p[1] for p in pairs]
print("uniq_count status " + " ".join(f"{v}={n}" for v, n in value_counts(statuses)))

# paste: element by element.
samples = [p[0] for p in pairs]
print(f"paste {fmt_list(s + ':' + t for s, t in zip(samples[:3], statuses[:3]))}")
a, b = ["a", "b", "c"], ["x"]
padded = [(a[i] if i < len(a) else "") + "-" + (b[i] if i < len(b) else "") for i in range(max(len(a), len(b)))]
print(f"paste unequal {fmt_list(padded)}")

# Paths: printed with "/" whatever the platform's separator.
joined = os.path.join("data", "run_log.tsv")
print(f"path_join {joined.replace(os.sep, '/')} exists {str(os.path.exists(joined)).lower()}")
print(f"path_join three {os.path.join('out', 'core', 'notes.txt').replace(os.sep, '/')}")
print(f"basename {os.path.basename('data/sc_cells.tsv')} {os.path.basename('a/b/reads.fastq.gz')}")


def extension(path: str) -> str:
    # The text after the last dot of the file name; none for a name whose only
    # dot is its first character.
    return os.path.splitext(os.path.basename(path))[1].lstrip(".")


print("extension " + " ".join(f'"{extension(p)}"' for p in ["a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"]))
print(f"file_exists missing {str(os.path.exists('data/no_such_file.txt')).lower()}")

# Files: write the passing samples, append one line, read them back.
out_dir = Path("out/biopython/core")
out_dir.mkdir(parents=True, exist_ok=True)
path = os.path.join(str(out_dir), "pass_samples.txt")
passing = [p[0] for p in pairs if p[1] == "PASS"]
Path(path).write_text("".join(s + "\n" for s in passing), encoding="utf-8", newline="\n")
print(f"file written {os.path.basename(path)} exists {str(os.path.exists(path)).lower()}")
with open(path, "a", encoding="utf-8", newline="\n") as handle:
    handle.write("S99\n")
back = Path(path).read_text(encoding="utf-8").splitlines()
print(f"file read back {len(back)} {fmt_list(back)}")
content = Path(path).read_bytes()
print(f"file count_lines {len(content.decode('utf-8').splitlines())} bytes {len(content)}")
