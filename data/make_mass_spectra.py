"""Writes data/small_spectra.mzML: six made-up mass spectra, three of them of
fragments, and their total ion chromatogram (formats/mass_spectra).

    pip install psims numpy          # psims 1.4
    python data/make_mass_spectra.py
"""

from pathlib import Path

import numpy as np
from psims.mzml.writer import MzMLWriter

rng = np.random.default_rng(5)


def peaks(n, low, high, top):
    mz = np.sort(rng.uniform(low, high, n)).round(4)
    return mz, rng.uniform(50, top, n).round(1)


spectra = []
for i in range(3):
    minutes = 1.5 + 0.02 * i
    mz, intensity = peaks(12 + 3 * i, 300, 1200, 9e4)
    spectra.append((f"scan={2 * i + 1}", 1, minutes, mz, intensity, None))
    strongest = int(np.argmax(intensity))
    parent = {"mz": float(mz[strongest]), "intensity": float(intensity[strongest]), "charge": 2 + i % 2,
              "spectrum_reference": f"scan={2 * i + 1}", "activation": ["HCD", {"collision energy": 28.0}]}
    spectra.append((f"scan={2 * i + 2}", 2, minutes + 0.01, *peaks(8 + i, 100, 900, 2e4), parent))

with MzMLWriter(str(Path(__file__).with_name("small_spectra.mzML")), close=True) as out:
    out.controlled_vocabularies()
    out.file_description(["MS1 spectrum", "MSn spectrum"])
    out.software_list([{"id": "psims", "version": "1.4", "params": ["python-psims"]}])
    out.instrument_configuration_list([out.InstrumentConfiguration(id="IC1", component_list=out.ComponentList([]))])
    out.data_processing_list([out.DataProcessing([out.ProcessingMethod(order=1, software_reference="psims",
                                                                      params=["Conversion to mzML"])], id="DP1")])
    with out.run(id="made_up", instrument_configuration="IC1"):
        with out.spectrum_list(count=len(spectra)):
            for name, level, minutes, mz, intensity, parent in spectra:
                out.write_spectrum(mz, intensity, id=name, scan_start_time=minutes, centroided=True, polarity=1,
                                   precursor_information=parent, compression="zlib",
                                   params=[{"ms level": level}, "MS1 spectrum" if level == 1 else "MSn spectrum",
                                           {"total ion current": float(intensity.sum())}])
        with out.chromatogram_list(count=1):
            first = [s for s in spectra if s[1] == 1]
            out.write_chromatogram(np.array([s[2] for s in first]), np.array([s[4].sum() for s in first]),
                                   id="TIC", chromatogram_type="total ion current chromatogram", compression="zlib")
