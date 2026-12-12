# A kitchen with a gap of each kind: bread no link joins, a dish plated before its sauce is ready, a garnish that
# leads nowhere before the last stage, and two cards that lead back to each other.
kitchen_map <- function() {
  stage_map(
    cards = data.frame(
      id = c("stock", "sauce", "plate", "bread", "herbs", "taste", "adjust"),
      label = c("Stock", "Sauce", "Plate", "Bread", "Herbs", "Taste", "Adjust"),
      stage = c("prep", "cook", "serve", "cook", "cook", "prep", "prep"),
      lane = "line",
      status = c("done", "active", "done", "done", NA, "skipped", "done")
    ),
    stages = data.frame(id = c("prep", "cook", "serve"), label = c("Prep", "Cook", "Serve"))
  ) |>
    add_links(
      data.frame(
        from = c("stock", "sauce", "stock", "taste", "adjust"),
        to = c("sauce", "plate", "herbs", "adjust", "taste")
      )
    )
}

describe("sm_check()", {
  it("lists each card that fails a check, in the order of the checks and then of the cards", {
    found <- sm_check(kitchen_map())
    expect_identical(names(found), c("check", "id", "label", "stage", "lane", "about"))
    expect_identical(found$check, c("unlinked", "dead_end", "loop", "loop", "done_before_input"))
    expect_identical(found$id, c("bread", "herbs", "taste", "adjust", "plate"))
    expect_identical(found$about[[3]], "On a loop with \"adjust\".")
    expect_identical(found$about[[5]], "Done, while its input \"sauce\" is \"active\".")
    expect_identical(rownames(found), as.character(seq_len(5L)))
  })

  it("runs only the checks asked for", {
    expect_identical(sm_check(kitchen_map(), checks = "loop")$id, c("taste", "adjust"))
    expect_identical(sm_check(kitchen_map(), checks = c("dead_end", "unlinked"))$check, c("dead_end", "unlinked"))
  })

  it("calls a link from a card to itself a loop, and names every card of a longer loop", {
    map <- stage_map(data.frame(id = c("a", "b", "c", "d"), label = "X", stage = "s", lane = "l")) |>
      add_links(data.frame(from = c("a", "b", "c", "d"), to = c("a", "c", "d", "b")))
    found <- sm_check(map, checks = "loop")
    expect_identical(found$id, c("a", "b", "c", "d"))
    expect_identical(found$about[[1]], "A link leads from this card back to itself.")
    expect_identical(found$about[[2]], "On a loop with \"c\", \"d\".")
  })

  it("counts a card in the last stage as an end, not a dead end, and an input done or skipped as ready", {
    map <- stage_map(
      data.frame(id = c("a", "b", "c"), label = "X", stage = c("s1", "s2", "s2"), lane = "l"),
      stages = data.frame(id = c("s1", "s2"), label = c("One", "Two"))
    ) |>
      add_links(data.frame(from = c("a", "a"), to = c("b", "c")))
    expect_identical(nrow(sm_check(map)), 0L)
    ready <- stage_map(
      data.frame(id = c("a", "b", "c"), label = "X", stage = "s", lane = "l", status = c("skipped", "done", "done"))
    ) |>
      add_links(data.frame(from = c("a", "b"), to = c("b", "c")))
    expect_identical(nrow(sm_check(ready, checks = "done_before_input")), 0L)
  })

  it("names every input that is not ready, and never a card of a status of its own", {
    map <- stage_map(
      data.frame(
        id = c("a", "b", "c", "d"),
        label = "X",
        stage = "s",
        lane = "l",
        status = c("waiting", "held", "done", "held")
      ),
      statuses = data.frame(id = "held", label = "Held")
    ) |>
      add_links(data.frame(from = c("a", "b", "c"), to = c("c", "c", "d")))
    found <- sm_check(map, checks = "done_before_input")
    expect_identical(found$id, "c")
    expect_identical(found$about, "Done, while its input \"a\" is \"waiting\" and \"b\" is \"held\".")
  })

  it("gives zero rows of the same columns when nothing is found, and for a map with no links", {
    map <- stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"))
    expect_identical(sm_check(map, checks = "loop"), sm_check(kitchen_map())[0, ], ignore_attr = TRUE)
    expect_identical(sm_check(map)$check, "unlinked")
  })

  it("checks one variant", {
    map <- kitchen_map() |>
      add_variants(data.frame(id = c("lunch", "dinner"), label = c("Lunch", "Dinner")))
    data <- sm_widget_data(map)
    expect_identical(sm_check(map, variant = "lunch")$id, sm_check(kitchen_map())$id)
    expect_true(is.data.frame(data$variants))
  })

  it("checks its arguments", {
    expect_error(sm_check(list()), class = "stagemap_error_widget")
    expect_error(sm_check(kitchen_map(), checks = "spelling"), "checks")
    expect_error(sm_check(kitchen_map(), checks = character()), "checks")
    expect_error(sm_check(kitchen_map(), checks = NA_character_), "checks")
    expect_error(sm_check(kitchen_map(), "loop"), class = "stagemap_error_dots")
    expect_error(sm_check(kitchen_map(), variant = "lunch"), class = "stagemap_error_id")
  })
})

# A course whose short version drops the lab and its homework.
course_map <- function() {
  stage_map(
    cards = data.frame(
      id = c("intro", "lab", "homework", "exam", "reading"),
      label = c("Introduction", "Lab", "Homework", "Exam", "Reading"),
      stage = c("week-1", "week-2", "week-2", "week-3", "week-2"),
      lane = "class",
      variants = c(NA, "full", "full", NA, "short")
    )
  ) |>
    add_links(
      data.frame(
        id = c(NA, "lab-exam", NA, NA),
        from = c("intro", "lab", "intro", "reading"),
        to = c("lab", "exam", "exam", "exam"),
        kind = c(NA, "leads", NA, NA)
      ),
      kinds = data.frame(id = "leads", label = "Leads to")
    ) |>
    add_variants(data.frame(id = c("full", "short"), label = c("Full course", "Short course")))
}

describe("sm_compare()", {
  it("lists the cards and links one variant adds to the other, and those it removes", {
    out <- sm_compare(course_map(), "full", "short")
    expect_identical(names(out), c("cards", "links"))
    expect_identical(out$cards$id, c("lab", "homework", "reading"))
    expect_identical(out$cards$change, c("removed", "removed", "added"))
    expect_identical(names(out$cards), c("id", "label", "stage", "lane", "change"))
    expect_identical(out$links$id, c("1", "lab-exam", "4"))
    expect_identical(out$links$from, c("intro", "lab", "reading"))
    expect_identical(out$links$kind, c(NA, "leads", NA))
    expect_identical(out$links$change, c("removed", "removed", "added"))
  })

  it("gives zero rows for a variant compared with itself", {
    out <- sm_compare(course_map(), "full", "full")
    expect_identical(nrow(out$cards), 0L)
    expect_identical(nrow(out$links), 0L)
    expect_identical(names(out$links), c("id", "from", "to", "kind", "change"))
  })

  it("works on a map without links or kinds", {
    map <- stage_map(data.frame(id = c("a", "b"), label = "X", stage = "s", lane = "l", variants = c("v", "w"))) |>
      add_variants(data.frame(id = c("v", "w"), label = c("V", "W")))
    out <- sm_compare(map, "v", "w")
    expect_identical(out$cards$change, c("removed", "added"))
    expect_identical(nrow(out$links), 0L)
    expect_identical(out$links$kind, character())
  })

  it("checks its arguments", {
    expect_error(sm_compare(course_map(), "full"), "to.*is missing", class = "stagemap_error_arg")
    expect_error(sm_compare(course_map()), "from.*is missing", class = "stagemap_error_arg")
    expect_error(sm_compare(course_map(), "full", "night"), "to", class = "stagemap_error_id")
    expect_error(sm_compare(course_map(), "day", "full"), "from", class = "stagemap_error_id")
    expect_error(sm_compare(course_map(), "", "full"), "from")
    expect_error(sm_compare(kitchen_map(), "a", "b"), class = "stagemap_error_id")
    expect_error(sm_compare(list(), "a", "b"), class = "stagemap_error_widget")
  })
})

describe("summary() of a map", {
  it("counts the rows of each table, the cards of each status and the cards each check names", {
    out <- summary(kitchen_map())
    expect_s3_class(out, "stagemap_summary")
    expect_identical(names(out), c("tables", "statuses", "checks"))
    expect_identical(out$tables[["cards"]], 7L)
    expect_identical(out$tables[["links"]], 5L)
    expect_identical(out$tables[["zones"]], 0L)
    expect_identical(out$statuses, c(done = 4L, active = 1L, skipped = 1L, "(none)" = 1L))
    expect_identical(out$checks, c(unlinked = 1L, dead_end = 1L, loop = 2L, done_before_input = 1L))
  })

  it("counts every card as having no status on a map without a status column", {
    map <- stage_map(data.frame(id = c("a", "b"), label = "X", stage = "s", lane = "l"))
    expect_identical(summary(map)$statuses, c("(none)" = 2L))
  })

  it("prints the tables it has, the statuses and the checks", {
    out <- summary(kitchen_map())
    lines <- format(out)
    expect_identical(lines[[1]], "<stagemap_summary>")
    expect_match(lines[[2]], "cards 7, stages 3, lanes 1, links 5", fixed = TRUE)
    expect_no_match(lines[[2]], "zones", fixed = TRUE)
    expect_match(lines[[4]], "loop 2", fixed = TRUE)
    expect_output(expect_identical(print(out), out), "stagemap_summary")
  })

  it("checks its arguments", {
    expect_error(summary.stagemap_widget(list()), class = "stagemap_error_widget")
    expect_error(summary(kitchen_map(), "x"), class = "stagemap_error_dots")
    expect_error(format.stagemap_summary(list()), "x")
    expect_error(print.stagemap_summary(list()), "x")
  })
})

describe("the checks in the variant the reader sees first, and done", {
  two_ways <- function(variant = NULL) {
    map <- stage_map(data.frame(id = c("a", "b"), label = "X", stage = c("s1", "s2"), lane = "l")) |>
      add_links(data.frame(from = c("a", "b"), to = c("b", "a"), variants = c("A", "B"))) |>
      add_variants(data.frame(id = c("A", "B"), label = c("A", "B")))
    if (is.null(variant)) map else sm_variant(map, variant)
  }

  it("sees no loop where each variant has one way only", {
    expect_identical(nrow(sm_check(two_ways(), checks = "loop")), 0L)
    expect_identical(nrow(sm_check(two_ways("B"), checks = "loop")), 0L)
    expect_identical(sm_check(two_ways(), checks = "dead_end")$id, character())
  })

  it("takes the statuses that count as finished from done, and says when the check cannot run", {
    map <- stage_map(
      data.frame(id = c("a", "b"), label = "X", stage = "s", lane = "l", status = c("held", "shipped")),
      statuses = data.frame(id = c("held", "shipped"), label = c("Held", "Shipped"))
    ) |>
      add_links(data.frame(from = "a", to = "b"))
    expect_message(out <- sm_check(map, checks = "done_before_input"), class = "stagemap_message_check_not_run")
    expect_identical(nrow(out), 0L)
    expect_identical(attr(out, "not_run"), "done_before_input")
    found <- sm_check(map, checks = "done_before_input", done = "shipped")
    expect_identical(found$id, "b")
    expect_identical(attr(found, "not_run"), character())
    expect_identical(summary(map)$checks[["done_before_input"]], NA_integer_)
    expect_match(format(summary(map))[[4]], "done_before_input not run", fixed = TRUE)
    expect_error(sm_check(map, done = "ghost"), "ghost", class = "stagemap_error_id")
    expect_error(sm_check(map, done = NA), "done")
  })

  it("counts the last stage with cards in the variant, not the last stage of the map, for a dead end", {
    map <- stage_map(
      data.frame(id = c("a", "b"), label = "X", stage = c("s1", "s2"), lane = "l"),
      stages = data.frame(id = c("s1", "s2", "s3"), label = c("One", "Two", "Three"))
    ) |>
      add_links(data.frame(from = "a", to = "b"))
    expect_identical(nrow(sm_check(map, checks = "dead_end")), 0L)
  })

  it("keeps its column types on a map with no cards in the variant and on one with no links", {
    empty <- sm_check(stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l")), checks = "loop")
    expect_identical(
      vapply(empty, class, ""),
      c(
        check = "character",
        id = "character",
        label = "character",
        stage = "character",
        lane = "character",
        about = "character"
      )
    )
    none <- stage_map(data.frame(id = c("a", "b"), label = "X", stage = "s", lane = "l", variants = c("v", "v"))) |>
      add_variants(data.frame(id = c("v", "w"), label = c("V", "W")))
    out <- sm_check(none, variant = "w")
    expect_identical(nrow(out), 0L)
    expect_identical(vapply(out, class, "")[["about"]], "character")
    same <- sm_compare(none, "v", "v")
    expect_identical(class(same$cards$change), "character")
    expect_identical(class(same$links$change), "character")
  })
})

describe("summary() on an empty map and its statuses' order", {
  it("says none for tables it has not got, and lists the statuses table's own first", {
    map <- stage_map(
      data.frame(id = c("a", "b", "c"), label = "X", stage = "s", lane = "l", status = c("done", "held", NA)),
      statuses = data.frame(id = "held", label = "Held")
    )
    expect_identical(names(summary(map)$statuses), c("held", "done", "(none)"))
    out <- summary(map)
    out$tables[] <- 0L
    expect_match(format(out)[[2]], "tables: none", fixed = TRUE)
  })

  it("names object in its errors", {
    expect_error(summary.stagemap_widget(list()), "object", class = "stagemap_error_widget")
  })
})

describe("the checks and summary() of a relay map, which has no lanes", {
  # A bakery: the shop's loaf is done before the oven has finished it
  cards <- data.frame(
    id = c("mix", "oven", "shop"),
    label = c("Mixer", "Oven", "Shop"),
    stage = c("a", "b", "c"),
    status = c("done", "active", "done")
  )
  bakery <- relay_map(cards) |>
    add_links(data.frame(from = c("mix", "oven"), to = c("oven", "shop"), item = "dough")) |>
    add_items(data.frame(id = "dough", label = "Dough"))

  it("check and count the cards with an NA lane", {
    found <- sm_check(bakery, checks = "done_before_input")
    expect_identical(found$id, "shop")
    expect_identical(found$lane, NA_character_)
    counted <- summary(bakery)$tables
    expect_identical(counted[c("lanes", "items", "stays")], c(lanes = 0L, items = 1L, stays = 0L))
  })
})
