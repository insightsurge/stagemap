flow_cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("A", "B", "C"),
  stage = c("s", "s", "t"),
  lane = c("l", "m", "l")
)

days <- data.frame(id = c("s", "t"), label = c("Monday", "Tuesday"), date = c("2026-03-02", "2026-03-03"))

board_cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("A", "B", "C"),
  lane = "l",
  status = c("active", "done", "active")
)

stage_labels <- function(map) vapply(data_of(map)$stages, function(stage) stage$label, "")
stage_ids <- function(map) vapply(data_of(map)$stages, function(stage) stage$id, "")

describe("level_map()", {
  it("is stage_map() with the levels layout and the target", {
    map <- level_map(flow_cards, into = "c", title = "T")
    expect_s3_class(map, "stagemap_widget")
    expect_identical(map$x$data, stage_map(flow_cards, title = "T", layout = "levels", into = "c")$x$data)
  })

  it("takes layers, and its code builds the same map", {
    map <- level_map(flow_cards, into = "c") |>
      add_links(data.frame(from = c("a", "b"), to = "c"))
    code <- expect_code_rebuilds(map)
    expect_match(paste(code, collapse = " "), "level_map(cards, into = \"c\")", fixed = TRUE)
    expect_identical(eval(parse(text = code[-1L]))$x$data, map$x$data)
  })

  it("needs target, and names it", {
    expect_error(level_map(flow_cards), "into", class = "stagemap_error_data")
    expect_error(level_map(flow_cards, into = NULL), "into", class = "stagemap_error_data")
    expect_error(level_map(flow_cards, into = c("a", "b")), "into")
    expect_error(level_map(flow_cards, into = "z"), "into", class = "stagemap_error_data")
  })

  it("refuses layout, an unnamed value, an unknown name and a name given twice, naming itself", {
    error <- expect_error(level_map(flow_cards, into = "c", layout = "grid"), class = "stagemap_error_dots")
    expect_match(conditionMessage(error), "layout", fixed = TRUE)
    expect_identical(error$call[[1]], quote(level_map))
    expect_error(level_map(flow_cards, NULL, NULL, "x", into = "c"), "without a name", class = "stagemap_error_dots")
    expect_error(level_map(flow_cards, into = "c", titel = "T"), "titel", class = "stagemap_error_dots")
    expect_error(level_map(flow_cards, into = "c", title = "a", title = "b"), "once", class = "stagemap_error_dots")
  })

  it("names itself in an error of stage_map(), and does not offer target among the names to pass on", {
    error <- expect_error(level_map(flow_cards, into = "z"), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(level_map))
    error <- expect_error(level_map(flow_cards, into = "c", titel = "T"), class = "stagemap_error_dots")
    expect_false(grepl("into", conditionMessage(error), fixed = TRUE))
  })

  it("checks its tables", {
    expect_error(level_map("cards", into = "c"), "cards")
    expect_error(level_map(flow_cards, stages = "s", into = "c"), "stages")
    expect_error(level_map(flow_cards, lanes = "l", into = "c"), "lanes")
  })
})

describe("date_map()", {
  it("is stage_map() with the dates layout, from dates written as text", {
    map <- date_map(flow_cards, days, title = "T")
    expect_identical(map$x$data, stage_map(flow_cards, days, title = "T", layout = "dates")$x$data)
  })

  it("takes a Date column as it is, so its table and its code keep the class", {
    dated <- transform(days, date = as.Date(date))
    map <- date_map(flow_cards, dated)
    expect_identical(map$x$data, date_map(flow_cards, days)$x$data)
    expect_identical(sm_tables(map)$stages$date, dated$date)
    expect_match(paste(sm_code(map), collapse = " "), "as.Date(", fixed = TRUE)
  })

  it("refuses a row with no day, a day twice, days out of order and a day the calendar lacks, naming the rows", {
    three <- data.frame(id = c("s", "t", "u"), label = "Day")
    bad <- list(
      "missing in row 2" = c("2026-03-02", NA, "2026-03-04"),
      "repeats a day in rows 1 and 2" = c("2026-03-02", "2026-03-02", "2026-03-04"),
      "earlier than the day above it in row 3" = c("2026-03-02", "2026-03-04", "2026-03-03"),
      "not a day of the calendar in row 1" = c("2026-02-30", "2026-03-03", "2026-03-04")
    )
    for (words in names(bad)) {
      error <- expect_error(
        date_map(flow_cards, transform(three, date = bad[[words]])),
        class = "stagemap_error_data"
      )
      expect_match(cli::ansi_strip(conditionMessage(error)), words, fixed = TRUE)
      expect_identical(error$call[[1]], quote(date_map))
    }
    dated <- transform(three, date = as.Date(c("2026-03-04", NA, "2026-03-02")))
    expect_error(date_map(flow_cards, dated), "missing in row 2", class = "stagemap_error_data")
    expect_error(date_map(flow_cards, dated), "above it in row 3", class = "stagemap_error_data")
    endless <- transform(three, date = structure(c(1, 2, Inf), class = "Date"))
    expect_error(date_map(flow_cards, endless), "calendar in row 3", class = "stagemap_error_data")
  })

  it("gives code that builds the same map, from text and from Date values", {
    for (stages in list(days, transform(days, date = as.Date(date)))) {
      map <- date_map(flow_cards, stages)
      code <- expect_code_rebuilds(map)
      expect_match(paste(code, collapse = " "), "date_map(cards, stages)", fixed = TRUE)
    }
  })

  it("needs stages with a date column", {
    expect_error(date_map(flow_cards), "stages", class = "stagemap_error_data")
    expect_error(date_map(flow_cards, NULL), "stages", class = "stagemap_error_data")
    expect_error(date_map(flow_cards, days[c("id", "label")]), "date", class = "stagemap_error_data")
    expect_error(date_map(flow_cards, transform(days, date = NA)), "date", class = "stagemap_error_data")
  })

  it("refuses a date that is a factor, a number or text of another form", {
    expect_error(date_map(flow_cards, transform(days, date = factor(date))), "factor", class = "stagemap_error_data")
    expect_error(date_map(flow_cards, transform(days, date = 1:2)), "date", class = "stagemap_error_data")
    expect_error(date_map(flow_cards, transform(days, date = "2 March")), "date", class = "stagemap_error_data")
  })

  it("names itself in an error of stage_map()", {
    error <- expect_error(date_map(flow_cards, days, title = c("a", "b")), "title")
    expect_identical(error$call[[1]], quote(date_map))
  })

  it("says why layout and target cannot be given", {
    expect_error(date_map(flow_cards, days, into = "a"), "flows into no card", class = "stagemap_error_dots")
    expect_error(date_map(flow_cards, days, layout = "grid"), "draws the dates layout", class = "stagemap_error_dots")
    expect_error(level_map(flow_cards, into = "c", layout = "grid"), "levels layout", class = "stagemap_error_dots")
    expect_error(board_map(board_cards, into = "a"), "flows into no card", class = "stagemap_error_dots")
    expect_error(board_map(board_cards, layout = "grid"), "is a grid", class = "stagemap_error_dots")
    expect_error(board_map(board_cards, stages = days), "columns", class = "stagemap_error_dots")
  })

  it("refuses layout, target, an unnamed value and an unknown name, naming itself", {
    for (given in list(list(layout = "grid"), list(into = "a"), list(titel = "T"))) {
      error <- expect_error(
        do.call(date_map, c(list(flow_cards, days), given)),
        names(given),
        class = "stagemap_error_dots"
      )
    }
    error <- expect_error(date_map(flow_cards, days, NULL, "x"), class = "stagemap_error_dots")
    expect_identical(error$call[[1]], quote(date_map))
  })

  it("checks its tables", {
    expect_error(date_map("cards", days), "cards")
    expect_error(date_map(flow_cards, "days"), "stages")
    expect_error(date_map(flow_cards, days, "lanes"), "lanes")
  })
})

describe("board_map()", {
  it("draws one column for each status present, in the engine's order, with the engine's words", {
    map <- board_map(board_cards)
    expect_s3_class(map, "stagemap_widget")
    expect_identical(stage_ids(map), c("done", "active"))
    expect_identical(stage_labels(map), c("done", "active"))
    expect_identical(vapply(data_of(map)$cards, function(card) card$stage, ""), board_cards$status)
    expect_identical(data_of(map)$options$layout, "grid")
  })

  it("reads the default words from the engine's contract", {
    fields <- sm_spec()$fields
    fields$options$fields$status_labels$fields$done$default <- "Finished"
    local_spec(list(fields = fields))
    expect_identical(stage_labels(board_map(board_cards)), c("Finished", "active"))
  })

  it("takes the words and the order from statuses, in either form", {
    map <- board_map(board_cards, statuses = c(active = "Now", done = "Over"))
    expect_identical(stage_ids(map), c("active", "done"))
    expect_identical(stage_labels(map), c("Now", "Over"))
    cards <- transform(board_cards, status = c("blocked", "done", "held"))
    rows <- data.frame(id = c("held", "blocked"), label = c(NA, "Blocked"))
    map <- board_map(cards, statuses = rows)
    expect_identical(stage_ids(map), c("held", "blocked", "done"))
    expect_identical(stage_labels(map), c("held", "Blocked", "done"))
    expect_identical(stage_labels(board_map(cards, statuses = rows["id"])), c("held", "blocked", "done"))
  })

  it("draws the columns named, in order, with an empty one for a status no card has", {
    map <- board_map(board_cards, columns = c("waiting", "active", "done"))
    expect_identical(stage_ids(map), c("waiting", "active", "done"))
  })

  it("takes the columns from the levels of a factor status, all of them and in order", {
    cards <- transform(board_cards, status = factor(status, levels = c("waiting", "active", "done")))
    expect_identical(stage_ids(board_map(cards)), c("waiting", "active", "done"))
    expect_identical(stage_ids(board_map(cards, statuses = c(done = "Over"))), c("waiting", "active", "done"))
    expect_identical(stage_ids(board_map(cards, columns = c("done", "active"))), c("done", "active"))
    odd <- transform(board_cards, status = factor(status, levels = c("active", "done", "odd")))
    error <- expect_error(board_map(odd), "levels of", class = "stagemap_error_data")
    expect_match(conditionMessage(error), "odd", fixed = TRUE)
  })

  it("replaces a stage column, takes factors and lanes, and layers", {
    cards <- transform(board_cards, stage = "old", status = factor(status))
    lanes <- data.frame(id = "l", label = "Lane")
    map <- board_map(cards, lanes = lanes) |> add_links(data.frame(from = "a", to = "b"))
    expect_identical(data_of(map)$cards[[1]]$stage, "active")
    expect_identical(data_of(map)$lanes[[1]]$label, "Lane")
    expect_length(data_of(map)$links, 1L)
  })

  it("gives code that builds the same map", {
    map <- board_map(board_cards, columns = c("waiting", "active", "done"), statuses = c(done = "Over")) |>
      add_links(data.frame(from = "a", to = "b"))
    code <- expect_code_rebuilds(map)
    expect_identical(eval(parse(text = code[-1L]))$x$data, map$x$data)
  })

  it("refuses cards with no status, naming them", {
    cards <- transform(board_cards, status = c(NA, "done", " "))
    error <- expect_error(board_map(cards), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "\"a\"", fixed = TRUE)
    expect_match(conditionMessage(error), "\"c\"", fixed = TRUE)
    expect_error(board_map(board_cards[c("id", "label", "lane")]), "\"b\"", class = "stagemap_error_data")
    expect_error(board_map(data.frame(label = "A", lane = "l")), "1", class = "stagemap_error_data")
  })

  it("refuses a card whose status is not in columns, naming it", {
    error <- expect_error(board_map(board_cards, columns = "active"), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "\"b\"", fixed = TRUE)
    expect_identical(error$call[[1]], quote(board_map))
  })

  it("refuses a column that is no status or is named twice, and a status it does not know", {
    expect_error(
      board_map(board_cards, columns = c("done", "active", "doen")),
      "doen",
      class = "stagemap_error_data"
    )
    expect_error(
      board_map(board_cards, columns = c("done", "active", "done")),
      "once",
      class = "stagemap_error_data"
    )
    expect_error(
      board_map(transform(board_cards, status = "odd")),
      "odd",
      class = "stagemap_error_data"
    )
    expect_error(board_map(board_cards, columns = NA), "columns")
    expect_error(board_map(board_cards, columns = ""), "columns")
  })

  it("refuses stages, layout, target, an unnamed value and an unknown name", {
    for (given in list(list(stages = days), list(layout = "levels"), list(into = "a"), list(titel = "T"))) {
      expect_error(do.call(board_map, c(list(board_cards), given)), names(given), class = "stagemap_error_dots")
    }
    expect_error(board_map(board_cards, days), "without a name", class = "stagemap_error_dots")
  })

  it("names itself in an error of stage_map()", {
    error <- expect_error(board_map(transform(board_cards, tone = "purple")), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(board_map))
    error <- expect_error(board_map(board_cards, title = c("a", "b")), "title")
    expect_identical(error$call[[1]], quote(board_map))
  })

  it("checks its tables and its statuses", {
    expect_error(board_map("cards"), "cards")
    expect_error(board_map(board_cards, lanes = "l"), "lanes")
    expect_error(board_map(board_cards, statuses = 1), "statuses")
  })
})

describe("the helpers of the maps with a function of their own", {
  it("check_map_dots() checks its arguments", {
    expect_error(check_map_dots("dots", c(layout = "why"), environment()), "dots")
    expect_error(check_map_dots(list(), "why", environment()), "why")
    expect_error(check_map_dots(list(), c(layout = "why"), "call"), "call")
  })

  it("date_map_check_stages() and date_map_day_problems() check their arguments", {
    expect_error(date_map_check_stages("days", environment()), "stages")
    expect_error(date_map_check_stages(days, "call"), "call")
    expect_error(date_map_day_problems(1), "date")
  })

  it("board_map_cards() checks its arguments", {
    expect_error(board_map_cards("cards", TRUE), "cards")
    expect_error(board_map_cards(board_cards, "a"), "rows")
  })

  it("board_map_statuses() checks its arguments", {
    expect_error(board_map_statuses("cards", environment()), "cards")
    expect_error(board_map_statuses(board_cards, "call"), "call")
  })

  it("board_map_named() and board_map_order() check their arguments", {
    expect_error(board_map_named(1), "statuses")
    expect_error(board_map_order(1, NULL), "found")
  })

  it("board_map_check_columns() checks its arguments", {
    check <- function(columns = "done", cards = board_cards, found = "done", from = "columns", call = environment()) {
      board_map_check_columns(columns, cards, found, NULL, from, call)
    }
    expect_error(check(columns = 1), "columns")
    expect_error(check(cards = "cards"), "cards")
    expect_error(check(found = 1), "found")
    expect_error(check(from = ""), "from")
    expect_error(check(call = "call"), "call")
  })

  it("board_map_words() checks its arguments", {
    expect_error(board_map_words(1, NULL), "columns")
  })
})

describe("the maps with a function of their own and warnings", {
  it("name the function called in a warning of stage_map()", {
    odd <- c(odd = "x")
    for (map in list(
      quote(level_map(flow_cards, into = "c", statuses = odd)),
      quote(date_map(flow_cards, days, statuses = odd)),
      quote(board_map(board_cards, statuses = odd))
    )) {
      warnings <- list()
      withCallingHandlers(eval(map), warning = function(w) {
        warnings[[length(warnings) + 1L]] <<- w
        invokeRestart("muffleWarning")
      })
      expect_length(warnings, 1L)
      expect_s3_class(warnings[[1]], "stagemap_warning_unused_columns")
      expect_identical(warnings[[1]]$call[[1]], map[[1]])
    }
  })
})

describe("sm_highlight() and sm_proxy() verbs on board_map(), level_map() and date_map()", {
  it("accept maps from board_map(), level_map() and date_map() in sm_highlight()", {
    maps <- list(
      board = board_map(board_cards),
      level = level_map(flow_cards, into = "c"),
      date = date_map(flow_cards, days)
    )
    for (name in names(maps)) {
      lit <- sm_highlight(maps[[name]], c("a", "b"))
      expect_s3_class(lit, "stagemap_widget")
      expect_identical(data_of(lit)$options$highlight, list(ids = list("a", "b")))
    }
  })

  it("render each wrapper with sm_render() and send every sm_proxy() verb without error", {
    skip_if_not_installed("shiny")
    maps <- list(
      board = board_map(board_cards),
      level = level_map(flow_cards, into = "c"),
      date = date_map(flow_cards, days)
    )
    for (name in names(maps)) {
      shiny::testServer(
        function(input, output, session) {
          output$map <- sm_render(maps[[name]])
          proxy <- sm_proxy("map")
          expect_s3_class(proxy, "stagemap_proxy")
          expect_no_warning(
            proxy |>
              sm_select("a") |>
              sm_highlight(c("a", "b")) |>
              sm_hide("b") |>
              sm_show("b") |>
              sm_disable("a", "Wait") |>
              sm_enable("a") |>
              sm_focus(statuses = "done") |>
              sm_fold(stages = "s") |>
              sm_unfold(stages = "s")
          )
        },
        {
          rendered <- jsonlite::fromJSON(output$map, simplifyVector = FALSE)
          expect_length(rendered$x$data$cards, 3L)
        }
      )
    }
  })
})

describe("column_names on level_map(), date_map() and board_map()", {
  tasks <- data.frame(task_id = c("a", "c"), label = c("A", "C"), phase = c("s", "t"), lane = "l")
  names_of <- c(id = "task_id", stage = "phase")

  it("is an argument of every map function, after ...", {
    for (fn in list(stage_map, level_map, date_map, board_map)) {
      args <- names(formals(fn))
      expect_gt(match("column_names", args), match("...", args))
    }
  })

  it("renames the cards of a levels map", {
    map <- level_map(tasks, column_names = list(cards = names_of), into = "c")
    expect_identical(sm_tables(map)$cards$id, c("a", "c"))
  })

  it("reads the days of a dates map under their own name", {
    days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), day = c("2026-03-02", "2026-03-03"))
    map <- date_map(tasks, days, column_names = list(cards = names_of, stages = c(date = "day")))
    expect_identical(sm_tables(map)$stages$date, days$day)
    error <- expect_error(date_map(tasks, days, column_names = list(stages = c(date = "when"))), "when")
    expect_identical(error$call[[1]], quote(date_map))
  })

  it("makes the columns of a board from a status under another name, and renames the statuses", {
    cards <- data.frame(id = c("a", "b"), label = c("A", "B"), team = "l", state = c("held", "done"))
    map <- board_map(
      cards,
      statuses = data.frame(code = "held", label = "Held"),
      column_names = list(cards = c(status = "state", lane = "team"), statuses = c(id = "code"))
    )
    expect_identical(sm_tables(map)$stages, data.frame(id = c("held", "done"), label = c("Held", "done")))
    expect_identical(sm_tables(map)$cards$status, c("held", "done"))
  })

  it("refuses a table a board does not take, and a column the cards lack, naming board_map()", {
    cards <- data.frame(id = "a", label = "A", lane = "l", status = "done")
    expect_error(board_map(cards, column_names = list(stages = c(id = "x"))), "stages", class = "stagemap_error_data")
    error <- expect_error(board_map(cards, column_names = list(cards = c(status = "state"))), "state")
    expect_identical(error$call[[1]], quote(board_map))
    expect_error(board_map(cards, column_names = "x"), "column_names")
    expect_error(level_map(cards, column_names = "x", into = "a"), "column_names")
    expect_error(date_map(cards, column_names = "x"), "column_names")
  })
})

describe("orientation on level_map(), date_map() and board_map()", {
  cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "done")
  stages <- data.frame(id = "s", label = "S", date = "2026-03-02")

  it("draws a board in portrait or landscape, and writes portrait back in its code", {
    map <- board_map(cards, options = map_options(orientation = "portrait"))
    expect_identical(data_of(map)$options$orientation, "portrait")
    expect_code_rebuilds(map)
    expect_identical(data_of(board_map(cards))$options$orientation, "landscape")
  })

  it("takes landscape on a levels map and a dates map", {
    expect_identical(
      data_of(level_map(cards, into = "a", options = map_options(orientation = "landscape")))$options$orientation,
      "landscape"
    )
    expect_identical(
      data_of(date_map(cards, stages, options = map_options(orientation = "landscape")))$options$orientation,
      "landscape"
    )
  })

  it("warns of portrait on levels and dates, naming the function the user called", {
    portrait <- map_options(orientation = "portrait")
    warning <- expect_warning(
      level_map(cards, into = "a", options = portrait),
      class = "stagemap_warning_not_drawn"
    )
    expect_identical(warning$call[[1]], quote(level_map))
    warning <- expect_warning(date_map(cards, stages, options = portrait), class = "stagemap_warning_not_drawn")
    expect_identical(warning$call[[1]], quote(date_map))
  })

  it("refuses an orientation that is not one of its names", {
    expect_error(board_map(cards, options = map_options(orientation = "sideways")), "orientation")
    expect_error(level_map(cards, into = "a", options = map_options(orientation = "sideways")), "orientation")
    expect_error(date_map(cards, stages, options = map_options(orientation = "sideways")), "orientation")
  })
})

describe("add_moments() on a board", {
  cards <- data.frame(id = c("a", "b"), label = c("A", "B"), lane = "l", status = c("waiting", "active"))
  moments <- data.frame(id = c("one", "two"), label = c("One", "Two"))
  board <- function() board_map(cards, columns = c("waiting", "active", "done"))
  changes_of <- function(map) sm_tables(map)$changes

  it("moves a card to the column of the status a moment gives it", {
    map <- add_moments(board(), moments, changes = data.frame(moment = "one", card = "a", status = "done"))
    expect_identical(changes_of(map)$stage, "done")
    expect_identical(sm_widget_data(map)$changes$stage, "done")
  })

  it("keeps a stage the change gives, and gives none to a change without a status", {
    changes <- data.frame(
      moment = c("one", "two", "two"),
      card = c("a", "a", "b"),
      status = c("done", NA, "done"),
      stage = c("waiting", NA, NA)
    )
    map <- add_moments(board(), moments, changes = changes)
    expect_identical(changes_of(map)$stage, c("waiting", NA, "done"))
    hidden <- add_moments(board(), moments, changes = data.frame(moment = "one", card = "a", hidden = TRUE))
    expect_null(changes_of(hidden)$stage)
  })

  it("moves the card after other layers too, and not on a map that is not a board", {
    map <- board() |>
      add_links(data.frame(from = "a", to = "b")) |>
      add_moments(moments, changes = data.frame(moment = "one", card = "a", status = "done"))
    expect_identical(changes_of(map)$stage, "done")
    grid <- stage_map(transform(cards, stage = "s")) |>
      add_moments(moments, changes = data.frame(moment = "one", card = "a", status = "done"))
    expect_null(changes_of(grid)$stage)
  })

  it("refuses a status the board has no column for, and an unknown one as unknown", {
    error <- expect_error(
      add_moments(board(), moments, changes = data.frame(moment = "one", card = "a", status = "failed")),
      class = "stagemap_error_data"
    )
    expect_match(conditionMessage(error), "No column for \"failed\".", fixed = TRUE)
    expect_identical(error$call[[1]], quote(add_moments))
    expect_error(
      add_moments(board(), moments, changes = data.frame(moment = "one", card = "a", status = "lost")),
      "not known"
    )
  })

  it("writes the move in its code, which builds the same map", {
    map <- add_moments(board(), moments, changes = data.frame(moment = "one", card = "a", status = "done"))
    expect_identical(changes_of(run_code(sm_code(map))), changes_of(map))
  })
})

describe("relay_map()", {
  # A post office: parcels pass from the counter to the sorting room, then to a van
  post <- data.frame(
    id = c("counter", "sort", "van"),
    label = c("Counter", "Sorting room", "Van"),
    stage = c("in", "sort", "out")
  )

  it("is stage_map() with the relay layout and no lanes", {
    map <- relay_map(post, title = "T")
    expect_s3_class(map, "stagemap_widget")
    expect_identical(map$x$data, stage_map(post, title = "T", layout = "relay")$x$data)
    expect_null(sm_tables(map)$lanes)
  })

  it("takes layers, and its code builds the same map", {
    map <- relay_map(post) |>
      add_links(data.frame(from = c("counter", "sort"), to = c("sort", "van"), item = "parcel")) |>
      add_items(data.frame(id = "parcel", label = "Small parcel"))
    code <- expect_code_rebuilds(map)
    expect_match(paste(code, collapse = " "), "relay_map(cards)", fixed = TRUE)
    expect_match(paste(code, collapse = " "), "add_items(", fixed = TRUE)
    expect_identical(eval(parse(text = code[-1L]))$x$data, map$x$data)
  })

  it("refuses lanes, layout and into, saying why, and names itself", {
    error <- expect_error(relay_map(post, lanes = data.frame(id = "l", label = "L")), class = "stagemap_error_dots")
    expect_match(conditionMessage(error), "a relay has no lanes", fixed = TRUE)
    expect_identical(error$call[[1]], quote(relay_map))
    expect_error(relay_map(post, layout = "grid"), "draws the relay layout", class = "stagemap_error_dots")
    expect_error(relay_map(post, into = "van"), "flows into no card", class = "stagemap_error_dots")
    expect_error(relay_map(post, NULL, "x"), "without a name", class = "stagemap_error_dots")
    expect_error(relay_map(post, titel = "T"), "titel", class = "stagemap_error_dots")
  })

  it("names itself in an error of stage_map()", {
    error <- expect_error(relay_map(post, stages = data.frame(id = "in", label = "In")), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(relay_map))
  })

  it("reads a card's item_rows as TRUE, FALSE or \"aligned\", from text or logicals, and refuses any other", {
    cards <- cbind(post, item_rows = c("aligned", "TRUE", "FALSE"))
    rows <- vapply(data_of(relay_map(cards))$cards, function(card) format(card$item_rows), "")
    expect_identical(rows, c("aligned", "TRUE", "FALSE"))
    expect_true(data_of(relay_map(cbind(post, item_rows = TRUE)))$cards[[1]]$item_rows)
    error <- expect_error(relay_map(cbind(post, item_rows = "maybe")), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "\"aligned\", TRUE, FALSE", fixed = TRUE)
  })

  it("leaves out what only the grid draws, with one warning", {
    warning <- expect_warning(
      relay_map(post, options = map_options(cell_columns = 2, routing = "fast")),
      class = "stagemap_warning_not_drawn"
    )
    expect_identical(warning$not_drawn, c("map_options(cell_columns =)", "map_options(routing =)"))
  })

  it("checks its tables", {
    expect_error(relay_map("cards"), "cards")
    expect_error(relay_map(post, stages = "s"), "stages")
    expect_error(relay_map(post, column_names = "x"), "column_names")
  })
})
