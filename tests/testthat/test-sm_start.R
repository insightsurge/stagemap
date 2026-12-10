# The state verbs on a stage_map() widget: what each sets for the first draw, and what each refuses.

# A small map: three cards in two stages, the first stage folded by its own row, and one link with an id.
start_map <- function() {
  stage_map(
    data.frame(id = c("a", "b", "c"), label = c("A", "B", "C"), stage = c("s", "t", "t"), lane = "l"),
    stages = data.frame(id = c("s", "t"), label = c("S", "T"), folded = c(TRUE, FALSE))
  ) |>
    add_links(data.frame(from = "a", to = "b", id = "ab", kind = "k"), kinds = data.frame(id = "k", label = "K"))
}

start_options <- function(map) jsonlite::fromJSON(unclass(map$x$data), simplifyVector = FALSE)$options

describe("sm_select() on a widget", {
  it("sets the pick of the first draw: cards with a stage beside them, a stage alone or a link", {
    expect_identical(
      start_options(sm_select(start_map(), c("a", "b"), stage = "t"))$selected,
      list(kind = "card", ids = list("a", "b"), stage = "t")
    )
    expect_identical(start_options(sm_select(start_map(), stage = "s"))$selected, list(kind = "stage", stage = "s"))
    expect_identical(
      start_options(sm_select(start_map(), link = "ab"))$selected,
      list(kind = "link", links = list("ab"))
    )
  })

  it("takes a pick record, and lets go with NULL", {
    record <- list(kind = "card", id = "b", ids = c("a", "b"), items = character(), links = character(), stage = NULL)
    expect_identical(start_options(sm_select(start_map(), record))$selected$ids, list("a", "b"))
    picked <- sm_select(start_map(), "a")
    expect_null(start_options(sm_select(picked, NULL))$selected)
  })

  it("refuses an id the map has not got, ids with a link, and a record with stage or link", {
    expect_error(sm_select(start_map(), "z"), "Unknown card", class = "stagemap_error_id")
    expect_error(sm_select(start_map(), stage = "z"), "Unknown stage in `stage`", class = "stagemap_error_id")
    expect_error(sm_select(start_map(), link = "1"), "Unknown link", class = "stagemap_error_id")
    expect_error(sm_select(start_map(), "a", link = "ab"), "not both", class = "stagemap_error_data")
    expect_error(sm_select(start_map(), list(kind = "card", ids = "a"), stage = "s"), class = "stagemap_error_data")
    expect_error(sm_select(start_map()), "`ids` is needed", class = "stagemap_error_data")
    expect_error(sm_select(start_map(), "a", stage = c("s", "t")), "stage")
  })
})

describe("sm_focus() on a widget", {
  it("sets the focus of the first draw, and lets go with no arguments", {
    focused <- sm_focus(start_map(), kinds = "k", statuses = "done")
    expect_identical(start_options(focused)$focus, list(kinds = list("k"), statuses = list("done")))
    expect_null(start_options(sm_focus(focused))$focus)
  })

  it("refuses a kind or status the map has not got", {
    expect_error(sm_focus(start_map(), kinds = "z"), "Unknown kind", class = "stagemap_error_id")
    expect_error(sm_focus(start_map(), statuses = "z"), "Unknown status in", class = "stagemap_error_id")
  })
})

describe("sm_fold() and sm_unfold() on a widget", {
  it("starts from the rows' own folds, adds and takes away, and keeps an empty set", {
    expect_identical(
      start_options(sm_fold(start_map(), stages = "t"))$folded,
      list(stages = list("s", "t"), lanes = list())
    )
    # Unfolding the stage its row folds sends an empty set, so the row's fold does not come back
    expect_identical(start_options(sm_unfold(start_map(), stages = TRUE))$folded, list(stages = list(), lanes = list()))
    both <- sm_fold(start_map(), stages = TRUE, lanes = TRUE)
    expect_identical(start_options(both)$folded, list(stages = list("s", "t"), lanes = list("l")))
    expect_identical(start_options(sm_unfold(both, lanes = "l"))$folded$lanes, list())
  })

  it("refuses a stage or lane the map has not got", {
    expect_error(sm_fold(start_map(), stages = "z"), "Unknown stage in `stages`", class = "stagemap_error_id")
    expect_error(sm_unfold(start_map(), lanes = "z"), "Unknown lane in `lanes`", class = "stagemap_error_id")
  })
})

describe("sm_show(), sm_hide(), sm_enable() and sm_disable() on a widget", {
  it("set the cards' own columns, adding a column the cards lack", {
    map <- start_map() |> sm_hide(c("b", "c")) |> sm_show("c") |> sm_disable(c("a", "b"), c("Shut", "Full"))
    cards <- sm_tables(map)$cards
    expect_identical(cards$hidden, c(NA, TRUE, FALSE))
    expect_identical(cards$disabled, c(TRUE, TRUE, NA))
    expect_identical(cards$reason, c("Shut", "Full", NA))
    expect_identical(sm_tables(sm_enable(map, "a"))$cards$disabled, c(FALSE, TRUE, NA))
  })

  it("change nothing for no ids, and refuse a card the map has not got", {
    expect_identical(sm_hide(start_map(), NULL)$x$data, start_map()$x$data)
    expect_error(sm_hide(start_map(), "z"), "Unknown card", class = "stagemap_error_id")
    expect_error(sm_disable(start_map(), "z", "x"), "Unknown card", class = "stagemap_error_id")
  })
})

describe("widget_folded()", {
  it("reads the option first, else the rows' own folded", {
    data <- sm_widget_data(start_map())
    expect_identical(widget_folded(data), list(stages = "s", lanes = character()))
    data$options$folded <- list(stages = list("t"), lanes = list())
    expect_identical(widget_folded(data), list(stages = "t", lanes = character()))
  })
})

describe("sm_moment() on a widget", {
  played <- function() {
    start_map() |>
      add_moments(data.frame(id = c("one", "two"), label = c("One", "Two")))
  }

  it("sets the moment of the first draw, by a moment's id, and NULL takes it away", {
    expect_identical(start_options(sm_moment(played(), "two"))$moment, "two")
    expect_null(start_options(sm_moment(sm_moment(played(), "two"), NULL))$moment)
  })

  it("takes a stage's id on a map without moments", {
    expect_identical(start_options(sm_moment(start_map(), "t"))$moment, "t")
    expect_error(sm_moment(start_map(), "one"), "Unknown stage in `id`", class = "stagemap_error_id")
  })

  it("refuses a moment the map has not got, and a moment set before add_moments() that is not one of them", {
    expect_error(sm_moment(played(), "t"), "Unknown moment in `id`", class = "stagemap_error_id")
    early <- sm_moment(start_map(), "t")
    expect_error(
      add_moments(early, data.frame(id = c("one", "two"), label = c("One", "Two"))),
      "is not a moment of the map",
      class = "stagemap_error_data"
    )
    expect_error(sm_moment(played(), c("one", "two")), "id")
  })
})

describe("sm_variant() on a widget", {
  varied <- function() {
    start_map() |> add_variants(data.frame(id = c("v", "w"), label = c("V", "W")))
  }

  it("sets the variant of the first draw", {
    expect_identical(start_options(sm_variant(varied(), "w"))$variant, "w")
    expect_identical(first_variant(sm_widget_data(sm_variant(varied(), "w"))), "w")
  })

  it("needs the variants first, and an id it has", {
    expect_error(sm_variant(start_map(), "v"), "add them with", class = "stagemap_error_id")
    expect_error(sm_variant(varied(), "z"), "Unknown variant in `id`", class = "stagemap_error_id")
    expect_error(sm_variant(varied(), NULL), "id")
    expect_error(sm_variant("map", "v"), class = "stagemap_error_widget")
  })
})

describe("pick records on a widget, as the inputs give them", {
  it("lets go for a record of nothing picked: cleared, or a kind with nothing named", {
    picked <- sm_select(start_map(), "a")
    cleared <- list(
      kind = "card",
      id = NULL,
      ids = character(),
      items = character(),
      links = character(),
      stage = NULL,
      cleared = TRUE
    )
    expect_null(start_options(sm_select(picked, cleared))$selected)
    expect_null(start_options(sm_select(picked, list(kind = "stage", stage = NULL)))$selected)
    expect_no_match(sm_code(sm_select(picked, cleared)), "sm_select", fixed = TRUE)
  })

  it("takes a link record with its two cards and the link's id in id, and refuses more than one link", {
    record <- list(kind = "link", id = "ab", ids = c("a", "b"), items = character(), links = "ab", stage = NULL)
    expect_identical(start_options(sm_select(start_map(), record))$selected$ids, list("a", "b"))
    expect_error(
      sm_select(start_map(), list(kind = "link", links = c("ab", "x"))),
      "one link",
      class = "stagemap_error_data"
    )
    expect_error(
      sm_select(start_map(), list(kind = "stage", id = "a", stage = "s")),
      "Unknown stage",
      class = "stagemap_error_id"
    )
  })
})

describe("the verbs on a widget do what they do on the page", {
  it("let go of a selected card that sm_hide() or sm_disable() takes, and keep the rest", {
    map <- sm_select(start_map(), c("a", "b"), stage = "t") |> sm_hide("a")
    expect_identical(start_options(map)$selected, list(kind = "card", ids = list("b"), stage = "t"))
    map <- sm_disable(map, "b", "Shut")
    expect_identical(start_options(map)$selected, list(kind = "stage", stage = "t"))
    expect_null(start_options(sm_hide(sm_select(start_map(), "c"), "c"))$selected)
  })

  it("fold and unfold nothing when nothing is named", {
    expect_identical(sm_fold(start_map())$x$data, start_map()$x$data)
    expect_identical(sm_unfold(start_map(), stages = character())$x$data, start_map()$x$data)
  })

  it("warn and change nothing for values with no column to look in", {
    expect_warning(same <- sm_focus(start_map(), values = "A"), class = "stagemap_warning_focus")
    expect_identical(same$x$data, start_map()$x$data)
    expect_identical(start_options(sm_focus(start_map(), values = "A", column = "label"))$focus$values, list("A"))
  })

  it("keep a reason column that is a factor as text", {
    map <- stage_map(
      data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l", reason = factor(c("Old", NA)))
    )
    expect_no_warning(out <- sm_disable(map, "b", "New"))
    expect_identical(sm_tables(out)$cards$reason, c("Old", "New"))
  })

  it("stop with stagemap_error_data for a missing id", {
    expect_error(sm_moment(start_map()), "`id` is needed", class = "stagemap_error_data")
    expect_error(sm_variant(start_map()), "`id` is needed", class = "stagemap_error_data")
  })
})
