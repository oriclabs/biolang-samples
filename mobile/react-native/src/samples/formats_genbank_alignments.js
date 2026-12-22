// Ported from javascript/formats/genbank_alignments.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// GenBank and alignment files: the features of a yeast gene record and the
// proteins of its coding sequences, then an RNA family's alignment. Each is
// turned into another format (EMBL, Clustal) and read back.
//
// Positions are 1-based with both ends included, as in the GenBank file.
//
// genbankText() and alignmentText() give the text that write_genbank and
// write_alignment would write, and it is read back as text.

import { BioLang } from '@biolang/react-native';
import { repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const coding = (record) => record.features.filter((f) => f.type === "CDS");
  // The protein of each CDS. featureTranslate() starts at /codon_start.
  const proteins = (record) => coding(record).map((f) => String(bl.featureTranslate(record, f)));

  const [record] = bl.readGenbank(repo("data/yeast_axl2.gb"));
  print(`record ${record.id} ${record.length} bases of ${record.organism}`);
  const types = bl.frequencies(record.features.map((f) => f.type));
  print(`features ${Object.keys(types).sort().map((t) => `${t} ${types[t]}`).join(", ")}`);
  const protein = proteins(record);
  coding(record).forEach((f, i) => {
    const { product, translation } = f.qualifiers;
    print(`CDS ${product[0]} ${f.start}..${f.end} ${f.strand} ${bl.featureSeq(record, f).length} bases `
      + `${protein[i].length} residues ${protein[i].slice(0, 10)} `
      + `as the file says: ${protein[i] === translation[0]}`);
  });

  const [back] = bl.parseGenbank(bl.genbankText(record, { format: "embl" }));
  print(`read back from EMBL: ${back.id} ${back.features.length} features`);
  const same = String(back.seq) === String(record.seq) && proteins(back).join() === protein.join();
  print(`same sequence and proteins: ${same}`);

  const aln = bl.readAlignment(repo("data/tcv_hairpin.sto"));
  print(`alignment ${aln.n_seqs} sequences ${aln.length} columns`);
  aln.names.forEach((name, i) => {
    print(`${name} ${aln.sequences[i].replaceAll("-", "").length} bases`);
  });
  const alike = bl.conservationScores(aln).filter((score) => score === 1).length;
  print(`columns where every base is the same: ${alike}`);
  const pairs = [...aln.column_annotations.SS_cons].filter((c) => c === "<").length;
  print(`base pairs in the consensus structure: ${pairs}`);

  const again = bl.parseAlignment(bl.alignmentText(aln, { format: "clustal" }));
  const unchanged = again.names.join() === aln.names.join() && again.sequences.join() === aln.sequences.join();
  print(`read back from Clustal, the same: ${unchanged}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
