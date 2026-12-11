"""What the JavaScript samples need changed for @biolang/react-native, used by
port_samples.py.

The JavaScript samples run on the `biolang` npm package, the engine compiled
to WebAssembly. The React Native package runs the native engine and has
nearly the same methods. The differences that matter here:

- The WebAssembly build cannot write files and lacks some builtins, so the
  JavaScript samples leave a few steps out. The native engine has them all:
  the steps are put back, written as in the Dart samples, and each sample
  prints the whole expected output.
- A JavaScript function cannot be passed to a builtin. Where a sample does
  that, the port passes a BioLang function (`bl.evalValue("|x| x * 2")` gives
  one) or uses the array's own filter().
- A value that stays in the engine (an AlignedRead, say) has its fields in
  `value.fields`, not behind `value.field(name)`.
- There is no `cwd` option and no registerModule(): paths are whole paths,
  made with repo(), and `import` reads the file itself.

CHANGES lists, for each sample, (old text, new text) pairs. port_samples.py
stops if an old text is not there exactly once, so a change to a JavaScript
sample cannot be missed. WHOLE_FILES are samples with no JavaScript version.
"""

# These replace, in every sample, what reads a file through Node.
READ_TSV = """// read_tsv() fails in the WebAssembly build ("operation not supported on this
// platform"); read_csv() reads the same file, taking the tab separator as an option.
"""

CHANGES = {
    "formats/fasta": [
        ("file totals and N50, and keep the long GC-rich records.",
         "file totals and N50, keep the long GC-rich records, write them out and read\n// the written file back."),
        ("""// (lowercase) bases as it reads.
//
// Not in the WebAssembly build: fasta_stats, so the totals are computed from
// the length and GC columns with sum/min/max/mean/median (the same numbers);
// write_fasta and mkdir (WebAssembly cannot write files), so the BioLang
// version's last step, writing the kept records and reading them back, is
// left out.
""", "// (lowercase) bases as it reads.\n"),
        ("// Relative paths are read from cwd: the repository root.\n", ""),
        ('const contigs = bl.readFasta("data/assembly_contigs.fa").toRows();',
         'const path = "data/assembly_contigs.fa";\nconst contigs = bl.readFasta(path).toRows();'),
        ("""const lengths = contigs.map((c) => c.length);
console.log(`total_bp: ${bl.sum(lengths)}`);
console.log(`min_length: ${bl.min(lengths)}`);
console.log(`max_length: ${bl.max(lengths)}`);
console.log(`mean_length: ${fixed(bl.mean(lengths), 4)}`);
console.log(`median_length: ${fixed(bl.median(lengths), 4)}`);
console.log(`n50: ${bl.n50(lengths)}`);
console.log(`mean_gc: ${fixed(bl.mean(contigs.map((c) => bl.gcContent(c.seq))), 4)}`);
""", """const stats = bl.fastaStats(path);
console.log(`total_bp: ${stats.total_bp}`);
console.log(`min_length: ${stats.min_length}`);
console.log(`max_length: ${stats.max_length}`);
console.log(`mean_length: ${fixed(stats.mean_length, 4)}`);
console.log(`median_length: ${fixed(stats.median_length, 4)}`);
console.log(`n50: ${bl.n50(contigs.map((c) => c.length))}`);
console.log(`mean_gc: ${fixed(stats.mean_gc, 4)}`);
"""),
        ('console.log(`kept: ${kept.length} [${kept.map((c) => c.id).join(", ")}]`);\n',
         """console.log(`kept: ${kept.length} [${kept.map((c) => c.id).join(", ")}]`);

const out = repo("out/react-native/formats");
bl.mkdir(out);
bl.writeFasta(kept, `${out}/filtered.fa`);
console.log(`read back: ${bl.readFasta(`${out}/filtered.fa`).length}`);
"""),
    ],
    "formats/fastq": [
        ("""// nothing. trim_quality takes the quality string and returns the part kept.
//
// parse_qual is not in the WebAssembly build, so the first read's scores are
// decoded here (character code - 33), which is what parse_qual does.
""", "// nothing. trim_quality takes the quality string and returns the part kept.\n"),
        ("const scores = Array.from(firstRead.quality, (ch) => ch.charCodeAt(0) - 33);",
         "const scores = bl.parseQual(firstRead.quality);"),
        ("// fastq_stats takes the file's text, read here by Node.", "// fastq_stats takes the file's text."),
    ],
    "formats/vcf": [
        ("""// read_vcf returns Variant values, which stay in the engine: JavaScript gets
// a handle to the list. Handles are passed back to builtins as they are;
// a builtin method works as a predicate (bl.filter(calls, bl.isSnp)), and
// lambdas over variants run as BioLang code with evalValue.
// variant_stats is not in the WebAssembly build, so the transition and
// transversion counts of the BioLang version are left out; tstv_ratio is there.
""", """// read_vcf returns Variant values, which stay in the engine: JavaScript gets
// an array with a handle to each. Handles are passed back to builtins as they
// are, so the array's own filter() works with a builtin method as the test.
// Lambdas over variants can also run as BioLang code with evalValue.
"""),
        ("bl.len(bl.filter(biallelic, bl.isSnp))", "biallelic.filter((v) => bl.isSnp(v)).length"),
        ("bl.len(bl.filter(biallelic, bl.isIndel))", "biallelic.filter((v) => bl.isIndel(v)).length"),
        ("bl.filter(calls, bl.isMultiallelic)", "calls.filter((v) => bl.isMultiallelic(v))"),
        ("console.log(`kept ti/tv:", """// variant_stats takes a table of the calls.
const stats = bl.variantStats(bl.toTable(kept));
console.log(`kept transitions: ${stats.transitions}`);
console.log(`kept transversions: ${stats.transversions}`);
console.log(`kept ti/tv:"""),
    ],
    "formats/intervals": [
        ("""// intervals that overlap or touch.
//
// parse_attr is not in the WebAssembly build, so the GFF attribute column
// (key=value pairs separated by ;) is split here.
""", "// intervals that overlap or touch.\n"),
        ("""const attribute = (text, key) => {
  const pair = text.split(";").map((p) => p.split("=")).find(([k]) => k === key);
  return pair ? pair[1] : null;
};
""", ""),
        ('attribute(f.attributes, "Name")', 'bl.parseAttr(f.attributes, "Name")'),
    ],
    "formats/sam": [
        ("""// alignment is [POS - 1, POS - 1 + aligned length).
//
// sam_header is not in the WebAssembly build, so the @SQ header lines are
// read here from the file's text.
""", "// alignment is [POS - 1, POS - 1 + aligned length).\n"),
        ("""const text = readFileSync(join(root(), "data/small_alignments.sam"), "utf8");
const sq = text.split(/\\r?\\n/)
  .filter((line) => line.startsWith("@SQ\\t"))
  .map((line) => Object.fromEntries(line.split("\\t").slice(1).map((f) => [f.slice(0, 2), f.slice(3)])))
  .map((h) => `${h.SN} ${h.LN}`);
""", """// sam_header() gives one {tag, fields} object per header line.
const sq = bl.samHeader("data/small_alignments.sam")
  .filter((h) => h.tag === "SQ")
  .map((h) => `${h.fields.SN} ${h.fields.LN}`);
"""),
        ("// engine as a handle; field() reads one of its fields.\n",
         "// engine as a handle; `fields` has its fields, for reading.\n"),
    ],
    "workflows/diff_expr": [
        (READ_TSV, ""),
        ('bl.readCsv("data/de_counts.tsv", { sep: "\\t" })', 'bl.readTsv("data/de_counts.tsv")'),
    ],
    "workflows/variant_annotation": [
        (READ_TSV, ""),
        ('bl.readCsv("data/va_variants.tsv", { sep: "\\t" })', 'bl.readTsv("data/va_variants.tsv")'),
    ],
    "visualization/plots": [
        ("""// The pictures go to out/javascript/visualization/; what is printed is the
// data each picture shows, so it can be compared with other languages.
""", """// The pictures go to out/react-native/visualization/ in the app's cache
// folder; what is printed is the data each picture shows, so it can be
// compared with other languages.
"""),
        ("""// The plot builtins return the SVG as a string. WebAssembly cannot write
// files (save_svg fails with "operation not supported on this platform"), so
// Node writes the string BioLang returned.
""", "// The plot builtins return the SVG as a string, and save_svg writes it.\n"),
        ("""const out = join(root(), "out/javascript/visualization");
mkdirSync(out, { recursive: true });
const saveSvg = (svg, name) => writeFileSync(join(out, name), svg);
""", """const out = repo("out/react-native/visualization");
bl.mkdir(out);
const saveSvg = (svg, name) => bl.saveSvg(svg, `${out}/${name}`);
"""),
        ("""// Box plots of response by group. read_csv() takes the tab separator from
// the .tsv extension (read_tsv() fails in the WebAssembly build).
const points = bl.readCsv("data/plot_points.tsv");
""", """// Box plots of response by group.
const points = bl.readTsv("data/plot_points.tsv");
"""),
        ('bl.readCsv("data/de_counts.tsv", { sep: "\\t" })', 'bl.readTsv("data/de_counts.tsv")'),
    ],
    "core/errors_sessions": [
        ("""// 3. The functions of data/gc_tools.bl, imported into session a and called
//    with DNA values made in JavaScript. import does not read files: Node
//    reads the source and registers it under the name the import uses.
a.registerModule("data/gc_tools.bl", readFileSync(join(root(), "data/gc_tools.bl"), "utf8"));
a.evalValue('import "data/gc_tools.bl"');
""", """// 3. The functions of data/gc_tools.bl, imported into session a and called
//    with DNA values made in JavaScript.
a.evalValue(`import "${repo("data/gc_tools.bl")}"`);
"""),
    ],
    "core/utilities": [
        ("""// lists are printed with it. JavaScript functions can be passed where a
// builtin takes a function (map, filter, reduce, sort_by); they run
// synchronously and must not call back into the same session.
""", """// lists are printed with it. Where a builtin takes a function (map, filter,
// reduce, sort_by) it is given a BioLang one: evalValue of a lambda returns a
// handle to it, which is passed back like any other value.
"""),
        ("// Lists and higher-order functions, with JavaScript functions as the lambdas.\n",
         "// Lists and higher-order functions, with BioLang lambdas.\nconst fn = (source) => bl.evalValue(source);\n"),
        ("bl.filter(xs, (x) => x % 2 === 1)", 'bl.filter(xs, fn("|x| x % 2 == 1"))'),
        ("bl.map(xs, (x) => x * 2)", 'bl.map(xs, fn("|x| x * 2"))'),
        ("bl.reduce(xs, 0, (a, b) => a + b)", 'bl.reduce(xs, 0, fn("|a, b| a + b"))'),
        ("bl.sortBy(fruit, (s) => s.length)", 'bl.sortBy(fruit, fn("|s| len(s)"))'),
    ],
    "core/text_files": [
        ("""// Text handling on a small tab-separated run log: lines, word counts, grep
// (plain, inverted, ignoring case, with line numbers), cutting fields,
// counting values and pasting lists together. The log is read as one
// JavaScript string and handed to the builtins.
""", """// Text and file handling on a small tab-separated run log: lines, word
// counts, grep (plain, inverted, ignoring case, with line numbers), cutting
// fields, counting values, pasting lists together, path parts, and finally
// writing a file, appending to it and reading it back. The log is read as one
// JavaScript string and handed to the builtins.
"""),
        ("""// appearance. paste pads the shorter list with empty strings.
//
// The WebAssembly build has no file system, and its path builtins are left
// out with it: path_join, file_exists, basename, extension, mkdir,
// write_lines, append_text, read_lines and count_lines are not in it. So the
// last two parts of the BioLang sample, the path parts and writing a file,
// appending to it and reading it back, are left out.
""", "// appearance. paste pads the shorter list with empty strings.\n"),
        ('console.log(`paste unequal ${fmtList(bl.paste(["a", "b", "c"], ["x"], "-"))}`);\n',
         """console.log(`paste unequal ${fmtList(bl.paste(["a", "b", "c"], ["x"], "-"))}`);

// Paths. The file is looked for in the folder the app copied the data to.
const joined = bl.pathJoin("data", "run_log.tsv");
console.log(`path_join ${joined} exists ${bl.fileExists(repo(joined))}`);
console.log(`path_join three ${bl.pathJoin("out", "core", "notes.txt")}`);
console.log(`basename ${bl.basename("data/sc_cells.tsv")} ${bl.basename("a/b/reads.fastq.gz")}`);
const exts = ["a/b/reads.fastq.gz", "out/report", "notes/.hidden", "data/run_log.tsv"].map((p) => `"${bl.extension(p)}"`);
console.log(`extension ${exts.join(" ")}`);
console.log(`file_exists missing ${bl.fileExists(repo("data/no_such_file.txt"))}`);

// Files: write the passing samples, append one line, read them back.
const outDir = repo("out/react-native/core");
bl.mkdir(outDir);
const path = bl.pathJoin(outDir, "pass_samples.txt");
bl.writeLines(path, pairs.filter((p) => p[1] === "PASS").map((p) => p[0]));
console.log(`file written ${bl.basename(path)} exists ${bl.fileExists(path)}`);
bl.appendText(path, "S99\\n");
const back = bl.readLines(path);
console.log(`file read back ${back.length} ${fmtList(back)}`);
console.log(`file count_lines ${bl.countLines(path)} bytes ${bl.wc(path).bytes}`);
"""),
    ],
    "singlecell/qc_normalize": [
        ("""// cells.
//
// read_lines is not in the WebAssembly build, so the gene list is
// lines(read_text(...)); read_tsv fails there, so the tables are read with
// read_csv and a tab separator.
""", "// cells.\n"),
        ('bl.lines(bl.readText("data/sc_genes.txt"))', 'bl.readLines("data/sc_genes.txt")'),
        ('bl.readCsv("data/sc_cells.tsv", { sep: "\\t" })', 'bl.readTsv("data/sc_cells.tsv")'),
        ('bl.readCsv("data/sc_counts.tsv", { sep: "\\t" })', 'bl.readTsv("data/sc_counts.tsv")'),
    ],
}

# workflows/enrichment has no JavaScript version, as the WebAssembly build has
# no enrich, read_gmt or read_lines. The native engine has all three, so this
# is the sample as javascript/ would have it, and it is ported like the rest.
WHOLE_FILES = {
    "workflows/enrichment": """// Over-representation analysis: is each gene set over-represented in the
// query genes, against a background of every gene that could have been picked?
// p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
// then Benjamini-Hochberg across all sets, those with no overlap included.

import { BioLang } from "biolang";
import { sci } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

// The gene lists are plain text, one gene per line. read_gmt() gives a Map
// of term -> array of genes.
const background = bl.readLines("data/ora_background.txt");
const query = bl.readLines("data/ora_query.txt");
const sets = bl.readGmt("data/ora_sets.gmt");

const results = bl.enrich(query, sets, background.length).toRows()
  .sort((a, b) => a.fdr - b.fdr || (a.term < b.term ? -1 : a.term > b.term ? 1 : 0));

console.log(`background ${background.length} query ${query.length} sets ${sets.size}`);
console.log("term size overlap pvalue padj");
for (const r of results) {
  console.log(`${r.term} ${sets.get(r.term).length} ${r.overlap} ${sci(r.p_value)} ${sci(r.fdr)}`);
}
""",
}
