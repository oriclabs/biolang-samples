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
// "RESULT", so they can be read from the test's output.

import 'package:biolang_mobile_samples/main.dart';
import 'package:biolang_mobile_samples/runner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every bundled sample matches its expected output', (tester) async {
    await tester.runAsync(() async {
      final samples = await Samples.load();
      final bad = <String>[];
      var total = 0;
      for (final info in samples.samples) {
        final r = await samples.run(info);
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
  });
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
