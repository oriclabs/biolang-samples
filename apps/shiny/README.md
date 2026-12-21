# Shiny on BioLang

A Shiny app, laid out with bslib, on the R package `biolang`: what a steroid
does to each gene, see [../README.md](../README.md). `app.R` is the whole app.

```r
install.packages(c("shiny", "bslib", "biolang"),
                 repos = c("https://oriclabs.r-universe.dev", "https://cloud.r-project.org"))
shiny::runApp("apps/shiny")   # from the repository root
```

`test_app.R` runs the server with `shiny::testServer`:
`Rscript apps/shiny/test_app.R`, from the repository root.

Each plot is BioLang's SVG, put into the page as HTML (`renderUI`), so it scales
with the card; the tables are R data frames, which `bl$read_csv` returns.
