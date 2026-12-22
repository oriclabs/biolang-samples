# The bio.tools examples

BioLang is [listed on bio.tools](https://bio.tools/biolang), a registry of
software for the life sciences. The entry describes three functions, and gives
a command for each. These are the scripts those commands run.

| Function | Command | What it does |
|---|---|---|
| Sequence composition calculation | `bl run composition.bl` | Reads `sequences.fasta` and prints the length and GC content of each sequence as a table |
| Statistical calculation | `bl run statistics.bl` | Compares two groups of measurements with Welch's t-test |
| Visualisation | `bl run plot.bl` | Draws a histogram of read lengths and saves it as `histogram.svg` |

They are BioLang's three smallest samples. The others do the same work in
every BioLang SDK too: see [the samples](../README.md).

## Run

Install `bl` 1.9.2 by following https://biolang.dev, and run them from this
folder, because `composition.bl` reads the file beside it:

```
cd bio-tools
bl run composition.bl
bl run statistics.bl
bl run plot.bl
```

What they print is in [expected.txt](expected.txt). The GC contents were
checked by counting letters in Python, and the t-test with SciPy
(`ttest_ind` with `equal_var=False`).

## Your own data

Put your own FASTA file in place of `sequences.fasta`, or change its name in
`composition.bl`. The sequences here are made up, to show a low, a middling and
a high GC content.
