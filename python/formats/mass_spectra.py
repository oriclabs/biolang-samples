# What a mass spectrometer measured, from an mzML file: which spectra there are,
# what was broken into fragments, and the strongest peaks.

import biolang as bl

spectra = bl.read_mzml("data/small_spectra.mzML").to_dicts()
fragments = [s for s in spectra if s["ms_level"] == 2]
print(f"{len(spectra)} spectra, {len(fragments)} of fragments")

for s in spectra:
    # Each spectrum has a list of masses (mz) and a list of how strong each one is.
    strongest = max(s["intensity"])
    at = s["mz"][s["intensity"].index(strongest)]
    print(f"{s['id']} level {s['ms_level']} at {s['rt']:.1f} s, {len(s['mz'])} peaks, "
          f"strongest {at:.4f} with {strongest:.1f}")
    if s["ms_level"] == 2:
        print(f"  fragments of {s['precursor_mz']:.4f}, charge {s['precursor_charge']}")

tic = bl.mzml_chromatograms("data/small_spectra.mzML").to_dicts()[0]
print("total ion current", " ".join(f"{t:.1f}:{i:.0f}" for t, i in zip(tic["time"], tic["intensity"])))
