// Ported from javascript/core/text_files.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Text and file handling on a small tab-separated run log: lines, word
// counts, grep (plain, inverted, ignoring case, with line numbers), cutting
// fields, counting values, pasting lists together, path parts, and finally
// writing a file, appending to it and reading it back. The log is read as one
// JavaScript string and handed to the builtins.
//
// cut numbers fields from 0. uniq_count counts every occurrence (not only
// adjacent ones, unlike Unix uniq -c), most first, ties in order of first
// appearance. paste pads the shorter list with empty strings.

import { BioLang } from '@biolang/react-native';
import { repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const text = bl.readText(repo("data/run_log.tsv"));
  const fmtList = (values) => `[${values.join(", ")}]`;
  const countsText = (counts) => counts.map((c) => `${c.value}=${c.count}`).join(" ");

  // Lines and counts.
  print(`lines ${bl.lines(text).length}`);
  const w = bl.wc(text);
  print(`wc lines ${w.lines} words ${w.words} chars ${w.chars} bytes ${w.bytes}`);

  // grep: regular expressions over lines; options are an object.
  const records = bl.grep(text, "^#", { invert: true });
  print(`grep -v ^# ${records.length}`);
  print(`grep_count PASS ${bl.grepCount(text, "PASS")}`);
  const failed = bl.grep(text, "fail", { ignore_case: true });
  const failedSamples = bl.cut(failed.join("\n"), "\t", 1);
  print(`grep -i fail ${failed.length} ${fmtList(failedSamples)}`);
  const numbered = bl.grep(text, "TP53", { line_numbers: true }).map((p) => p[0]);
  print(`grep -n TP53 ${fmtList(numbered)}`);

  // cut: fields of the data lines, numbered from 0. One field gives an array
  // of strings, several give an array of arrays.
  const body = records.join("\n");
  const genes = bl.cut(body, "\t", 2);
  print(`cut field 2 ${fmtList(genes)}`);
  const pairs = bl.cut(body, "\t", [1, 3]);
  const last = pairs[pairs.length - 1];
  print(`cut fields 1,3 first ${pairs[0][0]} ${pairs[0][1]} last ${last[0]} ${last[1]}`);

  // Value counts: an array of {value, count} objects.
  print(`uniq_count gene ${countsText(bl.uniqCount(genes))}`);
  const samples = pairs.map((p) => p[0]);
  const statuses = pairs.map((p) => p[1]);
  print(`uniq_count status ${countsText(bl.uniqCount(statuses))}`);

  // paste: element by element.
  print(`paste ${fmtList(bl.paste(bl.take(samples, 3), bl.take(statuses, 3), ":"))}`);
  print(`paste unequal ${fmtList(bl.paste(["a", "b", "c"], ["x"], "-"))}`);

  // Paths. The file is looked for in the folder the app copied the data to.
  const joined = bl.pathJoin("data", "run_log.tsv");
  print(`path_join ${joined} exists ${bl.fileExists(repo(joined))}`);
  print(`path_join three ${bl.pathJoin("out", "core", "notes.txt")}`);
  print(`basename ${bl.basename("data/sc_cells.tsv")} ${bl.basename("a/b/reads.fastq.gz")}`);
  const exts = ["a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"].map((p) => `"${bl.extension(p)}"`);
  print(`extension ${exts.join(" ")}`);
  print(`file_exists missing ${bl.fileExists(repo("data/no_such_file.txt"))}`);

  // Files: write the passing samples, append one line, read them back.
  const outDir = repo("out/react-native/core");
  bl.mkdir(outDir);
  const path = bl.pathJoin(outDir, "pass_samples.txt");
  bl.writeLines(path, pairs.filter((p) => p[1] === "PASS").map((p) => p[0]));
  print(`file written ${bl.basename(path)} exists ${bl.fileExists(path)}`);
  bl.appendText(path, "S99\n");
  const back = bl.readLines(path);
  print(`file read back ${back.length} ${fmtList(back)}`);
  print(`file count_lines ${bl.countLines(path)} bytes ${bl.wc(path).bytes}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
