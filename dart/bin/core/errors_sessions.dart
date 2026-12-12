// Errors from BioLang caught in Dart, sessions that keep their own names,
// and functions loaded from a .bl file into a session.
// Every call that fails throws a BioLangException; each session has its own
// variables and functions, so a name set in one is not seen by another.
// core/biolang_code shows how to send data to BioLang code and get it back.

import 'dart:io';

import 'package:biolang_samples/samples.dart';

String outcome(void Function() action) {
  try {
    action();
    return 'not caught';
  } on BioLangException {
    return 'caught';
  }
}

void main() {
  final bioLang = BioLang.open();
  final a = bioLang.session();
  final b = bioLang.session();

  // 1. Errors: an undefined name, a wrong argument type, an index out of range.
  print('error undefined name: ${outcome(() => a.eval('undefined_name + 1'))}');
  print('error wrong type: ${outcome(() => a.gcContent(42))}');
  print('error index out of range: ${outcome(() => a.eval('[1, 2, 3][10]'))}');

  // 2. Session a keeps threshold and a function that reads it.
  const values = [10, 35, 50];
  a['threshold'] = 30;
  a.eval('fn above(xs) { xs |> filter(|x| x > threshold) }');
  print('session a above: ${a.call('above', [values])}');
  a['threshold'] = 40;
  print('session a above after change: ${a.call('above', [values])}');

  // Session b has a namespace of its own.
  final seen = outcome(() => b['threshold']) == 'caught' ? 'no' : 'yes';
  print('session b sees threshold: $seen');

  // 3. The functions of data/gc_tools.bl, read by Dart and run in session a,
  // then called with Dart values.
  a.eval(File(repo('data/gc_tools.bl')).readAsStringSync());
  for (final s in ['GCGCGGCCAT', 'ATATTAAGCA', 'ATGCAGCATC']) {
    final seq = Dna(s);
    print('classify $s ${fixed(a.call('gc_percent', [seq]), 1)} ${a.call('classify', [seq])}');
  }

  a.close();
  b.close();
}
