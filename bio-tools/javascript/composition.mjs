// The length and GC content of each sequence in a FASTA file.
import { BioLang } from "biolang";

const bl = await BioLang.create({ cwd: process.cwd() });

console.log("id length gc");
for (const r of bl.readFasta("sequences.fasta").toRows()) {
  console.log(`${r.id} ${bl.seqLen(r.seq)} ${bl.gcContent(r.seq).toFixed(4)}`);
}
