# Web apps on BioLang

Two dashboards that do the same thing, one on each of the languages
bioinformaticians most often build them in:

- [shiny/](shiny/README.md): a Shiny app (with bslib) on the R package `biolang`;
- [streamlit/](streamlit/README.md): a Streamlit app on the Python package `biolang`.

Each explores the results of a differential expression study: the airway
study (Himes et al. 2014, GEO GSE52778) as in
[visualization/steroid_plots](../catalogue/visualization/steroid_plots.json),
or a CSV of your own with `gene`, `log2fc` and `padj` columns. Pick how sure
(the adjusted p-value) and how large (the log2 fold change) a change must be;
the counts of genes up and down follow, and five tabs show:

- **Volcano plot**: every gene, the ones that pass in colour;
- **Changes**: the spread of the fold changes;
- **Genes that pass**: the table, surest first, to download as CSV;
- **Top genes**: the top 20 genes in each sample as a heatmap, and one gene's
  levels by group;
- **Reads**: a FASTQ file's numbers and read lengths, for the bundled reads or
  a file of your own.

BioLang reads every file and draws every plot (as SVG); the app only lays them
out. The data comes from [data/](../data).

## Tests

Each app has tests that run it without a browser (Shiny's `testServer`,
Streamlit's `AppTest`): its counts are the desktop sample's
(`expected/visualization/steroid_plots.txt`), they follow the controls, and
every plot draws.

```sh
Rscript apps/shiny/test_app.R
python -m pytest apps/streamlit
```

With `BIOLANG_RESULTS=<file>` the tests also write what they checked as JSON:
`app`, `run` (a link to the CI run, from `RUN_URL`), `run_date`, `system`,
`device` (the browser the pictures are taken in), `versions` (`engine`, the
package under `sdks`, and the `framework`) and `checks`, each a `name` and
whether it is `ok`.

## In CI

`.github/workflows/web-apps.yml` ("Web apps") runs the tests, serves each app
and takes `screen-<tab>.png` of each tab in Chromium
(`.github/scripts/web-app-pictures.cjs`), and keeps them with `results.json`
as the artifact `web-<app>`. It runs on pull requests that change the apps, or
by hand for a given BioLang version. BioLang Learn's app lessons show these
pictures.
