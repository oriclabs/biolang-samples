/// What every ported sample shares, as lib/samples.dart does for the desktop
/// Dart samples: opening a session, the paths of the sample data, and the
/// two number formats the expected output uses.
///
/// On a phone the data is not in a repository checkout: the app copies its
/// assets to a folder of its own (see runner.dart) and sets [sampleRoot] to
/// it, so `repo('data/reads.fastq')` works unchanged.
library;

import 'package:biolang/biolang.dart';

export 'package:biolang/biolang.dart';

/// The folder holding data/ (and out/, which samples write to).
String sampleRoot = '.';

/// Opens a session on the engine library the package's build hook bundled.
Session openSession() => BioLang.open().session(onOutput: (_) {});

/// A path under [sampleRoot], with forward slashes so it can also go into
/// BioLang source text: `repo('data/reads.fastq')`.
String repo(String relative) => '$sampleRoot/$relative';

/// [x] with [decimals] fixed decimals: `fixed(0.56410, 4)` is `0.5641`.
String fixed(Object? x, [int decimals = 4]) =>
    (x as num).toDouble().toStringAsFixed(decimals);

/// A p-value as the samples print it: `sci(1.2345e-5)` is `1.235e-05`.
String sci(Object? x) {
  final text = (x as num).toDouble().toStringAsExponential(3);
  final at = text.indexOf('e');
  final mantissa = text.substring(0, at);
  final sign = text[at + 1];
  final digits = text.substring(at + 2).padLeft(2, '0');
  return '${mantissa}e$sign$digits';
}

/// A list as the samples print it: `[a, b, c]`.
String list(Iterable<Object?> items) => '[${items.join(', ')}]';
