# Bioconductor reference implementations

These programs do each sample in R with Bioconductor and a few CRAN packages.
They do not use BioLang. Together with the Biopython versions they define the
expected output in `expected/`, which every BioLang implementation must
reproduce.

## Install

R 4.5 or later, then:

```r
install.packages(c("BiocManager", "dplyr", "ggplot2", "jsonlite", "openssl", "Matrix",
                   "ape"))
BiocManager::install(c("Biostrings", "pwalign", "ShortRead", "GenomicRanges",
                       "rtracklayer", "VariantAnnotation", "Rsamtools", "cigarillo",
                       "SingleCellExperiment", "scuttle", "DESeq2", "limma"))
```

Checked with R 4.6.1 and Bioconductor 3.23:

| package | version |
|---|---|
| Biostrings | 2.80.1 |
| pwalign | 1.8.0 |
| ShortRead | 1.70.0 |
| GenomicRanges | 1.64.0 |
| rtracklayer | 1.72.0 |
| VariantAnnotation | 1.58.0 |
| Rsamtools | 2.28.0 |
| cigarillo | 1.2.1 |
| SingleCellExperiment | 1.34.0 |
| scuttle | 1.22.0 |
| dplyr | 1.2.1 |
| ggplot2 | 4.0.5 |
| jsonlite | 2.0.0 |
| openssl | 2.4.2 |
| Matrix | 1.7.5 |

workflows/trees and workflows/rnaseq_models were checked with R 4.5.2, ape
5.8.1, and DESeq2 1.50.2 and limma 3.66.0 from Bioconductor 3.22.

## Run

From the repository root:

```
Rscript bioconductor/sequences/basics.R
RSCRIPT_REF=Rscript ./run-all.sh --impl bioconductor
```

Package start-up messages go to standard error, which run-all does not compare.
Files a program writes (such as BAM files and plots) go to
`out/bioconductor/<area>/`.
