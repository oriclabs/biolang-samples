# The Shiny app's server, run without a browser by shiny::testServer: its
# counts are the ones in expected/visualization/steroid_plots.txt, they follow
# the controls, and every plot draws.
#
#   Rscript apps/shiny/test_app.R     (from the repository root)
library(shiny)

app <- shinyAppDir("apps/shiny")
expected <- readLines("expected/visualization/steroid_plots.txt")
checks <- list()
check <- function(ok, what) {
  checks[[length(checks) + 1]] <<- list(name = what, ok = isTRUE(ok))
  if (!isTRUE(ok)) stop("failed: ", what, call. = FALSE) else cat("ok", what, "\n")
}
plot_of <- function(ui) grepl("<svg", as.character(ui$html), fixed = TRUE)

testServer(app, {
  session$setInputs(padj = "0.05", fold = 1)
  check(sprintf("genes %s", gsub(",", "", output$genes)) %in% expected, "the number of genes is the desktop sample's")
  check(sprintf("up %s, down %s", output$up, output$down) %in% expected, "up and down are the desktop sample's")
  check(output$passing_count == "568 genes, the surest first.", "the genes that pass")
  check(plot_of(output$volcano) && plot_of(output$histogram), "the volcano plot and the histogram draw")

  session$setInputs(gene = "PER1")
  check(output$medians == "Median level: untreated 2.98, treated 5.98", "PER1's medians are the desktop sample's")
  check(plot_of(output$top) && plot_of(output$one), "the heatmap and the box plot draw")
  check(output$n_reads == "200" && plot_of(output$lengths), "the reads tab")

  loose <- as.integer(output$up)
  session$setInputs(padj = "0.001", fold = 2)
  check(as.integer(output$up) < loose, "the counts follow the controls")
})
cat("all pass\n")

# With BIOLANG_RESULTS=<file>, what was checked, as JSON in the form
# apps/README.md describes, for the "Web apps" workflow and Learn.
out <- Sys.getenv("BIOLANG_RESULTS")
if (nzchar(out)) {
  jsonlite::write_json(list(
    app = "shiny", run = Sys.getenv("RUN_URL"), run_date = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    system = paste(Sys.info()[["sysname"]], Sys.info()[["release"]]), device = "Chromium",
    versions = list(engine = biolang::bl_version(), sdks = list(r = as.character(packageVersion("biolang"))),
                    framework = paste("Shiny", packageVersion("shiny"))),
    checks = checks
  ), out, auto_unbox = TRUE, pretty = TRUE)
}
