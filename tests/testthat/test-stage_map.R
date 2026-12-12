describe("stage_map() arguments", {
  it("makes a widget for the stage map from the smallest valid call", {
    widget <- slim()
    expect_s3_class(widget, "stagemap_widget")
    expect_identical(widget$x$engine$visual, "stage-map")
  })

  it("refuses data that is not a data frame", {
    expect_error(slim(cards = list(id = "a")), "cards")
    expect_error(slim(stages = "s"), "stages")
    expect_error(slim(lanes = 1), "lanes")
  })

  it("refuses a title that is not one non-empty string, and takes none", {
    expect_error(slim(title = c("a", "b")), "title")
    expect_error(slim(title = ""), "title")
    expect_error(slim(title = NA_character_), "title")
    expect_no_error(slim(title = NULL))
  })

  it("refuses a target that is not one id: text, or a whole number", {
    expect_error(slim(into = ""), "into")
    expect_error(slim(into = 1.5), "into")
    expect_error(slim(into = TRUE), "into")
  })

  it("takes no variant: sm_variant() names the one to start on", {
    expect_error(slim(variant = "v"), class = "stagemap_error_dots")
  })

  it("refuses a target that is blank text, and takes whole numbers of any size", {
    expect_error(slim(into = "   "), "into")
    expect_error(slim(into = 1.5e-3), "into")
    big <- slim(cards = data.frame(id = 3e9, label = "A", stage = "s", lane = "l"), layout = "levels", into = 3e9)
    expect_identical(data_of(big)$options$into, "3000000000")
  })

  it("takes a target given as a whole number, and sends it as text like any id", {
    map <- slim(cards = data.frame(id = 7, label = "A", stage = "s", lane = "l"), layout = "levels", into = 7)
    expect_identical(data_of(map)$options$into, "7")
  })

  it("does not take the layers' data, and says which arguments it takes", {
    error <- expect_error(slim(links = data.frame(from = "a", to = "a")), class = "stagemap_error_dots")
    expect_match(conditionMessage(error), "links", fixed = TRUE)
    expect_match(conditionMessage(error), "options", fixed = TRUE)
  })

  it("takes the switches only through options, so a switch given to it is an error", {
    for (name in names(map_option_defaults)) {
      expect_error(
        do.call(
          stage_map,
          c(list(data.frame(id = "a", label = "A", stage = "s", lane = "l")), stats::setNames(list(TRUE), name))
        ),
        class = "stagemap_error_dots",
        info = name
      )
    }
    expect_error(slim(options = list(motion = "off")), "map_options", class = "stagemap_error_options")
  })

  it("takes the layouts grid, levels and dates, each one the engine's contract lists", {
    expect_error(slim(layout = "circle"), "layout")
    dated <- data.frame(id = "s", label = "S", date = "2026-03-02")
    for (layout in c("grid", "levels", "dates")) {
      map <- slim(layout = layout, into = if (layout == "levels") "a", stages = if (layout == "dates") dated)
      expect_identical(data_of(map)$options$layout, layout)
      expect_true(layout %in% sm_spec()$fields$options$fields$layout$values, info = layout)
    }
  })

  it("draws the relay layout with no lanes: it takes none from the cards and asks for none", {
    # Given cards with no lane column
    cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s", "t"))
    map <- stage_map(cards, layout = "relay")
    # Then the map is a relay with no lanes, and the cards need none
    expect_identical(data_of(map)$options$layout, "relay")
    expect_null(data_of(map)$lanes)
    expect_null(sm_tables(map)$lanes)
  })

  it("leaves out the lanes given to a relay, with one warning that names them beside the other settings", {
    # Given a relay with a lanes table and a grid-only switch
    warning <- expect_warning(
      map <- slim(layout = "relay", orientation = "portrait"),
      class = "stagemap_warning_not_drawn"
    )
    # Then both are named in the one warning, and no lanes are sent
    expect_identical(warning$not_drawn, c("map_options(orientation =)", "lanes"))
    expect_null(data_of(map)$lanes)
    # And a lane column on the cards is named in a message, not a warning
    expect_message(
      stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"), layout = "relay"),
      class = "stagemap_message_not_drawn"
    )
  })

  it("sends bundle_links to a relay only when it is set, so a relay draws one line per pair by default", {
    cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s", "t"))
    expect_null(data_of(stage_map(cards, layout = "relay"))$options$bundle_links)
    none <- stage_map(cards, layout = "relay", options = map_options(bundle_links = "none"))
    expect_identical(data_of(none)$options$bundle_links, "none")
    trunk <- stage_map(cards, layout = "relay", options = map_options(bundle_links = "trunk"))
    expect_identical(data_of(trunk)$options$bundle_links, "trunk")
    # Set for every map, it is set for the relay too
    withr::local_options(stagemap.options = map_options(bundle_links = "none"))
    expect_identical(data_of(stage_map(cards, layout = "relay"))$options$bundle_links, "none")
    # The grid sends its default as before
    withr::local_options(stagemap.options = NULL)
    expect_identical(data_of(slim())$options$bundle_links, "none")
  })

  it("takes the orientations landscape, the default, and portrait, and sends each under the options", {
    expect_identical(data_of(slim())$options$orientation, "landscape")
    expect_identical(data_of(slim(orientation = "portrait"))$options$orientation, "portrait")
    dated <- data.frame(id = "s", label = "S", date = "2026-03-02")
    expect_identical(
      data_of(slim(orientation = "landscape", layout = "dates", stages = dated))$options$orientation,
      "landscape"
    )
  })

  it("refuses an orientation that is not one of its names", {
    for (value in list("sideways", c("landscape", "portrait"), NA_character_, TRUE)) {
      expect_error(do.call(slim, list(orientation = value)[1]), "orientation")
    }
  })

  it("refuses an option that is not TRUE or FALSE", {
    expect_error(slim(legend = NA), "legend")
    expect_error(slim(player = "no"), "player")
    expect_error(slim(panels = NA), "panels")
  })

  it("wants statuses named, with text for each", {
    expect_error(slim(statuses = c("Pass", "Fail")), "statuses")
    expect_error(slim(statuses = c(done = "Pass", done = "Again")), "statuses")
    expect_error(slim(statuses = c(done = NA)), "statuses")
    expect_error(slim(statuses = list(done = "Pass")), "statuses")
  })

  it("takes statuses as a data frame, and a data frame with no rows as none", {
    expect_no_error(slim(statuses = data.frame(id = "blocked", label = "Blocked")))
    empty <- slim(statuses = data.frame(id = character(), label = character()))
    expect_null(data_of(empty)$statuses)
    expect_null(data_of(slim(statuses = data.frame()))$statuses)
  })

  it("takes a missing status label (NA, or no label column) as no word, and sends none to the engine", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", status = c("blocked"))
    # Given a status of the reader's own, and a built-in one restyled, with no label
    for (statuses in list(
      data.frame(id = "blocked", label = NA_character_),
      data.frame(id = "blocked")
    )) {
      # When the map is built
      widget <- expect_no_error(slim(cards = cards, statuses = statuses))
      # Then the label is left for the engine to fill (the id for a status of your own)
      expect_null(data_of(widget)$statuses[[1]][["label"]])
    }
    restyled <- slim(statuses = data.frame(id = "done", label = NA_character_, tone = "accent"))
    expect_null(data_of(restyled)$statuses[[1]][["label"]])
    expect_identical(data_of(restyled)$statuses[[1]][["tone"]], "accent")
  })

  it("refuses a status row with no id column, or a tone the engine does not know, naming the fix", {
    error <- expect_error(slim(statuses = data.frame(label = "Blocked")), class = "stagemap_error_data")
    expect_match(error$problems[1], "`statuses` needs a column `id`.", fixed = TRUE)
    error <- expect_error(slim(statuses = data.frame(id = "blocked", tone = "purple")), class = "stagemap_error_data")
    expect_match(error$problems[1], "`statuses$tone[1]` must be one of \"accent\"", fixed = TRUE)
    expect_match(error$problems[1], "not \"purple\"", fixed = TRUE)
    expect_match(error$problems[1], "\"grey\"", fixed = TRUE)
  })

  it("takes cell_columns as a whole number from 1 to 6 or \"auto\"", {
    expect_no_error(slim(cell_columns = 1))
    expect_no_error(slim(cell_columns = 6L))
    expect_no_error(slim(cell_columns = "auto"))
    expect_error(slim(cell_columns = 0), "cell_columns")
    expect_error(slim(cell_columns = 7), "cell_columns")
    expect_error(slim(cell_columns = 2.5), "cell_columns")
    expect_error(slim(cell_columns = "wide"), "cell_columns")
    expect_error(slim(cell_columns = c(2, 3)), "cell_columns")
    expect_error(slim(cell_columns = NA), "cell_columns")
  })

  it("refuses a bundle_links, flow or motion that is not one of its names, TRUE and FALSE among them", {
    for (name in c("bundle_links", "flow", "motion")) {
      for (value in list(TRUE, FALSE, "yes", NA, c("on", "off"))) {
        expect_error(do.call(slim, stats::setNames(list(value), name)), name, info = name)
      }
    }
  })

  it("draws the values of motion, flow and bundle_links that the engine's contract lists, no more and no fewer", {
    for (name in c("orientation", "motion", "flow", "bundle_links")) {
      expect_setequal(
        setdiff(stage_map_choices[[name]], stage_map_later[[name]]),
        sm_spec()$fields$options$fields[[name]]$values
      )
    }
  })

  it("stops for a value that is named but not drawn yet, with a class of its own", {
    later <- list(bundle_links = "pair", flow = "once", flow = "picked", motion = "once")
    for (i in seq_along(later)) {
      error <- expect_error(do.call("map_options", later[i]), class = "stagemap_error_not_yet_available")
      expect_s3_class(error, "stagemap_error")
      expect_match(conditionMessage(error), sprintf("%s = \"%s\"", names(later)[[i]], later[[i]]), fixed = TRUE)
      expect_identical(error$call[[1]], quote(map_options))
    }
  })

  it("checks the size arguments", {
    expect_error(slim(width = TRUE), "width")
    expect_error(slim(height = -1), "height")
    expect_error(slim(element_id = 1), "element_id")
  })

  it("has no id argument: a map's name in a page is not a thing here", {
    expect_false("id" %in% names(formals(stage_map)))
    expect_error(slim(id = "map"), class = "stagemap_error_dots")
  })

  it("names a mistyped option, and a value passed by position after the dots", {
    expect_error(slim(stauts = "x"), class = "stagemap_error_dots")
    error <- expect_error(
      stage_map(
        data.frame(id = "a", label = "A", stage = "s", lane = "l"),
        data.frame(id = "s", label = "S"),
        data.frame(id = "l", label = "L"),
        5
      ),
      class = "stagemap_error_dots"
    )
    expect_match(conditionMessage(error), "unnamed", fixed = TRUE)
  })

  it("reports problems in the data with the function the user called", {
    error <- expect_error(
      stage_map(data.frame(id = "a"), data.frame(id = "s", label = "S"), data.frame(id = "l", label = "L")),
      class = "stagemap_error_data"
    )
    expect_identical(error$call[[1]], quote(stage_map))
    expect_match(error$problems[1], "`cards` needs a column `label`.", fixed = TRUE)
  })

  it("counts an optional column that is all NA as left out, as readr types an empty column", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", subtitle = NA, status = NA)
    stages <- data.frame(id = "s", label = "S", date = NA)
    widget <- slim(cards = cards, stages = stages)
    expect_null(data_of(widget)$cards[[1]]$subtitle)
    expect_null(data_of(widget)$stages[[1]]$date)
  })
})

describe("stage_map() and the columns the engine has no field for", {
  cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l", owner = c("Ann", "Bo"), n = 3:4)

  it("takes them without a warning, in any of the three data frames", {
    expect_no_warning(slim(cards = cards, stages = data.frame(id = "s", label = "S", rank = 1)))
    expect_no_warning(slim(cards = cards, lanes = data.frame(id = "l", label = "L", team = "x")))
  })

  it("does not send them to the engine", {
    json <- unclass(slim(cards = cards)$x$data)
    expect_false(grepl("owner|Ann", json))
    expect_identical(names(data_of(slim(cards = cards))$cards[[1]]), c("id", "label", "stage", "lane"))
  })

  it("keeps them in the data the widget holds in R, for the functions that read the map there", {
    widget <- slim(cards = cards)
    expect_identical(sm_widget_data(widget)$cards$owner, c("Ann", "Bo"))
    expect_identical(sm_widget_data(widget)$cards$n, 3:4)
  })

  it("keeps them after a layer is added", {
    widget <- add_links(slim(cards = cards), data.frame(from = "a", to = "b", weight = 2))
    expect_identical(sm_widget_data(widget)$cards$owner, c("Ann", "Bo"))
    expect_identical(sm_widget_data(widget)$links$weight, 2)
  })

  it("still warns about a misspelt name inside an option, and names it", {
    warning <- expect_warning(
      stage_map(
        data.frame(id = "a", label = "A", stage = "s", lane = "l"),
        data.frame(id = "s", label = "S"),
        data.frame(id = "l", label = "L"),
        statuses = c(done = "Pass", bogus = "x")
      ),
      class = "stagemap_warning_unused_columns"
    )
    expect_identical(warning$dropped, list("options$status_labels" = "bogus"))
    expect_identical(warning$call[[1]], quote(stage_map))
  })
})

describe("stage_map() mapping", {
  it("puts the options under options as the engine wants them, with the defaults sent too and the unset left out", {
    widget <- slim(layout = "levels", into = "a", motion = "off", legend = TRUE, title = "T")
    expect_identical(
      data_of(widget)$options,
      list(
        layout = "levels",
        orientation = "landscape",
        title = "T",
        motion = "off",
        into = "a",
        legend = TRUE,
        cell_columns = "1",
        bundle_links = "none",
        flow = "off",
        density = "auto",
        full_screen = FALSE,
        outside_click = "drop",
        hosted = list("moments")
      )
    )
  })

  it("carries outside_click = \"drop\", the engine's own default, when the map is built with no options", {
    expect_identical(data_of(slim())$options$outside_click, "drop")
    expect_identical(map_option_defaults$outside_click, "drop")
    expect_identical(map_option_defaults$outside_click, sm_spec()$fields$options$fields$outside_click$default)
  })

  it("sends each outside_click the engine lists as given, and refuses any other", {
    for (value in sm_spec()$fields$options$fields$outside_click$values) {
      expect_identical(data_of(slim(outside_click = value))$options$outside_click, value)
    }
    expect_error(slim(outside_click = "never"), "outside_click")
    expect_error(slim(outside_click = c("drop", "keep")), "outside_click")
  })

  it("shows the details, the stage panel and the zone notes by default: it hands no panel over", {
    expect_identical(hosted_of(slim(title = "T")), "moments")
    expect_false(any(stage_map_panel_regions %in% hosted_of(slim())))
  })

  it("hides them all with panels = FALSE, by handing those regions over", {
    expect_setequal(hosted_of(slim(panels = FALSE)), c("details", "stage", "zones", "moments"))
    expect_setequal(hosted_of(slim(panels = FALSE, player = TRUE)), c("details", "stage", "zones"))
  })

  it("names only regions the engine's contract lists for hosted", {
    listed <- sm_spec()$fields$options$fields$hosted$values
    expect_true(all(c(stage_map_panel_regions, "moments") %in% listed))
  })

  it("keeps the legend unless it is turned off", {
    expect_true(data_of(slim())$options$legend)
    expect_false(data_of(slim(legend = FALSE))$options$legend)
  })

  it("sends no title without one, and never hands the title over", {
    options <- data_of(slim())$options
    expect_null(options$title)
    expect_false("title" %in% unlist(options$hosted))
  })

  it("shows the player only with moments or player = TRUE, and never with player = FALSE", {
    moments <- data.frame(id = "x", label = "X")
    expect_true("moments" %in% hosted_of(slim()))
    expect_false("moments" %in% hosted_of(slim(player = TRUE)))
    expect_true("moments" %in% hosted_of(slim(player = FALSE)))
    expect_false("moments" %in% hosted_of(add_moments(slim(), moments)))
    expect_false("moments" %in% hosted_of(add_moments(slim(player = TRUE), moments)))
    expect_true("moments" %in% hosted_of(add_moments(slim(player = FALSE), moments)))
  })

  it("keeps the hidden panels hidden when moments bring the player", {
    widget <- add_moments(slim(panels = FALSE), data.frame(id = "x", label = "X"))
    expect_setequal(hosted_of(widget), c("details", "stage", "zones"))
  })

  it("writes statuses as an object keyed by the engine's statuses", {
    widget <- slim(statuses = c(done = "Pass", failed = "Fail"))
    expect_identical(data_of(widget)$options$status_labels, list(done = "Pass", failed = "Fail"))
  })

  it("sends statuses given as a data frame to the data, row by row, and none to the options", {
    statuses <- data.frame(
      id = c("done", "blocked"),
      label = c("Passed", "Blocked"),
      tone = c("good", NA),
      icon = c(NA, "lock")
    )
    data <- data_of(slim(statuses = statuses))
    expect_identical(
      canonical(data$statuses),
      list(list(id = "done", label = "Passed", tone = "good"), list(id = "blocked", label = "Blocked", icon = "lock"))
    )
    expect_null(data$options$status_labels)
  })

  it("lets a card use the id of a status given in the data frame", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "blocked")
    widget <- slim(cards = cards, statuses = data.frame(id = "blocked", label = "Blocked"))
    expect_identical(data_of(widget)$cards[[1]]$status, "blocked")
  })

  it("refuses a card status that is neither built in nor in statuses, naming the value, the ids and the fix", {
    cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l", status = c("done", "zzz"))
    error <- expect_error(slim(cards = cards), class = "stagemap_error_data")
    message <- conditionMessage(error)
    expect_match(message, "cards$status", fixed = TRUE)
    expect_match(message, "\"zzz\"", fixed = TRUE)
    expect_match(message, "\"done\", \"active\", \"waiting\", \"failed\", and \"skipped\"", fixed = TRUE)
    expect_match(message, "add it to `statuses`", fixed = TRUE)
    # The ids of a statuses data frame are allowed, and so are the five built-in ones
    expect_no_error(slim(cards = cards, statuses = data.frame(id = "zzz", label = "Z")))
    expect_no_error(slim(cards = cards[1, ]))
  })

  it("takes the built-in status ids from the engine's contract, not from a list of its own", {
    built_in <- names(sm_spec()$fields$options$fields$status_labels$fields)
    expect_gt(length(built_in), 0L)
    for (id in built_in) {
      expect_no_error(slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", status = id)))
    }
  })

  it("compares ids as the page receives them: 100000 is \"100000\", never \"1e+05\"", {
    cards <- data.frame(id = 100000L, label = "A", stage = "s", lane = "l", status = 100000)
    widget <- slim(cards = cards, statuses = data.frame(id = "100000", label = "Big"))
    expect_identical(data_of(widget)$cards[[1]]$status, "100000")
    widget <- slim(cards = cards, statuses = data.frame(id = 100000, label = "Big"))
    expect_identical(data_of(widget)$statuses[[1]]$id, "100000")
    expect_error(slim(statuses = data.frame(id = c(100000, 100000), label = c("A", "B"))), "statuses$id", fixed = TRUE)
  })

  it("refuses a statuses data frame that gives an id twice", {
    error <- expect_error(
      slim(statuses = data.frame(id = c("blocked", "blocked"), label = c("Blocked", "Again"))),
      class = "stagemap_error_data"
    )
    expect_match(conditionMessage(error), "statuses$id", fixed = TRUE)
    expect_match(conditionMessage(error), "\"blocked\"", fixed = TRUE)
  })

  it("sends cell_columns as a number or \"auto\", and bundle_links by its name, under the options", {
    options <- data_of(slim(cell_columns = 3, bundle_links = "trunk"))$options
    expect_identical(options$cell_columns, "3")
    expect_identical(options$bundle_links, "trunk")
    expect_identical(data_of(slim(cell_columns = "auto"))$options$cell_columns, "auto")
    expect_identical(data_of(slim(bundle_links = "none"))$options$bundle_links, "none")
    expect_identical(data_of(slim())$options$cell_columns, "1")
    expect_identical(data_of(slim())$options$bundle_links, "none")
  })

  it("sends numeric ids as text, so a card's stage still names its stage", {
    widget <- slim(
      cards = data.frame(id = 1:2, label = c("A", "B"), stage = 7, lane = "l"),
      stages = data.frame(id = 7, label = "S")
    )
    data <- data_of(widget)
    expect_identical(data$cards[[2]]$id, "2")
    expect_identical(data$cards[[1]]$stage, "7")
    expect_identical(data$stages[[1]]$id, "7")
  })

  it("accepts a tibble-like data frame and a Date for a stage", {
    stages <- data.frame(id = "s", label = "S")
    stages$date <- as.Date("2026-03-02")
    class(stages) <- c("tbl_df", "tbl", "data.frame")
    expect_identical(data_of(slim(stages = stages))$stages[[1]]$date, "2026-03-02")
  })

  it("passes the user's size and element id on", {
    widget <- slim(width = "50%", height = 400, element_id = "map")
    expect_identical(widget$width, "50%")
    expect_identical(widget$height, 400)
    expect_identical(widget$elementId, "map")
  })

  it("keeps the player choice beside the data, not in what the page receives", {
    expect_false(slim(player = FALSE)$stagemap$keep$player)
    expect_null(slim()$stagemap$keep$player)
    expect_false(grepl("player", unclass(slim(player = FALSE)$x$data), fixed = TRUE))
  })
})

describe("the defaults the help pages quote", {
  it("come from the contract", {
    expect_identical(sm_default("options", "layout"), "`\"grid\"`")
    expect_identical(sm_default("cards", "milestone"), "`FALSE`")
    expect_identical(sm_default("options", "legend"), "`TRUE`")
  })

  it("refuse a field the contract gives no default", {
    expect_error(sm_default("options", "title"), class = "stagemap_error_spec")
  })
})

describe("stage_map() names", {
  it("takes the cards as its first argument, with no default, and not under its old name", {
    expect_identical(names(formals(stage_map))[[1]], "cards")
    expect_true(is.symbol(formals(stage_map)$cards) && !nzchar(as.character(formals(stage_map)$cards)))
    error <- expect_error(
      stage_map(
        cards = data.frame(id = "a", label = "A", stage = "s", lane = "l"),
        stages = data.frame(id = "s", label = "S"),
        lanes = data.frame(id = "l", label = "L"),
        nodes = data.frame(id = "a", label = "A", stage = "s", lane = "l")
      ),
      class = "stagemap_error_dots"
    )
    expect_match(conditionMessage(error), "nodes", fixed = TRUE)
    expect_error(stage_map(), "cards")
  })

  it("sends the cards under their name, and never the old one", {
    data <- data_of(slim())
    expect_identical(names(data$cards[[1]]), c("id", "label", "stage", "lane"))
    expect_null(data$nodes)
  })

  it("sends the lines of a stage's and a moment's snippet as snippet_lines, and drops the old column name", {
    stages <- data.frame(id = "s", label = "S", snippet_title = "f.R", snippet = "a\nb", snippet_lines = "2")
    expect_identical(data_of(slim(stages = stages))$stages[[1]]$snippet_lines, "2")
    moments <- data.frame(id = "p", label = "P", snippet_title = "f.R", snippet = "a\nb", snippet_lines = "1")
    expect_identical(data_of(add_moments(slim(), moments))$moments[[1]]$snippet_lines, "1")
    old <- data.frame(id = "s", label = "S", snippet_title = "f.R", snippet = "a\nb", highlight = "2")
    expect_null(data_of(slim(stages = old))$stages[[1]]$highlight)
    expect_null(data_of(add_moments(slim(), cbind(moments[1:4], highlight = "1")))$moments[[1]]$highlight)
  })
})

describe("stage_map() and blank text", {
  cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l")

  it("refuses a blank title, focus_column and element_id, the no-break space included", {
    for (blank in c("   ", "\u00a0")) {
      expect_error(stage_map(cards, title = blank), "title")
      expect_error(stage_map(cards, focus_column = blank), "focus_column")
      expect_error(stage_map(cards, element_id = blank), "element_id")
    }
    expect_error(stage_map(cards, title = c("a", "b")), "title")
  })

  it("refuses a status label and a class of only a no-break space, and splits classes on it", {
    expect_error(stage_map(cards, statuses = c(done = "\u00a0")), "blank", class = "stagemap_error_data")
    expect_error(stage_map(cards, class = "\u00a0"), "class", class = "stagemap_error_arg")
    expect_identical(stage_map(cards, class = "one\u00a0two")$x$class, c("one", "two"))
  })
})

describe("stage_map() defaults", {
  it("has the defaults of the engine's contract for the layout and every switch with one", {
    options <- sm_spec()$fields$options$fields
    expect_identical(formals(stage_map)$layout, options$layout$default)
    for (name in c(
      "orientation",
      "motion",
      "legend",
      "summary",
      "cell_columns",
      "card_order",
      "bundle_links",
      "flow",
      "density",
      "full_screen",
      "outside_click",
      "routing"
    )) {
      default <- map_option_defaults[[name]] %||% FALSE
      expect_identical(as.character(default), as.character(options[[name]]$default), info = name)
    }
  })

  it("takes no NULL for the layout, and NULL for a switch as not set", {
    expect_error(slim(layout = NULL), "layout")
    expect_identical(
      data_of(stage_map(
        data.frame(id = "a", label = "A", stage = "s", lane = "l"),
        options = map_options(motion = NULL)
      ))$options$motion,
      "on"
    )
  })
})

describe("stage_map() with stages and lanes left out", {
  cards <- function(...) data.frame(id = c("a", "b", "c"), label = c("A", "B", "C"), ..., lane = "l")

  it("takes the stages from the cards in order of first appearance, with the id as the label", {
    map <- stage_map(cards(stage = c("two", "one", "two")), lanes = data.frame(id = "l", label = "L"))
    expect_identical(sm_widget_data(map)$stages, data.frame(id = c("two", "one"), label = c("two", "one")))
    expect_identical(data_of(map)$stages, list(list(id = "two", label = "two"), list(id = "one", label = "one")))
  })

  it("takes the lanes the same way, and either table may be given without the other", {
    map <- stage_map(
      data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = c("y", "x")),
      stages = data.frame(id = "s", label = "Stage")
    )
    expect_identical(sm_widget_data(map)$lanes$id, c("y", "x"))
    expect_identical(data_of(map)$stages[[1]]$label, "Stage")
    map <- stage_map(
      data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("q", "p"), lane = "l"),
      lanes = data.frame(id = "l", label = "Lane")
    )
    expect_identical(sm_widget_data(map)$stages$id, c("q", "p"))
    expect_identical(data_of(map)$lanes[[1]]$label, "Lane")
  })

  it("takes all the levels of a factor in their order, used or not, and not an NA level", {
    stage <- factor(c("b", "a", "b"), levels = c("c", "b", "a"))
    map <- stage_map(cards(stage = stage), lanes = data.frame(id = "l", label = "L"))
    expect_identical(sm_widget_data(map)$stages$id, c("c", "b", "a"))
    with_na <- factor(c("b", "a", NA), levels = c("b", "a", NA), exclude = NULL)
    map <- stage_map(cards(stage = factor(c("b", "a", "b"))), lanes = data.frame(id = "l", label = "L"))
    expect_identical(ids_from_cards(data.frame(stage = with_na), "stage")$id, c("b", "a"))
  })

  it("reports a card whose factor stage is NA when the stages are given", {
    stage <- factor(c("s", NA, "s"), levels = c("s", NA), exclude = NULL)
    error <- expect_error(
      stage_map(cards(stage = stage), data.frame(id = "s", label = "S"), data.frame(id = "l", label = "L")),
      class = "stagemap_error_data"
    )
    expect_match(error$problems[1], "`cards$stage[2]` is required but has NA.", fixed = TRUE)
  })

  it("writes numeric ids as text and leaves NA out, which the cards' own check reports", {
    map <- stage_map(cards(stage = c(2, 1, 2)), lanes = data.frame(id = "l", label = "L"))
    expect_identical(sm_widget_data(map)$stages$id, c("2", "1"))
    error <- expect_error(
      stage_map(cards(stage = c("s", NA, "s")), lanes = data.frame(id = "l", label = "L")),
      class = "stagemap_error_data"
    )
    expect_match(error$problems[1], "`cards$stage[2]` is required but has NA.", fixed = TRUE)
  })

  it("reports a cards table with no stage or lane column once, on the cards", {
    error <- expect_error(
      stage_map(data.frame(id = "a", label = "A", lane = "l"), lanes = data.frame(id = "l", label = "L")),
      class = "stagemap_error_data"
    )
    expect_identical(error$problems, "`cards` needs a column `stage`.")
    error <- expect_error(
      stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l")[, 1:3]),
      class = "stagemap_error_data"
    )
    expect_identical(error$problems, "`cards` needs a column `lane`.")
  })

  it("does not catch a mistyped stage, because the stage the typo names is made", {
    map <- stage_map(data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("build", "biuld"), lane = "l"))
    expect_identical(sm_widget_data(map)$stages$id, c("build", "biuld"))
  })

  it("lets a later layer check its ids against the stages it made", {
    map <- slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l"), stages = NULL, lanes = NULL)
    expect_error(
      add_moments(map, data.frame(id = "p", label = "P"), changes = data.frame(moment = "p", card = "a", stage = "zz")),
      "zz"
    )
    expect_no_error(
      add_moments(map, data.frame(id = "p", label = "P"), changes = data.frame(moment = "p", card = "a", stage = "s"))
    )
  })

  it("refuses a stages or lanes that is not a data frame", {
    expect_error(slim(stages = "s"), "stages")
    expect_error(slim(lanes = 1), "lanes")
  })
})

describe("stage_map() statuses", {
  it("takes a named character vector of length zero as none, like NULL", {
    expect_identical(slim(statuses = character())$x$data, slim()$x$data)
    expect_identical(slim(statuses = stats::setNames(character(), character()))$x$data, slim()$x$data)
  })

  it("refuses a blank label, in either form, naming the status", {
    error <- expect_error(slim(statuses = c(done = "")), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "A status label cannot be blank.", fixed = TRUE)
    expect_match(conditionMessage(error), "done", fixed = TRUE)
    expect_error(slim(statuses = c(done = "Pass", failed = "   ")), "failed", class = "stagemap_error_data")
    expect_error(
      slim(statuses = data.frame(id = c("blocked", "late"), label = c("Blocked", " "))),
      "late",
      class = "stagemap_error_data"
    )
    expect_no_error(slim(statuses = data.frame(id = c("blocked", "late"), label = c("Blocked", NA))))
  })

  it("reads the label as text, so a blank factor label is refused too", {
    statuses <- data.frame(id = "late", label = factor("   "))
    expect_error(slim(statuses = statuses), "late", class = "stagemap_error_data")
  })

  it("reports a missing id column, not a blank label for NA", {
    error <- expect_error(slim(statuses = data.frame(label = "")), class = "stagemap_error_data")
    expect_identical(error$problems[1], "`statuses` needs a column `id`.")
  })
})

describe("stage_map() with a table that warns about a column it lacks", {
  # A data frame whose `$` warns on a missing column, as a tibble's does.
  it("reads the optional status column without warning when it is not there", {
    registerS3method("$", "stagemap_test_tbl", function(x, name) {
      value <- .subset2(x, name)
      if (is.null(value)) {
        warning("Unknown or uninitialised column: ", name)
      }
      value
    })
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l")
    class(cards) <- c("stagemap_test_tbl", "data.frame")
    expect_no_warning(slim(cards = cards))
    changes <- data.frame(moment = "p", card = "a")
    class(changes) <- c("stagemap_test_tbl", "data.frame")
    expect_no_warning(add_moments(slim(), data.frame(id = "p", label = "P"), changes = changes))
  })
})

describe("stage_map() flow, density and full_screen", {
  it("sends their defaults, and what is given", {
    options <- data_of(slim())$options
    expect_identical(options$flow, "off")
    expect_identical(options$motion, "on")
    expect_false(options$full_screen)
    expect_identical(options$density, "auto")
    expect_null(options$focus_column)
    options <- data_of(slim(flow = "on", density = "compact", full_screen = TRUE))$options
    expect_identical(options$flow, "on")
    expect_true(options$full_screen)
    expect_identical(options$density, "compact")
  })

  it("takes every density the engine lists, and one a later copy adds", {
    for (density in sm_spec()$fields$options$fields$density$values) {
      expect_identical(data_of(slim(density = density))$options$density, density)
    }
    fields <- sm_spec()$fields
    fields$options$fields$density$values <- c("auto", "airy")
    local_spec(list(fields = fields))
    expect_identical(data_of(slim(density = "airy"))$options$density, "airy")
    expect_error(slim(density = "compact"), "density")
  })

  it("refuses a value of the wrong kind", {
    expect_error(slim(flow = "yes"), "flow")
    expect_error(slim(flow = NA), "flow")
    expect_error(slim(density = "small"), "density")
    expect_error(slim(density = c("auto", "fit")), "density")
    expect_error(slim(full_screen = 1), "full_screen")
    expect_error(slim(full_screen = NA), "full_screen")
  })
})

describe("stage_map() focus_column", {
  cards <- data.frame(
    id = c("a", "b"),
    label = c("A", "B"),
    stage = "s",
    lane = "l",
    owner = factor(c("Ann", NA)),
    cost = c(100000, 2),
    other = c("x", "y")
  )

  it("sends the column it names with the cards, as text, and no other extra column", {
    data <- data_of(stage_map(cards, focus_column = "owner"))
    expect_identical(data$options$focus_column, "owner")
    expect_identical(data$cards[[1]]$owner, "Ann")
    expect_null(data$cards[[2]]$owner)
    expect_identical(names(data$cards[[1]]), c("id", "label", "stage", "lane", "owner"))
    expect_identical(data_of(stage_map(cards, focus_column = "cost"))$cards[[1]]$cost, "100000")
  })

  it("sends the same column of the links when add_links() gets it, in either kind of column", {
    links <- data.frame(from = "a", to = "b", owner = "Bo", other = "z")
    map <- stage_map(cards, focus_column = "owner") |> add_links(links)
    expect_identical(names(data_of(map)$links[[1]]), c("from", "to", "owner"))
    expect_identical(data_of(map)$links[[1]]$owner, "Bo")
    plain <- stage_map(cards, focus_column = "owner") |> add_links(links[c("from", "to")])
    expect_identical(names(data_of(plain)$links[[1]]), c("from", "to"))
  })

  it("keeps the engine's own field for a column the engine reads", {
    data <- data_of(stage_map(cards, focus_column = "lane"))
    expect_identical(data$options$focus_column, "lane")
    expect_identical(names(data$cards[[1]]), c("id", "label", "stage", "lane"))
  })

  it("refuses a name that is not a column of the cards, naming the columns", {
    error <- expect_error(stage_map(cards, focus_column = "team"), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "team", fixed = TRUE)
    expect_match(conditionMessage(error), "owner", fixed = TRUE)
  })

  it("refuses a column that holds neither text nor numbers, in the cards or the links", {
    expect_error(
      stage_map(transform(cards, owner = TRUE), focus_column = "owner"),
      "owner",
      class = "stagemap_error_data"
    )
    expect_error(
      stage_map(cards, focus_column = "owner") |> add_links(data.frame(from = "a", to = "b", owner = TRUE)),
      "owner",
      class = "stagemap_error_data"
    )
  })

  it("refuses a name the engine uses for its own drawing, and says to rename the column", {
    for (name in stage_map_focus_reserved) {
      taken <- cards
      taken[[name]] <- "yes"
      error <- expect_error(stage_map(taken, focus_column = name), "Rename", class = "stagemap_error_data", info = name)
    }
    expect_identical(error$call[[1]], quote(stage_map))
  })

  it("takes only text, factors or numbers, also under the name of an engine field, and names focus_column", {
    expect_error(
      stage_map(transform(cards, hidden = FALSE), focus_column = "hidden"),
      "focus_column",
      class = "stagemap_error_data"
    )
    expect_error(
      stage_map(transform(cards, owner = TRUE), focus_column = "owner"),
      "focus_column",
      class = "stagemap_error_data"
    )
    dated <- transform(cards, when = as.Date("2026-03-02"))
    expect_error(stage_map(dated, focus_column = "when"), "focus_column", class = "stagemap_error_data")
    expect_error(
      stage_map(cards, focus_column = "owner") |> add_links(data.frame(from = "a", to = "b", owner = TRUE)),
      "focus_column",
      class = "stagemap_error_data"
    )
    expect_no_error(stage_map(transform(cards, owner = NA), focus_column = "owner"))
  })

  it("checks the arguments of its checks", {
    expect_error(stage_map_check_focus_column("cards", "owner", environment()), "cards")
    expect_error(stage_map_check_focus_column(cards, 1, environment()), "focus_column")
    expect_error(stage_map_check_focus_column(cards, "owner", "call"), "call")
    expect_error(stage_map_check_focus_type("a", "", "cards", environment()), "focus_column")
    expect_error(stage_map_check_focus_type("a", "owner", "stages", environment()), "table")
    expect_error(stage_map_check_focus_type("a", "owner", "cards", "call"), "call")
  })

  it("refuses a value that is not one name", {
    expect_error(stage_map(cards, focus_column = ""), "focus_column")
    expect_error(stage_map(cards, focus_column = NA_character_), "focus_column")
    expect_error(stage_map(cards, focus_column = c("owner", "cost")), "focus_column")
    expect_error(stage_map(cards, focus_column = 1), "focus_column")
  })
})

describe("stage_map() in a C locale", {
  it("writes a label beyond ASCII into the data as UTF-8, however its encoding is declared", {
    # Given "cafe" with an acute e, as UTF-8 bytes with no declared encoding (as a script or a file read in a C locale
    # gives it) and as a string marked UTF-8
    bare <- rawToChar(as.raw(c(0x63, 0x61, 0x66, 0xc3, 0xa9)))
    marked <- bare
    Encoding(marked) <- "UTF-8"
    withr::local_locale(c(LC_CTYPE = "C"))
    for (label in list(bare, marked)) {
      # When the map is built
      map <- stage_map(data.frame(id = "a", label = label, stage = "s", lane = "l"))
      # Then the data holds the letter itself
      expect_identical(Encoding(map$x$data), "UTF-8")
      expect_length(grepRaw(charToRaw(paste0("\"label\":\"", bare, "\"")), charToRaw(map$x$data), fixed = TRUE), 1L)
    }
  })
})

describe("stage_map(class = )", {
  it("takes a character vector or space-separated names, drops repeats, and defaults to NULL", {
    expect_null(slim()$x$class)
    expect_null(slim(class = character())$x$class)
    expect_identical(slim(class = "release-map")$x$class, "release-map")
    expect_identical(slim(class = "release-map wide")$x$class, c("release-map", "wide"))
    expect_identical(slim(class = c("release-map", "wide"))$x$class, c("release-map", "wide"))
    expect_identical(slim(class = c("  a  b ", "b\tc"))$x$class, c("a", "b", "c"))
  })

  it("keeps class through every layer", {
    map <- full_map(class = "release-map wide") |>
      sm_highlight("a")
    expect_identical(map$x$class, c("release-map", "wide"))
  })

  it("reaches every kind of map through the wrappers' dots", {
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("A", "B", "C"),
      stage = c("s", "s", "t"),
      lane = "l",
      status = c("done", "active", "done")
    )
    days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), date = c("2026-03-02", "2026-03-03"))
    expect_identical(board_map(cards, class = "release-map")$x$class, "release-map")
    expect_identical(level_map(cards, into = "c", class = "release-map")$x$class, "release-map")
    expect_identical(date_map(cards, days, class = "release-map")$x$class, "release-map")
  })

  it("splits names on any white space, form feed and vertical tab included", {
    expect_identical(slim(class = "a\fb\vc\r\nd")$x$class, c("a", "b", "c", "d"))
  })

  it("refuses a class made only of white space of any kind, saying where", {
    for (blank in c("", "  ", "\t\n", "\f", "\v", " \r\f\v ")) {
      expect_error(slim(class = blank), "only white space at position 1", class = "stagemap_error_arg")
    }
    expect_error(slim(class = c("a", " ", "b", "\f")), "positions 2 and 4", class = "stagemap_error_arg")
  })

  it("refuses a class that is not text, or holds NA", {
    expect_error(slim(class = 1), "class")
    expect_error(slim(class = TRUE), "class")
    expect_error(slim(class = list("release-map")), "class")
    expect_error(slim(class = NA_character_), "class")
    expect_error(slim(class = c("a", NA)), "class")
  })
})

describe("the rule that every kind of map takes class", {
  # The rules files say every map function takes `class`. This test holds every exported function that makes a map to
  # it: a new one that does not take `class` fails here.
  it("gives every map-making export a class argument, its own or through ...", {
    exports <- getNamespaceExports("stagemap")
    makers <- exports[grepl("^[a-z]+_map$", exports)]
    expect_setequal(makers, c("stage_map", "board_map", "level_map", "date_map", "relay_map"))
    for (fn in makers) {
      args <- names(formals(getExportedValue("stagemap", fn)))
      expect_true("class" %in% args || "..." %in% args, info = fn)
    }
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("A", "B", "C"),
      stage = c("s", "s", "t"),
      lane = "l",
      status = c("done", "active", "done")
    )
    days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), date = c("2026-03-02", "2026-03-03"))
    args <- list(
      stage_map = list(cards),
      board_map = list(cards),
      level_map = list(cards, into = "c"),
      date_map = list(cards, days),
      relay_map = list(cards[setdiff(names(cards), "lane")])
    )
    for (fn in makers) {
      map <- do.call(getExportedValue("stagemap", fn), c(args[[fn]], list(class = "release-map wide")))
      expect_identical(map$x$class, c("release-map", "wide"), info = fn)
    }
  })
})

describe("stage_map() column_names", {
  tasks <- data.frame(task_id = c("a", "b"), title = c("A", "B"), phase = "s", team = "l")
  names_of <- list(cards = c(id = "task_id", label = "title", stage = "phase", lane = "team"))

  it("reads a table under its own column names, and keeps it under the map's", {
    # Given cards under other names, and no stages or lanes
    map <- stage_map(tasks, column_names = names_of)
    # Then the map has them under its own names, and takes the stages and lanes from them
    expect_identical(names(sm_widget_data(map)$cards), c("id", "label", "stage", "lane"))
    expect_identical(data_of(map)$cards[[1]], list(id = "a", label = "A", stage = "s", lane = "l"))
    expect_identical(sm_tables(map)$stages$id, "s")
    expect_null(map_parts(map)$args$column_names)
    expect_code_rebuilds(map)
  })

  it("renames the stages, lanes and statuses too, and a focus_column names the map's name or a column left as it is", {
    map <- stage_map(
      data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "held", owner = "Ann"),
      data.frame(key = "s", label = "S"),
      data.frame(key = "l", label = "L"),
      statuses = data.frame(code = "held", label = "Held"),
      focus_column = "owner",
      column_names = list(stages = c(id = "key"), lanes = c(id = "key"), statuses = c(id = "code"))
    )
    expect_identical(sm_tables(map)$stages$id, "s")
    expect_identical(sm_tables(map)$lanes$id, "l")
    expect_identical(sm_tables(map)$statuses$id, "held")
  })

  it("swaps two names at once", {
    cards <- data.frame(label = "a", id = "A", stage = "s", lane = "l")
    map <- stage_map(cards, column_names = list(cards = c(id = "label", label = "id")))
    expect_identical(data_of(map)$cards[[1]][c("id", "label")], list(id = "a", label = "A"))
  })

  it("takes an empty list as no renaming", {
    expect_identical(sm_tables(slim(column_names = list()))$cards$id, "a")
  })

  it("refuses a name the map does not have and a column the table lacks, naming both", {
    refused <- function(column_names) {
      error <- expect_error(slim(column_names = column_names), class = "stagemap_error_data")
      conditionMessage(error)
    }
    message <- refused(list(cards = c(ident = "label")))
    expect_match(message, "ident")
    expect_match(message, "label")
    # A reserved name is not a column of the map
    expect_match(refused(list(cards = c(actor = "label"))), "actor")
    message <- refused(list(cards = c(subtitle = "owner")))
    expect_match(message, "subtitle")
    expect_match(message, "owner")
    message <- refused(list(cards = c(label = "id")))
    expect_match(message, "label")
    expect_match(message, "id")
    message <- refused(list(cards = c(label = "label", subtitle = "label")))
    expect_match(message, "subtitle")
    expect_match(refused(list(links = c(from = "a"))), "links")
    expect_match(refused(list(statuses = c(id = "code"))), "statuses")
  })

  it("checks the shape of column_names", {
    expect_error(slim(column_names = "task_id"), "column_names")
    expect_error(slim(column_names = list(c(id = "a"))), "column_names")
    expect_error(slim(column_names = list(cards = "task_id")), "column_names")
    expect_error(slim(column_names = list(cards = c(id = NA_character_))), "column_names")
    expect_error(slim(column_names = list(cards = c(id = ""))), "column_names")
  })
})

describe("the helpers of stage_map()'s named values and column names", {
  it("checks the arguments of stage_map_check_available()", {
    expect_error(stage_map_check_available("on", environment()), "given")
    expect_error(stage_map_check_available(list("on"), environment()), "given")
    expect_error(stage_map_check_available(list(motion = "on"), "call"), "call")
  })

  it("checks the arguments of apply_column_names()", {
    expect_error(apply_column_names("cards", NULL), "tables")
    expect_error(apply_column_names(list(), "id"), "column_names")
    expect_error(apply_column_names(list(), NULL, "call"), "call")
  })

  it("checks the arguments of column_names_problems()", {
    cards <- data.frame(task = "a")
    expect_error(column_names_problems("cards", "cards", c(id = "task")), "data")
    expect_error(column_names_problems(cards, "", c(id = "task")), "table")
    expect_error(column_names_problems(cards, "cards", "task"), "wanted")
  })
})

describe("stage_map(statuses = ) icons", {
  rows <- function(...) data.frame(id = "blocked", label = "Blocked", ...)
  said <- function(expr) gsub("\\s+", " ", cli::ansi_strip(conditionMessage(expr)))

  it("warns of an icon the engine does not have, with the nearest one and how a page adds its own", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l")
    warning <- expect_warning(
      map <- stage_map(cards, statuses = rows(icon = "lok")),
      class = "stagemap_warning_unknown_icon"
    )
    expect_s3_class(warning, "stagemap_warning")
    expect_match(said(warning), "\"lok\" is not an icon of the engine. Did you mean \"lock\"?", fixed = TRUE)
    expect_match(said(warning), "stagemap.addIcon()", fixed = TRUE)
    expect_identical(warning$call[[1]], quote(stage_map))
    # The name is sent as given: a page that adds the icon draws it
    expect_identical(data_of(map)$statuses[[1]]$icon, "lok")
  })

  it("refuses a value that cannot be the name of any icon, naming the nearest", {
    for (icon in c("Lock", "lock icon", "lock_", "-lock", "<svg>", "l{ck")) {
      error <- expect_error(slim(statuses = rows(icon = icon)), class = "stagemap_error_data")
      expect_match(said(error), "cannot be the name of an icon", fixed = TRUE, info = icon)
    }
    expect_match(said(expect_error(slim(statuses = rows(icon = "Lock")))), "\"lock\"", fixed = TRUE)
  })

  it("takes every icon of the engine, one with spaces around it, an NA and a blank, without a word", {
    for (icon in sm_icon_names()) {
      expect_no_warning(slim(statuses = rows(icon = icon)))
    }
    for (icon in list(" lock ", factor("lock"), NA_character_, "")) {
      expect_no_warning(slim(statuses = rows(icon = icon)))
    }
    expect_null(stage_map_icon_problems(NULL))
    expect_error(stage_map_icon_problems("lock"), "statuses")
    expect_error(stage_map_warn_icons("lock", environment()), "statuses")
  })
})

describe("stage_map() checks what each layout needs", {
  dated <- data.frame(id = "s", label = "S", date = "2026-03-02")

  it("asks for into in the levels layout, as level_map() does", {
    error <- expect_error(slim(layout = "levels"), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "`into` is needed", fixed = TRUE)
    expect_identical(data_of(slim(layout = "levels", into = "a"))$options$into, "a")
  })

  it("asks for stages with a day in each row in the dates layout, as date_map() does", {
    expect_error(slim(layout = "dates", stages = NULL), "`stages` is needed", class = "stagemap_error_data")
    expect_error(slim(layout = "dates"), "needs a .*date.* column", class = "stagemap_error_data")
    two <- data.frame(id = c("s", "t"), label = c("S", "T"), date = c("2026-03-03", "2026-03-02"))
    expect_error(slim(layout = "dates", stages = two), "earlier than the day above it", class = "stagemap_error_data")
    expect_error(
      slim(layout = "dates", stages = data.frame(id = "s", label = "S", date = "2026-02-30")),
      "not a day of the calendar",
      class = "stagemap_error_data"
    )
    expect_identical(data_of(slim(layout = "dates", stages = dated))$options$layout, "dates")
  })

  it("reads the day under the map's own column name", {
    own <- data.frame(id = "s", label = "S", day = "2026-03-02")
    map <- slim(layout = "dates", stages = own, column_names = list(stages = c(date = "day")))
    expect_identical(data_of(map)$options$layout, "dates")
  })

  it("names the wrapper the user called in the same errors", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l")
    error <- expect_error(level_map(cards), class = "stagemap_error_data")
    expect_identical(conditionCall(error)[[1]], quote(level_map))
    error <- expect_error(date_map(cards), "`stages` is needed", class = "stagemap_error_data")
    expect_identical(conditionCall(error)[[1]], quote(date_map))
  })
})

describe("stage_map() subtitle and alt", {
  it("sends both as options, checked as text", {
    options <- data_of(slim(title = "T", subtitle = "Under *the* title", alt = "A small map"))$options
    expect_identical(options$subtitle, "Under *the* title")
    expect_identical(options$alt, "A small map")
    expect_null(data_of(slim())$options$subtitle)
    for (bad in list(1, c("a", "b"), NA_character_)) {
      expect_error(slim(subtitle = bad), "subtitle")
      expect_error(slim(alt = bad), "alt")
    }
  })

  it("comes back in sm_code()", {
    code <- sm_code(slim(subtitle = "S", alt = "A"))
    expect_true(any(grepl('subtitle = "S"', code, fixed = TRUE)))
    expect_true(any(grepl('alt = "A"', code, fixed = TRUE)))
  })
})
