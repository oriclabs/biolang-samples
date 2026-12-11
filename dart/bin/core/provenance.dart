// Provenance and checkpoints, which only BioLang has: with_provenance wraps a
// value with a record of where it came from, provenance reads that record
// back, provenance_chain follows the parent links, and checkpoint /
// resume_checkpoint save a value under a name and fetch it again.
//
// A wrapped value is a plain record, {__value, __provenance}, so it comes
// to Dart as a Map and goes back as the parent of the next step. Only
// deterministic things are printed: with_provenance stamps each record with
// the current time, so the sample checks the timestamp's form, not its
// value. checkpoint writes ~/.biolang/checkpoints/<name>.json. nil prints
// as "nil", as BioLang prints it.

import 'package:biolang_samples/samples.dart';

String nil(Object? value) => value == null ? 'nil' : '$value';

List<String> sortedKeys(Object? record) => (record as Map<String, Object?>).keys.toList()..sort();

void main() {
  final bl = openSession();
  const counts = [12, 7, 30, 5, 18];

  // Three steps, each wrapping its result and pointing at the step before.
  final loaded = bl.withProvenance(counts, {'operation': 'load', 'source': 'inline list'}) as Map;
  final filtered = (loaded['__value'] as List).where((x) => (x as int) >= 10).toList();
  final kept = bl.withProvenance(filtered, {'operation': 'filter', 'rule': 'x >= 10', 'parent': loaded}) as Map;
  final total = bl.withProvenance(bl.sum(kept['__value']), {'operation': 'sum', 'parent': kept}) as Map;

  print('wrapped keys ${sortedKeys(total)}');
  print('values load ${loaded['__value']} filter ${kept['__value']} sum ${total['__value']}');

  final meta = bl.provenance(total) as Map<String, Object?>;
  final metaKeys = sortedKeys(meta).where((k) => k != 'parent').toList();
  print('provenance keys $metaKeys operation ${meta['operation']}');
  const rfc3339 =
      r'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$';
  print('provenance timestamp is RFC 3339 ${bl.regexMatch(meta['timestamp'], rfc3339)}');
  print('provenance filter rule ${(bl.provenance(kept) as Map)['rule']} '
      'source ${(bl.provenance(loaded) as Map)['source']}');

  // The chain runs from the last step back to the first.
  final chain = bl.provenanceChain(total) as List;
  print('chain length ${chain.length} operations ${chain.map((p) => p['operation']).toList()}');
  print('chain from filter ${(bl.provenanceChain(kept) as List).map((p) => p['operation']).toList()}');

  // A string as the metadata is taken as the operation's name.
  final scaled = bl.withProvenance(2.5, 'scale');
  final scaledMeta = bl.provenance(scaled) as Map;
  print('string meta keys ${sortedKeys(scaledMeta)} operation ${scaledMeta['operation']}');

  // Values without provenance.
  print('provenance of a plain list ${nil(bl.provenance(counts))} of a string ${nil(bl.provenance('text'))}');
  print('chain of a plain list ${bl.provenanceChain(counts)}');

  // Checkpoints: checkpoint returns its value unchanged; resume_checkpoint gives
  // back what was saved under the name (as text), and nil for a name never saved.
  final summary = {
    'genes': ['TP53', 'BRCA1'],
    'kept': (kept['__value'] as List).length,
    'total': total['__value'],
  };
  final saved = bl.checkpoint('biolang_samples_core_provenance', summary);
  // Dart compares maps by identity, so compare their wire encodings.
  print('checkpoint returns its value ${Wire.encode(saved) == Wire.encode(summary)}');
  final resumed = bl.resumeCheckpoint('biolang_samples_core_provenance');
  print('resume_checkpoint text ${bl.str(resumed)}');
  print('resume_checkpoint same text as saved ${bl.str(resumed) == bl.str(summary)}');
  print('resume_checkpoint never saved '
      '${nil(bl.resumeCheckpoint('biolang_samples_core_provenance_never_saved'))}');

  bl.close();
}
