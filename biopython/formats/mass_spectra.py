# What a mass spectrometer measured, from an mzML file: which spectra there are,
# what was broken into fragments, and the strongest peaks. With pyteomics.
from pyteomics import mzml

FILE = "data/small_spectra.mzML"
with mzml.read(FILE) as file:
    spectra = list(file)
print(f"{len(spectra)} spectra, {sum(s['ms level'] == 2 for s in spectra)} of fragments")
for s in spectra:
    mz, intensity = s["m/z array"], s["intensity array"]
    top = intensity.argmax()
    minutes = s["scanList"]["scan"][0]["scan start time"]
    print(f"{s['id']} level {s['ms level']} at {minutes * 60:.1f} s, {len(mz)} peaks, "
          f"strongest {mz[top]:.4f} with {intensity[top]:.1f}")
    if s["ms level"] == 2:
        ion = s["precursorList"]["precursor"][0]["selectedIonList"]["selectedIon"][0]
        print(f"  fragments of {ion['selected ion m/z']:.4f}, charge {int(ion['charge state'])}")
with mzml.MzML(FILE) as file:
    tic = next(file.iterfind("chromatogram"))
pairs = zip(tic["time array"], tic["intensity array"])
print("total ion current", " ".join(f"{minutes * 60:.1f}:{intensity:.0f}" for minutes, intensity in pairs))
