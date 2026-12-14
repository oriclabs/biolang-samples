// Text and file handling on a small tab-separated run log: lines, word
// counts, grep (plain, inverted, ignoring case, with line numbers), cutting
// fields, counting values, pasting lists together, path parts, and finally
// writing a file, appending to it and reading it back. The log is read as one
// JavaScript string and handed to the builtins.
//
// cut numbers fields from 0. uniq_count counts every occurrence (not only
// adjacent ones, unlike Unix uniq -c), most first, ties in order of first
// appearance. paste pads the shorter list with empty strings.

import { appendFileSync, mkdirSync } from "node:fs";
import path from "node:path";
import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root(), write: true });
const text = bl.readText("data/run_log.tsv");
const fmtList = (values) => `[${values.join(", ")}]`;
const countsText = (counts) => counts.map((c) => `${c.value}=${c.count}`).join(" ");

// Lines and counts.
console.log(`lines ${bl.lines(text).length}`);
const w = bl.wc(text);
console.log(`wc lines ${w.lines} words ${w.words} chars ${w.chars} bytes ${w.bytes}`);

// grep: regular expressions over lines; options are an object.
const records = bl.grep(text, "^#", { invert: true });
console.log(`grep -v ^# ${records.length}`);
console.log(`grep_count PASS ${bl.grepCount(text, "PASS")}`);
const failed = bl.grep(text, "fail", { ignore_case: true });
const failedSamples = bl.cut(failed.join("\n"), "\t", 1);
console.log(`grep -i fail ${failed.length} ${fmtList(failedSamples)}`);
const numbered = bl.grep(text, "TP53", { line_numbers: true }).map((p) => p[0]);
console.log(`grep -n TP53 ${fmtList(numbered)}`);

// cut: fields of the data lines, numbered from 0. One field gives an array
// of strings, several give an array of arrays.
const body = records.join("\n");
const genes = bl.cut(body, "\t", 2);
console.log(`cut field 2 ${fmtList(genes)}`);
const pairs = bl.cut(body, "\t", [1, 3]);
const last = pairs[pairs.length - 1];
console.log(`cut fields 1,3 first ${pairs[0][0]} ${pairs[0][1]} last ${last[0]} ${last[1]}`);

// Value counts: an array of {value, count} objects.
console.log(`uniq_count gene ${countsText(bl.uniqCount(genes))}`);
const samples = pairs.map((p) => p[0]);
const statuses = pairs.map((p) => p[1]);
console.log(`uniq_count status ${countsText(bl.uniqCount(statuses))}`);

// paste: element by element.
console.log(`paste ${fmtList(bl.paste(bl.take(samples, 3), bl.take(statuses, 3), ":"))}`);
console.log(`paste unequal ${fmtList(bl.paste(["a", "b", "c"], ["x"], "-"))}`);

// Paths: those of Node itself. join uses the platform's separator; printed with "/".
const slash = (p) => p.replaceAll("\\", "/");
const joined = path.join("data", "run_log.tsv");
console.log(`path_join ${slash(joined)} exists ${bl.fileExists(joined)}`);
console.log(`path_join three ${slash(path.join("out", "core", "notes.txt"))}`);
console.log(`basename ${path.basename("data/sc_cells.tsv")} ${path.basename("a/b/reads.fastq.gz")}`);
const extensions = ["a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"].map((p) => `"${path.extname(p).slice(1)}"`);
console.log(`extension ${extensions.join(" ")}`);
console.log(`file_exists missing ${bl.fileExists("data/no_such_file.txt")}`);

// Files: write the passing samples, append one line, read them back.
const folder = "out/javascript/core";
mkdirSync(path.join(root(), folder), { recursive: true });
const file = `${folder}/pass_samples.txt`;
bl.writeLines(file, pairs.filter(([, status]) => status === "PASS").map(([sample]) => sample));
console.log(`file written ${path.basename(file)} exists ${bl.fileExists(file)}`);
appendFileSync(path.join(root(), file), "S99\n");
const back = bl.readLines(file);
console.log(`file read back ${back.length} ${fmtList(back)}`);
console.log(`file count_lines ${bl.countLines(file)} bytes ${bl.wc(file).bytes}`);
