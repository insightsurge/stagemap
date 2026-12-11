describe("add_links()", {
  it("adds the links, and their kinds, to the map's data as rows", {
    map <- small() |> add_links(data.frame(from = "a", to = "b", kind = "k"), kinds = data.frame(id = "k", label = "K"))
    data <- data_of(map)
    expect_identical(data$links, list(list(from = "a", to = "b", kind = "k")))
    expect_identical(data$kinds, list(list(id = "k", label = "K")))
  })

  it("takes a quiet column on the kinds, and sends it as a flag", {
    kinds <- data.frame(id = c("k", "q"), label = c("K", "Q"), quiet = c(NA, TRUE))
    map <- small() |> add_links(data.frame(from = "a", to = "b", kind = "q"), kinds = kinds)
    expect_identical(
      canonical(data_of(map)$kinds),
      list(list(id = "k", label = "K"), list(id = "q", label = "Q", quiet = TRUE))
    )
  })

  it("refuses a quiet column that is not TRUE or FALSE, naming the path", {
    kinds <- data.frame(id = "q", label = "Q", quiet = "yes")
    error <- expect_error(
      add_links(small(), data.frame(from = "a", to = "b"), kinds = kinds),
      class = "stagemap_error_data"
    )
    expect_match(error$problems[1], "`kinds$quiet`", fixed = TRUE)
  })

  it("checks its arguments", {
    expect_error(add_links(small(), "a"), "links")
    expect_error(add_links(small(), data.frame(from = "a", to = "b"), kinds = "k"), "kinds")
    expect_error(add_links(small(), data.frame(from = "a", to = "b"), kind = 1), class = "stagemap_error_dots")
  })

  it("takes an empty data frame, and NULL, as no links, and lets links come after", {
    for (none in list(data.frame(), data.frame(from = character(), to = character()), NULL)) {
      map <- add_links(small(), none)
      expect_null(data_of(map)$links)
      expect_identical(map$x$data, small()$x$data)
    }
    later <- small() |> add_links(data.frame()) |> add_links(data.frame(from = "a", to = "b"))
    expect_identical(data_of(later)$links, list(list(from = "a", to = "b")))
  })

  it("adds no kinds when it adds no links, so a later call can bring both", {
    kinds <- data.frame(id = "k", label = "K")
    map <- add_links(small(), data.frame(), kinds = kinds)
    expect_null(data_of(map)$kinds)
    later <- add_links(map, data.frame(from = "a", to = "b", kind = "k"), kinds = kinds)
    expect_identical(data_of(later)$kinds, list(list(id = "k", label = "K")))
  })

  it("refuses a second set of links, and a widget it did not make", {
    twice <- small() |> add_links(data.frame(from = "a", to = "b"))
    expect_error(add_links(twice, data.frame(from = "b", to = "a")), class = "stagemap_error_layer")
    expect_error(add_links(list(), data.frame(from = "a", to = "b")), class = "stagemap_error_widget")
  })

  it("keeps a column the engine lacks in the R data, quietly", {
    map <- NULL
    expect_no_warning(map <- add_links(small(), data.frame(from = "a", to = "b", weight = 3)))
    expect_identical(sm_widget_data(map)$links$weight, 3)
    expect_null(data_of(map)$links[[1]]$weight)
  })
})

describe("add_zones()", {
  it("adds the zones", {
    map <- small() |> add_zones(data.frame(id = "z", label = "Z"))
    expect_identical(data_of(map)$zones, list(list(id = "z", label = "Z")))
  })

  it("checks its arguments", {
    expect_error(add_zones(small(), 1), "zones")
    expect_error(add_zones(small(), data.frame(id = "z", label = "Z"), 2), class = "stagemap_error_dots")
  })

  it("takes an empty data frame as no zones", {
    expect_null(data_of(add_zones(small(), data.frame()))$zones)
    expect_null(data_of(add_zones(small(), NULL))$zones)
  })

  it("refuses a second set of zones", {
    twice <- small() |> add_zones(data.frame(id = "z", label = "Z"))
    expect_error(add_zones(twice, data.frame(id = "y", label = "Y")), class = "stagemap_error_layer")
  })
})

describe("add_moments()", {
  it("adds the moments, and the caption before the first one under the options", {
    map <- small() |> add_moments(data.frame(id = "x", label = "X"), intro = "Before")
    data <- data_of(map)
    expect_identical(data$moments, list(list(id = "x", label = "X")))
    expect_identical(data$options$intro, "Before")
  })

  it("leaves the caption out when there is none", {
    expect_null(data_of(add_moments(small(), data.frame(id = "x", label = "X")))$options$intro)
  })

  it("leaves a blank stage of a change out, as the map does, and still names a stage the map lacks", {
    moments <- data.frame(id = "x", label = "X")
    for (blank in c("", " ", "\u00a0")) {
      map <- expect_no_error(add_moments(
        small(),
        moments,
        changes = data.frame(moment = "x", card = "a", stage = blank)
      ))
      expect_null(data_of(map)$changes[[1]]$stage)
    }
    error <- expect_error(
      add_moments(small(), moments, changes = data.frame(moment = "x", card = "a", stage = c("", "ghost"))),
      class = "stagemap_error_data"
    )
    expect_match(conditionMessage(error), "\"ghost\"", fixed = TRUE)
  })

  it("checks its arguments", {
    expect_error(add_moments(small(), list()), "moments")
    expect_error(add_moments(small(), data.frame(id = "x", label = "X"), intro = ""), "intro")
    expect_error(add_moments(small(), data.frame(id = "x", label = "X"), NULL, 2), class = "stagemap_error_dots")
    expect_error(add_moments(small(), data.frame(id = "x", label = "X"), NULL), class = "stagemap_error_dots")
    expect_error(add_moments(small(), data.frame(id = "x", label = "X"), changes = "a"), "changes")
    expect_error(add_moments(small(), data.frame(id = "x", label = "X"), extra = 2), class = "stagemap_error_dots")
  })

  it("takes empty moments as none: no moments are added and no player comes", {
    map <- add_moments(small(), data.frame())
    expect_null(data_of(map)$moments)
    expect_true("moments" %in% hosted_of(map))
  })

  it("takes changes and intro only by name, so a changes data frame given by position is an error", {
    expect_identical(names(formals(add_moments)), c("map", "moments", "...", "changes", "intro", "column_names"))
    error <- expect_error(
      add_moments(small(), data.frame(id = "x", label = "X"), data.frame(moment = "x", card = "a")),
      class = "stagemap_error_dots"
    )
    expect_match(conditionMessage(error), "unnamed", fixed = TRUE)
  })

  it("adds no caption when it adds no moments, so a later call can bring both", {
    map <- add_moments(small(), data.frame(), intro = "Before")
    expect_null(data_of(map)$options$intro)
    later <- add_moments(map, data.frame(id = "x", label = "X"), intro = "Now")
    expect_identical(data_of(later)$options$intro, "Now")
  })

  it("refuses a widget it did not make", {
    expect_error(add_moments(list(), data.frame(id = "x", label = "X")), class = "stagemap_error_widget")
  })

  describe("with changes", {
    moments <- function() data.frame(id = c("x", "y"), label = c("X", "Y"))

    it("adds the changes as rows, one per card per moment, and counts NA as unchanged", {
      changes <- data.frame(
        moment = c("x", "y", "y"),
        card = c("a", "a", "b"),
        status = c("active", NA, "done"),
        stage = c(NA, "s", NA),
        hidden = c(NA, NA, TRUE)
      )
      data <- data_of(add_moments(small(), moments(), changes = changes))
      expect_identical(
        canonical(data$changes),
        list(
          list(moment = "x", card = "a", status = "active"),
          list(moment = "y", card = "a", stage = "s"),
          list(moment = "y", card = "b", status = "done", hidden = TRUE)
        )
      )
    })

    it("takes ids given as numbers, as text", {
      map <- stage_map(
        data.frame(id = 1:2, label = c("A", "B"), stage = "s", lane = "l"),
        data.frame(id = "s", label = "S"),
        data.frame(id = "l", label = "L")
      )
      data <- data_of(add_moments(
        map,
        data.frame(id = 5, label = "Five"),
        changes = data.frame(moment = 5, card = 2, hidden = TRUE)
      ))
      expect_identical(data$changes, list(list(moment = "5", card = "2", hidden = TRUE)))
    })

    it("sends no changes when there are none, or an empty data frame", {
      expect_null(data_of(add_moments(small(), moments()))$changes)
      expect_null(data_of(add_moments(small(), moments(), changes = data.frame()))$changes)
    })

    it("wants moments with the changes", {
      error <- expect_error(
        add_moments(small(), NULL, changes = data.frame(moment = "x", card = "a")),
        class = "stagemap_error_layer"
      )
      expect_match(conditionMessage(error), "needs `moments`", fixed = TRUE)
    })

    it("refuses a moment that moments does not have, with the ids and the fix", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = c("x", "z", "w"), card = "a")),
        class = "stagemap_error_data"
      )
      expect_identical(error$call[[1]], quote(add_moments))
      expect_match(conditionMessage(error), "changes$moment", fixed = TRUE)
      expect_match(conditionMessage(error), "\"z\" and \"w\"", fixed = TRUE)
      expect_match(conditionMessage(error), "add that moment", fixed = TRUE)
    })

    it("refuses a card that the map does not have, with the ids and the fix", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = "x", card = c("a", "ghost"))),
        class = "stagemap_error_data"
      )
      expect_match(conditionMessage(error), "changes$card", fixed = TRUE)
      expect_match(conditionMessage(error), "\"ghost\"", fixed = TRUE)
      expect_match(conditionMessage(error), "cards$id", fixed = TRUE)
    })

    it("refuses a stage that the map does not have, with the ids and the fix", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = "x", card = "a", stage = "nowhere")),
        class = "stagemap_error_data"
      )
      expect_match(conditionMessage(error), "changes$stage", fixed = TRUE)
      expect_match(conditionMessage(error), "\"nowhere\"", fixed = TRUE)
      expect_match(conditionMessage(error), "stages$id", fixed = TRUE)
      expect_no_error(add_moments(small(), moments(), changes = data.frame(moment = "x", card = "a", stage = "s")))
    })

    it("refuses a status that the map does not know, and takes the ones in statuses", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = "x", card = "a", status = "zzz")),
        class = "stagemap_error_data"
      )
      expect_match(conditionMessage(error), "changes$status", fixed = TRUE)
      expect_match(conditionMessage(error), "\"zzz\"", fixed = TRUE)
      expect_match(conditionMessage(error), "add it to `statuses`", fixed = TRUE)
      expect_no_error(add_moments(small(), moments(), changes = data.frame(moment = "x", card = "a", status = "done")))
      with_own <- slim(statuses = data.frame(id = "blocked", label = "Blocked"))
      expect_no_error(add_moments(
        with_own,
        moments(),
        changes = data.frame(moment = "x", card = "a", status = "blocked")
      ))
    })

    it("refuses a card changed twice at one moment, naming the rows", {
      changes <- data.frame(moment = c("x", "y", "x"), card = c("a", "a", "a"), status = c("done", "done", "failed"))
      error <- expect_error(add_moments(small(), moments(), changes = changes), class = "stagemap_error_data")
      expect_match(conditionMessage(error), "changes a card twice at one moment", fixed = TRUE)
      expect_match(conditionMessage(error), "card \"a\" at moment \"x\" (rows 1, 3)", fixed = TRUE)
      expect_no_error(add_moments(small(), moments(), changes = changes[1:2, ]))
    })

    it("lists every problem in one error", {
      changes <- data.frame(
        moment = c("z", "x", "x"),
        card = c("a", "ghost", "ghost"),
        stage = "nowhere",
        status = "zzz"
      )
      error <- expect_error(add_moments(small(), moments(), changes = changes), class = "stagemap_error_data")
      for (path in c("changes$moment", "changes$card", "changes$stage", "changes$status", "twice")) {
        expect_match(conditionMessage(error), path, fixed = TRUE)
      }
    })

    it("leaves a missing column or an NA to the data check, with its own message", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = "x")),
        class = "stagemap_error_data"
      )
      expect_match(error$problems[1], "`changes` needs a column `card`.", fixed = TRUE)
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = NA_character_, card = "a")),
        class = "stagemap_error_data"
      )
      expect_match(error$problems[1], "`changes$moment[1]` is required but has NA.", fixed = TRUE)
    })

    it("refuses a hidden that is not TRUE or FALSE", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = "x", card = "a", hidden = "yes")),
        class = "stagemap_error_data"
      )
      expect_match(error$problems[1], "`changes$hidden` must be TRUE or FALSE", fixed = TRUE)
    })

    it("reports a wrong type or a missing column before it checks the changes against the moments", {
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = TRUE, card = "a")),
        class = "stagemap_error_data"
      )
      expect_match(error$problems[1], "`changes$moment`", fixed = TRUE)
      error <- expect_error(
        add_moments(small(), moments(), changes = data.frame(moment = "nope")),
        class = "stagemap_error_data"
      )
      expect_match(error$problems[1], "`changes` needs a column `card`.", fixed = TRUE)
    })

    it("says the widget already has moments before it checks the changes", {
      once <- small() |> add_moments(moments())
      error <- expect_error(
        add_moments(once, moments(), changes = data.frame(moment = "nope", card = "ghost")),
        class = "stagemap_error_layer"
      )
      expect_match(conditionMessage(error), "already has", fixed = TRUE)
      expect_no_match(conditionMessage(error), "ghost", fixed = TRUE)
    })

    it("accepts ids that print with an exponent: a card 100000 changed by a moment", {
      map <- slim(cards = data.frame(id = 100000L, label = "Big", stage = "s", lane = "l"))
      added <- add_moments(map, data.frame(id = "x", label = "X"), changes = data.frame(moment = "x", card = 100000))
      expect_identical(data_of(added)$changes, list(list(moment = "x", card = "100000")))
      twice <- data.frame(moment = c("x", "x"), card = c(100000, 100000))
      error <- expect_error(
        add_moments(map, data.frame(id = "x", label = "X"), changes = twice),
        class = "stagemap_error_data"
      )
      expect_match(conditionMessage(error), "card \"100000\" at moment \"x\" (rows 1, 2)", fixed = TRUE)
    })

    it("refuses a second set of moments", {
      error <- expect_error(
        add_moments(small() |> add_moments(moments()), moments(), changes = data.frame(moment = "x", card = "a")),
        class = "stagemap_error_layer"
      )
      expect_match(conditionMessage(error), "moments", fixed = TRUE)
    })
  })
})

describe("add_variants()", {
  it("adds the variants", {
    map <- small() |> add_variants(data.frame(id = "v", label = "V"))
    expect_identical(data_of(map)$variants, list(list(id = "v", label = "V")))
  })

  it("checks its arguments", {
    expect_error(add_variants(small(), "v"), "variants")
    expect_error(add_variants(small(), data.frame(id = "v", label = "V"), 2), class = "stagemap_error_dots")
  })

  it("takes an empty data frame as no variants", {
    expect_null(data_of(add_variants(small(), data.frame()))$variants)
  })
})

describe("the data layers together", {
  it("take the map as their first argument", {
    for (layer in list(add_links, add_zones, add_moments, add_variants)) {
      expect_identical(names(formals(layer))[[1]], "map")
    }
    error <- expect_error(add_zones(list(), data.frame(id = "z", label = "Z")), class = "stagemap_error_widget")
    expect_match(conditionMessage(error), "map", fixed = TRUE)
  })

  it("pipe in any order, and the data reaches the engine checked as it would be in one call", {
    map <- small() |>
      add_zones(data.frame(id = "z", label = "Z")) |>
      add_links(data.frame(from = "a", to = "b"))
    expect_setequal(names(data_of(map)), c("options", "stages", "lanes", "cards", "zones", "links"))
    error <- expect_error(add_links(small(), data.frame(from = "a")), class = "stagemap_error_data")
    expect_identical(error$call[[1]], quote(add_links))
  })

  it("keep the options the map was built with, the highlight, the hidden panels and the size", {
    map <- sm_highlight(slim(panels = FALSE, height = 300), "a") |>
      add_links(data.frame(from = "a", to = "a")) |>
      add_moments(data.frame(id = "x", label = "X"), intro = "I")
    expect_identical(data_of(map)$options$highlight, list(ids = list("a")))
    expect_identical(data_of(map)$options$outside_click, "drop")
    expect_setequal(hosted_of(map), c("details", "stage", "zones"))
    expect_identical(map$height, 300)
  })
})

describe("column_names on the add_*() functions", {
  map <- function() stage_map(data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l"))

  it("renames a developer's own columns in every table each function takes", {
    linked <- add_links(
      map(),
      data.frame(source = "a", target = "b", type = "k"),
      kinds = data.frame(key = "k", name = "Kind"),
      column_names = list(
        links = c(from = "source", to = "target", kind = "type"),
        kinds = c(id = "key", label = "name")
      )
    )
    expect_identical(names(sm_tables(linked)$links), c("from", "to", "kind"))
    expect_identical(names(sm_tables(linked)$kinds), c("id", "label"))
    zoned <- add_zones(linked, data.frame(zone_id = "z", label = "Z"), column_names = list(zones = c(id = "zone_id")))
    stepped <- add_moments(
      zoned,
      data.frame(n = "p", label = "P"),
      changes = data.frame(n = "p", who = "a", status = "done"),
      column_names = list(moments = c(id = "n"), changes = c(moment = "n", card = "who"))
    )
    varied <- add_variants(stepped, data.frame(v = "v1", label = "V"), column_names = list(variants = c(id = "v")))
    expect_identical(names(sm_tables(varied)$changes), c("moment", "card", "status"))
    expect_identical(names(sm_tables(varied)$variants), c("id", "label"))
    expect_code_rebuilds(varied)
  })

  it("treats a table that adds nothing alike, whether NULL, without rows, without columns or not added", {
    wanted <- list(links = c(from = "source", to = "target"), kinds = c(id = "key"))
    kinds <- data.frame(key = "k", label = "K")
    empty <- data.frame(source = character(), target = character())
    for (links in list(NULL, data.frame(), empty)) {
      out <- add_links(map(), links, column_names = wanted)
      expect_null(data_of(out)$links)
      out <- add_links(map(), links, kinds = kinds, column_names = wanted)
      expect_null(data_of(out)$kinds)
    }
    expect_null(data_of(add_zones(map(), data.frame(), column_names = list(zones = c(id = "z"))))$zones)
    expect_null(data_of(add_zones(map(), NULL, column_names = list(zones = c(id = "z"))))$zones)
    expect_null(data_of(add_moments(map(), NULL, column_names = list(changes = c(card = "who"))))$changes)
  })

  it("checks what it can without rows: the table, the map's column and the shape", {
    for (links in list(NULL, data.frame())) {
      add <- function(wanted) add_links(map(), links, column_names = wanted)
      expect_error(add(list(zones = c(id = "z"))), "zones", class = "stagemap_error_data")
      expect_error(add(list(links = c(nonsense = "x"))), "nonsense", class = "stagemap_error_data")
      expect_error(add(list(kinds = c(nonsense = "x"))), "nonsense", class = "stagemap_error_data")
      expect_error(add(list(links = "x")), "column_names")
    }
  })

  it("refuses a table the call does not take, a column that is not there and a shape that is wrong", {
    links <- data.frame(from = "a", to = "b")
    expect_error(
      add_links(map(), links, column_names = list(zones = c(id = "z"))),
      "renames only the tables it takes",
      class = "stagemap_error_data"
    )
    expect_error(add_links(map(), links, column_names = list(links = c(from = "src"))), class = "stagemap_error_data")
    for (add in list(add_links, add_zones, add_moments, add_variants)) {
      expect_error(add(map(), NULL, column_names = "a"), "column_names")
    }
    expect_error(layer_rename("a", NULL, environment()), "tables")
  })
})

describe("add_links(kinds = ) effect", {
  map <- function() stage_map(data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l"))
  link <- data.frame(from = "a", to = "b", kind = "k")
  one_kind <- function(effect) data.frame(id = "k", label = "K", effect = effect)
  linked <- function(effect) add_links(map(), link, kinds = one_kind(effect))
  said <- function(expr) {
    error <- expect_error(expr, class = "stagemap_error_data")
    gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
  }

  it("sends every effect the engine's contract lists, from text or a factor, with no message", {
    effects <- sm_spec()$fields$kinds$fields$effect$values
    expect_identical(effects, c("move", "back", "note", "stay", "end", "reopen"))
    for (effect in effects) {
      expect_no_message(out <- linked(effect))
      expect_identical(data_of(out)$kinds[[1]]$effect, effect)
    }
    out <- linked(factor("end"))
    expect_identical(data_of(out)$kinds[[1]]$effect, "end")
    expect_identical(sm_tables(out)$kinds$effect, factor("end"))
    expect_identical(sm_value_lists()[["kinds$effect"]], list(values = effects, may_grow = TRUE))
  })

  it("reads an NA or a blank as left out, and sm_code() rebuilds the map exactly", {
    for (effect in list(NA_character_, NA, "", "  ", factor(""))) {
      expect_null(data_of(linked(effect))$kinds[[1]]$effect)
    }
    out <- add_links(
      map(),
      data.frame(from = "a", to = "b", kind = c("k", "m")),
      kinds = data.frame(id = c("k", "m"), label = c("K", "M"), effect = c("reopen", NA))
    )
    expect_identical(sm_tables(out)$kinds$effect, c("reopen", NA))
    expect_code_rebuilds(out)
  })

  it("refuses another word, with a near effect where there is one, and the list", {
    message <- said(linked("bak"))
    expect_match(message, "`kinds$effect[1]` must be one of \"move\"", fixed = TRUE)
    expect_match(message, "not \"bak\". Did you mean \"back\"?", fixed = TRUE)
    for (effect in c(" back", "Move", "moev")) {
      expect_match(said(linked(effect)), "Did you mean", fixed = TRUE, info = effect)
    }
    for (effect in c("transfer", "xyz")) {
      expect_no_match(said(linked(effect)), "Did you mean", fixed = TRUE, info = effect)
    }
    expect_match(said(linked("m{ve")), "m{ve", fixed = TRUE)
    expect_match(said(linked(1)), "kinds$effect", fixed = TRUE)
  })

  it("reports a map that is none, links given twice and a missing column as it does without the word", {
    expect_error(add_links("map", link, kinds = one_kind("bak")), class = "stagemap_error_widget")
    expect_error(add_links(linked("move"), link, kinds = one_kind("bak")), class = "stagemap_error_layer")
    message <- said(add_links(map(), link, kinds = data.frame(id = "k", effect = "bak")))
    expect_match(message, "label", fixed = TRUE)
    expect_match(message, "kinds$effect", fixed = TRUE)
  })

  it("renames a developer's effect column with column_names", {
    out <- add_links(
      map(),
      link,
      kinds = data.frame(id = "k", label = "K", does = "note"),
      column_names = list(kinds = c(effect = "does"))
    )
    expect_identical(data_of(out)$kinds[[1]]$effect, "note")
  })
})

# A guard, not a test of a change: it passed before the blank rule too, and fails if R ever sends a name the engine's
# contract does not list (the engine notes every unknown name).
describe("what a map sends (a guard)", {
  it("sends only the fields of the engine's contract, and the focus column, from every table and layer", {
    # Given a map with every table, a focus column, a statuses data frame and a column the engine has no field for in each
    extra <- function(table) cbind(table, own_note = "kept in R")
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("Sow", "Water", "Pick"),
      stage = c("s1", "s2", "s2"),
      lane = "l1",
      status = c("done", "fresh", NA),
      zone = c(NA, "z", "z"),
      variants = c(NA, "v1", NA),
      owner = c("Ana", "Ben", "Cai")
    )
    map <- stage_map(
      extra(cards),
      stages = extra(data.frame(id = c("s1", "s2"), label = c("Start", "End"))),
      lanes = extra(data.frame(id = "l1", label = "Row")),
      statuses = extra(data.frame(id = "fresh", label = "Fresh", tone = "good")),
      focus_column = "owner"
    ) |>
      add_links(
        extra(data.frame(from = c("a", "b"), to = c("b", "c"), kind = "k", moment = c("m1", NA), owner = "Ana")),
        kinds = extra(data.frame(id = "k", label = "Feeds"))
      ) |>
      add_zones(extra(data.frame(id = "z", label = "Bed"))) |>
      add_moments(
        extra(data.frame(id = "m1", label = "First")),
        changes = extra(data.frame(moment = "m1", card = "a"))
      ) |>
      add_variants(extra(data.frame(id = "v1", label = "Wet year")))
    # When the data the page receives is read
    sent <- data_of(map)
    fields <- sm_spec()$fields
    # Then every table and row holds only the contract's names, the focus_column column beside them
    for (table in setdiff(names(sent), "options")) {
      known <- c(names(fields[[table]]$fields), if (table %in% c("cards", "links")) "owner")
      for (row in sent[[table]]) {
        expect_true(all(names(row) %in% known), info = paste(table, toString(setdiff(names(row), known))))
      }
    }
    expect_true(all(names(sent$options) %in% names(fields$options$fields)))
    expect_setequal(
      setdiff(names(sent), "options"),
      c("cards", "stages", "lanes", "statuses", "links", "kinds", "zones", "moments", "changes", "variants")
    )
    expect_identical(sm_tables(map)$cards$own_note, rep("kept in R", 3))
  })
})

describe("add_zones() and a zone that skips a stage", {
  # Three cards in a row of one lane; the zone holds the outer two.
  row <- function(...) {
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("A", "B", "C"),
      stage = c("s1", "s2", "s3"),
      lane = "l",
      zone = c("z", NA, "z")
    )
    transform(cards, ...)
  }
  zone <- data.frame(id = "z", label = "Z")

  it("is refused, naming the zone, the lane, the stages and the card between", {
    error <- expect_error(add_zones(stage_map(row()), zone), class = "stagemap_error_data")
    expect_match(
      conditionMessage(error),
      "The zone \"z\" skips over a stage: in the lane \"l\" its cards are in the stages \"s1\" and \"s3\",",
      fixed = TRUE
    )
    expect_match(conditionMessage(error), "the card \"b\" between them is not in it", fixed = TRUE)
    expect_identical(error$call[[1]], quote(add_zones))
  })

  it("is taken when the stage between holds no card, or the card is in another lane", {
    expect_no_error(add_zones(stage_map(row(lane = c("l", "m", "l"))), zone))
    stages <- data.frame(id = c("s1", "s2", "s3"), label = c("1", "2", "3"))
    expect_no_error(add_zones(stage_map(row()[c(1L, 3L), ], stages), zone))
  })

  it("is taken when the card between is not sure to be drawn", {
    expect_no_error(add_zones(stage_map(row(hidden = c(FALSE, TRUE, FALSE))), zone))
    expect_no_error(add_zones(stage_map(row(variants = c(NA, "v", NA))), zone))
    stages <- data.frame(id = c("s1", "s2", "s3"), label = c("1", "2", "3"), folded = c(FALSE, TRUE, FALSE))
    expect_no_error(add_zones(stage_map(row(), stages), zone))
  })

  it("is refused when showing or unfolding brings the card back between", {
    hidden <- add_zones(stage_map(row(hidden = c(FALSE, TRUE, FALSE))), zone)
    expect_error(sm_show(hidden, "b"), class = "stagemap_error_data")
    stages <- data.frame(id = c("s1", "s2", "s3"), label = c("1", "2", "3"), folded = c(FALSE, TRUE, FALSE))
    folded <- add_zones(stage_map(row(), stages), zone)
    expect_error(sm_unfold(folded, stages = "s2"), class = "stagemap_error_data")
  })

  it("gives one answer whichever of sm_fold() and add_zones() comes first", {
    stages <- data.frame(id = c("s1", "s2", "s3"), label = c("1", "2", "3"))
    expect_error(add_zones(stage_map(row(), stages), zone), class = "stagemap_error_data")
    expect_error(add_zones(sm_fold(stage_map(row(), stages), stages = "s2"), zone), class = "stagemap_error_data")
    # Folded by the table, it is taken, with a fold added or not, and the code of the map runs.
    stages$folded <- c(FALSE, TRUE, FALSE)
    map <- sm_fold(add_zones(stage_map(row(), stages), zone), stages = "s1")
    expect_identical(sm_widget_data(run_code(sm_code(map)))$options$folded, sm_widget_data(map)$options$folded)
  })

  it("is not asked of the other layouts, which box a zone their own way", {
    days <- data.frame(id = c("s1", "s2", "s3"), label = c("1", "2", "3"), date = sprintf("2026-03-0%d", 2:4))
    expect_no_error(add_zones(date_map(row(), days), zone))
  })
})
