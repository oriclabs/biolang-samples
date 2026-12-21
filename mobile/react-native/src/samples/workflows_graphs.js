// Ported from javascript/workflows/graphs.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Knowledge graphs: the proteins around p53, as a network, from JavaScript.
// https://biolang.dev/docs/tutorials/knowledge-graphs.html
import { BioLang } from '@biolang/react-native';
import { repo } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  const build = (rows) => rows.reduce((g, [a, b, score]) => bl.addEdge(g, a, b, { score }), bl.graph());
  const show = (g) => {
    const parts = bl.connectedComponents(g).map((part) => [...part].sort().join(" "));
    print(parts.sort().join("\n"));
  };

  // Step 1: which proteins touch each other
  const { rows } = bl.readTsv(repo("data/p53_interactions.tsv")); // [[protein_a, protein_b, score], ...]
  print(`${rows.length} interactions`);

  // Step 2: a graph of the surest ones
  const g = build(rows.filter(([, , score]) => score >= 0.95));
  print(`${bl.nodeCount(g)} proteins, ${bl.edgeCount(g)} interactions`);

  // Step 3: the neighbours of p53
  print(`TP53 touches ${bl.neighbors(g, "TP53").join(", ")}`);
  print(`and BAX: ${bl.hasEdge(g, "TP53", "BAX") ? "yes" : "no"}`);

  // Step 4: the best connected
  const degrees = [...bl.nodes(g)].sort().map((name) => [name, bl.degree(g, name)]);
  for (const [name, degree] of degrees.sort((a, b) => b[1] - a[1]).slice(0, 3)) print(name, degree);

  // Step 5: a way through the network
  print(bl.shortestPath(g, "RB1", "BAX").join(" - "));

  // Step 6: the parts it is made of
  show(g);

  // Step 7: the same with the less sure ones
  show(build(rows));

  // Step 8: without p53
  show(bl.removeNode(g, "TP53"));

  // Step 9: one part by itself
  const repair = bl.subgraph(g, ["BRCA1", "BRCA2", "PALB2", "RAD51"]);
  print(`${bl.nodeCount(repair)} proteins, ${bl.edgeCount(repair)} interactions`);

  // Step 10: who controls whom
  const controls = [
    ["TP53", "MDM2"], ["MDM2", "TP53"], ["TP53", "CDKN1A"], ["CDKN1A", "CDK2"],
    ["CDK2", "RB1"], ["RB1", "E2F1"], ["E2F1", "CCNE1"], ["CCNE1", "CDK2"],
  ].reduce((d, [a, b]) => bl.addEdge(d, a, b), bl.graph(true)); // true: with a direction
  print(bl.shortestPath(controls, "TP53", "CCNE1").join(" > "));
  print(`back: ${bl.shortestPath(controls, "CCNE1", "TP53")?.join(" > ") ?? "no way"}`);
  bl.dispose();
  return `${printed.join('\n')}\n`;
}
