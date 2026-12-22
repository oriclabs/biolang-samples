# The bio.tools examples

BioLang is [listed on bio.tools](https://bio.tools/biolang), a registry of
software for the life sciences. The entry describes six functions, and gives a
command for each. These are the scripts those commands run, and the same
scripts in Python, R and JavaScript with the BioLang packages.

| Function | BioLang | Python | R | JavaScript |
|---|---|---|---|---|
| Sequence composition: the length and GC content of each sequence in a FASTA file | [composition.bl](composition.bl) | [composition.py](python/composition.py) | [composition.R](r/composition.R) | [composition.mjs](javascript/composition.mjs) |
| Statistics: Welch's t-test on two groups of measurements | [ttest.bl](ttest.bl) | [ttest.py](python/ttest.py) | [ttest.R](r/ttest.R) | [ttest.mjs](javascript/ttest.mjs) |
| Visualisation: a histogram of read lengths, saved as SVG | [plot.bl](plot.bl) | [plot.py](python/plot.py) | [plot.R](r/plot.R) | [plot.mjs](javascript/plot.mjs) |
| Pairwise alignment: two DNA and two protein sequences, globally and locally | [alignment.bl](alignment.bl) | [alignment.py](python/alignment.py) | [alignment.R](r/alignment.R) | [alignment.mjs](javascript/alignment.mjs) |
| Differential gene expression: a test for each gene of a count matrix | [diff_expr.bl](diff_expr.bl) | [diff_expr.py](python/diff_expr.py) | [diff_expr.R](r/diff_expr.R) | [diff_expr.mjs](javascript/diff_expr.mjs) |
| Variant filtering: a VCF file filtered by quality and depth, and what is left | [variants.bl](variants.bl) | [variants.py](python/variants.py) | [variants.R](r/variants.R) | [variants.mjs](javascript/variants.mjs) |

## Run

Run them from this folder (`bio-tools/`), because they read the data files in
it. Each needs BioLang 1.9.2.

**BioLang**: install `bl` by following https://biolang.dev, then:

```
bl run composition.bl
```

**Python**:

```
pip install -r python/requirements.txt
python python/composition.py
```

**R**:

```
Rscript -e 'install.packages("biolang", repos = c("https://oriclabs.r-universe.dev", "https://cloud.r-project.org"))'
Rscript r/composition.R
```

**JavaScript**, with Node:

```
npm install --prefix javascript
node javascript/composition.mjs
```

What the six print, in the order of the table, is in
[expected.txt](expected.txt), the same in every language. The one exception is
`variants.mjs`, which leaves out the two lines that count transitions and
transversions: the JavaScript package does not have that function.

The GC contents were checked by counting letters in Python, and the t-test
with SciPy (`ttest_ind` with `equal_var=False`). What the last three print
comes from Biopython and Bioconductor.

## Your own data

Put your own file in place of `sequences.fasta`, `de_counts.tsv` or
`sample_calls.vcf`, or change its name in the script. The data here is made up.

The last three are [samples](../README.md) of this repository, which has more
of them, also in C#, Go, Dart and C.
