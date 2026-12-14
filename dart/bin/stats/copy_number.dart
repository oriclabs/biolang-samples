// Where does a chromosome's copy number change? Log2 ratios of tumour to
// normal, cut into segments by circular binary segmentation.

import 'dart:io';

import 'package:biolang_samples/samples.dart';

void main() {
  final bl = openSession();

  final ratios = File(repo('data/log2_ratios.txt')).readAsLinesSync().map(double.parse).toList();
  print('${ratios.length} bins');
  final segments = bl.cbsSegment(ratios);
  for (final s in bl.cnCall(segments, 2).toRecords()) {
    print('bins ${(s['start'] as int) + 1} to ${s['end']}: '
        'mean ${fixed(s['mean_ratio'], 3)}, copies ${s['copy_number']}');
  }

  bl.close();
}
