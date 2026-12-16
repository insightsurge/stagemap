# Three steps of a blood test, each following the one before it, given in the cards' `after` column.
followed <- function(after = c(NA, "draw", "label")) {
  data.frame(
    id = c("draw", "label", "check"),
    label = c("Take the sample", "Label the tube", "Check the label"),
    stage = c("collect", "collect", "test"),
    lane = "lab",
    after = after
  )
}

# The same map with the arrows given to add_links().
linked <- function() {
  stage_map(followed()[1:4]) |>
    add_links(data.frame(from = c("draw", "label"), to = c("label", "check")))
}

links_of <- function(map) canonical(data_of(map)$links)

arrow <- function(from, to, ...) list(from = from, to = to, ...)

describe("cards$after", {
  it("draws a plain arrow to each card from the card it names, as add_links() would", {
    map <- stage_map(followed())
    expect_identical(map$x$data, linked()$x$data)
  })

  it("is left out of the checks of a spec with no links", {
    fields <- list(cards = list(fields = list()))
    expect_identical(after_checked_fields(fields), fields)
  })

  it("changes nothing on a map without the column, or with an empty one", {
    bare <- followed()[1:4]
    data <- list(cards = bare, links = data.frame(from = "draw", to = "label"))
    expect_identical(map_drawn(data), data)
    for (none in list(NA, c("", " ", NA))) {
      data$cards <- followed(none)
      expect_identical(map_drawn(data), data)
      expect_identical(stage_map(followed(none))$x$data, stage_map(bare)$x$data)
    }
  })

  it("reads a factor and numeric ids as a link's from is read", {
    expect_identical(links_of(stage_map(followed(factor(c("", "draw", NA))))), list(arrow("draw", "label")))
    cards <- followed(c(NA, 100000, 2))
    cards$id <- c(100000, 2, 3)
    expect_identical(links_of(stage_map(cards)), list(arrow("100000", "2"), arrow("2", "3")))
  })

  it("lets a card name itself, as add_links() does", {
    map <- stage_map(followed(c("draw", NA, NA)))
    expect_identical(links_of(map), list(arrow("draw", "draw")))
    expect_identical(sm_check(map, checks = "loop")$id, "draw")
  })

  it("refuses an id that no card has, worded as a bad from", {
    error <- expect_error(stage_map(followed(c(NA, "gone", "draw, label"))), class = "stagemap_error_data")
    message <- conditionMessage(error)
    expect_match(message, "cards$after has ids that cards$id lacks", fixed = TRUE)
    expect_match(message, "gone", fixed = TRUE)
    expect_match(message, "draw, label", fixed = TRUE)
    expect_no_match(message, "links$from", fixed = TRUE)
  })

  it("refuses a column that does not hold ids", {
    for (wrong in list(list("a", "b", "c"), c(TRUE, FALSE, TRUE), c(NA, 1.5, 2))) {
      cards <- followed()
      cards$after <- wrong
      error <- expect_error(stage_map(cards), class = "stagemap_error_data")
      expect_match(error$problems[[1]], "cards$after", fixed = TRUE)
    }
  })

  it("takes your own column name through column_names, and no other name by itself", {
    cards <- followed()
    names(cards)[[5]] <- "needs"
    map <- stage_map(cards, column_names = list(cards = c(after = "needs")))
    expect_identical(map$x$data, linked()$x$data)
    for (name in c("needs", "previous", "depends_on", "parent_id")) {
      names(cards)[[5]] <- name
      expect_null(data_of(stage_map(cards))$links)
    }
  })

  it("says nothing about the column on any layout", {
    days <- data.frame(id = c("collect", "test"), label = c("C", "T"), date = c("2026-01-05", "2026-01-06"))
    expect_no_message(stage_map(followed()))
    expect_no_message(date_map(followed(), days))
    expect_no_message(relay_map(followed()[c("id", "label", "stage", "after")]))
  })

  it("draws the arrows on a relay and on a date map", {
    days <- data.frame(id = c("collect", "test"), label = c("C", "T"), date = c("2026-01-05", "2026-01-06"))
    want <- list(arrow("draw", "label"), arrow("label", "check"))
    expect_identical(links_of(relay_map(followed()[c("id", "label", "stage", "after")])), want)
    expect_identical(links_of(date_map(followed(), days)), want)
  })
})

describe("add_links() beside cards$after", {
  it("adds kinds, labels and arrows going back", {
    map <- stage_map(followed()) |>
      add_links(
        data.frame(from = "check", to = "draw", kind = "again", label = "Wrong label"),
        kinds = data.frame(id = "again", label = "Do again")
      )
    expect_identical(
      links_of(map),
      list(
        arrow("check", "draw", kind = "again", label = "Wrong label"),
        arrow("draw", "label"),
        arrow("label", "check")
      )
    )
  })

  it("draws an arrow given both ways once, as the row of add_links() says", {
    rows <- data.frame(from = factor("draw"), to = "label", label = "Same day", id = "same")
    map <- stage_map(followed()) |> add_links(rows)
    expect_identical(
      links_of(map),
      list(arrow("draw", "label", label = "Same day", id = "same"), arrow("label", "check"))
    )
  })

  it("still takes links after an empty call, and refuses a second set", {
    map <- stage_map(followed()) |>
      add_links(data.frame()) |>
      add_links(data.frame(from = "check", to = "draw"))
    expect_length(data_of(map)$links, 3L)
    expect_error(add_links(map, data.frame(from = "draw", to = "check")), class = "stagemap_error_layer")
  })
})

describe("reading a map with cards$after", {
  it("follows the arrows in the trace, path and unlinked functions", {
    map <- stage_map(followed())
    expect_identical(sm_trace(map, "draw")$id, c("draw", "label", "check"))
    expect_identical(sm_path(map, "draw", "check")$id, c("draw", "label", "check"))
    expect_identical(nrow(sm_unlinked(map)), 0L)
    expect_identical(nrow(sm_check(map, checks = c("unlinked", "dead_end"))), 0L)
    expect_identical(summary(map)$tables[["links"]], 2L)
  })

  it("keeps an arrow in the variants of its two cards, and in those of a row that covers it", {
    cards <- followed()
    cards$variants <- c(NA, NA, "full")
    variants <- data.frame(id = c("full", "short"), label = c("Full", "Short"))
    map <- stage_map(cards) |> add_variants(variants)
    expect_identical(sm_trace(map, "draw")$id, c("draw", "label", "check"))
    expect_identical(sm_trace(map, "draw", variant = "short")$id, c("draw", "label"))
    expect_identical(sm_compare(map, "full", "short")$links$from, "label")
    covered <- add_links(map, data.frame(from = "draw", to = "label", variants = "full"))
    expect_identical(sm_trace(covered, "draw", variant = "short")$id, "draw")
  })

  it("keeps the arrows while moments hide and move their cards", {
    moments <- data.frame(id = c("one", "two"), label = c("One", "Two"))
    changes <- data.frame(
      moment = c("one", "two"),
      card = c("label", "draw"),
      hidden = c(TRUE, NA),
      stage = c(NA, "test")
    )
    map <- stage_map(followed()) |> add_moments(moments, changes = changes)
    expect_identical(links_of(map), links_of(linked()))
    expect_identical(sm_trace(map, "draw")$id, c("draw", "label", "check"))
    expect_identical(eval(parse(text = format(sm_code(map))))$x$data, map$x$data)
  })

  it("gives the column back in sm_tables(), with no row for it in links", {
    map <- stage_map(followed())
    expect_identical(sm_tables(map)$cards$after, c(NA, "draw", "label"))
    expect_null(sm_tables(map)$links)
    both <- add_links(map, data.frame(from = "check", to = "draw"))
    expect_identical(sm_tables(both)$links, data.frame(from = "check", to = "draw"))
  })

  it("writes code that builds the same map, lit and picked arrows too", {
    map <- stage_map(followed()) |>
      add_links(data.frame(from = "check", to = "draw")) |>
      sm_select(link = "3") |>
      sm_highlight(c("label", "check"), links = "3")
    code <- format(sm_code(map))
    expect_match(paste(code, collapse = "\n"), "after = c(NA, \"draw\", \"label\")", fixed = TRUE)
    again <- eval(parse(text = code))
    expect_identical(again$x$data, map$x$data)
  })

  it("lights and picks an arrow by its row number, after the rows of add_links()", {
    map <- stage_map(followed())
    lit <- sm_highlight(map, c("draw", "label"), links = "1")
    expect_identical(data_of(lit)$options$highlight$links, list("1"))
    expect_error(sm_highlight(map, c("draw", "check"), links = "2"), class = "stagemap_error_data")
    expect_error(sm_select(map, link = "3"), class = "stagemap_error_id")
  })

  it("is not stored as links by a verb that draws the map again", {
    map <- stage_map(followed()) |> sm_select("draw")
    expect_null(sm_tables(map)$links)
    expect_identical(data_of(add_links(map, data.frame(from = "check", to = "draw")))$links[[1]]$from, "check")
  })
})
