# The stress harness's R driver. Same command line and report format as
# stress/python/stress.py; stress/run_stress.py runs it.
#
#   Rscript stress.R roundtrip --out report.json
#   Rscript stress.R large <test> <size>
#   Rscript stress.R builtins --cases cases.jsonl --start 0 --results out.jsonl --timeout 20
#   Rscript stress.R lifecycle --out report.json
#
# R has no threads, so the "two threads" check does not apply. A running eval
# is stopped with setTimeLimit(elapsed = ...), which R checks while it waits
# for the engine thread (the same path Ctrl-C takes).

suppressPackageStartupMessages({
  library(biolang)
  library(jsonlite)
})

SDK <- "r"
args <- commandArgs(trailingOnly = TRUE)
area <- args[1]
opt <- function(name, default = NULL) {
  i <- match(paste0("--", name), args)
  if (is.na(i)) default else args[i + 1]
}

rss_mb <- function() {
  # Windows: the working set of this process, from tasklist; elsewhere ps.
  pid <- Sys.getpid()
  out <- tryCatch(
    if (.Platform$OS.type == "windows") {
      line <- system2("tasklist", c("/FI", shQuote(paste("PID eq", pid)), "/FO", "CSV", "/NH"), stdout = TRUE)
      as.numeric(gsub("[^0-9]", "", strsplit(line[1], '","')[[1]][5])) / 1024
    } else {
      as.numeric(system2("ps", c("-o", "rss=", "-p", pid), stdout = TRUE)) / 1024
    }, error = function(e) NA_real_)
  round(out, 1)
}

describe <- function(v, limit = 160) {
  text <- tryCatch({
    cls <- paste(class(v), collapse = "/")
    body <- paste(deparse(v, control = c("keepNA", "keepInteger", "niceNames", "showAttributes", "digits17")),
                  collapse = " ")
    paste0(cls, ": ", body)
  }, error = function(e) paste("<describe failed:", conditionMessage(e), ">"))
  if (nchar(text) > limit) paste0(substr(text, 1, limit - 3), "...") else text
}

same <- function(a, b) {
  if (is.double(a) && is.double(b) && length(a) == 1 && length(b) == 1 && !is.na(a) && !is.na(b) && a == 0 && b == 0) {
    return(identical(1 / a, 1 / b))  # -0 and 0
  }
  isTRUE(identical(a, b))
}

write_report <- function(out, area_name, results) {
  writeLines(toJSON(list(sdk = SDK, area = area_name, version = bl_version(), results = results),
                    auto_unbox = TRUE, null = "null", na = "null", digits = NA, pretty = TRUE),
             out, useBytes = TRUE)
}

err_text <- function(e) {
  kind <- if (!is.null(e$kind)) e$kind else class(e)[1]
  paste0(kind, ": ", strsplit(conditionMessage(e), "\n", fixed = TRUE)[[1]][1])
}

# ---------------------------------------------------------------- round trips

roundtrip_values <- function() {
  big <- strrep("ACGT", 250000)
  list(
    list("int_0", 0L, "0"), list("int_neg1", -1L, "-1"), list("int_max_r", .Machine$integer.max, "2147483647"),
    list("int_2p31", 2^31, NULL), list("int_2p31_literal", NULL, "2147483648"),
    list("int_2p53p1_literal", NULL, "9007199254740993"),
    list("int_max64_literal", NULL, "9223372036854775807"),
    list("float_0.1", 0.1, "0.1"), list("float_neg0", -0, "-0.0"), list("float_1e308", 1e308, "1e308"),
    list("float_5e-324", 5e-324, "5e-324"), list("float_nan", NaN, NULL), list("float_inf", Inf, NULL),
    list("float_neginf", -Inf, NULL), list("float_whole", 2, "2.0"),
    list("str_empty", "", '""'), list("str_unicode", "héllo wörld ñ", NULL),
    list("str_emoji", "DNA \U0001F9EC test", NULL), list("str_combining", "é ä", NULL),
    list("str_long", strrep("x", 1000000), NULL),
    list("bool_true", TRUE, "true"), list("bool_false", FALSE, "false"), list("null", NULL, "nil"),
    list("NA_logical", NA, NULL), list("NA_integer", NA_integer_, NULL), list("NA_real", NA_real_, NULL),
    list("NA_character", NA_character_, NULL),
    list("int_vector", c(1L, 2L, 3L), "[1, 2, 3]"), list("dbl_vector", c(1.5, 2.5), "[1.5, 2.5]"),
    list("int_vector_NA", c(1L, NA), NULL), list("dbl_vector_NA", c(1.5, NA), NULL),
    list("dbl_vector_NaN", c(1.5, NaN), NULL), list("chr_vector_NA", c("a", NA), NULL),
    list("lgl_vector_NA", c(TRUE, NA), NULL),
    list("list_empty", list(), "[]"), list("list_nested", list(list(1L, 2L), list(3L, list(4L, 5L))), NULL),
    list("list_mixed", list(1L, 2.5, "x", NULL, TRUE), NULL), list("I_one", I(1L), "[1]"),
    list("named_vector", c(a = 1, b = 2), NULL),
    list("map_nested", list(a = list(b = list(c = 1L))), "{a: {b: {c: 1}}}"),
    list("map_unicode_keys", setNames(list(1L, 2L), c("ключ", "名前")), NULL),
    list("map_nonident_keys", list(`a b` = 1L, `1x` = 2L, `a-b` = 4L), NULL),
    list("map_empty_name", setNames(list(1L, 2L), c("", "b")), NULL),
    list("set", bl_as_set(c(1L, 2L, 3L)), "set([1, 2, 3])"), list("tuple", bl_tuple(1L, "a"), NULL),
    list("dna", bl_dna("ATGC"), 'dna"ATGC"'), list("rna", bl_rna("AUGC"), 'rna"AUGC"'),
    list("protein", bl_protein("MKV"), 'protein"MKV"'), list("dna_lower", bl_dna("atgc"), NULL),
    list("dna_invalid", bl_dna("ATGX"), NULL), list("dna_1M", bl_dna(big), NULL),
    list("factor", factor(c("x", "y", "x")), NULL), list("factor_NA", factor(c("x", NA)), NULL),
    list("Date", as.Date("2024-01-02"), NULL), list("POSIXct", as.POSIXct("2024-01-02 03:04:05", tz = "UTC"), NULL),
    list("matrix", matrix(c(1, 2, 3, 4), 2, dimnames = list(c("r1", "r2"), c("c1", "c2"))), NULL),
    list("int_matrix", matrix(1:4, 2), NULL),
    list("table_mixed", data.frame(i = 1:2, f = c(1.5, 2.5), s = c("x", "y"), b = c(TRUE, FALSE)), NULL),
    list("table_nulls", data.frame(i = c(NA, 1L), f = c(NA, 1.5), s = c(NA, "x"), b = c(NA, TRUE)), NULL),
    list("table_0rows", data.frame(a = integer(0), b = character(0)), NULL),
    list("table_1col", data.frame(only = 1:2), NULL),
    list("table_unicode_cols", setNames(data.frame(1L, 2L), c("名前", "a b")), NULL),
    list("table_factor_col", data.frame(f = factor(c("a", "b"))), NULL),
    list("table_rownames", data.frame(x = 1:2, row.names = c("g1", "g2")), NULL),
    list("raw", as.raw(c(1, 2)), NULL), list("complex", 1 + 2i, NULL), list("function", function(x) x, NULL),
    list("environment", new.env(), NULL)
  )
}

run_roundtrip <- function(out) {
  s <- bl_session()
  invisible(bl_eval("fn id(x) { x }", session = s))
  results <- list()
  add <- function(rec) results[[length(results) + 1]] <<- rec
  for (case in roundtrip_values()) {
    id <- case[[1]]; value <- case[[2]]; literal <- if (length(case) >= 3) case[[3]] else NULL
    has_value <- !(id %in% c("int_2p31_literal", "int_2p53p1_literal", "int_max64_literal"))
    if (has_value) {
      for (route in c("set_get", "call_id")) {
        rec <- list(id = id, route = route, input = describe(value))
        r <- tryCatch({
          back <- if (route == "set_get") { bl_assign("v", value, session = s); bl_get("v", session = s) }
                  else bl_call("id", value, session = s)
          rec$ok <- TRUE
          rec$back_type <- paste(class(back), collapse = "/")
          rec$back <- describe(back)
          rec$verdict <- if (same(value, back)) "exact" else "changed"
          if (route == "set_get") {
            rec$bl_type <- tryCatch(bl_eval("type(v)", session = s), error = function(e) paste("error", err_text(e)))
            rec$bl_str <- tryCatch(substr(bl_eval("str(v)", session = s), 1, 120), error = function(e) NULL)
          }
          rec
        }, error = function(e) { rec$ok <- FALSE; rec$verdict <- "error"; rec$error <- err_text(e); rec })
        add(r)
      }
    }
    if (!is.null(literal)) {
      rec <- list(id = id, route = "eval_literal", input = literal)
      r <- tryCatch({
        back <- bl_eval(literal, session = s)
        rec$ok <- TRUE
        rec$back_type <- paste(class(back), collapse = "/")
        rec$back <- describe(back)
        rec$verdict <- if (has_value && same(value, back)) "exact" else if (has_value) "changed" else "see back"
        rec
      }, error = function(e) { rec$ok <- FALSE; rec$verdict <- "error"; rec$error <- err_text(e); rec })
      add(r)
    }
  }
  bl_close(s)
  write_report(out, "roundtrip", results)
}

# ---------------------------------------------------------------- large data

BL_TABLE <- paste0('let t = table({id: range(0, N), score: range(0, N) |> map(|i| i * 0.5), ',
                   'name: range(0, N) |> map(|i| "g" + str(i)), flag: range(0, N) |> map(|i| i % 2 == 0), ',
                   'maybe: range(0, N) |> map(|i| if i % 10 == 0 { nil } else { i * 0.25 })})\nnil')

host_table <- function(n) {
  i <- seq_len(n) - 1L
  data.frame(id = i, score = i * 0.5, name = paste0("g", i), flag = i %% 2L == 0L,
             maybe = ifelse(i %% 10L == 0L, NA_real_, i * 0.25))
}

run_large <- function(test, n) {
  s <- bl_session()
  rec <- list(sdk = SDK, test = test, size = n, ok = TRUE)
  t0 <- Sys.time()
  secs <- function() as.numeric(difftime(Sys.time(), t0, units = "secs"))
  r <- tryCatch({
    if (test == "table_in") {
      d <- host_table(n); t0 <- Sys.time()
      bl_assign("t", d, session = s); rec$seconds <- secs()
      rec$check <- bl_eval("nrow(t)", session = s)
    } else if (test == "table_out") {
      invisible(bl_eval(gsub("N", sprintf("%d", as.integer(n)), BL_TABLE, fixed = TRUE), session = s)); t0 <- Sys.time()
      back <- bl_get("t", session = s); rec$seconds <- secs(); rec$check <- nrow(back)
    } else if (test == "list_in") {
      d <- (seq_len(n) - 1) * 0.5; t0 <- Sys.time()
      bl_assign("l", d, session = s); rec$seconds <- secs(); rec$check <- bl_eval("len(l)", session = s)
    } else if (test == "list_out") {
      invisible(bl_eval(sprintf("let l = range(0, %d) |> map(|i| i * 0.5)\nnil", n), session = s)); t0 <- Sys.time()
      back <- bl_get("l", session = s); rec$seconds <- secs(); rec$check <- length(back)
    } else if (test == "dna_in") {
      d <- bl_dna(strrep("ACGT", n / 4)); t0 <- Sys.time()
      bl_assign("d", d, session = s); rec$seconds <- secs(); rec$check <- bl_eval("len(d)", session = s)
    } else if (test == "dna_out") {
      invisible(bl_eval(sprintf('let d = dna(str_repeat("ACGT", %d))\nnil', n / 4), session = s)); t0 <- Sys.time()
      back <- bl_get("d", session = s); rec$seconds <- secs(); rec$check <- nchar(back)
    } else if (test == "calls") {
      t0 <- Sys.time()
      for (k in seq_len(n)) bl_call("abs", -1L, session = s)
      rec$seconds <- secs(); rec$us_per_call <- rec$seconds / n * 1e6; rec$check <- n
    } else if (test == "leak") {
      d <- host_table(n); rss <- numeric(0); t0 <- Sys.time()
      for (k in 1:50) {
        bl_assign("t", d, session = s); invisible(bl_get("t", session = s))
        if (k %% 5 == 0) rss <- c(rss, rss_mb())
      }
      rec$seconds <- secs(); rec$rss_mb_every_5 <- rss; rec$check <- 50
    } else stop("unknown test ", test)
    rec
  }, error = function(e) { rec$ok <- FALSE; rec$error <- substr(err_text(e), 1, 300); rec$seconds <- secs(); rec })
  bl_close(s)
  cat(toJSON(r, auto_unbox = TRUE, digits = NA), "\n")
}

# ---------------------------------------------------------------- builtins

run_builtins <- function(cases_path, start, results_path, timeout) {
  lines <- readLines(cases_path, encoding = "UTF-8")
  con <- file(results_path, open = "a", encoding = "UTF-8")
  put <- function(rec) { writeLines(toJSON(rec, auto_unbox = TRUE, null = "null", digits = NA), con); flush(con) }
  for (k in seq(start + 1, length(lines))) {
    case <- fromJSON(lines[k], simplifyVector = FALSE)
    if (is.null(case$program)) { put(list(id = case$id, status = "skip", reason = case$skip)); next }
    put(list(id = case$id, status = "started"))
    s <- bl_session()
    rec <- list(id = case$id)
    t0 <- Sys.time()
    printed <- character(0)
    res <- tryCatch({
      printed <- capture.output({
        setTimeLimit(elapsed = timeout, transient = TRUE)
        invisible(bl_eval(case$program, session = s))
        setTimeLimit()
      })
      rec$status <- "ok"
      rec$output <- if (length(printed)) paste0(paste(printed, collapse = "\n"), "\n") else ""
      rec$str <- tryCatch(bl_eval("str(__r)", session = s), error = function(e) { rec$str_error <<- err_text(e); NULL })
      tryCatch({ back <- bl_get("__r", session = s); rec$conv <- "ok"; rec$host_type <- paste(class(back), collapse = "/") },
               error = function(e) rec$conv <<- substr(err_text(e), 1, 200))
      rec
    }, error = function(e) {
      setTimeLimit()
      kind <- if (!is.null(e$kind)) e$kind else "host"
      line <- strsplit(conditionMessage(e), "\n", fixed = TRUE)[[1]][1]
      if (is.na(line)) line <- ""
      rec$status <- if (identical(kind, "Interrupted")) "timeout" else if (inherits(e, "biolang_error")) "error" else "host_error"
      rec$kind <- kind
      rec$message <- sub(paste0("^", kind, ": "), "", line)
      rec$output <- if (length(printed)) paste0(paste(printed, collapse = "\n"), "\n") else ""
      rec
    })
    res$ms <- round(as.numeric(difftime(Sys.time(), t0, units = "secs")) * 1000)
    try(bl_close(s), silent = TRUE)
    put(res)
  }
  close(con)
}

# ---------------------------------------------------------------- lifecycle

run_lifecycle <- function(out) {
  results <- list()
  check <- function(name, fn) {
    t0 <- Sys.time()
    r <- tryCatch(fn(), error = function(e) list(FALSE, paste("raised", err_text(e))))
    results[[length(results) + 1]] <<- list(test = name, ok = r[[1]], detail = r[[2]],
                                             seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 3))
  }
  check("two_sessions", function() {
    a <- bl_session(); b <- bl_session()
    bl_eval("let v = 1", session = a); bl_eval("let v = 2", session = b)
    r <- c(bl_eval("v", session = a), bl_eval("v", session = b)); bl_close(a); bl_close(b)
    list(identical(r, c(1L, 2L)), paste0("a=", r[1], " b=", r[2]))
  })
  check("one_session_two_threads", function() list(TRUE, "not applicable: R is single-threaded"))
  check("close_twice", function() { a <- bl_session(); bl_close(a); bl_close(a); list(TRUE, "second close did nothing") })
  check("use_after_close", function() {
    a <- bl_session(); bl_close(a)
    tryCatch({ bl_eval("1 + 1", session = a); list(FALSE, "eval after close succeeded") },
             error = function(e) list(TRUE, err_text(e)))
  })
  stop_after <- function(code, seconds) {
    a <- bl_session(); t0 <- Sys.time()
    r <- tryCatch({ setTimeLimit(elapsed = seconds, transient = TRUE); bl_eval(code, session = a); "finished" },
                  error = function(e) { if (!is.null(e$kind)) e$kind else conditionMessage(e) })
    setTimeLimit()
    took <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
    after <- tryCatch(bl_eval("1 + 1", session = a), error = function(e) NA)
    bl_close(a)
    list(identical(r, "Interrupted") && identical(after, 2L),
         sprintf("result=%s stopped after %.3fs (limit %.1fs) usable_after=%s", r, took, seconds, after))
  }
  check("interrupt_loop", function() stop_after("let i = 0\nwhile true { i = i + 1 }", 0.5))
  check("interrupt_builtin", function() stop_after("len(sort(range(0, 5000000) |> map(|i| (i * 7919) % 1000003)))", 0.5))
  check("deep_recursion", function() {
    a <- bl_session()
    tryCatch({ bl_eval("fn f(n) { f(n + 1) }\nf(0)", session = a); list(FALSE, "no error") },
             error = function(e) { bl_close(a); list(TRUE, substr(err_text(e), 1, 160)) })
  })
  check("many_sessions", function() {
    before <- rss_mb()
    for (k in 1:500) { a <- bl_session(); bl_eval("let x = [1, 2, 3]", session = a); bl_close(a) }
    list(TRUE, sprintf("rss before=%s MB after 500 open/close=%s MB", before, rss_mb()))
  })
  check("sessions_not_closed", function() {
    before <- rss_mb()
    for (k in 1:200) { a <- bl_session(); bl_eval('let x = str_repeat("A", 1000000)', session = a); rm(a) }
    invisible(gc())
    list(TRUE, sprintf("rss before=%s MB after 200 unclosed sessions + gc()=%s MB", before, rss_mb()))
  })
  write_report(out, "lifecycle", results)
}

if (area == "roundtrip") run_roundtrip(opt("out")) else
if (area == "large") run_large(args[2], as.numeric(args[3])) else
if (area == "builtins") run_builtins(opt("cases"), as.integer(opt("start", "0")), opt("results"), as.numeric(opt("timeout", "20"))) else
if (area == "lifecycle") run_lifecycle(opt("out")) else stop("unknown area ", area)
