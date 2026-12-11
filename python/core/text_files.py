# Text and file handling on a small tab-separated run log: lines, word
# counts, grep (plain, inverted, ignoring case, with line numbers), cutting
# fields, counting values, pasting lists together, path parts, and finally
# writing a file, appending to it and reading it back. The log is read as a
# Python string and handed to the per-builtin functions.
#
# cut numbers fields from 0. uniq_count counts every occurrence (not only
# adjacent ones, unlike Unix uniq -c), most first, ties in order of first
# appearance. paste pads the shorter list with empty strings.

import biolang as bl

with open("data/run_log.tsv", encoding="utf-8", newline="") as f:
    text = f.read()


def fmt_list(values):
    return "[" + ", ".join(str(v) for v in values) + "]"


def show(b):
    return "true" if b else "false"


def counts_text(counts):
    return " ".join(f"{c['value']}={c['count']}" for c in counts)


# Lines and counts.
print(f"lines {len(bl.lines(text))}")
w = bl.wc(text)
print(f"wc lines {w['lines']} words {w['words']} chars {w['chars']} bytes {w['bytes']}")

# grep: regular expressions over lines; options are a dict.
records = bl.grep(text, "^#", {"invert": True})
print(f"grep -v ^# {len(records)}")
print(f"grep_count PASS {bl.grep_count(text, 'PASS')}")
failed = bl.grep(text, "fail", {"ignore_case": True})
failed_samples = bl.cut("\n".join(failed), "\t", 1)
print(f"grep -i fail {len(failed)} {fmt_list(failed_samples)}")
numbered = [p[0] for p in bl.grep(text, "TP53", {"line_numbers": True})]
print(f"grep -n TP53 {fmt_list(numbered)}")

# cut: fields of the data lines, numbered from 0. One field gives a list of
# strings, several give a list of lists.
body = "\n".join(records)
genes = bl.cut(body, "\t", 2)
print(f"cut field 2 {fmt_list(genes)}")
pairs = bl.cut(body, "\t", [1, 3])
print(f"cut fields 1,3 first {pairs[0][0]} {pairs[0][1]} last {pairs[-1][0]} {pairs[-1][1]}")

# Value counts: a list of {value, count} dicts.
print("uniq_count gene " + counts_text(bl.uniq_count(genes)))
samples = [p[0] for p in pairs]
statuses = [p[1] for p in pairs]
print("uniq_count status " + counts_text(bl.uniq_count(statuses)))

# paste: element by element.
print(f"paste {fmt_list(bl.paste(samples[:3], statuses[:3], ':'))}")
print(f"paste unequal {fmt_list(bl.paste(['a', 'b', 'c'], ['x'], '-'))}")


# Paths: path_join uses the platform's separator; printed with "/".
def slash(p):
    return p.replace("\\", "/")


joined = bl.path_join("data", "run_log.tsv")
print(f"path_join {slash(joined)} exists {show(bl.file_exists(joined))}")
print(f"path_join three {slash(bl.path_join('out', 'core', 'notes.txt'))}")
print(f"basename {bl.basename('data/sc_cells.tsv')} {bl.basename('a/b/reads.fastq.gz')}")
exts = [f'"{bl.extension(p)}"' for p in ["a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"]]
print("extension " + " ".join(exts))
print(f"file_exists missing {show(bl.file_exists('data/no_such_file.txt'))}")

# Files: write the passing samples, append one line, read them back.
out_dir = "out/python/core"
bl.mkdir(out_dir)
path = bl.path_join(out_dir, "pass_samples.txt")
passing = [s for s, status in pairs if status == "PASS"]
bl.write_lines(path, passing)
print(f"file written {bl.basename(path)} exists {show(bl.file_exists(path))}")
bl.append_text(path, "S99\n")
back = bl.read_lines(path)
print(f"file read back {len(back)} {fmt_list(back)}")
print(f"file count_lines {bl.count_lines(path)} bytes {bl.wc(path)['bytes']}")
