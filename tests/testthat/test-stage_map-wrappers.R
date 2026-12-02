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
  status = c("running", "done", "running")
)

stage_labels <- function(map) vapply(data_of(map)$stages, function(stage) stage$label, "")
stage_ids <- function(map) vapply(data_of(map)$stages, function(stage) stage$id, "")

describe("level_map()", {
  it("is stage_map() with the levels layout and the target", {
    map <- level_map(flow_cards, target = "c", title = "T")
    expect_s3_class(map, "stagemap_widget")
    expect_identical(map$x$data, stage_map(flow_cards, title = "T", layout = "levels", target = "c")$x$data)
  })

  it("takes layers, and its code builds the same map", {
    map <- level_map(flow_cards, target = "c") |>
      add_links(data.frame(from = c("a", "b"), to = "c"))
    code <- expect_code_rebuilds(map)
    expect_match(paste(code, collapse = " "), "layout = \"levels\"", fixed = TRUE)
    expect_identical(eval(parse(text = code[-1L]))$x$data, map$x$data)
  })

  it("needs target, and names it", {
    expect_error(level_map(flow_cards), "target", class = "stagemap_error_data")
    expect_error(level_map(flow_cards, target = NULL), "target", class = "stagemap_error_data")
    expect_error(level_map(flow_cards, target = c("a", "b")), "target")
    expect_error(level_map(flow_cards, target = "z"), "target", class = "stagemap_error_data")
  })

  it("refuses layout, an unnamed value, an unknown name and a name given twice, naming itself", {
    error <- expect_error(level_map(flow_cards, target = "c", layout = "grid"), class = "stagemap_error_dots")
    expect_match(conditionMessage(error), "layout", fixed = TRUE)
    expect_identical(error$call[[1]], quote(level_map))
    expect_error(level_map(flow_cards, NULL, NULL, "x", target = "c"), "without a name", class = "stagemap_error_dots")
    expect_error(level_map(flow_cards, target = "c", titel = "T"), "titel", class = "stagemap_error_dots")
    expect_error(level_map(flow_cards, target = "c", title = "a", title = "b"), "once", class = "stagemap_error_dots")
  })

  it("names itself in an error of stage_map(), and does not offer target among the names to pass on", {
    error <- expect_error(level_map(flow_cards, target = "z"), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(level_map))
    error <- expect_error(level_map(flow_cards, target = "c", titel = "T"), class = "stagemap_error_dots")
    expect_false(grepl("target", conditionMessage(error), fixed = TRUE))
  })

  it("checks its tables", {
    expect_error(level_map("cards", target = "c"), "cards")
    expect_error(level_map(flow_cards, stages = "s", target = "c"), "stages")
    expect_error(level_map(flow_cards, lanes = "l", target = "c"), "lanes")
  })
})

describe("date_map()", {
  it("is stage_map() with the dates layout, from dates written as text", {
    map <- date_map(flow_cards, days, title = "T")
    expect_identical(map$x$data, stage_map(flow_cards, days, title = "T", layout = "dates")$x$data)
  })

  it("takes a Date column and keeps it as text", {
    dated <- transform(days, date = as.Date(date))
    map <- date_map(flow_cards, dated)
    expect_identical(map$x$data, date_map(flow_cards, days)$x$data)
    expect_identical(stage_map_tables(map)$stages$date, days$date)
  })

  it("gives code that builds the same map, from text and from Date values", {
    for (stages in list(days, transform(days, date = as.Date(date)))) {
      map <- date_map(flow_cards, stages)
      code <- expect_code_rebuilds(map)
      expect_match(paste(code, collapse = " "), "layout = \"dates\"", fixed = TRUE)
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
    error <- expect_error(date_map(flow_cards, transform(days, date = "2 March")), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(date_map))
  })

  it("refuses layout, target, an unnamed value and an unknown name, naming itself", {
    for (given in list(list(layout = "grid"), list(target = "a"), list(titel = "T"))) {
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
    expect_identical(stage_ids(map), c("done", "running"))
    expect_identical(stage_labels(map), c("done", "running"))
    expect_identical(vapply(data_of(map)$cards, function(card) card$stage, ""), board_cards$status)
    expect_identical(data_of(map)$options$layout, "grid")
  })

  it("reads the default words from the engine's contract", {
    fields <- sm_spec()$fields
    fields$options$fields$statuses$fields$done$default <- "Finished"
    local_spec(list(fields = fields))
    expect_identical(stage_labels(board_map(board_cards)), c("Finished", "running"))
  })

  it("takes the words and the order from statuses, in either form", {
    map <- board_map(board_cards, statuses = c(running = "Now", done = "Over"))
    expect_identical(stage_ids(map), c("running", "done"))
    expect_identical(stage_labels(map), c("Now", "Over"))
    cards <- transform(board_cards, status = c("blocked", "done", "held"))
    rows <- data.frame(id = c("held", "blocked"), label = c(NA, "Blocked"))
    map <- board_map(cards, statuses = rows)
    expect_identical(stage_ids(map), c("held", "blocked", "done"))
    expect_identical(stage_labels(map), c("held", "Blocked", "done"))
    expect_identical(stage_labels(board_map(cards, statuses = rows["id"])), c("held", "blocked", "done"))
  })

  it("draws the columns named, in order, with an empty one for a status no card has", {
    map <- board_map(board_cards, columns = c("waiting", "running", "done"))
    expect_identical(stage_ids(map), c("waiting", "running", "done"))
  })

  it("replaces a stage column, takes factors and lanes, and layers", {
    cards <- transform(board_cards, stage = "old", status = factor(status))
    lanes <- data.frame(id = "l", label = "Lane")
    map <- board_map(cards, lanes = lanes) |> add_links(data.frame(from = "a", to = "b"))
    expect_identical(data_of(map)$cards[[1]]$stage, "running")
    expect_identical(data_of(map)$lanes[[1]]$label, "Lane")
    expect_length(data_of(map)$links, 1L)
  })

  it("gives code that builds the same map", {
    map <- board_map(board_cards, columns = c("waiting", "running", "done"), statuses = c(done = "Over")) |>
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
    error <- expect_error(board_map(board_cards, columns = "running"), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "\"b\"", fixed = TRUE)
    expect_identical(error$call[[1]], quote(board_map))
  })

  it("refuses a column that is no status or is named twice, and a status it does not know", {
    expect_error(
      board_map(board_cards, columns = c("done", "running", "doen")),
      "doen",
      class = "stagemap_error_data"
    )
    expect_error(
      board_map(board_cards, columns = c("done", "running", "done")),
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
    for (given in list(list(stages = days), list(layout = "levels"), list(target = "a"), list(titel = "T"))) {
      expect_error(do.call(board_map, c(list(board_cards), given)), names(given), class = "stagemap_error_dots")
    }
    expect_error(board_map(board_cards, days), "without a name", class = "stagemap_error_dots")
  })

  it("names itself in an error of stage_map()", {
    error <- expect_error(board_map(transform(board_cards, tone = "purple")), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(board_map))
    error <- expect_error(board_map(board_cards, legend = "x"), "legend")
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
    expect_error(check_map_dots("dots", "layout", environment()), "dots")
    expect_error(check_map_dots(list(), NA_character_, environment()), "set")
    expect_error(check_map_dots(list(), "layout", "call"), "call")
  })

  it("date_map_stages() checks its arguments", {
    expect_error(date_map_stages("days", environment()), "stages")
    expect_error(date_map_stages(days, "call"), "call")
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
    expect_error(board_map_check_columns(1, board_cards, "done", NULL, environment()), "columns")
    expect_error(board_map_check_columns("done", "cards", "done", NULL, environment()), "cards")
    expect_error(board_map_check_columns("done", board_cards, 1, NULL, environment()), "found")
    expect_error(board_map_check_columns("done", board_cards, "done", NULL, "call"), "call")
  })

  it("board_map_words() checks its arguments", {
    expect_error(board_map_words(1, NULL), "columns")
  })
})
