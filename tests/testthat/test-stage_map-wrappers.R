flow_cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("A", "B", "C"),
  stage = c("s", "s", "t"),
  lane = c("l", "m", "l")
)

days <- data.frame(id = c("s", "t"), label = c("Monday", "Tuesday"), date = c("2026-03-02", "2026-03-03"))

stage_labels <- function(map) vapply(data_of(map)$stages, function(stage) stage$label, "")
stage_ids <- function(map) vapply(data_of(map)$stages, function(stage) stage$id, "")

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

  it("says why layout cannot be given", {
    expect_error(date_map(flow_cards, days, layout = "grid"), "draws the dates layout", class = "stagemap_error_dots")
  })

  it("refuses layout, an unnamed value and an unknown name, naming itself", {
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
})

describe("the maps with a function of their own and warnings", {
  it("name the function called in a warning of stage_map()", {
    odd <- c(odd = "x")
    for (map in list(
      quote(date_map(flow_cards, days, statuses = odd)),
      quote(relay_map(flow_cards[c("id", "label", "stage")], statuses = odd))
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

describe("sm_highlight() and sm_proxy() verbs on date_map() and relay_map()", {
  it("accept maps from date_map() and relay_map() in sm_highlight()", {
    maps <- list(
      date = date_map(flow_cards, days),
      relay = relay_map(flow_cards[c("id", "label", "stage")])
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
      date = date_map(flow_cards, days),
      relay = relay_map(flow_cards[c("id", "label", "stage")])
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

describe("column_names on date_map() and relay_map()", {
  tasks <- data.frame(task_id = c("a", "c"), label = c("A", "C"), phase = c("s", "t"), lane = "l")
  names_of <- c(id = "task_id", stage = "phase")

  it("is an argument of every map function, after ...", {
    for (fn in list(stage_map, date_map, relay_map)) {
      args <- names(formals(fn))
      expect_gt(match("column_names", args), match("...", args))
    }
  })

  it("renames the cards and stages of a relay map, and names relay_map() in its error", {
    stops <- data.frame(stop_id = c("s", "t"), name = c("Depot", "Shop"))
    parcels <- data.frame(task_id = c("a", "c"), label = c("A", "C"), phase = c("s", "t"))
    map <- relay_map(
      parcels,
      stops,
      column_names = list(cards = names_of, stages = c(id = "stop_id", label = "name"))
    )
    expect_identical(sm_tables(map)$cards$id, c("a", "c"))
    expect_identical(sm_tables(map)$stages$label, c("Depot", "Shop"))
    error <- expect_error(relay_map(parcels, column_names = list(cards = c(id = "card_id"))), "card_id")
    expect_identical(error$call[[1]], quote(relay_map))
  })

  it("reads the days of a dates map under their own name", {
    days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), day = c("2026-03-02", "2026-03-03"))
    map <- date_map(tasks, days, column_names = list(cards = names_of, stages = c(date = "day")))
    expect_identical(sm_tables(map)$stages$date, days$day)
    error <- expect_error(date_map(tasks, days, column_names = list(stages = c(date = "when"))), "when")
    expect_identical(error$call[[1]], quote(date_map))
  })
})

describe("orientation on date_map()", {
  cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "done")
  stages <- data.frame(id = "s", label = "S", date = "2026-03-02")

  it("takes landscape on a dates map", {
    expect_identical(
      data_of(date_map(cards, stages, options = map_options(orientation = "landscape")))$options$orientation,
      "landscape"
    )
  })

  it("warns of portrait on dates, naming the function the user called", {
    portrait <- map_options(orientation = "portrait")
    warning <- expect_warning(date_map(cards, stages, options = portrait), class = "stagemap_warning_not_drawn")
    expect_identical(warning$call[[1]], quote(date_map))
  })

  it("refuses an orientation that is not one of its names", {
    expect_error(date_map(cards, stages, options = map_options(orientation = "sideways")), "orientation")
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

  it("refuses lanes and layout, saying why, and into, which stage_map() does not take, and names itself", {
    error <- expect_error(relay_map(post, lanes = data.frame(id = "l", label = "L")), class = "stagemap_error_dots")
    expect_match(conditionMessage(error), "a relay has no lanes", fixed = TRUE)
    expect_identical(error$call[[1]], quote(relay_map))
    expect_error(relay_map(post, layout = "grid"), "draws the relay layout", class = "stagemap_error_dots")
    expect_error(relay_map(post, into = "van"), "no argument", class = "stagemap_error_dots")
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
