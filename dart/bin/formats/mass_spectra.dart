// What a mass spectrometer measured, from an mzML file: which spectra there
// are, what was broken into fragments, and the strongest peaks.

import 'dart:math' as math;

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  final spectra = bl.readMzml(repo('data/small_spectra.mzML')).toRecords();
  print('${spectra.length} spectra, ${spectra.where((s) => s['ms_level'] == 2).length} of fragments');
  for (final s in spectra) {
    final mz = s['mz'] as List;
    final intensity = (s['intensity'] as List).cast<double>();
    final strongest = intensity.reduce(math.max);
    final at = mz[intensity.indexOf(strongest)];
    print('${s['id']} level ${s['ms_level']} at ${fixed(s['rt'], 1)} s, ${mz.length} peaks, '
        'strongest ${fixed(at, 4)} with ${fixed(strongest, 1)}');
    if (s['ms_level'] == 2) {
      print('  fragments of ${fixed(s['precursor_mz'], 4)}, charge ${s['precursor_charge']}');
    }
  }

  final tic = bl.mzmlChromatograms(repo('data/small_spectra.mzML')).toRecords().first;
  final time = tic['time'] as List, intensity = tic['intensity'] as List;
  print('total ion current ${[
    for (var i = 0; i < time.length; i++) '${fixed(time[i], 1)}:${fixed(intensity[i], 0)}'
  ].join(' ')}');

  bl.close();
}
