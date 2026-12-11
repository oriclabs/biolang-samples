/// The comparison tools/run_samples.py makes, in Dart: outputs are compared
/// line by line; the text must be the same, and numbers may differ within
/// rounding (3, 3.0 and 3.000 are equal; 0.1235 and 0.123457 are equal; so
/// are values within one part in a million). Whole numbers must be equal.
library;

import 'dart:math' as math;

/// A number standing on its own: not part of a name such as chr1 or rs12.
final _number = RegExp(
    r'(?<![A-Za-z_\d.])[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][-+]?\d+)?(?![A-Za-z_\d])');
final _decimal = RegExp(r'[.eE]');

/// The result of a comparison. [same] is false on any difference beyond
/// rounding; [worst] is the largest numeric difference allowed (null when
/// the texts are identical), and [where] shows it.
class Comparison {
  const Comparison(this.same, [this.worst, this.where, this.firstDifference]);
  final bool same;
  final double? worst;
  final String? where;

  /// For a mismatch: the first line that differs, as "line N: want | got".
  final String? firstDifference;
}

/// Half a unit in the last printed place: 0.1235 -> 0.00005, 3 -> 0.5.
double halfUnit(String token) {
  final lower = token.toLowerCase();
  final at = lower.indexOf('e');
  final mantissa = at < 0 ? lower : lower.substring(0, at);
  final exp = at < 0 ? 0 : int.parse(lower.substring(at + 1));
  final dot = mantissa.indexOf('.');
  final decimals = dot < 0 ? 0 : mantissa.length - dot - 1;
  return 0.5 * math.pow(10.0, exp - decimals);
}

List<String> _lines(String text) {
  var t = text.replaceAll('\r\n', '\n');
  while (t.endsWith('\n')) {
    t = t.substring(0, t.length - 1);
  }
  return [for (final l in t.split('\n')) l.trimRight()];
}

Comparison compareOutputs(String want, String got) {
  final a = _lines(want);
  final b = _lines(got);
  String diffAt(int i) =>
      'line ${i + 1}: ${i < a.length ? a[i] : '(none)'} | ${i < b.length ? b[i] : '(none)'}';
  if (a.length != b.length) {
    var i = 0;
    while (i < a.length && i < b.length && a[i] == b[i]) {
      i++;
    }
    return Comparison(false, null, null,
        '${a.length} lines expected, ${b.length} printed; ${diffAt(i)}');
  }
  var identical = true;
  var worst = 0.0;
  var where = '';
  for (var i = 0; i < a.length; i++) {
    final x = a[i], y = b[i];
    if (x == y) continue;
    identical = false;
    if (x.replaceAll(_number, '#') != y.replaceAll(_number, '#')) {
      return Comparison(false, null, null, diffAt(i));
    }
    final ps = _number.allMatches(x).map((m) => m[0]!).toList();
    final qs = _number.allMatches(y).map((m) => m[0]!).toList();
    for (var k = 0; k < ps.length && k < qs.length; k++) {
      final p = ps[k], q = qs[k];
      final fp = double.parse(p), fq = double.parse(q);
      if (fp == fq) continue;
      final places = [
        for (final tok in [p, q])
          if (_decimal.hasMatch(tok)) halfUnit(tok)
      ];
      if (places.isEmpty) return Comparison(false, null, null, diffAt(i));
      final allowed = [
            ...places,
            1e-6 * math.max(fp.abs(), fq.abs()),
            1e-12,
          ].reduce(math.max) *
          (1 + 1e-9);
      final d = (fp - fq).abs();
      if (d > allowed) return Comparison(false, null, null, diffAt(i));
      if (d >= worst) {
        worst = d;
        where = '$p vs $q';
      }
    }
  }
  if (identical) return const Comparison(true);
  return Comparison(
      true, worst, where.isEmpty ? 'same numbers, written differently' : where);
}
