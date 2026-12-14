// The benchmark with the Dart SDK: dart run bin/bench.dart <data folder> <repeats>
import 'dart:io';

import 'package:biolang/biolang.dart';

const warmup = 2;

int total(List<Object?> values) => values.fold(0, (sum, value) => sum + (value as int));

void main(List<String> args) {
  String data(String name) => '${args[0]}/$name';
  final repeats = int.parse(args[1]);
  final bl = BioLang.open().session();

  Dna genome() => bl.readFasta(data('genome.fa')).column('seq').first as Dna;
  final words = File(data('words.txt')).readAsLinesSync();
  final numbers = File(data('numbers.txt')).readAsLinesSync().map(double.parse).toList();
  const model = {
    'states': ['A', 'B'], 'symbols': ['x', 'y', 'z'],
    'transition': {'A': {'A': 0.641, 'B': 0.359}, 'B': {'A': 0.729, 'B': 0.271}},
    'emission': {'A': {'x': 0.117, 'y': 0.691, 'z': 0.192}, 'B': {'x': 0.097, 'y': 0.42, 'z': 0.483}},
  };
  const pairs = [
    ([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [3, 1, 5, 2, 7, 4, 9, 6, 10, 8]),
    ([3, 10, 8, 2, 5, 4, 7, 1, 6, 9], [5, 2, 3, 1, 7, 4, 10, 8, 6, 9]),
    ([8, 6, 7, 9, 4, 1, 3, 10, 2, 5], [8, 2, 7, 6, 9, 1, 5, 3, 10, 4]),
  ];

  final jobs = <String, Object? Function()>{
    'reverse_complement': () => '${bl.reverseComplement(genome())}'.substring(0, 12),
    'gc_content': () => bl.gcContent(genome()).toStringAsFixed(6),
    'translate': () {
      final protein = '${bl.translate(genome(), {'to_stop': false})}'; // or it ends at the first stop codon
      return '${protein.length} ${protein.substring(0, 12)}';
    },
    'edit_distance': () {
      final g = '${genome()}';
      return bl.editDistance(g.substring(0, 2000), g.substring(5000, 7000));
    },
    'fasta': () {
      final reads = bl.readFasta(data('reads.fa')).column('seq');
      return '${reads.length} ${reads.fold(0, (sum, seq) => sum + '$seq'.length)}';
    },
    'fastq': () {
      final lengths = bl.readFastq(data('reads.fastq')).column('length');
      return '${lengths.length} ${total(lengths)}';
    },
    'kmers': () => (bl.kmerCount(genome(), 8) as BlTable).length,
    'intervals': () {
      final merged = bl.bedMerge(bl.readBed(data('intervals.bed')));
      return '${merged.length} ${total(merged.column('end')) - total(merged.column('start'))}';
    },
    'viterbi': () => bl.viterbi(File(data('observed.txt')).readAsStringSync().trim(), model).take(12).join(),
    'suffix_array': () => bl.suffixArray('${genome()}'.substring(0, 200000)).take(4).join(','),
    'reversal_distance': () => [for (final (a, b) in pairs) bl.reversalDistance(a, b)].join(' '),
    // 10,000 calls, each with little to do: what is measured is the way into BioLang and back.
    'small_calls': () =>
        total([for (var i = 1; i < words.length; i++) bl.hammingDistance(words[i - 1], words[i])]),
    // A million numbers of Dart's own, handed to BioLang.
    'numbers': () => bl.mean(numbers).toStringAsFixed(6),
  };

  jobs.forEach((name, job) {
    final times = <String>[];
    Object? answer;
    for (var i = 0; i < warmup + repeats; i++) {
      final watch = Stopwatch()..start();
      answer = job();
      if (i >= warmup) times.add((watch.elapsedMicroseconds / 1000).toStringAsFixed(4));
    }
    print('$name\t$answer\t${times.join(' ')}');
  });
  bl.close();
}
