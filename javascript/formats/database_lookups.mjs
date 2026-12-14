// Three questions to public databases: a record by its number, a gene by its
// Ensembl name, and what a data set at GEO is about.

import { BioLang } from "biolang";

const bl = await BioLang.create();

// NCBI: the messenger RNA of human beta-globin, as FASTA text.
const [header, ...lines] = bl.ncbiFetch("NM_000518.5", "nucleotide").trim().split("\n");
const bases = lines.join("");
console.log(header.replace(">", ""));
console.log(`${bases.length} bases, starting ${bases.slice(0, 30)}`);

// Ensembl: where the gene is.
const gene = bl.ensemblGene("ENSG00000244734");
console.log(`${gene.symbol} ${gene.biotype} on chromosome ${gene.chromosome}, `
  + `strand ${gene.strand}, ${gene.canonical_transcript}`);

// GEO: the data set behind the airway samples.
const series = bl.geoSeries("GSE52778");
console.log(`${series.accession} ${series.organism}, ${series.n_samples} samples on ${series.platform}`);
console.log(series.title);
