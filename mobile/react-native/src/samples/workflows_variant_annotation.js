// Ported from javascript/workflows/variant_annotation.mjs by mobile/tools/port_samples.py:
// print() adds a line to the text run() returns.

// Annotate variants with the gene they fall in, their type, and for SNPs
// whether they are transitions or transversions; then count per gene.
// Variant positions are 1-based (VCF); gene intervals are 0-based, half-open
// (BED), so the variant at POS covers the BED interval [POS - 1, POS).
// Only the POS base is looked up, also for indels.

import { BioLang } from '@biolang/react-native';
import { fixed, repo } from '../support';

export async function run() {
  const printed = [];
  const print = (line) => printed.push(line);

  const bl = await BioLang.create();

  const genes = bl.readBed(repo("data/va_genes.bed"));
  const tree = bl.intervalTree(genes);

  const variants = bl.readTsv(repo("data/va_variants.tsv")).toRows();

  // variant() makes a Variant, which stays in the engine as a handle and goes
  // back into variant_type() and is_transition() as is.
  const annotated = variants.map((r) => {
    const v = bl.variant(r.chrom, r.pos, r.ref, r.alt);
    const hits = bl.queryOverlaps(tree, r.chrom, r.pos - 1, r.pos);
    const gene = bl.nrow(hits) > 0 ? bl.col(hits, "name")[0] : "intergenic";
    const kind = bl.variantType(v).toLowerCase();
    const change = kind !== "snp" ? "-" : bl.isTransition(v) ? "transition" : "transversion";
    return { chrom: r.chrom, pos: r.pos, ref: r.ref, alt: r.alt, gene, kind, change };
  });

  print("chrom pos ref alt gene type change");
  for (const a of annotated) print(`${a.chrom} ${a.pos} ${a.ref} ${a.alt} ${a.gene} ${a.kind} ${a.change}`);

  // Per-gene counts: group_by + summarize with lambdas is BioLang code, run on
  // the annotated rows handed over as a table.
  bl.setValue("annotated", bl.table(annotated));
  const perGene = bl.evalValue(`
    annotated
      |> group_by("gene")
      |> summarize(|gene, rows| {
          gene: gene,
          variants: len(rows),
          snp: rows |> filter(|a| a.kind == "snp") |> len(),
          indel: rows |> filter(|a| a.kind == "indel") |> len()
      })
      |> sort_by(|g| g.gene)
  `);
  print("gene variants snp indel");
  for (const g of perGene.toRows()) print(`${g.gene} ${g.variants} ${g.snp} ${g.indel}`);

  const ti = annotated.filter((a) => a.change === "transition").length;
  const tv = annotated.filter((a) => a.change === "transversion").length;
  print(`transitions ${ti} transversions ${tv} ti/tv ${fixed(ti / tv, 4)}`);

  bl.dispose();
  return `${printed.join('\n')}\n`;
}
