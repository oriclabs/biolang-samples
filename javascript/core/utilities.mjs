// The small builtins, one or two lines each: strings, regular expressions,
// hashes, base64, dates, JSON, records, type checks, maths, lists, sets,
// genomic coordinate systems and ICD-10 codes.
// Dates are fixed (never "now"). Rounding avoids ties: BioLang rounds halves
// away from zero, JavaScript's toFixed works from the binary value. substr
// and enumerate count from 0.
//
// bl.str() formats a value as BioLang prints it ([a, b], nested lists), so
// lists are printed with it. JavaScript functions can be passed where a
// builtin takes a function (map, filter, reduce, sort_by); they run
// synchronously and must not call back into the same session.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();
const str = (v) => bl.str(v);

// Strings
console.log("upper " + bl.upper(bl.trim("  brca1 exon 11  ")));
console.log("pad " + bl.padLeft("42", 6, "0") + " " + bl.padRight("ab", 5, "."));
console.log("replace " + bl.strReplace("chr1:100:200", ":", "_"));
console.log("split " + str(bl.split("chr1:100-200", ":")));
console.log("substr " + bl.substr("ATGCGTAC", 2, 3));

// Regular expressions
const region = "^chr[0-9XY]+:[0-9]+-[0-9]+$";
console.log(`regex match ${bl.regexMatch("chr12:1500-2600", region)} ${bl.regexMatch("chr12:1500", region)}`);
console.log("regex find_all " + str(bl.regexFindAll("rs123 and rs4567, rs89", "rs[0-9]+")));
console.log("regex replace " + bl.regexReplace("a1b22c333", "[0-9]+", "#"));
const parts = bl.regexCaptures("chr12:1500-2600", "^(chr[0-9XY]+):([0-9]+)-([0-9]+)$");
console.log(`regex captures ${parts[1]} ${parts[2]} ${parts[3]}`);

// Hashes and base64 of the UTF-8 bytes of a string
console.log("md5 " + bl.md5("ACGTACGT"));
console.log("sha256 " + bl.sha256("ACGTACGT"));
console.log("base64 " + bl.base64Encode("BioLang") + " " + bl.base64Decode("QmlvTGFuZw=="));

// Dates
const day = bl.dateParse("11/03/2026", "%d/%m/%Y");
const later = bl.dateAdd(day, 30, "days");
console.log("date " + bl.dateFormat(day, "%Y-%m-%d") + " plus 30 days " + bl.dateFormat(later, "%Y-%m-%d"));
console.log("date days to 2026-12-25 " + bl.dateDiff("2026-12-25", day, "days"));
console.log("date weekday " + bl.weekday(day) + " format " + bl.dateFormat(day, "%d %B %Y"));

// JSON: json_parse gives a JavaScript object.
const text = '{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}';
const record = bl.jsonParse(text);
console.log("json keys " + str(bl.sort(bl.keys(record))));
console.log(`json gene ${record.gene} exons ${str(record.exons)} score ${fixed(record.score, 4)} ok ${record.ok}`);
console.log(bl.jsonStringify({ chrom: "chr17", gene: "TP53", start: 7668402 }));

// Records are plain objects.
const gene = { gene: "TP53", chrom: "chr17" };
const placed = bl.merge(gene, { chrom: "17", start: 7668402 });
console.log(`record merge ${str(bl.sort(bl.keys(placed)))} chrom ${placed.chrom} start ${placed.start}`);
console.log(`record has_key gene ${bl.hasKey(gene, "gene")} start ${bl.hasKey(gene, "start")}`);

// Type checks. A JavaScript number is an Int when it is whole, else a Float;
// null is nil.
const kind = (v) => bl.isBool(v) ? "bool" : bl.isInt(v) ? "int" : bl.isFloat(v) ? "float"
  : bl.isStr(v) ? "str" : bl.isNil(v) ? "nil" : bl.isList(v) ? "list" : bl.isRecord(v) ? "record" : "other";
console.log("types " + str([42, 4.2, "x", true, null, [1], { a: 1 }].map(kind)));

// Maths
console.log(`math floor ${bl.floor(2.7)} ceil ${bl.ceil(2.1)} floor ${bl.floor(-2.5)} ceil ${bl.ceil(-2.5)}`);
console.log(`math log ${fixed(bl.log(10.0), 4)} log10 ${fixed(bl.log10(1000.0), 4)} log2 ${fixed(bl.log2(8.0), 4)} exp ${fixed(bl.exp(1.0), 4)} sqrt ${fixed(bl.sqrt(2.0), 4)}`);
console.log(`math round ${fixed(bl.round(3.14159, 2), 2)} ${fixed(bl.round(-2.71828, 1), 1)} ${fixed(bl.round(1234.5678, 2), 2)}`);

// Lists and higher-order functions, with JavaScript functions as the lambdas.
const xs = [5, 3, 8, 1, 9, 2];
const odd = bl.filter(xs, (x) => x % 2 === 1);
console.log(`list map ${str(bl.map(xs, (x) => x * 2))} filter ${str(odd)} reduce ${bl.reduce(xs, 0, (a, b) => a + b)}`);
const letters = ["a", "b", "c"];
console.log(`list zip ${str(bl.zip(letters, [1, 2, 3]))} enumerate ${str(bl.enumerate(letters))}`);
console.log(`list flatten ${str(bl.flatten([[1, 2], [3], [], [4, 5]]))} unique ${str(bl.unique([3, 1, 3, 2, 1]))}`);
const fruit = ["kiwi", "fig", "banana"];
console.log(`list sort ${str(bl.sort(xs))} sort_by length ${str(bl.sortBy(fruit, (s) => s.length))}`);

// Sets, printed sorted: a set has no order. collect() makes a set a list.
const a = bl.set(["TP53", "BRCA1", "EGFR"]);
const b = bl.set(["EGFR", "MYC", "TP53"]);
const sorted = (s) => str(bl.sort(bl.collect(s)));
console.log(`set union ${sorted(bl.union(a, b))} intersection ${sorted(bl.intersection(a, b))} difference ${sorted(bl.difference(a, b))}`);

// Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
const bed = bl.coordConvert(bl.coordGff({ chrom: "chr1", start: 1001, end: 2000 }), "bed");
const gff = bl.coordConvert(bl.coordBed({ chrom: "chr1", start: 1000, end: 2000 }), "gff");
const site = bl.coordConvert(bl.coordVcf({ chrom: "chr1", pos: 1001 }), "bed");
console.log(`coord gff 1001-2000 to bed ${bed.start}-${bed.end}`);
console.log(`coord bed 1000-2000 to gff ${gff.start}-${gff.end}`);
console.log(`coord vcf pos 1001 to bed ${site.start}-${site.end}`);

// ICD-10 codes: the chapter a code falls in, and a cleaned-up code.
for (const code of ["E11.9", "I21.0", "J45.9", "Z00.0"]) {
  const chapter = bl.icdChapter(code);
  console.log(`icd ${code} chapter ${chapter.chapter} ${chapter.roman}`);
}
console.log("icd normalize e119 " + bl.icdNormalize("e119"));
