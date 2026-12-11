// Text handling on a small tab-separated run log: lines, word counts, grep
// (plain, inverted, ignoring case, with line numbers), cutting fields,
// counting values and pasting lists together. The log is read as one
// JavaScript string and handed to the builtins.
//
// cut numbers fields from 0. uniq_count counts every occurrence (not only
// adjacent ones, unlike Unix uniq -c), most first, ties in order of first
// appearance. paste pads the shorter list with empty strings.
//
// The WebAssembly build has no file system, and its path builtins are left
// out with it: path_join, file_exists, basename, extension, mkdir,
// write_lines, append_text, read_lines and count_lines are not in it. So the
// last two parts of the BioLang sample, the path parts and writing a file,
// appending to it and reading it back, are left out.

import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });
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

