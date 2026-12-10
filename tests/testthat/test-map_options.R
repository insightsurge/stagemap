# map_options(): the switches of a map, and how stage_map() merges them with the option `stagemap.options`.

one_card <- function(...) stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"), ...)
sent <- function(map) jsonlite::fromJSON(unclass(map$x$data), simplifyVector = FALSE)$options

describe("map_options()", {
  it("keeps the switches set, in its own order, and prints one line for each", {
    options <- map_options(legend = FALSE, motion = "off", cell_columns = "auto")
    expect_s3_class(options, "stagemap_options")
    expect_identical(names(options), c("motion", "legend", "cell_columns"))
    expect_identical(
      format(options),
      c("<stagemap_options>", "  motion: off", "  legend: FALSE", "  cell_columns: auto")
    )
    expect_output(print(map_options()), "nothing set", fixed = TRUE)
    expect_invisible(print(options))
  })

  it("refuses a value a switch does not take, a switch it does not know and a positional value", {
    expect_error(map_options(orientation = "sideways"), "orientation")
    expect_error(map_options(legend = NA), "legend")
    expect_error(map_options(summary = "yes"), "summary")
    expect_error(map_options(cell_columns = 7), "cell_columns")
    expect_error(map_options(density = "tight"), "density")
    expect_error(map_options(full_screen = 1), "full_screen")
    expect_error(map_options(outside_click = "never"), "outside_click")
    expect_error(map_options(player = "no"), "player")
    expect_error(map_options(panels = NA), "panels")
    expect_error(map_options(motion = "once"), class = "stagemap_error_not_yet_available")
    expect_error(map_options(colour = "red"), class = "stagemap_error_dots")
    expect_error(map_options("off"), class = "stagemap_error_dots")
  })
})

describe("stage_map(options =) and the option stagemap.options", {
  it("sends the defaults when nothing is set, as a map with no options always has", {
    expect_identical(sent(one_card()), sent(one_card(options = map_options())))
    expect_null(sent(one_card())$summary)
    expect_identical(sent(one_card())$motion, "on")
  })

  it("takes each switch from the map first, then the option, then the default", {
    withr::local_options(stagemap.options = map_options(motion = "off", legend = FALSE))
    map <- one_card(options = map_options(legend = TRUE, summary = TRUE))
    expect_identical(sent(map)$motion, "off")
    expect_true(sent(map)$legend)
    expect_true(sent(map)$summary)
    expect_identical(sent(map)$density, "auto")
  })

  it("says where each switch came from", {
    merged <- map_options_merge(map_options(legend = TRUE), map_options(motion = "off"), rlang::current_env())
    expect_identical(
      merged$from[c("legend", "motion", "density")],
      c(legend = "map", motion = "global", density = "default")
    )
    expect_identical(merged$values$density, "auto")
    expect_identical(merged$values$player, "auto")
  })

  it("refuses options and a global option that map_options() did not make", {
    expect_error(one_card(options = list(motion = "off")), "options", class = "stagemap_error_options")
    withr::local_options(stagemap.options = list(motion = "off"))
    expect_error(one_card(), "stagemap.options", class = "stagemap_error_options")
  })

  it("hands the panels and player over as before", {
    map <- one_card(options = map_options(panels = FALSE, player = TRUE))
    expect_setequal(unlist(sent(map)$hosted), c("details", "stage", "zones"))
    expect_true(map$stagemap$keep$player)
  })

  it("stops for portrait off the grid, which the layout decides", {
    expect_error(
      level_map(
        data.frame(id = "a", label = "A", stage = "s", lane = "l"),
        into = "a",
        options = map_options(orientation = "portrait")
      ),
      class = "stagemap_error_not_yet_available"
    )
  })
})

describe("sm_code() and the switches", {
  it("writes the switches that are not their defaults as options = map_options(...)", {
    map <- one_card(options = map_options(motion = "off", legend = TRUE, summary = TRUE))
    code <- paste(sm_code(map), collapse = "\n")
    expect_match(code, 'options = map_options(motion = "off", summary = TRUE)', fixed = TRUE)
    expect_no_match(sm_code(one_card()), "map_options", fixed = TRUE)
  })

  it("pins the switches the option stagemap.options sets where the code is written, so it builds the same map without it", {
    withr::with_options(list(stagemap.options = map_options(motion = "off", legend = FALSE)), {
      map <- one_card(options = map_options(legend = TRUE))
      code <- sm_code(map)
    })
    # The code pins the switches the option set, so it draws the same map without it
    expect_identical(run_code(code)$x$data, map$x$data)
  })
})

describe("the player switch", {
  it("takes \"auto\", the default, so a map can ask for the player that comes with moments over the option", {
    withr::local_options(stagemap.options = map_options(player = FALSE))
    played <- function(...) one_card(...) |> add_moments(data.frame(id = c("one", "two"), label = c("One", "Two")))
    expect_true("moments" %in% unlist(sent(played())$hosted))
    expect_false("moments" %in% unlist(sent(played(options = map_options(player = "auto")))$hosted))
    expect_error(map_options(player = "sometimes"), "player")
  })
})

describe("sm_code() and the session's option", {
  it("pins a switch the option sets even where the map left it out", {
    map <- one_card() |> add_moments(data.frame(id = c("one", "two"), label = c("One", "Two")))
    withr::with_options(list(stagemap.options = map_options(player = FALSE, summary = TRUE)), {
      code <- sm_code(map)
      rebuilt <- run_code(code)
    })
    expect_identical(rebuilt$x$data, map$x$data)
    expect_match(paste(code, collapse = "\n"), 'map_options(summary = FALSE, player = "auto")', fixed = TRUE)
  })

  it("refuses a stagemap_options object holding a name map_options() does not take", {
    stale <- structure(list(unknown_switch = TRUE), class = "stagemap_options")
    expect_error(one_card(options = stale), "unknown_switch", class = "stagemap_error_options")
  })
})
