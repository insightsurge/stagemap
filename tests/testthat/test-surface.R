# The surface test: the package against the committed baseline of what a developer's code can depend on
# (tests/testthat/_surface/baseline.json), and the functions of helper-surface.R that compare and write it.

baseline_path <- function() test_path("_surface", "baseline.json")

describe("the surface of the package", {
  it("only adds to the committed baseline", {
    expect_true(file.exists(baseline_path()))
    problems <- surface_compare(surface_read(baseline_path()), surface_normalise(surface_build()))
    expect(length(problems) == 0L, surface_report(problems))
  })

  it("reads back from the baseline's JSON as it was built", {
    path <- file.path(withr::local_tempdir(), "baseline.json")
    surface <- surface_normalise(surface_build())
    writeLines(surface_json(surface), path, useBytes = TRUE)
    expect_identical(surface_read(path), surface)
    expect_identical(surface_compare(surface, surface), character())
  })

  it("holds each export with its arguments in order, and tells no default from NULL", {
    functions <- surface_build()$functions
    expect_setequal(names(functions), getNamespaceExports("stagemap"))
    stages <- Filter(function(arg) arg$name == "stages", functions$date_map)[[1]]
    expect_null(stages$default)
    expect_identical(functions$relay_map[[length(functions$relay_map)]], list(name = "column_names", default = "NULL"))
  })
})

# A small surface, made up: one function with `...` and one without, a closed list and one that may grow, a table, an
# input and a kind of pick.
arg <- function(name, default = NULL) list(name = name, default = default)
made_up <- function() {
  list(
    functions = list(
      with_dots = list(arg("x"), arg("y", "1"), arg("..."), arg("a", "NULL"), arg("b", "2")),
      without = list(arg("x"), arg("y", "1"))
    ),
    values = list(
      open = list(values = list("p", "q"), may_grow = TRUE),
      closed = list(values = list("up", "down"), may_grow = FALSE)
    ),
    columns = list(cards = list(id = "in use", gate = "reserved")),
    shiny = list(pick = list(id = list(type = "text", empty = "NULL"))),
    pick_kinds = list(card = list("id", "by"))
  )
}

# What surface_compare() says of the made-up surface after `change` altered it.
compared <- function(change) surface_compare(made_up(), change(made_up()))

describe("surface_compare(): additions pass", {
  passes <- list(
    "a new function" = function(s) {
      s$functions$more <- list(arg("x"))
      s
    },
    "a new argument after ..." = function(s) {
      s$functions$with_dots <- c(s$functions$with_dots[1:3], list(arg("new", "0")), s$functions$with_dots[4:5])
      s
    },
    "arguments after ... in another order" = function(s) {
      s$functions$with_dots <- s$functions$with_dots[c(1:3, 5, 4)]
      s
    },
    "a new argument at the end of a function without ..." = function(s) {
      s$functions$without <- c(s$functions$without, list(arg("z", "3")))
      s
    },
    "... and an argument after it, at the end of a function without ..." = function(s) {
      s$functions$without <- c(s$functions$without, list(arg("..."), arg("z", "3")))
      s
    },
    "a new value in a list that may grow" = function(s) {
      s$values$open$values <- list("p", "q", "r")
      s
    },
    "a new list of values" = function(s) {
      s$values$other <- list(values = list("k"), may_grow = FALSE)
      s
    },
    "a free column becoming reserved" = function(s) {
      s$columns$cards$actor <- "reserved"
      s
    },
    "a reserved column coming into use" = function(s) {
      s$columns$cards$gate <- "in use"
      s
    },
    "a new table" = function(s) {
      s$columns$items <- list(id = "in use")
      s
    },
    "a new field of an input" = function(s) {
      s$shiny$pick$more <- list(type = "ids", empty = "character(0)")
      s
    },
    "a new input" = function(s) {
      s$shiny$hovered <- list(value = list(type = "ids", empty = "character(0)"))
      s
    },
    "a kind of pick filling one more field, and a new kind" = function(s) {
      s$pick_kinds$card <- list("id", "by", "from")
      s$pick_kinds$item <- list("id")
      s
    }
  )
  for (what in names(passes)) {
    local({
      change <- passes[[what]]
      it(sprintf("passes %s", what), {
        expect_identical(compared(change), character())
      })
    })
  }
})

describe("surface_compare(): anything else fails, in words", {
  fails <- list(
    "a function that is gone" = list(
      function(s) {
        s$functions$without <- NULL
        s
      },
      "The function `without()` is gone (removed or renamed)."
    ),
    "a renamed argument" = list(
      function(s) {
        s$functions$with_dots[[4]]$name <- "c"
        s
      },
      "`with_dots()`: the argument `a` is gone (removed or renamed)."
    ),
    "a changed default" = list(
      function(s) {
        s$functions$without[[2]]$default <- "2"
        s
      },
      "`without()`: the default of `y` changed from 1 to 2."
    ),
    "a default taken away" = list(
      function(s) {
        s$functions$without[[2]] <- arg("y")
        s
      },
      "`without()`: the default of `y` changed from 1 to none."
    ),
    "an argument added before ..." = list(
      function(s) {
        s$functions$with_dots <- c(s$functions$with_dots[1:2], list(arg("new", "0")), s$functions$with_dots[3:5])
        s
      },
      "`with_dots()`: the arguments given by position changed from (x, y) to (x, y, new)"
    ),
    "an argument moved before ..." = list(
      function(s) {
        s$functions$with_dots <- s$functions$with_dots[c(1, 2, 4, 3, 5)]
        s
      },
      "`with_dots()`: the arguments given by position changed from (x, y) to (x, y, a)"
    ),
    "arguments by position in another order" = list(
      function(s) {
        s$functions$without <- s$functions$without[2:1]
        s
      },
      "`without()`: the arguments given by position changed from (x, y) to (y, x)"
    ),
    "an argument added in the middle of a function without ..." = list(
      function(s) {
        s$functions$without <- c(s$functions$without[1], list(arg("z", "3")), s$functions$without[2])
        s
      },
      "given by position changed from (x, y) to (x, z, y)"
    ),
    "... taken away" = list(
      function(s) {
        s$functions$with_dots <- s$functions$with_dots[-3]
        s
      },
      "`with_dots()`: the argument `...` is gone"
    ),
    "a new argument with no default" = list(
      function(s) {
        s$functions$with_dots <- c(s$functions$with_dots, list(arg("must")))
        s
      },
      "`with_dots()`: the new argument `must` has no default"
    ),
    "a removed value" = list(
      function(s) {
        s$values$open$values <- list("p")
        s
      },
      "The values of `open` lost `q` (removed or renamed)."
    ),
    "a removed list of values" = list(
      function(s) {
        s$values$closed <- NULL
        s
      },
      "The values of `closed` are gone"
    ),
    "a new value in a closed list" = list(
      function(s) {
        s$values$closed$values <- list("up", "down", "both")
        s
      },
      "The values of `closed` gained `both`, but this list is not one that may grow."
    ),
    "a list no longer marked as one that may grow" = list(
      function(s) {
        s$values$open$may_grow <- FALSE
        s
      },
      "The values of `open` changed their mark"
    ),
    "a removed column" = list(
      function(s) {
        s$columns$cards$gate <- NULL
        s
      },
      "The column `cards$gate` was reserved and is now free"
    ),
    "a column in use becoming reserved" = list(
      function(s) {
        s$columns$cards$id <- "reserved"
        s
      },
      "The column `cards$id` changed from in use to reserved."
    ),
    "a free column coming into use" = list(
      function(s) {
        s$columns$cards$owner <- "in use"
        s
      },
      "The column `cards$owner` was free and is now in use"
    ),
    "a removed table" = list(
      function(s) {
        s$columns$cards <- NULL
        s
      },
      "The table `cards` is gone"
    ),
    "a removed input" = list(
      function(s) {
        s$shiny$pick <- NULL
        s
      },
      "The input `input$<id>_pick` is gone"
    ),
    "a removed field" = list(
      function(s) {
        s$shiny$pick$id <- NULL
        s
      },
      "`input$<id>_pick`: the field `id` is gone"
    ),
    "a changed type" = list(
      function(s) {
        s$shiny$pick$id$type <- "ids"
        s
      },
      "`input$<id>_pick`: the type of `id` changed from text to ids."
    ),
    "a changed empty value" = list(
      function(s) {
        s$shiny$pick$id$empty <- "character(0)"
        s
      },
      "`input$<id>_pick`: the empty value of `id` changed from NULL to character(0)."
    ),
    "a kind of pick that fills one field less" = list(
      function(s) {
        s$pick_kinds$card <- list("id")
        s
      },
      "A pick of kind `card` no longer fills `by`."
    )
  )
  for (what in names(fails)) {
    local({
      case <- fails[[what]]
      it(sprintf("fails %s", what), {
        problems <- compared(case[[1]])
        expect_match(problems, case[[2]], fixed = TRUE, all = FALSE)
      })
    })
  }

  it("says how to record a deliberate break, and to add a NEWS entry", {
    report <- surface_report("Something is gone.")
    expect_match(report, "- Something is gone.", fixed = TRUE)
    expect_match(report, "Rscript tools/surface-accept.R --break", fixed = TRUE)
    expect_match(report, "NEWS", fixed = TRUE)
  })
})

describe("surface_stale()", {
  stale <- function(change) surface_stale(made_up(), change(made_up()))

  it("says nothing when the surface is the baseline's", {
    expect_identical(surface_stale(made_up(), made_up()), character())
  })

  additions <- list(
    "a new function" = list(
      function(s) {
        s$functions$more <- list(arg("x"))
        s
      },
      "functions: `more` is new."
    ),
    "a new argument" = list(
      function(s) {
        s$functions$without <- c(s$functions$without, list(arg("z", "3")))
        s
      },
      "functions: `without` gained `z`."
    ),
    "arguments after ... in another order" = list(
      function(s) {
        s$functions$with_dots <- s$functions$with_dots[c(1:3, 5, 4)]
        s
      },
      "functions: `with_dots` changed its order."
    ),
    "a new value in a list that may grow" = list(
      function(s) {
        s$values$open$values <- list("p", "q", "r")
        s
      },
      "values: `open` gained `r`."
    ),
    "a new list of values" = list(
      function(s) {
        s$values$other <- list(values = list("k"), may_grow = FALSE)
        s
      },
      "values: `other` is new."
    ),
    "a free column becoming reserved" = list(
      function(s) {
        s$columns$cards$actor <- "reserved"
        s
      },
      "columns: `cards` gained `actor`."
    ),
    "a reserved column coming into use" = list(
      function(s) {
        s$columns$cards$gate <- "in use"
        s
      },
      "columns: `cards` changed `gate`."
    ),
    "a new field of an input" = list(
      function(s) {
        s$shiny$pick$more <- list(type = "ids", empty = "character(0)")
        s
      },
      "shiny: `pick` gained `more`."
    ),
    "a kind of pick filling one more field" = list(
      function(s) {
        s$pick_kinds$card <- list("id", "by", "from")
        s
      },
      "pick_kinds: `card` gained `from`."
    ),
    "a new part of the surface" = list(
      function(s) {
        s$events <- list(pick = list("id"))
        s
      },
      "events: `pick` is new."
    )
  )
  for (what in names(additions)) {
    local({
      case <- additions[[what]]
      it(sprintf("names %s, and the command that accepts it", what), {
        lines <- stale(case[[1]])
        expect_match(lines, case[[2]], fixed = TRUE, all = FALSE)
        expect_match(lines, "Rscript tools/surface-accept.R", fixed = TRUE, all = FALSE)
        expect_no_match(lines, "--break", fixed = TRUE)
      })
    })
  }

  it("fails entries that only changed their order", {
    lines <- stale(function(s) {
      s$values <- s$values[2:1]
      s
    })
    expect_match(lines, "The same entries, in another order.", fixed = TRUE)
  })

  it("names a change that is not an addition, and the command that records a break", {
    lines <- stale(function(s) {
      s$functions$without <- NULL
      s$functions$more <- list(arg("x"))
      s
    })
    expect_match(lines, "The function `without()` is gone", fixed = TRUE, all = FALSE)
    expect_match(lines, "functions: `more` is new.", fixed = TRUE, all = FALSE)
    expect_match(lines, "Rscript tools/surface-accept.R --break", fixed = TRUE, all = FALSE)
  })
})

describe("surface_accept()", {
  paths <- function(env = parent.frame()) {
    folder <- withr::local_tempdir(.local_envir = env)
    list(baseline = file.path(folder, "baseline.json"), log = file.path(folder, "breaks.md"))
  }
  accept <- function(at, surface, reason = NULL) surface_accept(at$baseline, at$log, reason, surface)

  it("writes the first baseline, and the same file again for the same surface", {
    at <- paths()
    expect_identical(accept(at, made_up()), character())
    written <- readLines(at$baseline)
    accept(at, made_up())
    expect_identical(readLines(at$baseline), written)
    expect_false(file.exists(at$log))
  })

  it("writes additions, and refuses a break without a reason, leaving the baseline as it was", {
    at <- paths()
    accept(at, made_up())
    more <- made_up()
    more$values$open$values <- list("p", "q", "r")
    accept(at, more)
    written <- readLines(at$baseline)
    expect_error(accept(at, made_up()), "lost `r`", class = "stagemap_error_surface")
    expect_error(accept(at, made_up(), "  "), "reason", class = "stagemap_error_surface")
    expect_identical(readLines(at$baseline), written)
    expect_false(file.exists(at$log))
  })

  it("records a break with its reason and what changed", {
    at <- paths()
    accept(at, made_up())
    less <- made_up()
    less$values$open$values <- list("p")
    expect_identical(accept(at, less, "q was never drawn"), "The values of `open` lost `q` (removed or renamed).")
    log <- readLines(at$log)
    expect_match(log, paste0("^## ", Sys.Date(), ": q was never drawn$"), all = FALSE)
    expect_match(log, "- The values of `open` lost `q`", fixed = TRUE, all = FALSE)
    expect_identical(surface_read(at$baseline)$values$open$values, list("p"))
  })

  it("refuses a reason when nothing breaks", {
    at <- paths()
    accept(at, made_up())
    expect_error(accept(at, made_up(), "why"), "Nothing breaks", class = "stagemap_error_surface")
    expect_false(file.exists(at$log))
  })
})

describe("the helpers of the surface", {
  it("check their arguments", {
    expect_error(surface_text(list(1)))
    expect_error(surface_arguments(1), "fn")
    expect_error(surface_json("x"), "surface")
    expect_error(surface_read("no-such-file.json"), "path")
    expect_error(surface_compare("x", made_up()), "old")
    expect_error(surface_compare(made_up(), "x"), "new")
    expect_error(surface_report(1), "problems")
    expect_error(surface_quoted(1), "names")
    expect_error(surface_stale("x", made_up()), "old")
    expect_error(surface_stale(made_up(), "x"), "new")
    expect_error(surface_items(1, list()), "part")
    expect_error(surface_items("values", "x"), "entry")
    expect_error(surface_difference(1, "x", NULL, NULL), "part")
    expect_error(surface_difference("values", 1, NULL, NULL), "name")
    expect_error(surface_difference("values", "x", "y", NULL), "old")
    expect_error(surface_difference("values", "x", NULL, "y"), "new")
  })
})
