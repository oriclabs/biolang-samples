/// What every Dart sample shares: opening a BioLang session, finding the
/// repository's data folder, and the two number formats the expected output
/// uses.
library;

import 'dart:io';

import 'package:biolang/biolang.dart';

export 'package:biolang/biolang.dart';

/// Opens a session on the engine library the package's build hook bundled.
Session openSession() => BioLang.open().session();

/// The repository root: the first folder at or above the working directory
/// that holds both data/ and expected/.
String root() {
  var dir = Directory.current.absolute;
  while (true) {
    if (Directory('${dir.path}/data').existsSync() &&
        Directory('${dir.path}/expected').existsSync()) {
      return dir.path.replaceAll(r'\', '/');
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      stderr.writeln('run the samples from inside the biolang-samples repository');
      exit(1);
    }
    dir = parent;
  }
}

/// A path under the repository root, with forward slashes so it can also go
/// into BioLang source text: `repo('data/reads.fastq')`.
String repo(String relative) => '${root()}/$relative';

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
