// Ported from dart/bin/formats/blast_protein.dart by mobile/tools/port_samples.py:
// print() writes to `printed`, which run() returns.

// BLAST results, a protein's properties and primer melting temperatures.
//
// The search is blastn's, of two pieces of phage phiX174, saved as XML. Each
// row is one alignment (HSP); the best of a query is the one with the highest
// bit score. Positions are 1-based with both ends included, and BLAST gives
// the subject's start after its end on the minus strand. Melting temperatures
// are by the nearest-neighbour model (SantaLucia & Hicks 2004 values) at 50 mM
// sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each strand.

import '../support.dart';

var printed = StringBuffer();

String run() {
  printed = StringBuffer();
  final bl = openSession();

  final hits = bl.readBlast(repo('data/phage_blastn.xml')).toRecords();
  printed.writeln('query length hsps best_hit identity aligned covered evalue bits strand');
  for (final query in {for (final h in hits) h['qseqid']}) {
    final hsps = [for (final h in hits) if (h['qseqid'] == query) h]
      ..sort((a, b) => (b['bitscore'] as double).compareTo(a['bitscore'] as double));
    final best = hsps.first;
    final ends = [best['sstart'] as int, best['send'] as int]..sort();
    final length = best['qlen'] as int;
    final covered = 100 * ((best['qend'] as int) - (best['qstart'] as int) + 1) / length;
    printed.writeln('$query $length ${hsps.length} ${(best['sseqid'] as String).split('|')[3]}:${ends[0]}-${ends[1]} '
        '${fixed(best['pident'], 2)} ${best['length']} ${fixed(covered, 1)} ${sci(best['evalue'])} '
        '${fixed(best['bitscore'], 1)} ${best['sstart'] == ends[0] ? '+' : '-'}');
  }

  const proteins = {
    'ubiquitin': 'MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG',
    'lysozyme': 'KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPC'
        'SALLSSDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL',
  };
  printed.writeln('protein residues daltons pI charge_pH7 gravy instability extinction');
  proteins.forEach((name, letters) {
    final p = bl.proteinProperties(Protein(letters));
    printed.writeln('$name ${p['length']} ${fixed(p['molecular_weight'], 1)} ${fixed(p['isoelectric_point'], 2)} '
        '${fixed(p['charge'], 2)} ${fixed(p['gravy'], 3)} ${fixed(p['instability_index'], 2)} '
        '${p['extinction_cystines']}');
  });

  const primers = {'M13 forward': Dna('GTAAAACGACGGCCAGT'), 'M13 reverse': Dna('CAGGAAACAGCTATGAC')};
  const conditions = {
    'method': 'nn',
    'table': 'santalucia_2004',
    'conc': 250,
    'template_conc': 250,
    'mg': 1.5,
    'dntps': 0.2,
  };
  printed.writeln('primer bases wallace nearest_neighbour');
  primers.forEach((name, seq) {
    final wallace = bl.tm(seq, {'method': 'wallace'});
    printed.writeln('$name ${seq.length} ${fixed(wallace, 0)} ${fixed(bl.tm(seq, conditions), 2)}');
  });

  bl.close();
  return printed.toString();
}
