# What each layout draws, read from the engine's contract, and what a map says about the rest.

two_cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s", "t"), lane = "l")
days <- data.frame(id = c("s", "t"), label = c("S", "T"), date = c("2026-03-02", "2026-03-03"))
sent <- function(map) sm_widget_data(map)$options

# The classes of what a call says, with the warnings and messages muffled and the value kept.
said <- function(expr) {
  seen <- list()
  value <- withCallingHandlers(
    expr,
    warning = function(cnd) {
      seen[[length(seen) + 1L]] <<- cnd
      invokeRestart("muffleWarning")
    },
    message = function(cnd) {
      seen[[length(seen) + 1L]] <<- cnd
      invokeRestart("muffleMessage")
    }
  )
  list(value = value, conditions = seen)
}

describe("the engine's table of what each layout draws", {
  it("is read by layout, portrait taking its own word and else the grid's", {
    expect_identical(sm_support("options", "cell_columns", "grid"), "draws")
    expect_identical(sm_support("options", "cell_columns", "levels"), "ignores")
    expect_identical(sm_support("options", "cell_columns", "portrait"), "draws")
    expect_identical(sm_support("stages", "width", "grid"), "draws")
    expect_identical(sm_support("stages", "width", "portrait"), "ignores")
    expect_identical(sm_support("options", "alt", "dates"), "describes")
    expect_null(sm_support("cards", "id", "grid"))
  })

  it("has a word, for every layout, for every setting R sends and every column of the map's tables", {
    # A copy of the engine that adds one without a word would otherwise pass in silence.
    settings <- c(setdiff(names(map_option_defaults), c("player", "panels")), "into", "alt", "folded", "hosted")
    columns <- unlist(lapply(map_table_names, function(table) paste(table, setdiff(used_columns(table), "id"))))
    asked <- rbind(
      data.frame(table = "options", field = settings),
      data.frame(table = sub(" .*", "", columns), field = sub(".* ", "", columns))
    )
    undecided <- Filter(
      function(i) {
        words <- unlist(lapply(stage_map_choices$layout, function(layout) {
          sm_support(asked$table[[i]], asked$field[[i]], layout)
        }))
        length(words) != length(stage_map_choices$layout) || !all(words %in% c("draws", "describes", "ignores"))
      },
      seq_len(nrow(asked))
    )
    expect_identical(paste(asked$table, asked$field)[undecided], character())
  })

  it("is written in the help of stage_map(), listing only what some layout does not draw", {
    section <- support_help_section()
    expect_identical(section[[1L]], "@section What each layout draws:")
    row <- function(name) grep(paste0("| `", name, "` |"), section, fixed = TRUE, value = TRUE)
    # Grid, portrait grid, levels, dates, relay, as the contract has them for the merged links.
    expect_identical(
      row("map_options(bundle_links =)"),
      "| `map_options(bundle_links =)` | yes | yes | no | no | yes |"
    )
    expect_identical(row("alt"), "| `alt` | in words | in words | in words | in words | in words |")
    expect_identical(row("map_options(item_rows =)"), "| `map_options(item_rows =)` | no | no | no | no | yes |")
    expect_identical(row("cards$lane"), "| `cards$lane` | yes | yes | yes | yes | no |")
    expect_length(row("map_options(legend =)"), 0L)
    expect_length(row("cards$label"), 0L)
  })
})

describe("a setting the map's layout does not draw", {
  it("warns, names it and is left out, when the map itself asks for it", {
    result <- said(date_map(two_cards, days, options = map_options(cell_columns = 2, bundle_links = "trunk")))
    expect_length(result$conditions, 1L)
    warning <- result$conditions[[1L]]
    expect_s3_class(warning, "stagemap_warning_not_drawn")
    expect_identical(warning$not_drawn, c("map_options(cell_columns =)", "map_options(bundle_links =)"))
    expect_match(conditionMessage(warning), "the \"dates\" layout", fixed = TRUE)
    expect_identical(sent(result$value)$cell_columns, 1L)
    expect_identical(sent(result$value)$bundle_links, "none")
  })

  it("is left out without a word when it comes from the option for every map", {
    withr::local_options(stagemap.options = map_options(cell_columns = 2, orientation = "portrait"))
    map <- expect_no_warning(date_map(two_cards, days))
    expect_identical(sent(map)$cell_columns, 1L)
    expect_identical(sent(map)$orientation, "landscape")
    # The grid takes both.
    grid <- stage_map(two_cards)
    expect_identical(sent(grid)$cell_columns, 2L)
    expect_identical(sent(grid)$orientation, "portrait")
    # And the code of the map without them runs without a word, wherever the option is set.
    expect_no_warning(run_code(sm_code(map)))
  })

  it("says nothing of a value that is the default anyway", {
    map <- expect_no_warning(
      date_map(two_cards, days, options = map_options(cell_columns = 1, flow = "off", orientation = "landscape"))
    )
    expect_s3_class(map, "stagemap_widget")
  })

  it("draws a levels or dates map in landscape when the map asks for portrait", {
    portrait <- map_options(orientation = "portrait")
    warning <- expect_warning(
      map <- level_map(two_cards[1:2, ], into = "b", options = portrait),
      class = "stagemap_warning_not_drawn"
    )
    expect_identical(warning$not_drawn, "map_options(orientation =)")
    expect_identical(sent(map)$orientation, "landscape")
    expect_warning(date_map(two_cards, days, options = portrait), class = "stagemap_warning_not_drawn")
  })

  it("covers into outside the levels layout", {
    warning <- expect_warning(map <- stage_map(two_cards, into = "a"), class = "stagemap_warning_not_drawn")
    expect_identical(warning$not_drawn, "into")
    expect_null(sent(map)$into)
    expect_identical(sent(level_map(two_cards, into = "b"))$into, "b")
  })

  it("covers folding a map whose layout does not fold", {
    map <- date_map(two_cards, days)
    warning <- expect_warning(folded <- sm_fold(map, stages = "s"), class = "stagemap_warning_not_drawn")
    expect_identical(warning$not_drawn, "sm_fold()")
    expect_identical(folded, map)
    expect_warning(sm_unfold(map, stages = "s"), class = "stagemap_warning_not_drawn")
    # A wrong id is an error here too.
    expect_error(sm_fold(map, stages = "nowhere"), class = "stagemap_error_id")
  })
})

describe("a column the map's layout does not draw", {
  it("is named in one message, and stays in the table in R", {
    lanes <- data.frame(id = "l", label = "L", height = 90, folded = TRUE)
    message <- expect_message(
      map <- level_map(two_cards, lanes = lanes, into = "b"),
      class = "stagemap_message_not_drawn"
    )
    expect_identical(message$not_drawn, c("lanes$height", "lanes$folded"))
    expect_match(conditionMessage(message), "not drawn by the \"levels\" layout", fixed = TRUE)
    expect_identical(sm_tables(map)$lanes$height, 90)
  })

  it("is named for a portrait grid too", {
    stages <- data.frame(id = c("s", "t"), label = c("S", "T"), width = 200)
    message <- expect_message(
      stage_map(two_cards, stages, options = map_options(orientation = "portrait")),
      class = "stagemap_message_not_drawn"
    )
    expect_identical(message$not_drawn, "stages$width")
    expect_match(conditionMessage(message), "a portrait map", fixed = TRUE)
  })

  it("says nothing for blanks or FALSE, or for the column focus_column names", {
    lanes <- data.frame(id = "l", label = "L", height = NA, folded = FALSE)
    expect_no_message(level_map(two_cards, lanes = lanes, into = "b"))
    cards <- transform(two_cards, item_rows = "aligned")
    expect_message(stage_map(cards), class = "stagemap_message_not_drawn")
    expect_no_message(stage_map(cards, focus_column = "item_rows"))
  })

  it("is named by the layer that adds it", {
    map <- date_map(two_cards, days)
    message <- expect_message(
      add_links(
        map,
        data.frame(from = "a", to = "b", kind = "k"),
        kinds = data.frame(id = "k", label = "K", line = "dashed")
      ),
      class = "stagemap_message_not_drawn"
    )
    expect_identical(message$not_drawn, "kinds$line")
  })
})

describe("map_options(card_order =)", {
  it("is read by layout: the grid and the relay draw it, levels and dates ignore it", {
    expect_identical(sm_support("options", "card_order", "grid"), "draws")
    expect_identical(sm_support("options", "card_order", "portrait"), "draws")
    expect_identical(sm_support("options", "card_order", "relay"), "draws")
    expect_identical(sm_support("options", "card_order", "levels"), "ignores")
    expect_identical(sm_support("options", "card_order", "dates"), "ignores")
  })

  it("is sent when it is not the engine's own default, and written back", {
    expect_null(sent(stage_map(two_cards))$card_order)
    expect_null(sent(stage_map(two_cards, options = map_options(card_order = "auto")))$card_order)
    map <- stage_map(two_cards, options = map_options(card_order = "data"))
    expect_identical(sent(map)$card_order, "data")
    expect_match(paste(sm_code(map), collapse = "\n"), "map_options(card_order = \"data\")", fixed = TRUE)
    expect_identical(sent(run_code(sm_code(map))), sent(map))
    expect_identical(map_parts(map)$args$card_order, "data")
  })

  it("comes from the option stagemap.options when the map sets none", {
    withr::local_options(stagemap.options = map_options(card_order = "data"))
    expect_identical(sent(stage_map(two_cards))$card_order, "data")
    expect_null(sent(stage_map(two_cards, options = map_options(card_order = "auto")))$card_order)
  })

  it("warns for a levels or dates map that is given it, and says nothing for the global option", {
    levels <- said(level_map(two_cards, into = "b", options = map_options(card_order = "data")))
    dates <- said(date_map(two_cards, days, options = map_options(card_order = "data")))
    for (result in list(levels, dates)) {
      warning <- result$conditions[[1]]
      expect_s3_class(warning, "stagemap_warning_not_drawn")
      expect_identical(warning$not_drawn, "map_options(card_order =)")
      expect_null(sent(result$value)$card_order)
    }
    withr::local_options(stagemap.options = map_options(card_order = "data"))
    expect_no_warning(date_map(two_cards, days))
    expect_null(sent(date_map(two_cards, days))$card_order)
    expect_null(sent(level_map(two_cards, into = "b"))$card_order)
  })

  it("takes only the engine's values, checked here before the engine sees them", {
    expect_error(map_options(card_order = "date"), "card_order")
    expect_error(map_options(card_order = 1), "card_order")
    expect_error(map_options(card_order = c("auto", "data")), "card_order")
    expect_error(map_options(card_order = NA_character_), "card_order")
    expect_identical(map_options(card_order = "data")$card_order, "data")
  })
})

describe("map_options(routing =)", {
  it("is sent when it is not the engine's own default, and written back", {
    expect_null(sent(stage_map(two_cards))$routing)
    expect_null(sent(stage_map(two_cards, options = map_options(routing = "auto")))$routing)
    map <- stage_map(two_cards, options = map_options(routing = "fast"))
    expect_identical(sent(map)$routing, "fast")
    expect_match(paste(sm_code(map), collapse = "\n"), "map_options(routing = \"fast\")", fixed = TRUE)
    expect_identical(sent(run_code(sm_code(map))), sent(map))
  })

  it("takes only the engine's values", {
    expect_error(map_options(routing = "quick"), "routing")
    expect_error(map_options(routing = 1), "routing")
  })
})
