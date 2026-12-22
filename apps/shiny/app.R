# A Shiny app on BioLang: explore what a steroid does to 14,981 genes.
#
# The results of a differential expression study (the airway study, Himes et
# al. 2014, GEO GSE52778), or a table of your own with gene, log2fc and padj
# columns: pick how sure and how large a change must be, then look at the
# volcano plot, the spread of the changes, the genes that pass, the top genes
# in each sample, and the reads of a FASTQ file. BioLang reads the files and
# draws every plot as SVG; Shiny and bslib lay them out.
#
#   install.packages(c("shiny", "bslib", "biolang"),
#                    repos = c("https://oriclabs.r-universe.dev", "https://cloud.r-project.org"))
#   shiny::runApp("apps/shiny")
library(shiny)
library(bslib)
library(biolang)

# The samples' data folder, from the repository root or from apps/shiny.
data_dir <- Find(dir.exists, c("data", file.path("..", "..", "data")))
data_file <- function(name) file.path(data_dir, name)

# A plot is SVG text; it fits the width of its card.
svg <- function(text) div(class = "plot", HTML(text))

ui <- page_sidebar(
  title = "What a steroid does to each gene",
  tags$head(tags$style(".plot svg { width: 100%; height: auto; }")),
  sidebar = sidebar(
    width = 320,
    h5("Results"),
    fileInput("results", "A table of your own (CSV with gene, log2fc and padj)", accept = ".csv"),
    textOutput("source"),
    radioButtons("padj", "Adjusted p-value below", c("0.001", "0.005", "0.01", "0.05", "0.1"), selected = "0.05", inline = TRUE),
    sliderInput("fold", "Change of at least (log2 fold)", min = 0, max = 3, value = 1, step = 0.25)
  ),
  layout_columns(
    value_box("Genes", textOutput("genes")),
    value_box("Up", textOutput("up")),
    value_box("Down", textOutput("down"))
  ),
  navset_card_tab(
    id = "tab",
    nav_panel("Volcano plot", uiOutput("volcano")),
    nav_panel("Changes", textOutput("small"), uiOutput("histogram")),
    nav_panel("Genes that pass", textOutput("passing_count"), downloadButton("download", "Download them as CSV"),
              div(style = "max-height: 32rem; overflow: auto;", tableOutput("passing"))),
    nav_panel("Top genes", uiOutput("top")),
    nav_panel("Reads",
              fileInput("fastq", "A FASTQ file of your own", accept = c(".fastq", ".fq")),
              textOutput("fastq_source"),
              layout_columns(value_box("Reads", textOutput("n_reads")), value_box("Bases", textOutput("bases")),
                             value_box("Mean length", textOutput("mean_length")),
                             value_box("Mean quality", textOutput("mean_quality"))),
              uiOutput("lengths"))
  )
)

server <- function(input, output, session) {
  padj <- reactive(as.numeric(input$padj))
  path <- reactive(if (is.null(input$results)) data_file("steroid_results.csv") else input$results$datapath)
  output$source <- renderText(if (is.null(input$results)) {
    "The airway study: airway smooth muscle cells with and without dexamethasone."
  } else input$results$name)
  results <- reactive(bl$read_csv(path()))
  certain <- reactive(results()[results()$padj < padj(), ])
  up <- reactive(certain()[certain()$log2fc >= input$fold, ])
  down <- reactive(certain()[certain()$log2fc <= -input$fold, ])
  changed <- reactive({
    both <- rbind(up(), down())
    both[order(both$padj), ]
  })
  count <- function(x) format(x, big.mark = ",")
  output$genes <- renderText(count(nrow(results())))
  output$up <- renderText(count(nrow(up())))
  output$down <- renderText(count(nrow(down())))

  output$volcano <- renderUI(svg(bl$volcano(results(), list(
    p = "padj", fc_threshold = input$fold, p_threshold = padj(), width = 1000, height = 560,
    title = sprintf("padj < %s, |log2 fold| >= %s", padj(), input$fold)
  ))))

  output$small <- renderText(sprintf("%s of %s genes less than doubled or halved.",
                                     count(sum(abs(results()$log2fc) < 1)), count(nrow(results()))))
  output$histogram <- renderUI(svg(bl$histogram(results()$log2fc, list(
    bins = 20, bin_rule = "span", title = "Most genes hardly change"
  ))))

  output$passing_count <- renderText(sprintf("%s genes, the surest first.", count(nrow(changed()))))
  output$passing <- renderTable(changed(), digits = 4)
  output$download <- downloadHandler("changed_genes.csv", function(file) bl$write_csv(changed(), file))

  levels <- bl$read_csv(data_file("steroid_levels.csv"))
  samples <- names(levels)[-1]
  output$top <- renderUI(if (!is.null(input$results)) {
    p("The levels in each sample come with the airway study only.")
  } else {
    scores <- t(apply(levels[samples], 1, function(row) unlist(bl$normalize(unname(row), "zscore"))))
    layout_columns(
      svg(bl$heatmap(scores, list(row_labels = levels$gene, col_labels = samples, title = "The top 20 genes"))),
      div(selectInput("gene", "One gene", levels$gene, selected = "PER1"), textOutput("medians"), uiOutput("one"))
    )
  })
  one <- reactive({
    req(input$gene)
    data.frame(group = sub("_.*", "", samples), level = unlist(levels[levels$gene == input$gene, samples]))
  })
  output$medians <- renderText(paste0("Median level: ", paste(sapply(c("untreated", "treated"), function(g) {
    sprintf("%s %.2f", g, bl$median(one()$level[one()$group == g]))
  }), collapse = ", ")))
  output$one <- renderUI(svg(bl$layered_plot(one(), list(
    x = "group", y = "level", x_levels = c("untreated", "treated"), title = input$gene,
    layers = list(list(geom = "boxplot"), list(geom = "point"))
  ))))

  fastq <- reactive(if (is.null(input$fastq)) data_file("reads.fastq") else input$fastq$datapath)
  output$fastq_source <- renderText(if (is.null(input$fastq)) "200 short reads that come with the samples." else input$fastq$name)
  stats <- reactive(bl$fastq_stats(fastq()))
  output$n_reads <- renderText(count(stats()$n_reads))
  output$bases <- renderText(count(stats()$total_bases))
  output$mean_length <- renderText(sprintf("%.1f", stats()$mean_length))
  output$mean_quality <- renderText(sprintf("%.1f", stats()$mean_quality))
  output$lengths <- renderUI(svg(bl$histogram(bl$read_fastq(fastq())$length, list(bins = 20, title = "Read lengths"))))
}

shinyApp(ui, server)
