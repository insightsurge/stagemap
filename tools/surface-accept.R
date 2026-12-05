#!/usr/bin/env Rscript
# Writes the baseline of the surface, tests/testthat/_surface/baseline.json: what a developer's code can depend on,
# which tests/testthat/test-surface.R compares with the package. Run from the package root:
#
#   Rscript tools/surface-accept.R                      # after additions
#   Rscript tools/surface-accept.R --break "<reason>"   # after a deliberate change that is not an addition
#
# Without --break it refuses a surface that does more than add. With it, it also records the reason and what changed in
# tests/testthat/_surface/breaks.md; the change needs a NEWS entry too. It installs the package into a temporary
# library, and reads and compares the surface with the functions in tests/testthat/helper-surface.R.
# tools/check-release.R sources this file for with_surface(), which reads the surface the same way.

fail <- function(msg) {
  checkmate::assert_string(msg)
  cli::cli_abort("{msg}", call = NULL)
}

# The reason in the command's arguments, or NULL for none; anything else is refused.
surface_reason <- function(args) {
  checkmate::assert_character(args)
  if (length(args) == 0L) {
    return(NULL)
  }
  reason <- if (identical(args[[1L]], "--break") && length(args) == 2L) {
    args[[2L]]
  } else if (startsWith(args[[1L]], "--break=") && length(args) == 1L) {
    sub("^--break=", "", args[[1L]])
  } else {
    fail("Usage: Rscript tools/surface-accept.R [--break \"<reason>\"]")
  }
  if (!nzchar(trimws(reason))) {
    fail("--break needs a reason.")
  }
  reason
}

# Calls `use` with the functions of tests/testthat/helper-surface.R, the package at the root installed into a temporary
# library and loaded, so that surface_build() reads it.
with_surface <- function(use) {
  checkmate::assert_function(use)
  helper <- file.path("tests", "testthat", "helper-surface.R")
  if (!file.exists("DESCRIPTION") || !file.exists(helper)) {
    fail("Run this from the root of the package.")
  }
  library_dir <- tempfile("surface-library-")
  dir.create(library_dir)
  on.exit(unlink(library_dir, recursive = TRUE), add = TRUE)
  utils::install.packages(".", lib = library_dir, repos = NULL, type = "source", quiet = TRUE)
  if (!dir.exists(file.path(library_dir, "stagemap"))) {
    fail("The package did not install; see the messages above.")
  }
  surface <- new.env(parent = loadNamespace("stagemap", lib.loc = library_dir))
  sys.source(helper, envir = surface)
  use(surface)
}

accept_surface <- function(args) {
  checkmate::assert_character(args)
  reason <- surface_reason(args)
  folder <- file.path("tests", "testthat", "_surface")
  changed <- with_surface(function(surface) {
    surface$surface_accept(file.path(folder, "baseline.json"), file.path(folder, "breaks.md"), reason)
  })
  cli::cli_inform("Wrote {.path {file.path(folder, 'baseline.json')}}.")
  if (length(changed) > 0L) {
    cli::cli_inform(c(
      "Recorded {length(changed)} break{?s} in {.path {file.path(folder, 'breaks.md')}}.",
      "!" = "Add a NEWS entry that says what changed."
    ))
  }
  invisible(changed)
}

# Run only as a script, not when another script sources this file.
if (sys.nframe() == 0L) {
  accept_surface(commandArgs(trailingOnly = TRUE))
}
