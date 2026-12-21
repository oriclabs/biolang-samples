// Ported from javascript/sequences/protein.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Protein sequences: length, amino acid composition, and peptide masses on the
// integer residue-mass table used in cyclopeptide sequencing (G 57, A 71, ...
// W 186). peptide_mass() sums that table; it is not a monoisotopic or average
// molecular weight, and BioLang has no builtin for those or for pI.

import { BioLang } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();
  const list = (xs) => `[${xs.join(", ")}]`;

  const prot = bl.protein("MQIFVKTLTGKTITLEVEPSDTIENVKAKI");
  print(`protein ${prot}`);
  print(`is_protein ${bl.isProtein(prot)}`);
  print(`length ${bl.seqLen(prot)}`);

  // Composition: residues present, alphabetically, with count and fraction.
  const n = bl.seqLen(prot);
  const composition = bl.frequencies(bl.chars(String(prot)));
  for (const aa of Object.keys(composition).sort()) {
    const count = composition[aa];
    print(`composition ${aa} ${count} ${fixed(count / n, 4)}`);
  }

  // The 18 distinct integer residue masses (I/L share 113, K/Q share 128).
  print(`amino_acid_masses ${list(bl.aminoAcidMasses())}`);

  print(`peptide_mass ${prot} ${bl.peptideMass(prot)}`);
  print(`peptide_mass SKADYEK ${bl.peptideMass(bl.protein("SKADYEK"))}`);

  // Masses of every contiguous piece of a peptide (sorted, with 0 for the empty
  // piece); the cyclic spectrum adds the pieces that wrap around the end.
  const nqel = bl.protein("NQEL");
  print(`linear_spectrum NQEL ${list(bl.linearSpectrum(nqel))}`);
  print(`cyclic_spectrum NQEL ${list(bl.cyclicSpectrum(nqel))}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
