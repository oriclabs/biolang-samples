# The bio.tools examples

BioLang is [listed on bio.tools](https://bio.tools/biolang), a registry of
software for the life sciences. The entry describes six functions, and gives
a command for each. These are the scripts those commands run.

| Function | Command | What it does |
|---|---|---|
| Sequence composition calculation | `bl run composition.bl` | Reads `sequences.fasta` and prints the length and GC content of each sequence as a table |
| Statistical calculation | `bl run statistics.bl` | Compares two groups of measurements with Welch's t-test |
| Visualisation | `bl run plot.bl` | Draws a histogram of read lengths and saves it as `histogram.svg` |
| Pairwise sequence alignment | `bl run alignment.bl` | Aligns two DNA and two protein sequences, globally and locally |
| Differential gene expression profiling | `bl run diff_expr.bl` | Tests each gene of `de_counts.tsv` for a difference between two groups |
| Variant filtering | `bl run variants.bl` | Reads `sample_calls.vcf`, filters it by quality and depth, and counts what is left |

The last three are samples of this repository, here with their data beside
them. They are written in every BioLang SDK too: see
[alignment](../bl/sequences/alignment.bl), [diff_expr](../bl/workflows/diff_expr.bl)
and [vcf](../bl/formats/vcf.bl), and [all the samples](../README.md).

## Run

Install `bl` 1.9.2 by following https://biolang.dev, and run them from this
folder, because the scripts read the files beside them:

```
cd bio-tools
bl run composition.bl
bl run statistics.bl
bl run plot.bl
bl run alignment.bl
bl run diff_expr.bl
bl run variants.bl
```

What they print is in [expected.txt](expected.txt). The GC contents were
checked by counting letters in Python, and the t-test with SciPy
(`ttest_ind` with `equal_var=False`). What the last three print comes from
Biopython and Bioconductor.

## Your own data

Put your own FASTA file in place of `sequences.fasta`, or change its name in
`composition.bl`. The data here is made up: the sequences, for example, show a low,
a middling and a high GC content.
