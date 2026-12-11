// The stress harness's Dart driver. stress/run_stress.py runs it; it has the
// same command line, and writes the same JSON, as stress/python/stress.py.
//
//   dart run bin/stress.dart roundtrip --out report.json
//   dart run bin/stress.dart large <test> <size>     (prints one JSON line)
//   dart run bin/stress.dart builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
//   dart run bin/stress.dart lifecycle --out report.json
//
// The library is the one BIOLANG_LIBRARY names, or else the one the
// package's build hook bundled.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:biolang/biolang.dart';

const sdk = 'dart';

late final BioLang bl;

BioLang openLibrary() {
  final path = Platform.environment['BIOLANG_LIBRARY'];
  return path == null || path.isEmpty ? BioLang.open() : BioLang.open(path);
}

/// A session whose printing is discarded.
Session newSession() => bl.session(onOutput: (_) {});

Future<void> main(List<String> argv) async {
  String? area, out, cases, results;
  final rest = <String>[];
  var start = 0;
  var timeout = 20.0;
  for (var i = 0; i < argv.length; i++) {
    String next() => argv[++i];
    switch (argv[i]) {
      case '--out':
        out = next();
      case '--cases':
        cases = next();
      case '--start':
        start = int.parse(next());
      case '--results':
        results = next();
      case '--timeout':
        timeout = double.parse(next());
      default:
        if (area == null) {
          area = argv[i];
        } else {
          rest.add(argv[i]);
        }
    }
  }
  bl = openLibrary();
  switch (area) {
    case 'roundtrip':
      runRoundtrip(out!);
    case 'large':
      runLarge(rest[0], int.parse(rest[1]));
    case 'builtins':
      await runBuiltins(cases!, start, results!, timeout);
    case 'lifecycle':
      await runLifecycle(out!);
    default:
      stderr.writeln('unknown area $area');
      exitCode = 2;
  }
  await stdout.flush();
  await stderr.flush();
  // An isolate still blocked in the library (close_during_eval) would keep
  // the program alive; end it.
  exit(exitCode);
}

// ---------------------------------------------------------------- helpers

String truncate(String text, int limit) {
  final runes = text.runes;
  if (runes.length <= limit) return text;
  return '${String.fromCharCodes(runes.take(limit - 3))}...';
}

String firstLine(String text) {
  final i = text.indexOf('\n');
  return (i < 0 ? text : text.substring(0, i)).trimRight();
}

/// "Kind: first line" for a BioLang error, "Type: text" otherwise.
String errorText(Object e) {
  if (e is BioLangException) {
    final line = firstLine(e.message);
    return line.startsWith('${e.kind}:') ? line : '${e.kind}: $line';
  }
  return '${e.runtimeType}: ${truncate(firstLine(e.toString()), 300)}';
}

/// A short, exact-enough text for a value, in Dart syntax.
String describe(Object? v, [int limit = 160]) {
  final b = StringBuffer();
  void go(Object? v, int depth) {
    if (b.length > limit * 2) return;
    if (depth > 20) {
      b.write('...');
      return;
    }
    switch (v) {
      case null:
        b.write('null');
      case String():
        b.write(jsonEncode(v.length > limit * 2 ? v.substring(0, limit * 2) : v));
      case Dna() || Rna() || Protein():
        final seq = (v as dynamic).seq as String;
        b.write("${v.runtimeType}('${seq.length > limit ? seq.substring(0, limit) : seq}')");
      case BlTuple():
        b.write('BlTuple(');
        go(v.items, depth + 1);
        b.write(')');
      case BlTable():
        b.write('BlTable(columns=${jsonEncode(v.columns)}, rows=${v.rows.length}, first=');
        go(v.rows.take(2).toList(), depth + 1);
        b.write(')');
      case Matrix():
        b.write('Matrix(${v.nrow}, ${v.ncol}, ');
        go(v.data, depth + 1);
        if (v.rowNames != null || v.colNames != null) b.write(', rowNames: ${v.rowNames}, colNames: ${v.colNames}');
        b.write(')');
      case TypedData():
        b.write('${v.runtimeType}${(v as List).take(20).toList()}');
      case Set():
        b.write('Set{');
        var first = true;
        for (final item in v) {
          if (!first) b.write(', ');
          first = false;
          go(item, depth + 1);
        }
        b.write('}');
      case List():
        b.write('[');
        for (var i = 0; i < v.length && b.length <= limit * 2; i++) {
          if (i > 0) b.write(', ');
          go(v[i], depth + 1);
        }
        b.write(']');
      case Map():
        b.write('{');
        var first = true;
        for (final e in v.entries) {
          if (!first) b.write(', ');
          first = false;
          go(e.key, depth + 1);
          b.write(': ');
          go(e.value, depth + 1);
        }
        b.write('}');
      default:
        b.write(v.toString());
    }
  }

  go(v, 0);
  return truncate(b.toString(), limit);
}

String typeName(Object? v) => v == null ? 'Null' : v.runtimeType.toString();

/// Equal and of the same kind, NaN equal to NaN, -0.0 not equal to 0.0. A
/// List and a typed-data list are different kinds; List<int> and
/// List<Object?> are not.
bool same(Object? a, Object? b) {
  if (a == null || b == null) return a == null && b == null;
  if (a is double) {
    if (b is! double) return false;
    if (a.isNaN && b.isNaN) return true;
    return a == b && a.isNegative == b.isNegative;
  }
  if (a is int) return b is int && a == b;
  if (a is String) return b is String && a == b;
  if (a is bool) return b is bool && a == b;
  if (a is TypedData) {
    if (b.runtimeType != a.runtimeType) return false;
    return same((a as List).toList(), (b as List).toList());
  }
  if (a is Set) return b is Set && same(a.toList(), b.toList());
  if (a is List) {
    if (b is! List || b is TypedData || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!same(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map) {
    if (b is! Map || a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !same(e.value, b[e.key])) return false;
    }
    return true;
  }
  if (a is BlTuple) return b is BlTuple && same(a.items, b.items);
  if (a is BlTable) {
    return b is BlTable && same(a.columns, b.columns) && same(a.rows, b.rows);
  }
  if (a is Matrix) {
    return b is Matrix &&
        a.nrow == b.nrow &&
        a.ncol == b.ncol &&
        same(a.data, b.data) &&
        same(a.rowNames, b.rowNames) &&
        same(a.colNames, b.colNames);
  }
  return a.runtimeType == b.runtimeType && a == b;
}

double rssMb() => (ProcessInfo.currentRss / 1048576 * 10).round() / 10;

double round3(double x) => (x * 1000).round() / 1000;

void writeReport(String path, String area, List<Object?> results) {
  final body = {'sdk': sdk, 'area': area, 'version': bl.version, 'results': results};
  File(path).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(body));
}

// ---------------------------------------------------------------- round trips

typedef Case = (String id, Object? Function() make, String? literal);

List<Case> roundtripCases() {
  final big = 'ACGT' * 250000;
  final selfRef = <Object?>[];
  selfRef.add(selfRef);
  return [
    ('int_0', () => 0, '0'), ('int_neg1', () => -1, '-1'), ('int_2p31', () => 2147483648, '2147483648'),
    ('int_2p53p1', () => 9007199254740993, '9007199254740993'),
    ('int_max64', () => 9223372036854775807, '9223372036854775807'),
    ('int_min64', () => -9223372036854775807 - 1, null),
    ('float_0.1', () => 0.1, '0.1'), ('float_neg0', () => -0.0, '-0.0'), ('float_1e308', () => 1e308, '1e308'),
    ('float_5e-324', () => 5e-324, '5e-324'), ('float_nan', () => double.nan, null),
    ('float_inf', () => double.infinity, null), ('float_neginf', () => double.negativeInfinity, null),
    ('float_whole', () => 2.0, '2.0'),
    ('str_empty', () => '', '""'), ('str_unicode', () => 'héllo wörld ñ', '"héllo wörld ñ"'),
    ('str_emoji', () => 'DNA 🧬 test', '"DNA 🧬 test"'), ('str_combining', () => 'é ä', null),
    ('str_nul', () => 'a\u0000b', null), ('str_long', () => 'x' * 1000000, null),
    ('bool_true', () => true, 'true'), ('bool_false', () => false, 'false'), ('null', () => null, 'nil'),
    ('list_empty', () => <Object?>[], '[]'),
    ('list_nested', () => <Object?>[<Object?>[1, 2], <Object?>[3, <Object?>[4, 5]]], '[[1, 2], [3, [4, 5]]]'),
    ('list_mixed', () => <Object?>[1, 2.5, 'x', null, true], '[1, 2.5, "x", nil, true]'),
    ('map_nested', () => <String, Object?>{'a': {'b': {'c': 1}}}, '{a: {b: {c: 1}}}'),
    ('map_unicode_keys', () => <String, Object?>{'ключ': 1, '名前': 2}, null),
    ('map_nonident_keys', () => <String, Object?>{'a b': 1, '1x': 2, '': 3, 'a-b': 4}, null),
    ('map_empty', () => <String, Object?>{}, '{}'),
    ('set', () => <Object?>{1, 2, 3}, 'set([1, 2, 3])'), ('tuple', () => BlTuple([1, 'a']), null),
    ('dna', () => const Dna('ATGC'), 'dna"ATGC"'), ('rna', () => const Rna('AUGC'), 'rna"AUGC"'),
    ('protein', () => const Protein('MKV'), 'protein"MKV"'), ('dna_lower', () => const Dna('atgc'), null),
    ('dna_invalid', () => const Dna('ATGX'), null), ('dna_1M', () => Dna(big), null),
    ('table_mixed', () => BlTable(['i', 'f', 's', 'b'], [[1, 1.5, 'x', true], [2, 2.5, 'y', false]]), null),
    ('table_nulls', () => BlTable(['i', 'f', 's', 'b'], [[null, null, null, null], [1, 1.5, 'x', true]]), null),
    ('table_0rows', () => BlTable(['a', 'b'], []), null),
    ('table_1col', () => BlTable(['only'], [[1], [2]]), null),
    ('table_unicode_cols', () => BlTable(['名前', 'a b'], [[1, 2]]), null),
    // Dart-specific
    ('dart_int_2p62', () => 1 << 62, null),
    ('dart_int_typed_list', () => <int>[1, 2, 3], null),
    ('dart_double_typed_list', () => <double>[1.0, 2.5], null),
    ('dart_uint8list', () => Uint8List.fromList([1, 2, 255]), null),
    ('dart_int32list', () => Int32List.fromList([-1, 2]), null),
    ('dart_int64list', () => Int64List.fromList([9223372036854775807]), null),
    ('dart_float64list', () => Float64List.fromList([1.0, 2.5]), null),
    ('dart_float32list', () => Float32List.fromList([0.1]), null),
    ('dart_float64list_nan', () => Float64List.fromList([1.0, double.nan]), null),
    ('dart_set_typed', () => <int>{3, 1, 2}, null),
    ('dart_set_of_dna_case', () => <Object?>{const Dna('AC'), const Dna('ac')}, null),
    ('dart_map_typed', () => <String, int>{'a': 1}, null),
    ('dart_map_int_keys', () => <int, String>{1: 'a'}, null),
    ('dart_map_dollar_key', () => <String, Object?>{r'$dna': 'x'}, null),
    ('dart_record', () => (1, 'a'), null),
    ('dart_named_record', () => (a: 1), null),
    ('dart_datetime', () => DateTime.utc(2024, 1, 2), null),
    ('dart_duration', () => const Duration(seconds: 1), null),
    ('dart_bigint_2p64', () => BigInt.parse('18446744073709551616'), null),
    ('dart_lazy_iterable', () => [1, 2, 3].map((x) => x * 2), null),
    ('dart_lone_surrogate', () => 'a\uD800b', null),
    ('dart_self_ref', () => selfRef, null),
    ('dart_object', () => Object(), null),
    ('dart_matrix', () => Matrix(2, 2, [1.0, 2.0, 3.0, 4.0]), null),
    ('dart_matrix_names', () => Matrix(1, 2, [1.0, double.nan], rowNames: ['r'], colNames: ['a', 'b']), null),
    ('dart_tuple_nested', () => BlTuple([BlTuple([1]), <Object?>[2.0]]), null),
  ];
}

void runRoundtrip(String out) {
  final s = newSession();
  s.eval('fn id(x) { x }');
  final results = <Map<String, Object?>>[];
  for (final (id, make, literal) in roundtripCases()) {
    Object? value;
    String input;
    Object? makeError;
    try {
      value = make();
      input = id == 'dart_self_ref' ? '[<itself>]' : describe(value);
    } catch (e) {
      makeError = e;
      input = '<could not be made: ${errorText(e)}>';
    }
    for (final route in ['set_get', 'call_id']) {
      stderr.writeln('case $id $route');
      final rec = <String, Object?>{'id': id, 'route': route, 'input': input};
      try {
        if (makeError != null) throw makeError;
        Object? back;
        if (route == 'set_get') {
          s['v'] = value;
          back = s['v'];
        } else {
          back = s.call('id', [value]);
        }
        rec['ok'] = true;
        rec['back_type'] = typeName(back);
        rec['back'] = describe(back);
        rec['verdict'] = same(value, back) ? 'exact' : 'changed';
        if (route == 'set_get') {
          try {
            rec['bl_type'] = s.eval('type(v)');
          } on BioLangException catch (e) {
            rec['bl_type'] = 'error ${e.kind}';
          }
          try {
            rec['bl_str'] = truncate('${s.eval('str(v)')}', 120);
          } on BioLangException catch (_) {}
        }
      } catch (e) {
        rec['ok'] = false;
        rec['verdict'] = 'error';
        rec['error'] = errorText(e);
        if (e is! BioLangException) rec['host_error'] = true;
      }
      results.add(rec);
    }
    if (literal != null) {
      stderr.writeln('case $id eval_literal');
      final rec = <String, Object?>{'id': id, 'route': 'eval_literal', 'input': literal};
      try {
        final back = s.eval(literal);
        rec['ok'] = true;
        rec['back_type'] = typeName(back);
        rec['back'] = describe(back);
        rec['verdict'] = same(value, back) ? 'exact' : 'changed';
      } catch (e) {
        rec['ok'] = false;
        rec['verdict'] = 'error';
        rec['error'] = errorText(e);
      }
      results.add(rec);
    }
  }
  s.close();
  writeReport(out, 'roundtrip', results);
}

// ---------------------------------------------------------------- large data

const blTable = 'let t = table({id: range(0, N), score: range(0, N) |> map(|i| i * 0.5), '
    'name: range(0, N) |> map(|i| "g" + str(i)), flag: range(0, N) |> map(|i| i % 2 == 0), '
    'maybe: range(0, N) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})';

BlTable hostTable(int n) => BlTable([
      'id',
      'score',
      'name',
      'flag',
      'maybe'
    ], [
      for (var i = 0; i < n; i++) [i, i * 0.5, 'g$i', i % 2 == 0, i % 10 == 0 ? null : i * 0.25]
    ]);

double secondsOf(Stopwatch w) => w.elapsedMicroseconds / 1e6;

void runLarge(String test, int n) {
  final s = newSession();
  final rec = <String, Object?>{'sdk': sdk, 'test': test, 'size': n, 'ok': true};
  final clock = Stopwatch()..start();
  try {
    switch (test) {
      case 'table_in':
        final data = hostTable(n);
        clock.reset();
        s['t'] = data;
        rec['seconds'] = secondsOf(clock);
        rec['check'] = s.eval('nrow(t)');
      case 'table_out':
        s.eval(blTable.replaceAll('N', '$n'));
        clock.reset();
        final back = s['t'] as BlTable;
        rec['seconds'] = secondsOf(clock);
        rec['check'] = back.rows.length;
      case 'list_in':
        final data = [for (var i = 0; i < n; i++) i * 0.5];
        clock.reset();
        s['l'] = data;
        rec['seconds'] = secondsOf(clock);
        rec['check'] = s.eval('len(l)');
        if (n > 2) rec['check_type'] = s.eval('type(l[2])');
      case 'list_out':
        s.eval('let l = range(0, $n) |> map(|i| i * 0.5)');
        clock.reset();
        final back = s['l'] as List;
        rec['seconds'] = secondsOf(clock);
        rec['check'] = back.length;
      case 'dna_in':
        final data = Dna('ACGT' * (n ~/ 4));
        clock.reset();
        s['d'] = data;
        rec['seconds'] = secondsOf(clock);
        rec['check'] = s.eval('len(d)');
      case 'dna_out':
        s.eval('let d = dna(str_repeat("ACGT", ${n ~/ 4}))');
        clock.reset();
        final back = s['d'] as Dna;
        rec['seconds'] = secondsOf(clock);
        rec['check'] = back.length;
      case 'calls':
        clock.reset();
        for (var i = 0; i < n; i++) {
          s.call('abs', [-1]);
        }
        final secs = secondsOf(clock);
        rec['seconds'] = secs;
        rec['us_per_call'] = secs / n * 1e6;
        rec['check'] = n;
      case 'leak':
        final data = hostTable(n);
        final rss = <double>[];
        clock.reset();
        for (var i = 0; i < 50; i++) {
          s['t'] = data;
          s['t'];
          rss.add(rssMb());
        }
        rec['seconds'] = secondsOf(clock);
        rec['rss_mb_by_iteration'] = rss;
        rec['check'] = 50;
      default:
        throw ArgumentError('unknown test $test');
    }
  } catch (e) {
    rec['ok'] = false;
    rec['error'] = truncate(errorText(e), 300);
    rec['seconds'] = secondsOf(clock);
  }
  rec['rss_mb'] = rssMb();
  s.close();
  // On its own line: `dart run` may already have written "Running build hooks..." without a newline.
  stdout.write('\n${jsonEncode(rec)}\n');
}

// ---------------------------------------------------------------- builtins

Future<void> runBuiltins(String casesPath, int start, String resultsPath, double timeout) async {
  final cases = [
    for (final line in File(casesPath).readAsLinesSync())
      if (line.trim().isNotEmpty) (jsonDecode(line) as Map).cast<String, Object?>()
  ];
  final out = File(resultsPath).openSync(mode: FileMode.append);
  void write(Map<String, Object?> rec) {
    out.writeStringSync('${jsonEncode(rec)}\n');
    out.flushSync();
  }

  for (final c in cases.skip(start)) {
    final id = c['id'] as String;
    final program = c['program'] as String?;
    if (program == null) {
      write({'id': id, 'status': 'skip', 'reason': c['skip']});
      continue;
    }
    write({'id': id, 'status': 'started'});
    // No case line on stderr: run_stress.py reads it only when a builtins run
    // ends, so a full pipe would block. The "started" line names the case.
    write(await runCase(id, program, timeout));
  }
  out.closeSync();
}

Future<Map<String, Object?>> runCase(String id, String program, double timeout) async {
  final rec = <String, Object?>{'id': id};
  final printed = StringBuffer();
  Session? s;
  final clock = Stopwatch();
  Timer? timer;
  try {
    s = bl.session(onOutput: printed.write);
    final session = s;
    timer = Timer(Duration(microseconds: (timeout * 1e6).round()), () {
      if (!session.isClosed) session.interrupt();
    });
    clock.start();
    await s.evalAsync(program);
    timer.cancel();
    rec['status'] = 'ok';
    rec['output'] = printed.toString();
    try {
      rec['str'] = s.eval('str(__r)');
    } on BioLangException catch (e) {
      rec['str_error'] = errorText(e);
    }
    try {
      final back = s['__r'];
      rec['conv'] = 'ok';
      rec['host_type'] = typeName(back);
    } catch (e) {
      rec['conv'] = truncate(errorText(e), 200);
    }
  } on BioLangException catch (e) {
    var line = firstLine(e.message);
    if (line.startsWith('${e.kind}: ')) line = line.substring(e.kind.length + 2);
    rec['status'] = e.kind == 'Interrupted' ? 'timeout' : 'error';
    rec['kind'] = e.kind;
    rec['message'] = line;
    rec['output'] = printed.toString();
  } catch (e) {
    rec['status'] = 'host_error';
    rec['kind'] = e.runtimeType.toString();
    rec['message'] = truncate(e.toString(), 300);
  } finally {
    timer?.cancel();
  }
  rec['ms'] = clock.elapsedMilliseconds;
  s?.close();
  return rec;
}

// ---------------------------------------------------------------- lifecycle

const loopSource = 'let i = 0\nwhile true { i = i + 1 }';
const builtinSource = 'len(sort(range(0, 5000000) |> map(|i| (i * 7919) % 1000003)))';

String kindOf(Object? error) => switch (error) {
      null => 'finished',
      BioLangException e => e.kind,
      _ => '${error.runtimeType}: $error',
    };

/// Starts [source] with evalAsync, calls [stop] after [delay], and waits up
/// to [wait] for the call to end.
Future<(String, double, bool)> interruptAfter(
    Session s, String source, Duration delay, Duration wait, void Function() stop) async {
  final call = s.evalAsync(source).then<Object?>((_) => null, onError: (Object e) => e);
  await Future<void>.delayed(delay);
  final clock = Stopwatch()..start();
  stop();
  try {
    final error = await call.timeout(wait);
    return (kindOf(error), secondsOf(clock), true);
  } on TimeoutException {
    return ('still running', secondsOf(clock), false);
  }
}

Future<void> runLifecycle(String out) async {
  final results = <Map<String, Object?>>[];
  Future<void> check(String name, FutureOr<(bool, String)> Function() fn) async {
    stderr.writeln('case $name');
    final clock = Stopwatch()..start();
    bool ok;
    String detail;
    try {
      (ok, detail) = await fn();
    } catch (e) {
      (ok, detail) = (false, 'raised ${e.runtimeType}: ${truncate(e.toString(), 300)}');
    }
    results.add({'test': name, 'ok': ok, 'detail': detail, 'seconds': round3(secondsOf(clock))});
  }

  await check('two_sessions', () {
    final a = newSession(), b = newSession();
    a.eval('let v = 1');
    b.eval('let v = 2');
    final va = a.eval('v'), vb = b.eval('v');
    a.close();
    b.close();
    return (va == 1 && vb == 2, 'a=$va b=$vb');
  });

  await check('one_session_two_threads', () async {
    // Two loops of evalAsync (each call on a background isolate) sharing one session.
    final s = newSession();
    final errors = <String>[];
    final sums = <String, Object?>{};
    Future<void> work(String tag) async {
      try {
        await s.evalAsync('let n_$tag = 0');
        for (var i = 0; i < 300; i++) {
          await s.evalAsync('n_$tag = n_$tag + 1');
        }
        sums[tag] = await s.evalAsync('n_$tag');
      } catch (e) {
        errors.add(errorText(e));
      }
    }

    await Future.wait([work('a'), work('b')]);
    s.close();
    return (
      errors.isEmpty && sums['a'] == 300 && sums['b'] == 300,
      'sums=$sums errors=${errors.take(2).toList()} (two concurrent loops of evalAsync, 600 isolates)'
    );
  });

  await check('session_inside_isolate', () async {
    // Can a Session be sent into Isolate.run and used there directly?
    final s = newSession();
    s.eval('let k = 41');
    try {
      final v = await Isolate.run(() => s.eval('k + 1'));
      return (true, 'Isolate.run(() => session.eval(...)) gave $v');
    } catch (e) {
      return (true, 'not possible: ${truncate(errorText(e), 200)}');
    } finally {
      s.close();
    }
  });

  await check('close_twice', () {
    final s = newSession();
    s.close();
    s.close();
    return (true, 'second close did nothing');
  });

  await check('use_after_close', () async {
    final s = newSession();
    s.close();
    String attempt(void Function() f) {
      try {
        f();
        return 'no error';
      } catch (e) {
        return errorText(e);
      }
    }

    final eval = attempt(() => s.eval('1 + 1'));
    final get = attempt(() => s['x']);
    final interrupt = attempt(s.interrupt);
    String evalAsync;
    try {
      await s.evalAsync('1 + 1');
      evalAsync = 'no error';
    } catch (e) {
      evalAsync = errorText(e);
    }
    return (eval != 'no error', 'eval: $eval; get: $get; interrupt: $interrupt; evalAsync: $evalAsync');
  });

  await check('interrupt_loop', () async {
    final s = newSession();
    final (result, latency, returned) =
        await interruptAfter(s, loopSource, const Duration(milliseconds: 500), const Duration(seconds: 10), s.interrupt);
    Object? after;
    if (returned) {
      after = s.eval('1 + 1');
      s.close();
    }
    return (
      returned && result == 'Interrupted' && after == 2,
      'result=$result stop_latency=${latency.toStringAsFixed(3)}s usable_after=$after (evalAsync + interrupt)'
    );
  });

  await check('interrupt_builtin', () async {
    final s = newSession();
    final (result, latency, returned) = await interruptAfter(
        s, builtinSource, const Duration(milliseconds: 500), const Duration(seconds: 60), s.interrupt);
    if (returned) s.close();
    return (result == 'Interrupted', 'result=$result stop_latency=${latency.toStringAsFixed(3)}s');
  });

  await check('interrupt_idle', () {
    final s = newSession();
    s.interrupt();
    final v = s.eval('1 + 1');
    s.close();
    return (v == 2, 'eval after an idle interrupt: $v');
  });

  await check('deep_recursion', () {
    final s = newSession();
    try {
      s.eval('fn f(n) { f(n + 1) }\nf(0)');
    } on BioLangException catch (e) {
      s.close();
      return (true, truncate(errorText(e), 160));
    }
    return (false, 'no error');
  });

  await check('many_sessions', () {
    final before = rssMb();
    for (var i = 0; i < 500; i++) {
      final s = newSession();
      s.eval('let x = [1, 2, 3]');
      s.close();
    }
    return (true, 'rss before=$before MB after 500 open/close=${rssMb()} MB');
  });

  await check('sessions_not_closed', () async {
    final before = rssMb();
    for (var i = 0; i < 200; i++) {
      final s = newSession();
      s.eval('let x = str_repeat("A", 1000000)');
    }
    // Dart has no way to force a collection; give it a moment.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return (
      true,
      'rss before=$before MB after 200 unclosed sessions=${rssMb()} MB (the Dart SDK has no finalizer: an unclosed session is never closed)'
    );
  });

  await check('evalasync_interrupt', () async {
    // A Timer on this isolate interrupts an evalAsync, and the isolate stays
    // free while the call runs.
    final s = newSession();
    var ticks = 0;
    final ticker = Timer.periodic(const Duration(milliseconds: 10), (_) => ticks++);
    final clock = Stopwatch()..start();
    Timer(const Duration(milliseconds: 500), s.interrupt);
    Object? error;
    try {
      await s.evalAsync(loopSource).timeout(const Duration(seconds: 10));
    } catch (e) {
      error = e;
    }
    ticker.cancel();
    final took = secondsOf(clock);
    if (error is TimeoutException) return (false, 'evalAsync still running 10 s after the interrupt');
    final after = s.eval('1 + 1');
    s.close();
    return (
      kindOf(error) == 'Interrupted' && after == 2 && ticks > 20,
      'result=${kindOf(error)} after ${took.toStringAsFixed(3)}s (Timer at 0.5s); timer ticks meanwhile=$ticks; usable_after=$after'
    );
  });

  await check('sync_eval_blocks_isolate', () {
    // A synchronous eval holds this isolate, so a Timer cannot interrupt it:
    // only evalAsync can be stopped from the same isolate. Recorded, not judged.
    final s = newSession();
    var fired = false;
    Timer(const Duration(milliseconds: 50), () => fired = true);
    final clock = Stopwatch()..start();
    s.eval('let i = 0\nwhile i < 1000000 { i = i + 1 }');
    final took = secondsOf(clock);
    s.close();
    return (true, 'a 50 ms Timer fired during a ${took.toStringAsFixed(3)} s eval: $fired');
  });

  await check('close_during_eval', () async {
    final s = newSession();
    final call = s.evalAsync(loopSource).then<Object?>((_) => null, onError: (Object e) => e);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final clock = Stopwatch()..start();
    s.close();
    final closeTook = secondsOf(clock);
    try {
      final error = await call.timeout(const Duration(seconds: 10));
      return (
        true,
        'close returned after ${closeTook.toStringAsFixed(3)}s; the running evalAsync then ended with ${truncate(kindOf(error), 120)} after ${secondsOf(clock).toStringAsFixed(3)}s'
      );
    } on TimeoutException {
      return (
        false,
        'close returned after ${closeTook.toStringAsFixed(3)}s but the running evalAsync was still running 10 s later'
      );
    }
  });

  writeReport(out, 'lifecycle', results);
}
