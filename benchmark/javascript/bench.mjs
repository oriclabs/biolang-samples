// The benchmark with the JavaScript SDK: node benchmark/javascript/bench.mjs <data folder> <repeats>
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { BioLang } from "biolang";

const [folder, repeats] = [process.argv[2], Number(process.argv[3])];
const WARMUP = 2;
const data = (name) => join(folder, name);
const bl = await BioLang.create();

const genome = () => bl.readFasta(data("genome.fa")).column("seq")[0];
const words = readFileSync(data("words.txt"), "utf8").trim().split("\n");
const numbers = readFileSync(data("numbers.txt"), "utf8").trim().split("\n").map(Number);
const model = {
  states: ["A", "B"], symbols: ["x", "y", "z"],
  transition: { A: { A: 0.641, B: 0.359 }, B: { A: 0.729, B: 0.271 } },
  emission: { A: { x: 0.117, y: 0.691, z: 0.192 }, B: { x: 0.097, y: 0.42, z: 0.483 } },
};
const pairs = [
  [[1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [3, 1, 5, 2, 7, 4, 9, 6, 10, 8]],
  [[3, 10, 8, 2, 5, 4, 7, 1, 6, 9], [5, 2, 3, 1, 7, 4, 10, 8, 6, 9]],
  [[8, 6, 7, 9, 4, 1, 3, 10, 2, 5], [8, 2, 7, 6, 9, 1, 5, 3, 10, 4]],
];
const total = (values) => values.reduce((sum, value) => sum + value, 0);

const jobs = {
  reverse_complement: () => String(bl.reverseComplement(genome())).slice(0, 12),
  gc_content: () => bl.gcContent(genome()).toFixed(6),
  translate: () => {
    const protein = String(bl.translate(genome(), { to_stop: false })); // or it ends at the first stop codon
    return `${protein.length} ${protein.slice(0, 12)}`;
  },
  edit_distance: () => {
    const g = String(genome());
    return bl.editDistance(g.slice(0, 2000), g.slice(5000, 7000));
  },
  fasta: () => {
    const reads = bl.readFasta(data("reads.fa")).column("seq");
    return `${reads.length} ${total(reads.map((seq) => String(seq).length))}`;
  },
  fastq: () => {
    const lengths = bl.readFastq(data("reads.fastq")).column("length");
    return `${lengths.length} ${total(lengths)}`;
  },
  kmers: () => bl.kmerCount(genome(), 8).column("kmer").length,
  intervals: () => {
    const merged = bl.bedMerge(bl.readBed(data("intervals.bed")));
    return `${merged.column("end").length} ${total(merged.column("end")) - total(merged.column("start"))}`;
  },
  viterbi: () => bl.viterbi(readFileSync(data("observed.txt"), "utf8").trim(), model).slice(0, 12).join(""),
  suffix_array: () => [...bl.suffixArray(String(genome()).slice(0, 200_000))].slice(0, 4).join(","),
  reversal_distance: () => pairs.map(([a, b]) => bl.reversalDistance(a, b)).join(" "),
  // 10,000 calls, each with little to do: what is measured is the way into BioLang and back.
  small_calls: () => total(words.slice(1).map((word, i) => bl.hammingDistance(words[i], word))),
  // A million numbers of JavaScript's own, handed to BioLang.
  numbers: () => bl.mean(numbers).toFixed(6),
};

for (const [name, job] of Object.entries(jobs)) {
  const times = [];
  let answer;
  for (let i = 0; i < WARMUP + repeats; i++) {
    const start = performance.now();
    answer = job();
    times.push(performance.now() - start);
  }
  console.log([name, answer, times.slice(WARMUP).map((t) => t.toFixed(4)).join(" ")].join("\t"));
}
bl.dispose();
