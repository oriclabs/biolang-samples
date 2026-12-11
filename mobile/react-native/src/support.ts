// What every ported sample shares, as javascript/lib does for the desktop
// JavaScript samples: where the sample data is, and the two number formats
// the expected output uses.
//
// On a phone the data is not in a repository checkout: the app writes it to
// its cache folder (see runner.ts) and calls setSampleRoot() with that
// folder, so repo("data/reads.fastq") is a path BioLang can open.

let sampleRoot = '.';

/** Sets the folder holding data/ (and out/, which samples write to). */
export function setSampleRoot(folder: string): void {
  sampleRoot = folder;
}

/** A path under the sample folder. */
export const repo = (relative: string): string => `${sampleRoot}/${relative}`;

/** fixed(0.56410, 4) is "0.5641". */
export const fixed = (x: unknown, decimals: number): string => Number(x).toFixed(decimals);

/** A p-value as the samples print it: sci(1.2345e-5) is "1.235e-05". */
export function sci(x: unknown): string {
  const [mantissa, exponent = '+0'] = Number(x).toExponential(3).split('e');
  const sign = exponent.startsWith('-') ? '-' : '+';
  const digits = exponent.replace(/^[+-]/, '').padStart(2, '0');
  return `${mantissa}e${sign}${digits}`;
}
