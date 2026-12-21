/// Runs the bundled samples and the device checks. The app and the
/// integration test both use this.
library;

import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart' show rootBundle;

import 'compare.dart';
import 'sample_list.g.dart';
import 'support.dart';

/// One bundled sample, from assets/manifest.json.
class SampleInfo {
  SampleInfo(this.name, this.title, this.knownFailure, this.notApplicable);
  final String name;
  final String title;

  /// The catalogue's note when BioLang is known not to reproduce the
  /// expected output (the same on every platform), else null.
  final String? knownFailure;
  final String? notApplicable;
}

enum Status { notRun, pass, passRounding, knownMismatch, mismatch, error, na }

String statusText(Status s) => switch (s) {
      Status.notRun => 'not run',
      Status.pass => 'pass',
      Status.passRounding => 'pass within rounding',
      Status.knownMismatch => 'known mismatch',
      Status.mismatch => 'mismatch',
      Status.error => 'error',
      Status.na => 'n/a',
    };

class SampleResult {
  SampleResult(this.info, this.status,
      {this.output = '', this.expected = '', this.micros = 0, this.note});
  final SampleInfo info;
  final Status status;
  final String output;
  final String expected;
  final int micros;
  final String? note;
}

/// The bundled samples, their data copied to a folder BioLang can read.
class Samples {
  Samples._(this.root, this.samples, this._expected);
  final String root;
  final List<SampleInfo> samples;
  final Map<String, String> _expected;

  String expected(String name) => _expected[name] ?? '';

  /// Copies the assets (data/ and the expected outputs) to the app's
  /// temporary folder, once.
  static Future<Samples> load() async {
    final manifest = jsonDecode(
        await rootBundle.loadString('assets/manifest.json')) as Map<String, dynamic>;
    final root =
        '${Directory.systemTemp.path.replaceAll(r'\', '/')}/biolang_samples';
    // Where the scripts that stand alone save their files.
    Directory('$root/out').createSync(recursive: true);
    for (final rel in (manifest['files'] as List).cast<String>()) {
      final file = File('$root/$rel');
      final bytes = await rootBundle.load('assets/$rel');
      if (!file.existsSync() || file.lengthSync() != bytes.lengthInBytes) {
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
      }
    }
    final samples = <SampleInfo>[];
    final expected = <String, String>{};
    for (final s in (manifest['samples'] as List).cast<Map<String, dynamic>>()) {
      final name = s['name'] as String;
      final na = (s['not_applicable'] as Map?)?['dart'] as String?;
      samples.add(SampleInfo(name, s['title'] as String, s['dart'] as String?, na));
      expected[name] = await rootBundle.loadString('assets/expected/$name.txt');
    }
    return Samples._(root, samples, expected);
  }

  /// Runs one sample on a background isolate (the UI stays responsive),
  /// times it there, and compares its output with the expected one.
  Future<SampleResult> run(SampleInfo info) async {
    final want = expected(info.name);
    if (info.notApplicable != null) {
      return SampleResult(info, Status.na, expected: want, note: info.notApplicable);
    }
    final runner = sampleRunners[info.name];
    if (runner == null) {
      return SampleResult(info, Status.error, expected: want, note: 'not ported');
    }
    final root = this.root;
    final (String? out, String? error, int micros) = await Isolate.run(() {
      sampleRoot = root;
      final watch = Stopwatch()..start();
      try {
        final text = runner();
        return (text, null, watch.elapsedMicroseconds);
      } catch (e, st) {
        return (null, '$e\n$st', watch.elapsedMicroseconds);
      }
    });
    if (out == null) {
      return SampleResult(info, Status.error,
          expected: want, micros: micros, note: error);
    }
    final c = compareOutputs(want, out);
    final Status status;
    String? note;
    if (c.same) {
      status = c.worst == null ? Status.pass : Status.passRounding;
      if (c.worst != null) {
        note = c.worst == 0
            ? c.where
            : 'largest difference ${c.worst!.toStringAsPrecision(3)} (${c.where})';
      }
      if (info.knownFailure != null) {
        note = 'matches, though the catalogue lists it as failing';
      }
    } else if (info.knownFailure != null) {
      status = Status.knownMismatch;
      note = '${info.knownFailure}\n\nFirst difference: ${c.firstDifference}';
    } else {
      status = Status.mismatch;
      note = c.firstDifference;
    }
    return SampleResult(info, status,
        output: out, expected: want, micros: micros, note: note);
  }
}

/// The device check: what the engine is, and how fast values cross.
class DeviceCheck {
  DeviceCheck(this.lines, this.ok);
  final List<(String, String)> lines;
  final bool ok;
}

String _ms(int micros) => '${(micros / 1000).toStringAsFixed(1)} ms';

// Total, then the part spent building and sending the value (set) and
// getting it back (get).
String _roundTrip((int, int) t) =>
    '${_ms(t.$1)} (set ${_ms(t.$2)}, get ${_ms(t.$1 - t.$2)})';

Future<DeviceCheck> deviceCheck() async {
  final lines = <(String, String)>[];
  var ok = true;
  final bioLang = BioLang.open();
  lines.add(('engine', bioLang.version));
  lines.add(('C interface', '${bioLang.interfaceVersion}'));
  lines.add(('ABI', '${Abi.current()}'));
  lines.add(('OS', '${Platform.operatingSystem} ${Platform.operatingSystemVersion}'));
  lines.add(('Dart', Platform.version.split(' ').first));

  // The round trips run on a background isolate, like a real app would.
  final rt = await Isolate.run(() {
    final s = BioLang.open().session(onOutput: (_) {});
    try {
      final watch = Stopwatch()..start();
      final xs = List<double>.generate(1000000, (i) => i * 0.5);
      s['xs'] = xs;
      final listSet = watch.elapsedMicroseconds;
      final back = s['xs'] as List;
      final listMicros = watch.elapsedMicroseconds;
      final listOk = back.length == xs.length && back.last == xs.last;
      final sum = s.eval('sum(xs)') as num;

      watch.reset();
      final rows = [
        for (var i = 0; i < 100000; i++) ['g$i', i, i * 0.25, i.isEven]
      ];
      s['t'] = BlTable(['gene', 'n', 'score', 'even'], rows);
      final tableSet = watch.elapsedMicroseconds;
      final t = s['t'] as BlTable;
      final tableMicros = watch.elapsedMicroseconds;
      final tableOk = t.rows.length == 100000 && t.rows.last[0] == 'g99999';
      final nrow = s.eval('nrow(t)');
      return (
        (listMicros, listSet),
        listOk && sum == 249999750000.0,
        (tableMicros, tableSet),
        tableOk && nrow == 100000
      );
    } finally {
      s.close();
    }
  });
  lines.add(('1M-element list round trip', '${_roundTrip(rt.$1)}${rt.$2 ? '' : ' (WRONG VALUES)'}'));
  lines.add(('100k-row table round trip', '${_roundTrip(rt.$3)}${rt.$4 ? '' : ' (WRONG VALUES)'}'));
  ok = ok && rt.$2 && rt.$4;

  // A run that never ends, stopped from this isolate.
  final s = bioLang.session(onOutput: (_) {});
  final running = s.evalAsync('let n = 0\nwhile true { n = n + 1 }');
  await Future<void>.delayed(const Duration(milliseconds: 300));
  final watch = Stopwatch()..start();
  s.interrupt();
  String verdict;
  try {
    await running;
    verdict = 'NOT STOPPED (it returned)';
    ok = false;
  } on BioLangException catch (e) {
    final usable = await s.evalAsync('1 + 1') == 2;
    verdict = e.kind == 'Interrupted'
        ? 'stopped in ${_ms(watch.elapsedMicroseconds)} (Interrupted); '
            'session ${usable ? 'still usable' : 'NOT usable'}'
        : 'stopped with ${e.kind}';
    ok = ok && e.kind == 'Interrupted' && usable;
  }
  s.close();
  lines.add(('interrupt a running eval', verdict));
  return DeviceCheck(lines, ok);
}

/// Whether a sample draws pictures, which the screen shows beside its output.
bool draws(String name) => samplePictures.containsKey(name);

/// The SVGs a drawing sample saved in its last run, as (file name, text);
/// none before it ran.
List<(String, String)> readPictures(String root, String sample) => [
      for (final file in samplePictures[sample] ?? const <String>[])
        if (File('$root/$file').existsSync())
          (file.split('/').last, File('$root/$file').readAsStringSync()),
    ];
