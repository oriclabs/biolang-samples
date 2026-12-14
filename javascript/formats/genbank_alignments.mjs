// GenBank and alignment files: the features of a yeast gene record and the
// proteins of its coding sequences, then an RNA family's alignment. Each is
// turned into another format (EMBL, Clustal) and read back.
//
// Positions are 1-based with both ends included, as in the GenBank file.

import { mkdirSync } from "node:fs";
import { join } from "node:path";
import { BioLang } from "biolang";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root(), write: true });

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

const folder = "out/javascript/formats";
mkdirSync(join(root(), folder), { recursive: true });
bl.writeGenbank(record, `${folder}/yeast_axl2.embl`);
const [back] = bl.readGenbank(`${folder}/yeast_axl2.embl`);
console.log(`read back from EMBL: ${back.id} ${back.features.length} features`);
const same = String(back.seq) === String(record.seq) && proteins(back).join() === protein.join();
console.log(`same sequence and proteins: ${same}`);

const aln = bl.readAlignment("data/tcv_hairpin.sto");
console.log(`alignment ${aln.n_seqs} sequences ${aln.length} columns`);
aln.names.forEach((name, i) => {
  console.log(`${name} ${aln.sequences[i].replaceAll("-", "").length} bases`);
});
const alike = bl.conservationScores(aln).filter((score) => score === 1).length;
console.log(`columns where every base is the same: ${alike}`);
const pairs = [...aln.column_annotations.SS_cons].filter((c) => c === "<").length;
console.log(`base pairs in the consensus structure: ${pairs}`);

bl.writeAlignment(aln, `${folder}/tcv_hairpin.aln`);
const again = bl.readAlignment(`${folder}/tcv_hairpin.aln`);
const unchanged = again.names.join() === aln.names.join() && again.sequences.join() === aln.sequences.join();
console.log(`read back from Clustal, the same: ${unchanged}`);
