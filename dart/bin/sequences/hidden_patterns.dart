// Patterns that are not written out in a sequence: a binding site, the states
// behind a series, and which letters of related proteins belong together.

import 'package:biolang_samples/samples.dart';

/// The chances of a die: 1 to 5 all come up as often, a six has its own chance.
Map<String, double> die(double other, double six) =>
    {'1': other, '2': other, '3': other, '4': other, '5': other, '6': six};

void main() {
  final bl = openSession();

  // A site is known from six examples; where else does it look like that?
  const sites = ['TATAAT', 'TATGAT', 'TACAAT', 'TATACT', 'GATAAT', 'TAAAAT'];
  final profile = bl.pwm(sites);
  for (final hit in bl.pwmScan('GCTATAATGCGTACGATAATCCTACTATAGTT', profile, 2.0) as List) {
    print('site at ${hit['pos'] + 1} score ${fixed(hit['score'])}');
  }

  // A casino changes between a fair die and a loaded one (Durbin et al. 1998).
  final casino = {
    'states': ['fair', 'loaded'],
    'symbols': ['1', '2', '3', '4', '5', '6'],
    'initial': {'fair': 0.5, 'loaded': 0.5},
    'transition': {
      'fair': {'fair': 0.95, 'loaded': 0.05},
      'loaded': {'fair': 0.1, 'loaded': 0.9},
    },
    'emission': {'fair': die(1 / 6, 1 / 6), 'loaded': die(0.1, 0.5)},
  };
  const rolls =
      '315116246446644245311321631164152133625144543631656626566666651166453132651245636664631636663162326455236266666625151631';
  print('rolls $rolls');
  final states = bl.viterbi(rolls, casino);
  print('state ${states.map((state) => state == 'fair' ? 'F' : 'L').join()}');

  // The same dice learnt from the rolls, in five rounds.
  final learnt = bl.hmmBaumWelch(rolls, casino, 5);
  final emission = learnt['emission'] as Map, transition = learnt['transition'] as Map;
  print('a six from the loaded die ${fixed(emission['loaded']['6'])}, from the fair one ${fixed(emission['fair']['6'])}');
  print('stays loaded ${fixed(transition['loaded']['loaded'])}, stays fair ${fixed(transition['fair']['fair'])}');

  // The first 30 letters of haemoglobin alpha in four versions, two of them a
  // letter short.
  const family = [
    'MVLSPADKTNVKAAWGKVGAHAGEYGAEAL',
    'MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL',
    'MVLSAADKTNVKAAWSKVGGHAGEYGEAL',
    'MVLSANDKSNVKAAWGKVGNHAGEYGEAL',
  ];
  (bl.msa(family)['sequences'] as List).forEach(print);

  bl.close();
}
