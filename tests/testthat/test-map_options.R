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
    expect_error(map_options(item_rows = "yes"), "item_rows")
    expect_error(map_options(item_rows = NA), "item_rows")
    expect_error(map_options(item_rows_max = 0), "item_rows_max")
    expect_error(map_options(item_rows_max = 2.5), "item_rows_max")
    expect_error(map_options(item_rows_max = c(1, 2)), "item_rows_max")
    expect_error(map_options(item_bands = "on"), "item_bands")
    expect_error(map_options(tone_labels = "North"), "tone_labels")
    expect_error(map_options(tone_labels = c(teal = "North")), "tone_labels")
    expect_error(map_options(tone_labels = c(blue = "North", blue = "South")), "tone_labels")
    expect_error(map_options(tone_labels = c(blue = NA_character_)), "tone_labels")
    expect_error(map_options(tone_labels = c(blue = "")), "tone_labels")
    expect_error(map_options(tone_labels = c(blue = 1)), "tone_labels")
    expect_error(map_options(tone_labels_at = "legend"), "tone_labels_at")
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

  # An object made by hand, past the checks of map_options().
  by_hand <- function(...) structure(list(...), class = "stagemap_options")

  it("refuses a hand-built object with a wrong value for any switch, naming the switch and where it came from", {
    # Given a value that no switch takes, for each switch of map_options()
    for (switch in setdiff(names(formals(map_options)), "...")) {
      bad <- structure(stats::setNames(list(-1), switch), class = "stagemap_options")
      expect_error(one_card(options = bad), paste0("`options`.*", switch), class = "stagemap_error_options")
      withr::with_options(list(stagemap.options = bad), {
        expect_error(one_card(), paste0("stagemap\\.options.*", switch), class = "stagemap_error_options")
      })
    }
  })

  it("refuses a hand-built value the map cannot draw yet, an unnamed or twice-named value and a non-list", {
    wrong <- list(
      by_hand(motion = "once"),
      by_hand("off"),
      by_hand(legend = TRUE, legend = FALSE),
      structure("off", class = "stagemap_options")
    )
    for (object in wrong) {
      expect_error(one_card(options = object), "options", class = "stagemap_error_options")
    }
  })

  it("takes a hand-built object whose values map_options() takes", {
    expect_false(sent(one_card(options = by_hand(legend = FALSE, motion = NULL)))$legend)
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

describe("map_options() and the relay's item rows", {
  relay_cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s", "t"))

  it("sends item_rows, item_rows_max and item_bands to a relay only when they are set", {
    # Given a relay with none of them, and one with all three
    plain <- sent(stage_map(relay_cards, layout = "relay"))
    set <- sent(stage_map(
      relay_cards,
      layout = "relay",
      options = map_options(item_rows = TRUE, item_rows_max = 2, item_bands = TRUE)
    ))
    # Then the plain one sends none, and the other sends each
    expect_null(plain$item_rows)
    expect_null(plain$item_rows_max)
    expect_null(plain$item_bands)
    expect_identical(
      set[c("item_rows", "item_rows_max", "item_bands")],
      list(item_rows = TRUE, item_rows_max = 2L, item_bands = TRUE)
    )
  })

  it("leaves them out of a grid, with a warning when the map asks, and silently from stagemap.options", {
    warning <- expect_warning(
      map <- one_card(options = map_options(item_rows = TRUE, item_rows_max = 3, item_bands = TRUE)),
      class = "stagemap_warning_not_drawn"
    )
    expect_identical(
      warning$not_drawn,
      c("map_options(item_rows =)", "map_options(item_rows_max =)", "map_options(item_bands =)")
    )
    expect_null(sent(map)$item_rows)
    expect_null(sent(map)$item_rows_max)
    withr::local_options(stagemap.options = map_options(item_rows = TRUE))
    expect_no_warning(map <- one_card())
    expect_null(sent(map)$item_rows)
    # And a relay takes it from the option
    expect_true(sent(stage_map(relay_cards, layout = "relay"))$item_rows)
  })

  it("are written back by sm_code() as map_options()", {
    map <- relay_map(relay_cards, options = map_options(item_rows = TRUE, item_rows_max = 2, item_bands = TRUE))
    code <- paste(sm_code(map), collapse = "\n")
    expect_match(code, "item_rows = TRUE", fixed = TRUE)
    expect_match(code, "item_rows_max = 2", fixed = TRUE)
    expect_match(code, "item_bands = TRUE", fixed = TRUE)
    rebuilt <- eval(parse(text = code), envir = new.env(parent = asNamespace("stagemap")))
    expect_identical(sent(rebuilt), sent(map))
  })
})

describe("map_options() and the words for the card colours", {
  toned <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l", tone = c("blue", "orange"))
  words <- c(blue = "North", orange = "South")

  it("sends tone_labels as an object of words, and tone_labels_at only when it is not the default", {
    plain <- sent(stage_map(toned))
    expect_null(plain$tone_labels)
    expect_null(plain$tone_labels_at)
    set <- sent(stage_map(toned, options = map_options(tone_labels = words)))
    expect_identical(set$tone_labels, list(blue = "North", orange = "South"))
    expect_null(set$tone_labels_at)
    expect_identical(sent(stage_map(toned, options = map_options(tone_labels_at = "key")))$tone_labels_at, "key")
  })

  it("is used by every layout, without a warning", {
    options <- map_options(tone_labels = words, tone_labels_at = "key")
    expect_no_warning(relay <- relay_map(toned[names(toned) != "lane"], options = options))
    expect_identical(sent(relay)$tone_labels_at, "key")
    days <- data.frame(id = "s", label = "S", date = "2026-03-02")
    expect_no_warning(date_map(toned, days, options = options))
  })

  it("prints the words by tone, and sm_code() writes them back", {
    options <- map_options(tone_labels = words, tone_labels_at = "key")
    expect_identical(
      format(options),
      c("<stagemap_options>", "  tone_labels: blue = North, orange = South", "  tone_labels_at: key")
    )
    map <- stage_map(toned, options = options)
    code <- paste(sm_code(map), collapse = "\n")
    expect_match(code, 'tone_labels = c(blue = "North", orange = "South")', fixed = TRUE)
    expect_identical(eval(parse(text = code), envir = new.env(parent = asNamespace("stagemap")))$x$data, map$x$data)
  })
})

describe("sm_code() and a switch with no default", {
  it("leaves out a switch that stagemap.options sets and the map's layout does not use", {
    withr::local_options(stagemap.options = map_options(item_rows_max = 3, summary = TRUE))
    code <- sm_code(one_card())
    expect_no_match(paste(code, collapse = "\n"), "item_rows_max", fixed = TRUE)
    expect_match(paste(code, collapse = "\n"), "summary = TRUE", fixed = TRUE)
    expect_s3_class(eval(parse(text = code[-1L]), envir = new.env(parent = asNamespace("stagemap"))), "stagemap_widget")
  })
})
