#!/usr/bin/env Rscript
# Renders the picture gallery (every value of every draw-changing argument in R/registry.R) as PNG files into a
# folder the user gives. Run from the package root:
#
#   Rscript tools/gallery.R <folder>

gallery_fail <- function(msg) {
  checkmate::assert_string(msg, min.chars = 1L)
  cli::cli_abort("{msg}", call = NULL)
}

# Parses the output folder from command-line arguments.
gallery_target_dir <- function(args) {
  checkmate::assert_character(args, any.missing = FALSE)
  if (length(args) != 1L || args[[1L]] %in% c("-h", "--help") || !nzchar(trimws(args[[1L]]))) {
    gallery_fail("Usage: Rscript tools/gallery.R <folder>")
  }
  folder <- args[[1L]]
  if (file.exists(folder) && !dir.exists(folder)) {
    gallery_fail(sprintf("'%s' exists and is not a folder.", folder))
  }
  if (!dir.exists(folder) && !dir.create(folder, recursive = TRUE, showWarnings = FALSE)) {
    gallery_fail(sprintf("Could not create folder '%s'.", folder))
  }
  normalizePath(folder, mustWork = TRUE)
}

# Loads the local package in a temporary library and returns an environment holding the gallery and structure helpers.
gallery_env <- function(library_dir, browser) {
  checkmate::assert_string(library_dir, min.chars = 1L)
  checkmate::assert_r6(browser, "Chromote")
  utils::install.packages(".", lib = library_dir, repos = NULL, type = "source", quiet = TRUE)
  if (!dir.exists(file.path(library_dir, "stagemap"))) {
    gallery_fail("The package did not install; see the messages above.")
  }
  env <- new.env(parent = loadNamespace("stagemap", lib.loc = library_dir))
  env$browser_timeout <- 30000
  env$local_chrome_session <- function(env_caller = parent.frame()) {
    checkmate::assert_environment(env_caller)
    session <- chromote::ChromoteSession$new(parent = browser)
    withr::defer(
      tryCatch(
        if (session$parent$is_active()) session$close(),
        error = function(e) NULL
      ),
      envir = env_caller
    )
    env$page_stay_visible(session)
    session
  }
  helpers <- c("helper-wait.R", "helper-page.R", "helper-structure.R", "helper-stage_map.R", "helper-gallery.R")
  for (helper in helpers) {
    path <- file.path("tests", "testthat", helper)
    if (!file.exists(path)) {
      gallery_fail(sprintf("Missing helper '%s'.", path))
    }
    sys.source(path, envir = env)
  }
  env
}

# Starts one headless Chrome in a temporary profile with classic scrollbars on macOS.
gallery_start_chrome <- function(tmp_dir) {
  checkmate::assert_string(tmp_dir, min.chars = 1L)
  chrome_tmp <- file.path(tmp_dir, "chrome-tmp")
  dir.create(chrome_tmp, recursive = TRUE, showWarnings = FALSE)
  device_args <- c(
    "--force-prefers-no-reduced-motion",
    "--blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4",
    paste0("--user-data-dir=", file.path(tmp_dir, "chrome-profile")),
    if (identical(Sys.info()[["sysname"]], "Darwin")) c("-AppleShowScrollBars", "Always")
  )
  browser <- withr::with_options(
    list(chromote.timeout = 60),
    withr::with_envvar(
      c(TMPDIR = chrome_tmp),
      chromote::Chromote$new(
        browser = chromote::Chrome$new(args = c(chromote::get_chrome_args(), device_args))
      )
    )
  )
  browser$default_timeout <- 30
  browser
}

# Writes every gallery picture into the user-given folder.
write_gallery <- function(args) {
  checkmate::assert_character(args, any.missing = FALSE)
  if (!file.exists("DESCRIPTION") || !file.exists(file.path("tests", "testthat", "helper-gallery.R"))) {
    gallery_fail("Run this from the root of the package.")
  }
  if (!requireNamespace("chromote", quietly = TRUE) || is.null(chromote::find_chrome())) {
    gallery_fail("Chrome or Chromium and the chromote package are needed to render gallery pictures.")
  }
  out_dir <- gallery_target_dir(args)
  work_dir <- tempfile("stagemap-gallery-work-")
  dir.create(work_dir, recursive = TRUE)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  lib_dir <- file.path(work_dir, "lib")
  dir.create(lib_dir)
  browser <- gallery_start_chrome(work_dir)
  on.exit(tryCatch(browser$close(), error = function(e) NULL), add = TRUE)

  env <- gallery_env(lib_dir, browser)
  cases <- env$gallery_cases()
  missing <- env$gallery_missing(cases)
  if (length(missing) > 0L) {
    gallery_fail(paste(missing, collapse = "\n"))
  }

  failures <- env$gallery_run(cases, out_dir)
  if (length(failures) > 0L) {
    gallery_fail(paste(c("Some gallery pictures had structural problems:", failures), collapse = "\n"))
  }
  cli::cli_inform("Wrote {length(cases)} gallery picture{?s} to {.path {out_dir}}.")
  invisible(out_dir)
}

if (sys.nframe() == 0L) {
  write_gallery(commandArgs(trailingOnly = TRUE))
}
