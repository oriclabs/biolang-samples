// The small builtins, one or two lines each: strings, regular expressions,
// hashes, base64, dates, JSON, records, type checks, maths, lists, sets,
// genomic coordinate systems and ICD-10 codes, called with Dart values.
// Dates are fixed (never "now"). Rounding avoids ties: BioLang rounds halves
// away from zero. substr and enumerate count from 0.

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  // Strings
  print('upper ${bl.upper(bl.trim('  brca1 exon 11  '))}');
  print('pad ${bl.padLeft('42', 6, '0')} ${bl.padRight('ab', 5, '.')}');
  print('replace ${bl.strReplace('chr1:100:200', ':', '_')}');
  print('split ${bl.split('chr1:100-200', ':')}');
  print('substr ${bl.substr('ATGCGTAC', 2, 3)}');

  // Regular expressions
  const region = r'^chr[0-9XY]+:[0-9]+-[0-9]+$';
  print('regex match ${bl.regexMatch('chr12:1500-2600', region)} ${bl.regexMatch('chr12:1500', region)}');
  print('regex find_all ${bl.regexFindAll('rs123 and rs4567, rs89', 'rs[0-9]+')}');
  print('regex replace ${bl.regexReplace('a1b22c333', '[0-9]+', '#')}');
  final parts = bl.regexCaptures('chr12:1500-2600', r'^(chr[0-9XY]+):([0-9]+)-([0-9]+)$') as List;
  print('regex captures ${parts[1]} ${parts[2]} ${parts[3]}');

  // Hashes and base64 of the UTF-8 bytes of a string
  print('md5 ${bl.md5('ACGTACGT')}');
  print('sha256 ${bl.sha256('ACGTACGT')}');
  print('base64 ${bl.base64Encode('BioLang')} ${bl.base64Decode('QmlvTGFuZw==')}');

  // Dates
  final day = bl.dateParse('11/03/2026', '%d/%m/%Y');
  final later = bl.dateAdd(day, 30, 'days');
  print('date ${bl.dateFormat(day, '%Y-%m-%d')} plus 30 days ${bl.dateFormat(later, '%Y-%m-%d')}');
  print('date days to 2026-12-25 ${bl.dateDiff('2026-12-25', day, 'days')}');
  print('date weekday ${bl.weekday(day)} format ${bl.dateFormat(day, '%d %B %Y')}');

  // JSON
  const text = '{"gene": "TP53", "chrom": "chr17", "exons": [1, 2, 3], "score": 0.5, "ok": true}';
  final record = bl.jsonParse(text) as Map<String, Object?>;
  print('json keys ${record.keys.toList()..sort()}');
  print('json gene ${record['gene']} exons ${record['exons']} score ${fixed(record['score'])} ok ${record['ok']}');
  print(bl.jsonStringify({'chrom': 'chr17', 'gene': 'TP53', 'start': 7668402}));

  // Records
  const gene = {'gene': 'TP53', 'chrom': 'chr17'};
  final placed = bl.merge(gene, {'chrom': '17', 'start': 7668402}) as Map<String, Object?>;
  print('record merge ${placed.keys.toList()..sort()} chrom ${placed['chrom']} start ${placed['start']}');
  print('record has_key gene ${bl.hasKey(gene, 'gene')} start ${bl.hasKey(gene, 'start')}');

  // Type checks, on Dart values sent to BioLang
  String kind(Object? v) {
    if (bl.isBool(v) == true) return 'bool';
    if (bl.isInt(v) == true) return 'int';
    if (bl.isFloat(v) == true) return 'float';
    if (bl.isStr(v) == true) return 'str';
    if (bl.isNil(v) == true) return 'nil';
    if (bl.isList(v) == true) return 'list';
    if (bl.isRecord(v) == true) return 'record';
    return 'other';
  }

  final values = <Object?>[42, 4.2, 'x', true, null, [1], {'a': 1}];
  print('types ${values.map(kind).toList()}');

  // Maths
  print('math floor ${bl.floor(2.7)} ceil ${bl.ceil(2.1)} floor ${bl.floor(-2.5)} ceil ${bl.ceil(-2.5)}');
  print('math log ${fixed(bl.log(10.0))} log10 ${fixed(bl.log10(1000.0))} log2 ${fixed(bl.log2(8.0))} '
      'exp ${fixed(bl.exp(1.0))} sqrt ${fixed(bl.sqrt(2.0))}');
  print('math round ${fixed(bl.round(3.14159, 2), 2)} ${fixed(bl.round(-2.71828, 1), 1)} '
      '${fixed(bl.round(1234.5678, 2), 2)}');

  // Lists. map, filter, reduce and sort_by take a BioLang function, which a
  // Dart function is not, so those four are Dart's own here.
  const xs = [5, 3, 8, 1, 9, 2];
  print('list map ${xs.map((x) => x * 2).toList()} filter ${xs.where((x) => x.isOdd).toList()} '
      'reduce ${xs.reduce((a, b) => a + b)}');
  const letters = ['a', 'b', 'c'];
  print('list zip ${bl.zip(letters, [1, 2, 3])} enumerate ${bl.enumerate(letters)}');
  const nested = [[1, 2], [3], [], [4, 5]];
  print('list flatten ${bl.flatten(nested)} unique ${bl.unique([3, 1, 3, 2, 1])}');
  final fruit = ['kiwi', 'fig', 'banana']..sort((a, b) => a.length.compareTo(b.length));
  print('list sort ${bl.sort(xs)} sort_by length $fruit');

  // Sets: a Dart Set crosses as a BioLang set. A set has no order, so the
  // results are sorted in Dart before printing.
  final a = {'TP53', 'BRCA1', 'EGFR'};
  final b = {'EGFR', 'MYC', 'TP53'};
  List<String> sorted(Object? s) => (s as Set).cast<String>().toList()..sort();
  print('set union ${sorted(bl.union(a, b))} intersection ${sorted(bl.intersection(a, b))} '
      'difference ${sorted(bl.difference(a, b))}');

  // Coordinates: BED is 0-based, half-open; GFF and VCF are 1-based, closed.
  final bed = bl.coordConvert(bl.coordGff({'chrom': 'chr1', 'start': 1001, 'end': 2000}), 'bed') as Map;
  final gff = bl.coordConvert(bl.coordBed({'chrom': 'chr1', 'start': 1000, 'end': 2000}), 'gff') as Map;
  final site = bl.coordConvert(bl.coordVcf({'chrom': 'chr1', 'pos': 1001}), 'bed') as Map;
  print('coord gff 1001-2000 to bed ${bed['start']}-${bed['end']}');
  print('coord bed 1000-2000 to gff ${gff['start']}-${gff['end']}');
  print('coord vcf pos 1001 to bed ${site['start']}-${site['end']}');

  // ICD-10 codes: the chapter a code falls in, and a cleaned-up code.
  for (final code in ['E11.9', 'I21.0', 'J45.9', 'Z00.0']) {
    final chapter = bl.icdChapter(code) as Map;
    print('icd $code chapter ${chapter['chapter']} ${chapter['roman']}');
  }
  print('icd normalize e119 ${bl.icdNormalize('e119')}');

  bl.close();
}
