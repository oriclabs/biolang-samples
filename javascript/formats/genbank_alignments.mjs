// GenBank and alignment files: the features of a yeast gene record and the
// proteins of its coding sequences, then an RNA family's alignment. Each is
// turned into another format (EMBL, Clustal) and read back.
//
// Positions are 1-based with both ends included, as in the GenBank file.
//
// WebAssembly cannot write files, so genbankText() and alignmentText() give the
// text that write_genbank and write_alignment would write, and it is read back
// as text. conservation_scores is not in the WebAssembly build either: the
// columns are compared in JavaScript.

import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const coding = (record) => record.features.filter((f) => f.type === "CDS");
// The protein of each CDS. featureTranslate() starts at /codon_start.
const proteins = (record) => coding(record).map((f) => String(bl.featureTranslate(record, f)));

const [record] = bl.readGenbank("data/yeast_axl2.gb");
console.log(`record ${record.id} ${record.length} bases of ${record.organism}`);
const types = bl.frequencies(record.features.map((f) => f.type));
console.log(`features ${Object.keys(types).sort().map((t) => `${t} ${types[t]}`).join(", ")}`);
const protein = proteins(record);
coding(record).forEach((f, i) => {
  const { product, translation } = f.qualifiers;
  console.log(`CDS ${product[0]} ${f.start}..${f.end} ${f.strand} ${bl.featureSeq(record, f).length} bases `
    + `${protein[i].length} residues ${protein[i].slice(0, 10)} `
    + `as the file says: ${protein[i] === translation[0]}`);
});

const [back] = bl.parseGenbank(bl.genbankText(record, { format: "embl" }));
console.log(`read back from EMBL: ${back.id} ${back.features.length} features`);
const same = String(back.seq) === String(record.seq) && proteins(back).join() === protein.join();
console.log(`same sequence and proteins: ${same}`);

const aln = bl.readAlignment("data/tcv_hairpin.sto");
console.log(`alignment ${aln.n_seqs} sequences ${aln.length} columns`);
aln.names.forEach((name, i) => {
  console.log(`${name} ${aln.sequences[i].replaceAll("-", "").length} bases`);
});
let alike = 0;
for (let i = 0; i < aln.length; i++) {
  const bases = new Set(aln.sequences.map((s) => s[i]).filter((c) => c !== "-"));
  if (bases.size === 1) alike++;
}
console.log(`columns where every base is the same: ${alike}`);
const pairs = [...aln.column_annotations.SS_cons].filter((c) => c === "<").length;
console.log(`base pairs in the consensus structure: ${pairs}`);

const again = bl.parseAlignment(bl.alignmentText(aln, { format: "clustal" }));
const unchanged = again.names.join() === aln.names.join() && again.sequences.join() === aln.sequences.join();
console.log(`read back from Clustal, the same: ${unchanged}`);
