describe("sm_tables()", {
  it("gives back the tables the map holds, in their order, with every column", {
    # Given a map with every layer
    map <- full_map() |>
      add_moments(
        data.frame(id = "one", label = "One"),
        changes = data.frame(moment = "one", card = "a", status = "done")
      ) |>
      add_variants(data.frame(id = "v", label = "V"))
    # When
    tables <- sm_tables(map)
    # Then
    expect_identical(
      names(tables),
      c("cards", "stages", "lanes", "links", "kinds", "zones", "moments", "changes", "variants")
    )
    expect_identical(tables$cards$owner, c("Ann", "Bo", "Cy", "Di"))
    expect_identical(tables$zones, data.frame(id = "sign", label = "Needs sign-off", text = "Two people read it."))
  })

  it("gives the stages and lanes taken from the cards when none were given", {
    map <- stage_map(data.frame(id = "a", label = "A", stage = factor("s", levels = c("t", "s")), lane = "l"))
    tables <- sm_tables(map)
    expect_identical(tables$stages, data.frame(id = c("t", "s"), label = c("t", "s")))
    expect_identical(tables$lanes, data.frame(id = "l", label = "l"))
  })

  it("holds statuses only when they were given as a data frame", {
    rows <- data.frame(id = "blocked", label = "Blocked")
    expect_identical(sm_tables(slim(statuses = rows))$statuses, rows)
    expect_null(sm_tables(slim(statuses = c(done = "Pass")))$statuses)
  })

  it("refuses anything that is not a stage map widget", {
    expect_error(sm_tables("map"), "must be a widget", class = "stagemap_error_widget")
    expect_error(sm_tables(NULL), class = "stagemap_error_widget")
  })
})

describe("map_parts()", {
  it("gives back each argument of stage_map() set to a value that is not its default", {
    given <- list(
      title = "T",
      subtitle = "S",
      alt = "A map",
      orientation = "landscape",
      statuses = c(done = "Pass"),
      motion = "off",
      legend = FALSE,
      summary = TRUE,
      cell_columns = 3,
      card_order = "data",
      tone_labels = c(blue = "North"),
      tone_labels_at = "key",
      bundle_links = "trunk",
      flow = "on",
      focus_column = "label",
      density = "compact",
      full_screen = TRUE,
      outside_click = "keep",
      player = TRUE,
      panels = FALSE,
      routing = "fast",
      theme = map_theme(accent = "#006400"),
      class = "release-map",
      width = "50%",
      height = 300,
      element_id = "m"
    )
    map <- do.call(slim, given)
    args <- map_parts(map)$args
    expect_identical(args[names(given)], given)
    # `layout` and `into` on their own map: most switches above are the grid's alone.
    levels <- map_parts(slim(layout = "levels", into = "a"))$args
    expect_identical(levels[c("layout", "into")], list(layout = "levels", into = "a"))
    # Every argument and switch is given above but column_names, which is not kept, and options, which comes back as
    # its switches: a new argument joins the list.
    expect_identical(
      setdiff(names(formals(stage_map)), c(names(given), "cards", "stages", "lanes", "...")),
      c("column_names", "layout", "into", "options")
    )
    # The relay's own switches come back from a relay.
    relay_given <- list(layout = "relay", item_rows = TRUE, item_rows_max = 3, item_bands = TRUE)
    cards <- data.frame(id = "a", label = "A", stage = "s")
    relay <- map_parts(do.call(
      stage_map,
      c(
        list(cards),
        relay_given[1L],
        list(
          options = do.call(
            map_options,
            relay_given[-1L]
          )
        )
      )
    ))$args
    expect_identical(relay[names(relay_given)], relay_given)
    expect_identical(setdiff(names(map_option_defaults), c(names(given), names(relay_given))), character())
    expect_null(args$column_names)
    expect_identical(
      names(args),
      c(
        setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "...", "options")),
        names(map_option_defaults),
        "intro",
        "highlight",
        "selected",
        "focus",
        "folded",
        "moment",
        "variant",
        "made_by"
      )
    )
  })

  it("gives the defaults of a plain map, and NULL for the arguments left out", {
    args <- map_parts(slim())$args
    expect_identical(args$layout, "grid")
    expect_identical(args$orientation, "landscape")
    expect_identical(args$cell_columns, 1)
    expect_true(args$panels)
    expect_null(args$title)
    expect_identical(args$player, "auto")
    expect_null(args$class)
    expect_null(args$statuses)
    expect_null(args$intro)
    expect_null(args$highlight)
    expect_identical(map_parts(slim(cell_columns = "auto"))$args$cell_columns, "auto")
  })

  it("gives an orientation of portrait back", {
    expect_identical(map_parts(slim(orientation = "portrait"))$args$orientation, "portrait")
  })

  it("gives player FALSE back, and keeps the player hidden after moments", {
    map <- slim(player = FALSE) |> add_moments(data.frame(id = "one", label = "One"))
    expect_false(map_parts(map)$args$player)
  })

  it("gives the intro of the moments and the highlight", {
    map <- small() |>
      add_links(data.frame(id = "ab", from = "a", to = "b")) |>
      add_moments(data.frame(id = "one", label = "One"), intro = "Before") |>
      sm_highlight(c("a", "b"), links = "ab")
    args <- map_parts(map)$args
    expect_identical(args$intro, "Before")
    expect_identical(args$highlight, list(ids = c("a", "b"), links = "ab"))
  })

  it("refuses a hosted option that no argument gives, naming it", {
    map <- slim()
    map$stagemap$data$options$hosted <- c("details", "moments")
    expect_error(map_parts(map), "details", class = "stagemap_error_widget")
    map$stagemap$data$options$hosted <- c("moments", "menu")
    expect_error(map_parts(map), "menu", class = "stagemap_error_widget")
    # A player kept on with "moments" hosted.
    on <- slim(player = TRUE)
    on$stagemap$data$options$hosted <- "moments"
    expect_error(map_parts(on), class = "stagemap_error_widget")
  })

  it("checks its arguments", {
    expect_error(map_parts(slim(), call = "x"), "call")
    expect_error(map_check_hosted(1, TRUE, NULL, FALSE, globalenv()), "hosted")
    expect_error(map_check_hosted("moments", NA, NULL, FALSE, globalenv()), "panels")
    expect_error(map_check_hosted("moments", TRUE, "yes", FALSE, globalenv()), "player")
    expect_error(map_check_hosted("moments", TRUE, NULL, NA, globalenv()), "has_moments")
    expect_error(map_check_hosted("moments", TRUE, NULL, FALSE, "x"), "call")
  })
})
