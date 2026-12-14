// What a mass spectrometer measured, from an mzML file: which spectra there are,
// what was broken into fragments, and the strongest peaks.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";
import { root } from "../lib/root.mjs";

const bl = await BioLang.create({ cwd: root() });

const spectra = bl.readMzml("data/small_spectra.mzML").toRows();
const fragments = spectra.filter((s) => s.ms_level === 2);
console.log(`${spectra.length} spectra, ${fragments.length} of fragments`);

for (const s of spectra) {
  // Each spectrum has a list of masses (mz) and a list of how strong each one is.
  const strongest = Math.max(...s.intensity);
  const at = s.mz[s.intensity.indexOf(strongest)];
  console.log(`${s.id} level ${s.ms_level} at ${fixed(s.rt, 1)} s, ${s.mz.length} peaks, `
    + `strongest ${fixed(at, 4)} with ${fixed(strongest, 1)}`);
  if (s.ms_level === 2) {
    console.log(`  fragments of ${fixed(s.precursor_mz, 4)}, charge ${s.precursor_charge}`);
  }
}

const [tic] = bl.mzmlChromatograms("data/small_spectra.mzML").toRows();
const points = tic.time.map((time, i) => `${fixed(time, 1)}:${fixed(tic.intensity[i], 0)}`);
console.log(`total ion current ${points.join(" ")}`);
