// Ported from javascript/core/biolang_code.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Running BioLang code from JavaScript. The other samples call BioLang's
// builtins as methods and need none of this; code is for what those cannot
// do, or do more slowly (see "SDK methods or BioLang code?" in the README).
// Data always goes in as a variable or an argument, never pasted into the
// code with a template string: it then arrives as it is, whatever quotes it
// holds, and text from a file or a user can never run as code.
// Errors and sessions have a sample of their own: core/errors_sessions.

import { BioLang, BioLangError } from '@biolang/react-native';
import { fixed } from '../support';

export async function run() {
  const printed = [];
  // As console.log: its arguments with a space between them.
  const print = (...parts) => printed.push(parts.join(' '));

  const bl = await BioLang.create();

  // 1. evalValue() runs code and returns the value of its last expression.
  print("1. run BioLang code");
  print(`gc content of GGCCATTA ${bl.evalValue('gc_content(dna"GGCCATTA")')}`);

  // 2. setValue() makes a BioLang variable from a JavaScript value. An object
  //    becomes a Record and null nil; bl.table() makes a Table from rows.
  print("2. send data in");
  const genes = [
    { gene: "TP53", tissue: "tumor", count: 120, length_kb: 2.5 },
    { gene: "MYC", tissue: "normal", count: 45, length_kb: 1.5 },
    { gene: "EGFR", tissue: "tumor", count: 300, length_kb: 4.0 },
    { gene: "KRAS", tissue: "normal", count: 80, length_kb: 1.25 },
    { gene: "BRCA1", tissue: "tumor", count: 15, length_kb: 7.1 },
  ];
  bl.setValue("count", 42);
  bl.setValue("ratio", 0.5);
  bl.setValue("name", "O'Brien said \"hi\" {1 + 1}");
  bl.setValue("scores", [5.1, 4.8, 6.2]);
  bl.setValue("gene", { name: "TP53", start: 7668402 });
  bl.setValue("missing", null);
  bl.setValue("genes", bl.table(genes));
  print(`count ${bl.evalValue("typeof(count)")}`);
  print(`ratio ${bl.evalValue("typeof(ratio)")}`);
  print(`name ${bl.evalValue("typeof(name)")}, ${bl.evalValue("len(name)")} characters`);
  print(`scores ${bl.evalValue("typeof(scores)")}`);
  print(`gene ${bl.evalValue("typeof(gene)")}`);
  print(`missing ${bl.evalValue("typeof(missing)")}`);
  print(`genes ${bl.evalValue("typeof(genes)")}`);

  // 3. Results come back as numbers, strings, arrays, objects and null. A Table
  //    is a BioTableValue, and toRows() gives objects.
  print("3. get data out");
  print(`number ${fixed(bl.evalValue("mean(scores)"), 4)}`);
  print(`text ${bl.evalValue("gene.name")}`);
  print(`list [${bl.evalValue("sort(scores)").join(", ")}]`);
  const longer = bl.evalValue("{name: gene.name, end: gene.start + 19149}");
  print(`record ${longer.name} ${longer.end}`);
  print(`missing ${bl.evalValue("missing") === null}`);
  const rows = bl.evalValue("genes").toRows();
  print(`table ${rows.length} rows, first ${rows[0].gene} ${rows[0].count}`);

  // 4. A function defined once stays in the session; callValue() runs it by
  //    name with an array of JavaScript values.
  bl.evalValue(`
  fn reads_per_kb(count, length_kb) {
      if length_kb <= 0.0 { error("length_kb must be above 0") }
      count / length_kb
  }
  `);
  print("4. define a BioLang function once");
  print(`reads_per_kb(120, 2.5) ${fixed(bl.callValue("reads_per_kb", [120, 2.5]), 4)}`);

  // 5. An ordinary JavaScript function around it: its callers see no BioLang
  //    code.
  /** Reads per kilobase of a gene. */
  const readsPerKb = (count, lengthKb) => bl.callValue("reads_per_kb", [count, lengthKb]);
  print("5. wrap it in a function");
  for (const g of genes) print(`${g.gene} ${fixed(readsPerKb(g.count, g.length_kb), 4)}`);

  // 6. A Variant has no JavaScript type. It stays in the engine; JavaScript
  //    holds a handle, reads its `fields`, passes it back to code or to a
  //    builtin, and lets go of it with release(). An interval tree is a
  //    table, so it comes out as one and goes back in as one.
  print("6. values that stay in the engine");
  const v = bl.evalValue('variant("chr1", 150, "A", "G")');
  bl.setValue("v", v);
  const chrom = v.fields.chrom;
  const pos = v.fields.pos;
  print(`variant ${chrom} ${pos} snp ${bl.evalValue("is_snp(v)")} transition ${bl.callValue("is_transition", [v])}`);
  const tree = bl.callValue("interval_tree", [bl.table([
    { chrom: "chr1", start: 100, end: 200, name: "GENE_A" },
    { chrom: "chr1", start: 400, end: 900, name: "GENE_B" },
  ])]);
  const hits = bl.callValue("query_overlaps", [tree, chrom, pos - 1, pos]);
  print(`interval tree ${hits.toRows()[0].name}`);
  bl.release(v);

  // 7. An error in the code is a BioLangError, with the kind and the message.
  print("7. an error in the code");
  try {
    readsPerKb(120, 0);
  } catch (e) {
    if (!(e instanceof BioLangError)) throw e;
    print(`caught: ${e.message.includes("length_kb must be above 0")}`);
  }

  // 8. One job twice: reads per kb of the genes with count > 20, averaged for
  //    each tissue. With methods, the steps that take a function are
  //    JavaScript's own, and every step sends the table over again. The pipeline
  //    gets it once.
  print("8. one job, two ways");
  function byMethods(table) {
    const kept = table.toRows().filter((g) => g.count > 20).map((g) => ({ ...g, per_kb: g.count / g.length_kb }));
    const groups = bl.groupBy(bl.table(kept), "tissue");
    return [...groups.keys()].sort().map((tissue) => ({
      tissue,
      genes: bl.nrow(groups.get(tissue)),
      mean_per_kb: bl.mean(bl.col(groups.get(tissue), "per_kb")),
    }));
  }

  bl.evalValue(`
  fn per_kb_by_tissue(genes) {
      genes
          |> filter(|g| g.count > 20)
          |> mutate("per_kb", |g| g.count / g.length_kb)
          |> group_by("tissue")
          |> summarize(|tissue, rows| {tissue: tissue, genes: nrow(rows), mean_per_kb: mean(col(rows, "per_kb"))})
          |> arrange("tissue")
  }
  `);
  const byPipeline = (table) => bl.callValue("per_kb_by_tissue", [table]).toRows();

  for (const [way, job] of [["methods", byMethods], ["pipeline", byPipeline]]) {
    print(way);
    for (const r of job(bl.table(genes))) print(`${r.tissue} ${r.genes} ${fixed(r.mean_per_kb, 4)}`);
  }

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
