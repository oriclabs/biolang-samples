# Speed

The same 13 jobs in `bl`, in every BioLang SDK, and in the tools one would use
without BioLang: Biopython, NumPy and C libraries in Python, Bioconductor in R.

```sh
python benchmark/run.py --repeats 10
```

It makes the input files (`make_data.py`, always the same), builds and runs each
program, and writes the times to `benchmark/out/`. Only some of them:
`--only python,biopython`.

## What is measured

- Every program does the job on the same file and prints its answer. `run.py`
  fails when the answers differ.
- Reading the input file belongs to the job. Starting the program and loading its
  packages does not.
- Each job runs twice without being counted, then as often as `--repeats` says.
  The table has the median.
- Each SDK is used as its samples use it, and the answer is taken out of BioLang
  into the language: a column of a table, the letters of a sequence.
- All SDKs but JavaScript's are the same compiled engine, so what differs between
  them is the way in and out. JavaScript runs it as WebAssembly.

Two jobs are about the way in and out alone: `small_calls` makes 10,000 calls
that each do almost nothing, and `numbers` hands over a million numbers to have
their mean taken. NumPy and R are faster there, as their numbers are already
where they are needed.

| job | what it does |
|---|---|
| `reverse_complement`, `gc_content`, `translate` | a genome of 1 Mb |
| `edit_distance` | two pieces of 2,000 bases |
| `fasta`, `fastq` | read 1,000 and 40,000 reads, add up their lengths |
| `kmers` | count the 8-mers of the genome, both strands |
| `intervals` | merge 100,000 intervals of a BED file |
| `viterbi` | the path of a hidden Markov model with two states through 100,000 symbols |
| `suffix_array` | of 200,000 bases |
| `reversal_distance` | three pairs of permutations of length 10 |
| `small_calls` | 10,000 Hamming distances of words of 20 letters |
| `numbers` | the mean of 1,000,000 numbers |

## On GitHub

The [Samples workflow](../.github/workflows/samples.yml) with `benchmark` ticked
installs everything as a user would, from the registries, and runs this on Linux,
macOS and Windows, with the whole-script benchmarks of
[oriclabs/biolang](https://github.com/oriclabs/biolang/tree/main/benchmarks). The
numbers on [biolang.dev/benchmarks](https://www.biolang.dev/benchmarks) come from
there. They are shared machines, so compare the columns of one run, not the
numbers of two.
