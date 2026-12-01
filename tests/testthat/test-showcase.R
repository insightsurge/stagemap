# The maps of the showcase app (inst/examples/showcase/maps.R): plain checks that the data builds, with no browser. The
# app has no behaviour of its own beyond the package's functions, so it gets no browser test.

# The file's code, run in an environment under the package's namespace, once and only when a test needs it.
delayedAssign("showcase", {
  path <- system.file("examples", "showcase", "maps.R", package = "stagemap")
  env <- new.env(parent = asNamespace("stagemap"))
  sys.source(path, envir = env)
  env
})
delayedAssign("gallery_maps", lapply(showcase$showcase_gallery(), function(step) step$build()))
delayedAssign("large_map", showcase$showcase_large_map())

# The map that the code of `showcase_code()` builds: it is run as the app's page shows it, and the map is `map`.
map_from_shown_code <- function(map) {
  parsed <- parse(text = showcase$showcase_code(map), keep.source = FALSE)
  env <- new.env(parent = asNamespace("stagemap"))
  for (expr in parsed[-1]) {
    eval(expr, env)
  }
  env$map
}

describe("the showcase's gallery", {
  it("has steps with a title and a sentence on what they add", {
    steps <- showcase$showcase_gallery()
    expect_gte(length(steps), 10L)
    expect_lte(length(steps), 12L)
    expect_false(anyDuplicated(vapply(steps, function(step) step$title, character(1))) > 0L)
    for (step in steps) {
      expect_true(is.character(step$title) && nzchar(step$title))
      expect_true(is.character(step$new) && nzchar(step$new))
      expect_true(is.function(step$build))
    }
  })

  it("names, for each step, inputs that stage_map() takes", {
    arguments <- setdiff(names(formals(stage_map)), "...")
    fields <- sm_spec()$fields
    for (step in showcase$showcase_gallery()) {
      for (what in names(step$uses)) {
        known <- if (identical(what, "arg")) arguments else names(fields[[what]]$fields)
        expect_true(length(known) > 0L, info = what)
        expect_true(all(step$uses[[what]] %in% known), info = paste(step$title, what))
      }
    }
  })

  it("builds every step with stage_map()", {
    for (map in gallery_maps) {
      expect_s3_class(map, "stagemap_widget")
    }
  })

  it("reaches every layout and every kind of data the engine takes", {
    layouts <- vapply(gallery_maps, function(map) as.character(sm_widget_data(map)$options$layout), character(1))
    expect_setequal(unique(layouts), c("grid", "levels", "dates"))
    tables <- unique(unlist(lapply(gallery_maps, function(map) names(stage_map_tables(map)))))
    expect_true(all(c("links", "kinds", "zones", "steps", "changes", "variants", "statuses") %in% tables))
  })

  it("writes code for every step that builds an equal map", {
    for (map in gallery_maps) {
      expect_code_rebuilds(map)
    }
  })

  it("shows code that keeps the map in `map`", {
    for (map in gallery_maps) {
      expect_identical(map_from_shown_code(map)$x$data, map$x$data)
    }
  })
})

describe("the showcase's large map", {
  it("has 60 cards in 8 stages and 5 lanes", {
    tables <- stage_map_tables(large_map)
    expect_identical(nrow(tables$cards), 60L)
    expect_identical(nrow(tables$stages), 8L)
    expect_identical(nrow(tables$lanes), 5L)
  })

  it("has every line and end of a link, zones, steps, variants and a status of its own", {
    tables <- stage_map_tables(large_map)
    expect_true(all(c("solid", "dashed", "dotted", "dashdot") %in% tables$kinds$line))
    expect_true(all(c("arrow", "ring", "none") %in% tables$kinds$end))
    expect_true(any(tables$kinds$quiet %in% TRUE))
    expect_true(any(!is.na(tables$links$label)))
    expect_true(any(!is.na(tables$links$step)))
    expect_true(any(!is.na(tables$links$variants)))
    expect_true(all(c("done", "running", "waiting", "failed", "skipped", "blocked") %in% tables$cards$status))
    expect_gte(nrow(tables$zones), 2L)
    expect_gte(nrow(tables$steps), 6L)
    expect_gte(nrow(tables$variants), 2L)
  })

  it("builds in every layout the app offers", {
    for (layout in c("grid", "levels", "dates")) {
      expect_s3_class(showcase$showcase_large_map(layout), "stagemap_widget")
    }
    expect_s3_class(showcase$showcase_large_map(cell_columns = "auto"), "stagemap_widget")
  })

  it("has no card without a link", {
    expect_identical(nrow(sm_orphans(large_map)), 0L)
  })

  it("has no gap where the app starts its check for one", {
    check <- showcase$large_check
    expect_identical(nrow(sm_missing(large_map, check[["stage"]], linked_to = check[["linked_to"]])), 0L)
  })

  it("starts with three cards to a cell and bundled links, and also draws the plain case", {
    options <- sm_widget_data(large_map)$options
    expect_identical(options$cell_columns, 3L)
    expect_true(options$bundle_links)
    plain <- showcase$showcase_large_map(cell_columns = 1, bundle_links = FALSE)
    expect_false(sm_widget_data(plain)$options$bundle_links)
    expect_identical(nrow(sm_orphans(plain)), 0L)
  })

  it("writes code that builds an equal map, with or without the options", {
    plain <- showcase$showcase_large_map(cell_columns = 1, bundle_links = FALSE)
    for (map in list(large_map, plain)) {
      expect_code_rebuilds(map)
      expect_identical(map_from_shown_code(map)$x$data, map$x$data)
    }
  })
})

describe("the studio parts the showcase app borrows", {
  it("are in the package", {
    studio <- system.file("studio", package = "stagemap")
    files <- c(
      "css/tokens.css",
      "css/parts.css",
      "css/room-code.css",
      "js/theme.js",
      "js/copy.js",
      "js/dom.js",
      "js/store.js"
    )
    expect_true(all(file.exists(file.path(studio, files))))
    expect_true(is.function(stagemap:::code_tokens))
    expect_true(all(c("what", "name", "where", "why") %in% names(stagemap:::studio_args())))
  })
})
