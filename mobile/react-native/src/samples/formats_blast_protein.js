// Ported from javascript/formats/blast_protein.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// BLAST results, a protein's properties and primer melting temperatures.
//
// The search is blastn's, of two pieces of phage phiX174, saved as XML. Each
// row is one alignment (HSP); the best of a query is the one with the highest
// bit score. Positions are 1-based with both ends included, and BLAST gives the
// subject's start after its end on the minus strand. Melting temperatures are
// by the nearest-neighbour model (SantaLucia & Hicks 2004 values) at 50 mM
// sodium, 1.5 mM magnesium, 0.2 mM dNTPs and 250 nM of each strand.

import { BioLang } from '@biolang/react-native';
import { fixed, repo, sci } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const hits = bl.readBlast(repo("data/phage_blastn.xml")).toRows();
  print("query length hsps best_hit identity aligned covered evalue bits strand");
  for (const query of new Set(hits.map((h) => h.qseqid))) {
    const hsps = hits.filter((h) => h.qseqid === query).sort((a, b) => b.bitscore - a.bitscore);
    const best = hsps[0];
    const [low, high] = [best.sstart, best.send].sort((a, b) => a - b);
    const covered = (100 * (best.qend - best.qstart + 1)) / best.qlen;
    print(`${query} ${best.qlen} ${hsps.length} ${best.sseqid.split("|")[3]}:${low}-${high} `
      + `${fixed(best.pident, 2)} ${best.length} ${fixed(covered, 1)} ${sci(best.evalue)} `
      + `${fixed(best.bitscore, 1)} ${best.sstart < best.send ? "+" : "-"}`);
  }

  const proteins = {
    ubiquitin: "MQIFVKTLTGKTITLEVEPSDTIENVKAKIQDKEGIPPDQQRLIFAGKQLEDGRTLSDYNIQKESTLHLVLRLRGG",
    lysozyme: "KVFGRCELAAAMKRHGLDNYRGYSLGNWVCAAKFESNFNTQATNRNTDGSTDYGILQINSRWWCNDGRTPGSRNLCNIPC"
      + "SALLSSDITASVNCAKKIVSDGNGMNAWVAWRNRCKGTDVQAWIRGCRL",
  };
  print("protein residues daltons pI charge_pH7 gravy instability extinction");
  for (const [name, letters] of Object.entries(proteins)) {
    const p = bl.proteinProperties(bl.protein(letters));
    print(`${name} ${p.length} ${fixed(p.molecular_weight, 1)} ${fixed(p.isoelectric_point, 2)} `
      + `${fixed(p.charge, 2)} ${fixed(p.gravy, 3)} ${fixed(p.instability_index, 2)} ${p.extinction_cystines}`);
  }

  const primers = { "M13 forward": "GTAAAACGACGGCCAGT", "M13 reverse": "CAGGAAACAGCTATGAC" };
  const conditions = { method: "nn", table: "santalucia_2004", conc: 250, template_conc: 250, mg: 1.5, dntps: 0.2 };
  print("primer bases wallace nearest_neighbour");
  for (const [name, letters] of Object.entries(primers)) {
    const seq = bl.dna(letters);
    print(`${name} ${letters.length} ${fixed(bl.tm(seq, { method: "wallace" }), 0)} ${fixed(bl.tm(seq, conditions), 2)}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
