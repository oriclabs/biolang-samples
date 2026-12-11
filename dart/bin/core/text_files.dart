// Text and file handling on a small tab-separated run log: lines, word
// counts, grep (plain, inverted, ignoring case, with line numbers), cutting
// fields, counting values, pasting lists together, path parts, and finally
// writing a file, appending to it and reading it back.
//
// The log is read by Dart and its text passed to the builtins. cut numbers
// fields from 0. uniq_count counts every occurrence (not only adjacent ones,
// unlike Unix uniq -c), most first, ties in order of first appearance.
// paste pads the shorter list with empty strings.

import 'dart:io';

import 'package:biolang_samples/samples.dart';

String fmtList(Object? values) => '[${(values as List).join(', ')}]';
String countsText(Object? counts) =>
    (counts as List).map((c) => '${c['value']}=${c['count']}').join(' ');
String slash(Object? path) => '$path'.replaceAll(r'\', '/');

void main() {
  final bl = openSession();
  final text = File(repo('data/run_log.tsv')).readAsStringSync();

  // Lines and counts.
  print('lines ${(bl.lines(text) as List).length}');
  final w = bl.wc(text) as Map<String, Object?>;
  print('wc lines ${w['lines']} words ${w['words']} chars ${w['chars']} bytes ${w['bytes']}');

  // grep: regular expressions over lines.
  final records = bl.grep(text, '^#', {'invert': true}) as List;
  print('grep -v ^# ${records.length}');
  print('grep_count PASS ${bl.grepCount(text, 'PASS')}');
  final failed = bl.grep(text, 'fail', {'ignore_case': true}) as List;
  final failedSamples = bl.cut(failed.join('\n'), '\t', 1);
  print('grep -i fail ${failed.length} ${fmtList(failedSamples)}');
  final numbered = [for (final p in bl.grep(text, 'TP53', {'line_numbers': true}) as List) p[0]];
  print('grep -n TP53 ${fmtList(numbered)}');

  // cut: fields of the data lines, numbered from 0.
  final body = records.join('\n');
  final genes = bl.cut(body, '\t', 2);
  print('cut field 2 ${fmtList(genes)}');
  final pairs = bl.cut(body, '\t', [1, 3]) as List;
  print('cut fields 1,3 first ${pairs.first[0]} ${pairs.first[1]} last ${pairs.last[0]} ${pairs.last[1]}');

  // Value counts.
  print('uniq_count gene ${countsText(bl.uniqCount(genes))}');
  final samples = [for (final p in pairs) p[0]];
  final statuses = [for (final p in pairs) p[1]];
  print('uniq_count status ${countsText(bl.uniqCount(statuses))}');

  // paste: element by element.
  print('paste ${fmtList(bl.paste(samples.take(3).toList(), statuses.take(3).toList(), ':'))}');
  print('paste unequal ${fmtList(bl.paste(['a', 'b', 'c'], ['x'], '-'))}');

  // Paths: path_join uses the platform's separator; printed with "/". The
  // file is looked for under the repository root.
  final joined = slash(bl.pathJoin('data', 'run_log.tsv'));
  print('path_join $joined exists ${bl.fileExists(repo(joined))}');
  print('path_join three ${slash(bl.pathJoin('out', 'core', ['notes.txt']))}');
  print('basename ${bl.basename('data/sc_cells.tsv')} ${bl.basename('a/b/reads.fastq.gz')}');
  final exts = ['a/b/reads.fastq.gz', 'out/report', 'notes/.hidden', 'data/run_log.tsv']
      .map((p) => '"${bl.extension(p)}"');
  print('extension ${exts.join(' ')}');
  print('file_exists missing ${bl.fileExists(repo('data/no_such_file.txt'))}');

  // Files: write the passing samples, append one line, read them back.
  final outDir = repo('out/dart/core');
  Directory(outDir).createSync(recursive: true);
  final path = bl.pathJoin(outDir, 'pass_samples.txt');
  final passing = [
    for (final p in pairs)
      if (p[1] == 'PASS') p[0]
  ];
  bl.writeLines(path, passing);
  print('file written ${bl.basename(path)} exists ${bl.fileExists(path)}');
  bl.appendText(path, 'S99\n');
  final back = bl.readLines(path);
  print('file read back ${(back as List).length} ${fmtList(back)}');
  print('file count_lines ${bl.countLines(path)} bytes ${(bl.wc(path) as Map)['bytes']}');

  bl.close();
}
