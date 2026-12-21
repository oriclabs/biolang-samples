// Runs on a device or emulator:
//
//   flutter test integration_test -d <device>
//
// Runs every bundled sample and checks its output against expected/ with
// the rules of tools/run_samples.py: no sample may mismatch or fail (a
// known mismatch, listed in the sample's catalogue entry as a BioLang bug
// that every platform shows, is allowed). Then the device check: values
// cross correctly and a running eval can be interrupted. Finally the app's
// own "Run all" button. The results are printed as lines starting with
// "RESULT", so they can be read from the test's output, and all the outputs as
// JSON in RESULT_JSON lines, for mobile/tools/check_results.py to judge.
//
// With --dart-define=PICTURE=true the list after "Run all", one sample of
// each area (`tour`, with its pictures when it draws) and one sample's result
// each stay on the screen after "RESULT screen <name>" until screens.sh
// writes the name to taken.txt in the folder of "RESULT folder", and the
// result 30 seconds more after "RESULT shown", for pictures of them.

import 'dart:convert';
import 'dart:io';

import 'package:biolang_mobile_samples/main.dart';
import 'package:biolang_mobile_samples/runner.dart';
import 'package:biolang_mobile_samples/sample_list.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _holdForPicture = bool.fromEnvironment('PICTURE');

/// Names the screen that is up and, for pictures, keeps it there until its
/// picture is taken: that can take over ten seconds on the iOS simulator.
/// Should taken.txt never say so, goes on after 90 seconds.
Future<void> _screen(WidgetTester tester, String root, String name) async {
  // ignore: avoid_print
  print('RESULT screen $name');
  if (!_holdForPicture) return;
  await tester.runAsync(() async {
    final taken = File('$root/taken.txt');
    final until = DateTime.now().add(const Duration(seconds: 90));
    while (DateTime.now().isBefore(until)) {
      if (taken.existsSync() && taken.readAsStringSync().trim() == name) return;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final results = <SampleResult>[];
  late String root;

  testWidgets('every bundled sample matches its expected output', (tester) async {
    await tester.runAsync(() async {
      final samples = await Samples.load();
      root = samples.root;
      // ignore: avoid_print
      print('RESULT folder $root');
      final bad = <String>[];
      var total = 0;
      for (final info in samples.samples) {
        final r = await samples.run(info);
        results.add(r);
        total += r.micros;
        // ignore: avoid_print
        print('RESULT ${info.name.padRight(30)} ${statusText(r.status).padRight(21)} '
            '${(r.micros / 1000).toStringAsFixed(1).padLeft(8)} ms'
            '${r.status == Status.knownMismatch ? ' | ${r.note!.substring(r.note!.indexOf('First difference'))}' : ''}');
        if (r.status == Status.mismatch || r.status == Status.error) {
          bad.add('${info.name}: ${statusText(r.status)}: ${r.note}');
        }
      }
      // ignore: avoid_print
      print('RESULT total ${(total / 1000).toStringAsFixed(0)} ms');
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  });

  testWidgets('device check', (tester) async {
    await tester.runAsync(() async {
      final check = await deviceCheck();
      for (final (label, value) in check.lines) {
        // ignore: avoid_print
        print('RESULT $label: $value');
      }
      _printJson(results, check);
      expect(check.ok, isTrue, reason: check.lines.join('\n'));
    });
  });

  testWidgets('the Run all button runs every sample', (tester) async {
    await tester.pumpWidget(const SamplesApp());
    await _pumpUntil(tester, () => find.byKey(const Key('runAll')).evaluate().isNotEmpty);
    await tester.tap(find.byKey(const Key('runAll')));
    await _pumpUntil(tester, () => _summary(tester).contains(' in '));
    expect(_summary(tester), isNot(matches(RegExp(r'\d mismatch'))));
    expect(_summary(tester), isNot(contains(' error')));
    // ignore: avoid_print
    print('RESULT app: ${_summary(tester)}');
    await _screen(tester, root, 'samples');
  });

  testWidgets('one sample of each area on the screen', (tester) async {
    for (final (screen, name) in tour) {
      final result = results.firstWhere((r) => r.info.name == name);
      final pictures = draws(name) ? readPictures(root, name) : null;
      if (pictures != null) expect(pictures.length, samplePictures[name]!.length, reason: name);
      await tester.pumpWidget(MaterialApp(
          key: ValueKey(name),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
          home: SampleDetailPage(result: result, pictures: pictures, initialTab: pictures == null ? 0 : 2)));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pumpAndSettle();
      await _screen(tester, root, screen);
    }
  });

  testWidgets('one result on the screen', (tester) async {
    final result = results.firstWhere((r) => r.info.name == pictureSample);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: SampleDetailPage(result: result)));
    await tester.pumpAndSettle();
    expect(find.text(result.output), findsOneWidget);
    // ignore: avoid_print
    print('RESULT shown $pictureSample');
    await _screen(tester, root, 'result');
    if (_holdForPicture) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 30)));
    }
  });
}

void _printJson(List<SampleResult> results, DeviceCheck check) {
  final engine = check.lines.firstWhere((l) => l.$1 == 'engine').$2;
  final text = base64.encode(utf8.encode(jsonEncode({
    'date': DateTime.now().toUtc().toIso8601String(),
    'engine': engine,
    'device_check': {
      'ok': check.ok,
      'lines': [for (final (label, value) in check.lines) [label, value]],
    },
    'samples': [
      for (final r in results)
        {
          'name': r.info.name,
          'ms': r.micros / 1000,
          'output': r.output,
          'error': r.status == Status.error ? r.note ?? '' : null,
        }
    ],
  })));
  // Short lines: the log of a phone cuts long ones.
  const size = 800;
  final parts = (text.length / size).ceil();
  for (var i = 0; i < parts; i++) {
    final end = (i + 1) * size;
    // ignore: avoid_print
    print('RESULT_JSON ${i + 1}/$parts ${text.substring(i * size, end < text.length ? end : text.length)}');
  }
}

String _summary(WidgetTester tester) {
  final f = find.byKey(const Key('summary'));
  return f.evaluate().isEmpty ? '' : tester.widget<Text>(f).data ?? '';
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 1200 && !done(); i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }
  expect(done(), isTrue, reason: 'timed out; summary: ${_summary(tester)}');
}
