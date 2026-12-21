// Ported from mobile/tools/react_native_changes.py by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Over-representation analysis: is each gene set over-represented in the
// query genes, against a background of every gene that could have been picked?
// p = P(X >= overlap) for X hypergeometric (upper tail, overlap included),
// then Benjamini-Hochberg across all sets, those with no overlap included.

import { BioLang } from '@biolang/react-native';
import { repo, sci } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // The gene lists are plain text, one gene per line. read_gmt() gives a Map
  // of term -> array of genes.
  const background = bl.readLines(repo("data/ora_background.txt"));
  const query = bl.readLines(repo("data/ora_query.txt"));
  const sets = bl.readGmt(repo("data/ora_sets.gmt"));

  const results = bl.enrich(query, sets, background.length).toRows()
    .sort((a, b) => a.fdr - b.fdr || (a.term < b.term ? -1 : a.term > b.term ? 1 : 0));

  print(`background ${background.length} query ${query.length} sets ${sets.size}`);
  print("term size overlap pvalue padj");
  for (const r of results) {
    print(`${r.term} ${sets.get(r.term).length} ${r.overlap} ${sci(r.p_value)} ${sci(r.fdr)}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
