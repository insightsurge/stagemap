# A map with moments, changes and variants, and a highlight.
story_map <- function() {
  stage_map(
    data.frame(
      id = c("a", "b"),
      label = c("Draft", "Review"),
      stage = c("w", "c"),
      lane = "docs",
      status = "active",
      variants = c("full", "full, docs")
    )
  ) |>
    add_links(data.frame(id = "ab", from = "a", to = "b")) |>
    add_moments(
      data.frame(id = c("one", "two"), label = c("Start", "Move on")),
      changes = data.frame(moment = "two", card = "a", status = "done", stage = "c"),
      intro = "How it went"
    ) |>
    add_variants(data.frame(id = c("full", "docs"), label = c("Full", "Docs"))) |>
    sm_variant("full") |>
    sm_highlight(c("a", "b"), links = "ab")
}

describe("sm_code()", {
  it("writes code that builds the same map again", {
    expect_code_rebuilds(slim())
    expect_code_rebuilds(small())
    expect_code_rebuilds(full_map())
    expect_code_rebuilds(story_map())
  })

  it("writes flow, focus_column, density and full_screen when they are not the defaults", {
    # Given a map with each of them, and a focus_column column on the cards and the links
    map <- stage_map(
      data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", owner = c("Ann", "Bo")),
      focus_column = "owner",
      options = map_options(flow = "on", density = "compact", full_screen = TRUE)
    ) |>
      add_links(data.frame(from = "a", to = "b", owner = "Ann"))
    # Then the code builds the same map again, and says each
    expect_code_rebuilds(map)
    code <- paste(sm_code(map), collapse = "\n")
    for (words in c("flow = \"on\"", "focus_column = \"owner\"", "density = \"compact\"", "full_screen = TRUE")) {
      expect_match(code, words, fixed = TRUE)
    }
    # And a map at the defaults says none of them
    expect_false(any(grepl("flow|focus_column|density|full_screen", sm_code(slim()))))
  })

  it("writes orientation only when it is not the default", {
    map <- slim(orientation = "portrait")
    expect_code_rebuilds(map)
    expect_match(paste(sm_code(map), collapse = "\n"), "orientation = \"portrait\"", fixed = TRUE)
    expect_false(any(grepl("orientation", sm_code(slim(orientation = "landscape")))))
  })

  it("keeps a focus_column column that holds only NA, in the cards and the links, so the code runs", {
    for (empty in list(NA, NA_character_, NA_real_)) {
      map <- stage_map(
        data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", owner = empty),
        focus_column = "owner"
      ) |>
        add_links(data.frame(from = "a", to = "b", owner = empty))
      code <- expect_code_rebuilds(map)
      expect_identical(sum(grepl("owner = NA", code, fixed = TRUE)), 2L)
    }
  })

  it("writes a column name that holds a bidirectional control as a string, so the code parses", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", extra = "x")
    names(cards)[5] <- "bidi\u202ename"
    map <- stage_map(cards, focus_column = "bidi\u202ename")
    code <- expect_code_rebuilds(map)
    expect_false(any(grepl("\u202e", code, fixed = TRUE)))
    expect_identical(code_has_bidi(c("a", "b\u2066")), c(FALSE, TRUE))
    expect_error(code_has_bidi(1), "x")
  })

  it("checks the arguments of the table writer", {
    expect_error(code_map_frame("tables", "cards", NULL), "tables")
    expect_error(code_map_frame(list(), "", NULL), "name")
    expect_error(code_map_frame(list(), "cards", 1), "focus_column")
    expect_error(code_frame(data.frame(), keep = 1), "keep")
  })

  it("writes the sizes and folds of stages and lanes, and a kind's colour from a card", {
    # Given a map with the columns that size and fold, and a kind coloured from its start card
    map <- stage_map(
      data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l"),
      data.frame(id = "s", label = "S", width = 180, folded = TRUE),
      data.frame(id = "l", label = "L", height = 220, folded = FALSE)
    ) |>
      add_links(
        data.frame(from = "a", to = "b", kind = "k"),
        kinds = data.frame(id = "k", label = "K", colour_from = "from")
      )
    # Then the code builds the same map again, with the numbers as numbers
    expect_code_rebuilds(map)
    expect_match(paste(sm_code(map), collapse = "\n"), "width = 180", fixed = TRUE)
  })

  it("rebuilds a map whose layers were added in another order, up to the order of the JSON keys", {
    # Given zones before links, and the highlight before the moments
    map <- stage_map(
      data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", zone = "z")
    ) |>
      add_zones(data.frame(id = "z", label = "Z")) |>
      add_links(data.frame(from = "a", to = "b")) |>
      sm_highlight("a") |>
      add_moments(data.frame(id = "one", label = "One"), intro = "Before")
    # Then the code writes the canonical order, so only the order of the keys differs
    code <- expect_code_rebuilds(map, exact = FALSE)
    expect_lt(grep("add_links", code, fixed = TRUE), grep("add_zones", code, fixed = TRUE))
    expect_lt(grep("add_moments", code, fixed = TRUE), grep("sm_highlight", code, fixed = TRUE))
    expect_false(identical(run_code(code)$x$data, map$x$data))
  })

  it("starts with library(stagemap), a blank line, the tables, a blank line and the pipeline", {
    code <- unclass(sm_code(full_map()))
    expect_identical(code[1:2], c("library(stagemap)", ""))
    expect_match(code[3], "^cards <- data.frame\\($")
    blank <- which(code == "")
    expect_length(blank, 2L)
    expect_match(code[blank[2] + 1L], "^stage_map\\(")
    expect_true(all(nchar(code) <= 80L))
  })

  it("writes the pipeline after one blank line when every table is written in place", {
    code <- unclass(sm_code(stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"))))
    expect_identical(
      code,
      c(
        "library(stagemap)",
        "",
        "stage_map(data.frame(id = \"a\", label = \"A\", stage = \"s\", lane = \"l\"))"
      )
    )
  })

  it("puts a table in a variable when the call that takes it does not fit on one line with it", {
    # The stages fit on one line, but stage_map() with them does not, so they become a variable too.
    map <- stage_map(
      data.frame(id = c("draft", "review"), label = c("Draft", "Review"), stage = c("write", "check"), lane = "docs"),
      data.frame(id = c("write", "check"), label = c("Write", "Check")),
      title = "A small piece of work"
    ) |>
      add_links(data.frame(from = "draft", to = "review"))
    expect_identical(
      unclass(sm_code(map)),
      c(
        "library(stagemap)",
        "",
        "cards <- data.frame(",
        "  id = c(\"draft\", \"review\"),",
        "  label = c(\"Draft\", \"Review\"),",
        "  stage = c(\"write\", \"check\"),",
        "  lane = \"docs\"",
        ")",
        "stages <- data.frame(id = c(\"write\", \"check\"), label = c(\"Write\", \"Check\"))",
        "",
        "stage_map(cards, stages, title = \"A small piece of work\") |>",
        "  add_links(data.frame(from = \"draft\", to = \"review\"))"
      )
    )
  })

  it("leaves out arguments equal to their defaults and stages or lanes taken from the cards", {
    map <- stage_map(
      data.frame(id = "a", label = "A", stage = "s", lane = "l"),
      data.frame(id = "s", label = "s"),
      data.frame(id = "l", label = "l"),
      layout = "grid",
      options = map_options(cell_columns = 1L, motion = "on")
    )
    code <- paste(sm_code(map), collapse = "\n")
    expect_no_match(code, "stages|lanes|layout|cell_columns|motion|map_options")
  })

  it("writes lanes by name when the stages are left out", {
    map <- stage_map(
      data.frame(id = "a", label = "A", stage = "s", lane = "l"),
      lanes = data.frame(id = "l", label = "L")
    )
    expect_match(paste(sm_code(map), collapse = "\n"), "lanes = ", fixed = TRUE)
    expect_code_rebuilds(map)
  })

  it("writes statuses given as a table, and as words", {
    rows <- slim(
      cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "blocked"),
      statuses = data.frame(id = "blocked", label = "Blocked")
    )
    expect_match(paste(sm_code(rows), collapse = "\n"), "statuses = statuses", fixed = TRUE)
    expect_code_rebuilds(rows)
    words <- slim(statuses = c(done = "Pass", failed = "Not passed"))
    expect_match(
      paste(sm_code(words), collapse = "\n"),
      "c(done = \"Pass\", failed = \"Not passed\")",
      fixed = TRUE
    )
    expect_code_rebuilds(words)
  })

  it("rebuilds panels = FALSE and both values of player", {
    expect_code_rebuilds(slim(panels = FALSE))
    expect_code_rebuilds(slim(player = TRUE))
    expect_code_rebuilds(slim(player = FALSE) |> add_moments(data.frame(id = "one", label = "One")))
  })

  it("leaves out a column that holds only NA, which the map reads as left out", {
    map <- slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", subtitle = NA_character_))
    expect_no_match(paste(sm_code(map), collapse = "\n"), "subtitle")
    expect_code_rebuilds(map, exact = FALSE)
  })

  it("rebuilds tables with columns named like the arguments of data.frame()", {
    for (name in c("row.names", "check.rows", "check.names", "fix.empty.names", "stringsAsFactors")) {
      cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", extra = c("x", "y"))
      names(cards)[5] <- name
      code <- expect_code_rebuilds(stage_map(cards))
      expect_match(paste(code, collapse = "\n"), "stats::setNames(", fixed = TRUE)
    }
    # The check.names column beside one that needs backticks.
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", flag = TRUE, extra = 1)
    names(cards)[5:6] <- c("check.names", "my col")
    expect_code_rebuilds(stage_map(cards))
  })

  it("rebuilds I(), date-time, difftime and list columns, keeping a long I() column to 80 characters", {
    cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l")
    cards$note <- I(c(strrep("word ", 12), strrep("other ", 12)))
    cards$when <- as.POSIXct(c(1.5e9 + 1 / 3, 1.6e9), origin = "1970-01-01", tz = "UTC")
    cards$took <- as.difftime(c(1.5, 2), units = "hours")
    cards$about <- I(list(list(third = 1 / 3), NULL))
    cards$dated <- structure(as.Date(c("2026-01-01", "2026-01-02")), class = c("day", "Date"))
    code <- expect_code_rebuilds(stage_map(cards))
    expect_true(all(nchar(code) <= 80L))
    expect_identical(sm_tables(run_code(code))$cards$about[[1]]$third, 1 / 3)
  })

  it("rebuilds a factor with NA as a level", {
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l")
    cards$cohort <- factor(c("x", NA), levels = c("x", NA), exclude = NULL)
    code <- expect_code_rebuilds(stage_map(cards))
    expect_match(paste(code, collapse = "\n"), "exclude = NULL", fixed = TRUE)
  })

  it("prints the lines and returns the code invisibly", {
    code <- sm_code(slim())
    expect_output(out <- withVisible(print(code)), "library(stagemap)", fixed = TRUE)
    expect_false(out$visible)
    expect_identical(out$value, code)
    expect_identical(format(code), unclass(code))
  })

  it("refuses anything that is not a stage map widget", {
    expect_error(sm_code(list()), "must be a widget", class = "stagemap_error_widget")
  })
})

describe("code_map()", {
  it("writes the code of parts that do not build a map", {
    # No cards, and a change without its moment: the code is still written, and parses.
    parts <- list(
      tables = list(moments = data.frame(id = "one", label = "One"), changes = data.frame(moment = "two", card = "x")),
      args = list(layout = "grid")
    )
    code <- code_map(parts)
    expect_silent(parse(text = code))
    expect_identical(code[5], "stage_map(data.frame()) |>")
    expect_match(code[6], "add_moments(data.frame(id = \"one\", label = \"One\"), changes = changes)", fixed = TRUE)
  })

  it("leaves out kinds without links, changes and intro without moments, and an empty highlight", {
    parts <- list(
      tables = list(cards = data.frame(id = "a"), kinds = data.frame(id = "k"), changes = data.frame(moment = "s")),
      args = list(intro = "Before", highlight = list(ids = character(), links = NULL))
    )
    code <- paste(code_map(parts), collapse = "\n")
    expect_no_match(code, "kinds|changes|intro|highlight")
  })

  it("checks its arguments", {
    expect_error(code_map("x"), "parts")
    expect_error(code_map(list(tables = list(1), args = list())), "tables")
    expect_error(code_map(list(tables = list(), args = 1)), "args")
    expect_error(code_map_given(1, stage_map), "args")
    expect_error(code_map_given(list(), "f"), "fn")
    expect_error(code_map_table_args("x"), "call")
    expect_error(code_map_node("x", list(), character()), "call")
    expect_error(code_map_node(list(), "x", character()), "tables")
    expect_error(code_map_node(list(), list(), 1), "variables")
  })
})

describe("sm_code() in a C locale", {
  it("writes text with no declared encoding as UTF-8, column names included", {
    # Given a table as a file read in a C locale gives it: UTF-8 bytes with no declared encoding
    bare <- rawToChar(as.raw(c(0x63, 0x61, 0x66, 0xc3, 0xa9)))
    withr::local_locale(c(LC_CTYPE = "C"))
    cards <- data.frame(id = "a", label = bare, stage = "s", lane = "l", extra = bare)
    names(cards)[5] <- bare
    map <- stage_map(cards)
    # When the code is written
    code <- sm_code(map)
    # Then it holds the letters themselves, and builds a map with the same data
    bytes <- charToRaw(paste(unclass(code), collapse = "\n"))
    expect_length(grepRaw(charToRaw(paste0("\"", bare, "\"")), bytes, fixed = TRUE, all = TRUE), 2L)
    expect_length(grepRaw(charToRaw(paste0("`", bare, "`")), bytes, fixed = TRUE), 1L)
    expect_identical(charToRaw(run_code(code)$x$data), charToRaw(map$x$data))
  })
})

describe("sm_code() with class", {
  it("writes class when set and rebuilds the same classes, and leaves it out when NULL", {
    expect_no_match(paste(sm_code(slim()), collapse = "\n"), "class", fixed = TRUE)
    single <- slim(class = "release-map")
    code1 <- expect_code_rebuilds(single)
    expect_match(paste(code1, collapse = "\n"), "class = \"release-map\"", fixed = TRUE)
    expect_identical(run_code(code1)$x$class, "release-map")
    multi <- slim(class = "release-map wide")
    code2 <- expect_code_rebuilds(multi)
    expect_match(paste(code2, collapse = "\n"), "class = c(\"release-map\", \"wide\")", fixed = TRUE)
    expect_identical(run_code(code2)$x$class, c("release-map", "wide"))
  })
})

describe("sm_code() with the start state the verbs set", {
  # Three cards, the first stage folded by its row, one link with an id, a kind, two moments and an item column.
  start <- function() {
    stage_map(
      data.frame(id = c("a", "b", "c"), label = c("A", "B", "C"), stage = c("s", "t", "t"), lane = "l"),
      stages = data.frame(id = c("s", "t"), label = c("S", "T"), folded = c(TRUE, FALSE))
    ) |>
      add_links(data.frame(from = "a", to = "b", id = "ab", kind = "k"), kinds = data.frame(id = "k", label = "K")) |>
      add_moments(data.frame(id = c("one", "two"), label = c("One", "Two")))
  }

  it("writes each verb after the layers and builds the same map", {
    for (map in list(
      sm_moment(start(), "two"),
      sm_fold(start(), stages = "t"),
      sm_fold(start(), lanes = "l"),
      sm_unfold(start(), stages = "s"),
      sm_unfold(start(), stages = TRUE),
      sm_fold(sm_unfold(start(), stages = "s"), stages = "t", lanes = "l"),
      sm_focus(start(), kinds = "k", statuses = "done", values = "A", column = "label"),
      sm_select(start(), c("a", "b"), stage = "t"),
      sm_select(start(), stage = "s"),
      sm_select(start(), link = "ab"),
      sm_select(start(), list(kind = "card", id = "b", ids = c("a", "b"))),
      sm_hide(start(), "c") |> sm_disable("a", "Shut")
    )) {
      expect_code_rebuilds(map)
    }
  })

  it("writes them all together in one pipe, in the order moment, folds, focus, pick", {
    map <- start() |>
      sm_select("a") |>
      sm_focus(statuses = "done") |>
      sm_unfold(stages = TRUE) |>
      sm_moment("one")
    code <- expect_code_rebuilds(map)
    verbs <- regmatches(code, regexpr("sm_[a-z]+", code))
    expect_identical(verbs, c("sm_moment", "sm_unfold", "sm_focus", "sm_select"))
    # The same verbs in another order hold the same data
    other <- start() |> sm_moment("one") |> sm_select("a") |> sm_unfold(stages = TRUE) |> sm_focus(statuses = "done")
    expect_identical(other$x$data, map$x$data)
  })

  it("builds the same map for a variant that sm_variant() set", {
    varied <- start() |>
      add_variants(data.frame(id = c("v", "w"), label = c("V", "W"))) |>
      sm_variant("w") |>
      sm_highlight("a")
    expect_code_rebuilds(varied)
    expect_identical(
      varied$x$data,
      (start() |>
        add_variants(data.frame(id = c("v", "w"), label = c("V", "W"))) |>
        sm_highlight("a") |>
        sm_variant("w"))$x$data
    )
  })
})

describe("sm_code() with whole pick records", {
  linked <- function() {
    stage_map(data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s", "t"), lane = "l")) |>
      add_links(data.frame(id = "ab", from = "a", to = "b"))
  }

  it("builds the same map for a link pick with its two cards, and a card pick with its lead", {
    expect_code_rebuilds(sm_select(linked(), list(kind = "link", ids = c("a", "b"), links = "ab")))
    expect_code_rebuilds(sm_select(linked(), list(kind = "link", id = "ab", links = "ab", stage = "t")))
    expect_code_rebuilds(sm_select(linked(), list(kind = "card", id = "b", ids = c("a", "b"))))
    expect_code_rebuilds(sm_select(linked(), link = "ab", stage = "s"))
  })
})

describe("sm_code() of the maps with a function of their own", {
  cards <- data.frame(
    id = c("a", "b", "c"),
    label = c("A", "B", "C"),
    stage = c("s", "s", "t"),
    lane = c("l", "m", "l"),
    status = c("active", "done", "active")
  )
  days <- data.frame(id = c("s", "t"), label = c("Monday", "Tuesday"), date = c("2026-03-02", "2026-03-03"))
  first_call <- function(map) {
    code <- sm_code(map)
    code[grepl("^[a-z_]+_map\\(", code)][[1]]
  }

  it("writes the function that made the map, which builds the same map", {
    # Given a map from each function
    maps <- list(
      level_map = level_map(cards, into = "c"),
      date_map = date_map(cards, days),
      relay_map = relay_map(cards[c("id", "label", "stage")]) |> add_links(data.frame(from = "a", to = "c")),
      board_map = board_map(cards[c("id", "label", "lane", "status")])
    )
    for (fn in names(maps)) {
      # Then its code starts with that function, without the layout it sets itself
      expect_match(first_call(maps[[fn]]), paste0("^", fn, "\\("))
      expect_no_match(paste(sm_code(maps[[fn]]), collapse = "\n"), "layout =", fixed = TRUE)
      expect_code_rebuilds(maps[[fn]])
      expect_identical(map_maker(run_code(sm_code(maps[[fn]]))), fn)
    }
  })

  it("keeps stage_map() for a map that stage_map() made with a layout", {
    map <- stage_map(cards, layout = "levels", into = "c")
    expect_match(first_call(map), "^stage_map\\(")
    expect_match(paste(sm_code(map), collapse = " "), "layout = \"levels\"", fixed = TRUE)
  })

  it("writes a date map's stages even when they are the ones its cards name", {
    map <- date_map(cards, days)
    expect_match(first_call(map), "^date_map\\(cards, stages")
  })

  it("writes a board's cards without the stage it made, and columns only when they are not its own order", {
    plain <- board_map(cards)
    expect_false(grepl("stage =", paste(sm_code(plain), collapse = " "), fixed = TRUE))
    expect_no_match(first_call(plain), "columns", fixed = TRUE)
    turned <- board_map(cards, columns = c("active", "done"))
    expect_match(first_call(turned), "columns = c(\"active\", \"done\")", fixed = TRUE)
    expect_code_rebuilds(turned)
  })

  it("rebuilds a board on which a moment added later still moves a card to its new status's column", {
    # Given a board and the board its code builds
    map <- board_map(cards[c("id", "label", "lane", "status")])
    rebuilt <- run_code(sm_code(map))
    # When the same moment is added to both
    move <- function(map) {
      add_moments(
        map,
        data.frame(id = "one", label = "One"),
        changes = data.frame(moment = "one", card = "a", status = "done")
      )
    }
    # Then the rebuilt map is a board too, and moves the card as the first does
    expect_identical(map_maker(rebuilt), "board_map")
    expect_identical(sm_widget_data(move(rebuilt)), sm_widget_data(move(map)))
    expect_identical(sm_tables(move(rebuilt))$changes$stage, "done")
  })

  it("writes no columns for board parts that hold no stages", {
    tables <- list(cards = data.frame(id = "a", label = "A", status = "done"))
    expect_null(code_map_board_columns(tables, list(made_by = "board_map")))
  })

  it("checks the arguments of its helpers", {
    expect_error(map_made_by(list(), "board_map"), "stagemap_widget")
    expect_error(map_made_by(slim(), "pie_map"), "pie_map")
    expect_error(map_maker("map"), "stagemap_widget")
    expect_error(code_map_board_columns(list(cards = 1), list()), "tables")
    expect_error(code_map_tables(list(cards = data.frame()), "a"), "args")
  })
})
