// Ported from dart/bin/core/errors_sessions.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// Errors from BioLang caught in Dart, sessions that keep their own names,
// and functions loaded from a .bl file into a session.
// Every call that fails throws a BioLangException; each session has its own
// variables and functions, so a name set in one is not seen by another.
// core/biolang_code shows how to send data to BioLang code and get it back.

import 'dart:io';

import '../support.dart';

var printed = StringBuffer();

String outcome(void Function() action) {
  try {
    action();
    return 'not caught';
  } on BioLangException {
    return 'caught';
  }
}

String run() {
  printed = StringBuffer();
  final bioLang = BioLang.open();
  final a = bioLang.session();
  final b = bioLang.session();

  // 1. Errors: an undefined name, a wrong argument type, an index out of range.
  printed.writeln('error undefined name: ${outcome(() => a.eval('undefined_name + 1'))}');
  printed.writeln('error wrong type: ${outcome(() => a.gcContent(42))}');
  printed.writeln('error index out of range: ${outcome(() => a.eval('[1, 2, 3][10]'))}');

  // 2. Session a keeps threshold and a function that reads it.
  const values = [10, 35, 50];
  a['threshold'] = 30;
  a.eval('fn above(xs) { xs |> filter(|x| x > threshold) }');
  printed.writeln('session a above: ${a.call('above', [values])}');
  a['threshold'] = 40;
  printed.writeln('session a above after change: ${a.call('above', [values])}');

  // Session b has a namespace of its own.
  final seen = outcome(() => b['threshold']) == 'caught' ? 'no' : 'yes';
  printed.writeln('session b sees threshold: $seen');

  // 3. The functions of data/gc_tools.bl, read by Dart and run in session a,
  // then called with Dart values.
  a.eval(File(repo('data/gc_tools.bl')).readAsStringSync());
  for (final s in ['GCGCGGCCAT', 'ATATTAAGCA', 'ATGCAGCATC']) {
    final seq = Dna(s);
    printed.writeln('classify $s ${fixed(a.call('gc_percent', [seq]), 1)} ${a.call('classify', [seq])}');
  }

  a.close();
  b.close();
  return printed.toString();
}
