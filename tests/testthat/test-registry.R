# The reserved names of each table, those no function takes yet last.
reserved <- list(
  cards = c("planned_stage", "value"),
  stages = c("parent", "gate"),
  lanes = c("parent", "gate"),
  statuses = "severity",
  links = c("value", "group"),
  groups = "need"
)

# The messages of reserved columns that `expr` gives, and its value.
reserved_messages <- function(expr) {
  seen <- character()
  value <- withCallingHandlers(expr, stagemap_message_reserved_column = function(cnd) {
    seen <<- c(seen, conditionMessage(cnd))
    rlang::cnd_muffle(cnd)
  })
  list(value = value, messages = seen)
}

describe("the reserved column names", {
  it("are listed by table, with the feature that will read each", {
    tables <- unique(unlist(lapply(reserved_names, function(name) name$tables), use.names = FALSE))
    expect_setequal(tables, names(reserved))
    for (table in names(reserved)) {
      expect_setequal(reserved_in(table), reserved[[table]])
    }
    expect_true(all(vapply(reserved_names, function(name) nzchar(name$feature), NA)))
    expect_setequal(later_tables(), "groups")
    expect_identical(reserved_in("zones"), character())
  })

  it("are listed for the help of stage_map() by table, those no function takes yet apart", {
    help <- reserved_names_help()
    expect_identical(
      help$taken,
      paste0(
        "`cards` (`planned_stage`, `value`), `stages` (`parent`, `gate`), `lanes` (`parent`, `gate`), ",
        "`statuses` (`severity`), `links` (`value`, `group`)"
      )
    )
    expect_identical(help$later, "`groups` (`need`)")
  })

  it("says so once for each table and name, and keeps the column in R without sending it", {
    # Given cards with two reserved names and a lane table with one of them
    cards <- data.frame(
      id = c("a", "b"),
      label = "A",
      stage = "s",
      lane = "l",
      planned_stage = "x",
      value = 1:2,
      owner = "y"
    )
    lanes <- data.frame(id = "l", label = "L", parent = "p")
    out <- reserved_messages(stage_map(cards, lanes = lanes))
    # Then there is one message for each, however many rows
    expect_length(out$messages, 3L)
    expect_match(out$messages[[1]], "cards$planned_stage", fixed = TRUE)
    expect_match(out$messages[[2]], "cards$value", fixed = TRUE)
    expect_match(out$messages[[3]], "lanes$parent", fixed = TRUE)
    # And none of them is sent, while the R data keeps them; another unknown column says nothing
    expect_identical(names(data_of(out$value)$cards[[1]]), c("id", "label", "stage", "lane"))
    expect_identical(names(data_of(out$value)$lanes[[1]]), c("id", "label"))
    expect_identical(sm_tables(out$value)$cards$planned_stage, c("x", "x"))
  })

  it("leaves a name free in every table that does not reserve it, in a developer's own tables", {
    # A library's shelves with a value, a kitchen's dishes with their text and state, a depot's zones with an order
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", text = "Serve warm.", state = "x", order = 1L)
    lanes <- data.frame(id = "l", label = "L", value = 4200, item = "atlas", end = "east")
    stages <- data.frame(id = "s", label = "S", start = "09:00", id_card = 7L, value = 3)
    out <- reserved_messages(stage_map(cards, stages, lanes))
    expect_length(out$messages, 0L)
    # The cards' text is the map's own column and is sent; the free ones stay in R
    expect_identical(data_of(out$value)$cards[[1]]$text, "Serve warm.")
    expect_null(data_of(out$value)$cards[[1]]$state)
    expect_identical(sm_tables(out$value)$lanes$value, 4200)
    zones <- data.frame(id = "z", label = "Z", value = 1, severity = "high", parent = "p")
    expect_length(reserved_messages(add_zones(out$value, zones))$messages, 0L)
  })

  it("sends a developer's links$id and links$text, which name and describe a link, without a message", {
    map <- slim(cards = data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l"))
    links <- data.frame(from = "a", to = "b", id = "AWB-1042", text = "Sent by air.", order = 2L)
    out <- reserved_messages(add_links(map, links))
    expect_length(out$messages, 0L)
    expect_identical(names(data_of(out$value)$links[[1]]), c("from", "to", "id", "text"))
    expect_identical(sm_tables(out$value)$links$id, "AWB-1042")
  })

  it("reserves a status's severity in a statuses table", {
    rows <- data.frame(id = "blocked", label = "Blocked", severity = 3L)
    out <- reserved_messages(slim(statuses = rows))
    expect_match(out$messages, "statuses$severity", fixed = TRUE)
    expect_null(data_of(out$value)$statuses[[1]]$severity)
  })

  it("names the feature each name is set aside for", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", planned_stage = "x")
    expect_match(reserved_messages(slim(cards = cards))$messages, "reserved for plan against actual", fixed = TRUE)
    for (name in names(reserved_names)) {
      expect_true(nzchar(reserved_names[[name]]$feature), info = name)
    }
    expect_identical(reserved_names$group$feature, "branch groups of links")
    expect_identical(reserved_names$need$feature, "how many branches of a group are needed")
  })

  it("gives a hint that works: focus_column for the cards, another name for the links, neither elsewhere", {
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", planned_stage = "x")
    expect_match(reserved_messages(stage_map(cards))$messages, "Name it in `focus_column` to send it", fixed = TRUE)
    map <- suppressMessages(stage_map(cards))
    links <- reserved_messages(add_links(map, data.frame(from = "a", to = "b", group = "x")))$messages
    expect_match(links, "Give it another name", fixed = TRUE)
    expect_match(links, "`focus_column` is a column of the cards", fixed = TRUE)
    expect_no_match(links, "Name it in", fixed = TRUE)
    lanes <- data.frame(id = "l", label = "L", parent = "p")
    expect_no_match(reserved_messages(slim(lanes = lanes))$messages, "focus_column")
  })

  it("is a message of the package's class", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", planned_stage = "x")
    expect_message(slim(cards = cards), class = "stagemap_message_reserved_column")
    expect_message(slim(cards = cards), class = "stagemap_message")
  })

  it("speaks of a layer's tables in the call that adds them, and of the cards no more", {
    map <- suppressMessages(
      slim(cards = data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", planned_stage = "g"))
    )
    links <- reserved_messages(add_links(
      map,
      data.frame(from = "a", to = "b", value = "n", group = "g")
    ))
    expect_length(links$messages, 2L)
    expect_match(links$messages[[1]], "links$value", fixed = TRUE)
    expect_match(links$messages[[2]], "links$group", fixed = TRUE)
    expect_identical(names(data_of(links$value)$links[[1]]), c("from", "to"))
    moments <- reserved_messages(add_moments(links$value, data.frame(id = "p", label = "P", value = "v")))
    expect_length(moments$messages, 0L)
    expect_length(reserved_messages(sm_highlight(moments$value, "a"))$messages, 0L)
  })

  it("keeps a reserved column out even when a later copy of the engine lists it", {
    fields <- sm_spec()$fields
    fields$cards$fields$planned_stage <- list(type = "string", required = FALSE)
    local_spec(list(fields = fields))
    out <- reserved_messages(slim(
      cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", planned_stage = "g")
    ))
    expect_null(data_of(out$value)$cards[[1]]$planned_stage)
  })

  it("sends the cards column that focus_column names, even one reserved in the cards, without a message", {
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", value = c(3, 5))
    out <- reserved_messages(stage_map(cards, focus_column = "value"))
    expect_length(out$messages, 0L)
    expect_identical(data_of(out$value)$cards[[1]]$value, "3")
  })

  it("holds back a links column of the focus_column name where the name is reserved in the links, and says so", {
    # value is reserved in both tables, group in the links only
    for (name in c("value", "group")) {
      cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l")
      cards[[name]] <- c("x", "y")
      map <- reserved_messages(stage_map(cards, focus_column = name))
      expect_length(map$messages, 0L)
      links <- data.frame(from = "a", to = "b")
      links[[name]] <- "z"
      out <- reserved_messages(add_links(map$value, links))
      expect_length(out$messages, 1L)
      expect_match(out$messages, paste0("links$", name), fixed = TRUE, info = name)
      expect_match(out$messages, "Give it another name", fixed = TRUE, info = name)
      expect_identical(names(data_of(out$value)$links[[1]]), c("from", "to"), info = name)
      expect_identical(data_of(out$value)$cards[[1]][[name]], cards[[name]][[1]], info = name)
      expect_identical(sm_tables(out$value)$links[[name]], "z", info = name)
      suppressMessages(expect_code_rebuilds(out$value), classes = "stagemap_message_reserved_column")
    }
  })

  it("asks nothing of the type of a links column it holds back", {
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", value = c(3, 5))
    map <- stage_map(cards, focus_column = "value")
    out <- reserved_messages(add_links(map, data.frame(from = "a", to = "b", value = TRUE)))
    expect_length(out$messages, 1L)
    expect_identical(names(data_of(out$value)$links[[1]]), c("from", "to"))
  })

  it("sends the focus_column column of the links where the name is free in them", {
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", planned_stage = "x")
    map <- stage_map(cards, focus_column = "planned_stage")
    out <- reserved_messages(add_links(map, data.frame(from = "a", to = "b", planned_stage = "y")))
    expect_length(out$messages, 0L)
    expect_identical(data_of(out$value)$links[[1]]$planned_stage, "y")
  })

  it("says nothing of a column renamed away with column_names", {
    cards <- data.frame(id = "a", planned_stage = "A", stage = "s", lane = "l")
    expect_length(
      reserved_messages(slim(cards = cards, column_names = list(cards = c(label = "planned_stage"))))$messages,
      0L
    )
  })

  it("checks the arguments of its helpers", {
    expect_error(reserved_in(NULL), "table")
    expect_error(unreserved_names(1, "cards"), "names")
    expect_error(unreserved_names("a", ""), "table")
    expect_error(inform_reserved_columns("cards"), "tables")
    expect_error(inform_reserved_columns(list(), focus_column = 1), "focus_column")
    expect_error(sm_unreserved_fields("cards"), "fields")
  })
})

describe("the registry's arguments", {
  # The functions that draw, extend or theme a map, from the exports themselves
  makers <- function() grep("_map$|^add_|^map_theme$|^map_options$", getNamespaceExports("stagemap"), value = TRUE)

  it("has every argument of every function that makes, extends, themes or sets the switches of a map, but for the tables and ...", {
    expect_setequal(names(argument_draws), makers())
    for (fn in makers()) {
      own <- setdiff(names(formals(getExportedValue("stagemap", fn))), c(table_arguments, "..."))
      expect_setequal(names(argument_draws[[fn]]) %||% character(), own)
    }
  })

  it("marks for each whether it changes the drawing, and whether its list of values may grow", {
    arguments <- sm_arguments()
    expect_identical(names(arguments), c("fn", "argument", "draws", "may_grow"))
    row <- function(fn, argument) arguments[arguments$fn == fn & arguments$argument == argument, ]
    expect_true(row("stage_map", "layout")$draws)
    expect_true(row("stage_map", "layout")$may_grow)
    expect_false(row("stage_map", "element_id")$draws)
    expect_identical(row("stage_map", "title")$may_grow, NA)
    expect_true(row("map_theme", "roles")$may_grow)
    expect_false(anyNA(arguments$draws))
  })

  it("changes what the widget is sent for each value of a list that changes the drawing", {
    lists <- sm_value_lists()
    for (name in c("orientation", "motion", "bundle_links", "flow", "density")) {
      sent <- lapply(lists[[sprintf("stage_map(%s)", name)]]$values, function(value) {
        data_of(do.call(slim, stats::setNames(list(value), name)))$options[[name]]
      })
      expect_identical(anyDuplicated(sent), 0L, info = name)
    }
  })
})

describe("the registry's value lists", {
  it("holds the values stage_map() draws, and none it only names", {
    values <- lapply(sm_value_lists(), function(one) one$values)
    expect_identical(values[["stage_map(layout)"]], c("grid", "levels", "dates", "relay"))
    expect_identical(values[["map_options(orientation)"]], c("landscape", "portrait"))
    expect_true(sm_value_lists()[["map_options(orientation)"]]$may_grow)
    expect_identical(values[["map_options(motion)"]], c("on", "off"))
    expect_identical(values[["map_options(bundle_links)"]], c("none", "trunk"))
    expect_identical(values[["map_options(flow)"]], c("off", "on"))
    expect_identical(values[["sm_trace(direction)"]], eval(formals(sm_trace)$direction))
    expect_identical(values[["map_options(density)"]], sm_spec()$fields$options$fields$density$values)
    expect_identical(values[["input$<id>_pick$kind"]], c("card", "stage", "all", "link", "bundle", "item"))
    expect_identical(values[["input$<id>_pick$by"]], c("reader", "data"))
  })

  it("has a list for every column of a map's table whose values the engine's contract lists", {
    lists <- sm_value_lists()
    contract <- sm_read("stage-map.json")$data
    for (table in intersect(names(contract), map_table_names)) {
      for (column in setdiff(names(contract[[table]]$fields), reserved_in(table))) {
        values <- unlist(contract[[table]]$fields[[column]]$values)
        if (!is.null(values)) {
          expect_identical(lists[[sprintf("%s$%s", table, column)]]$values, values, info = paste(table, column))
        }
      }
    }
    expect_true(lists[["kinds$line"]]$may_grow)
    expect_false(lists[["kinds$colour_from"]]$may_grow)
  })

  it("closes only lists it has, and takes pick kinds and who picked from the engine's contract", {
    lists <- sm_value_lists()
    expect_true(all(closed_value_lists %in% names(lists)))
    select <- sm_spec()$event_data[["stagemap:select"]]
    expect_true(all(lists[["input$<id>_pick$kind"]]$values %in% unlist(select$kind$values)))
    expect_true(all(lists[["input$<id>_pick$by"]]$values %in% unlist(select$by$values)))
  })
})

describe("the registry's columns", {
  it("has the contract's fields in use, but for the names reserved in the table", {
    states <- sm_column_states()
    expect_identical(names(states), c(map_table_names, later_tables()))
    for (table in map_table_names) {
      contract <- names(current_fields(sm_read("stage-map.json")$data[[table]]$fields))
      expect_setequal(names(states[[table]])[states[[table]] == "in use"], setdiff(contract, reserved[[table]]))
      expect_setequal(names(states[[table]])[states[[table]] == "reserved"], as.character(reserved[[table]]))
    }
    for (table in later_tables()) {
      expect_setequal(names(states[[table]]), reserved[[table]])
      expect_true(all(states[[table]] == "reserved"))
    }
    expect_identical(states$links[["item"]], "in use")
    expect_identical(states$stays[["item"]], "in use")
    expect_identical(states$items[["group"]], "in use")
    expect_identical(states$cards[["text"]], "in use")
    expect_identical(states$kinds[["end"]], "in use")
    expect_identical(states$kinds[["effect"]], "in use")
    expect_false("order" %in% unlist(lapply(states, names)))
    expect_identical(states$cards[["label"]], "in use")
  })

  it("takes a name out of the table that reserves it, and of no other", {
    expect_identical(unreserved_names(c("id", "gate"), "stages"), "id")
    expect_identical(unreserved_names(c("id", "group"), "links"), "id")
    expect_identical(unreserved_names(c("id", "gate"), "cards"), c("id", "gate"))
    expect_error(used_columns("groups"), "table")
  })
})

describe("the registry's Shiny inputs", {
  # The fields of `inputs` that are not inside another, and those inside `outer`.
  top <- function(fields) fields[!grepl("$", fields, fixed = TRUE)]
  inside <- function(fields, outer) sub("^[^$]*\\$", "", fields[startsWith(fields, paste0(outer, "$"))])
  # Expects `value`, what a handler gives for an event that says nothing, to hold the registry's fields with their
  # empty values.
  expect_empties <- function(value, input) {
    fields <- shiny_inputs[[input]]
    expect_identical(names(value), top(names(fields)))
    for (field in names(fields)) {
      path <- strsplit(field, "$", fixed = TRUE)[[1]]
      if (!fields[[field]]$type %in% c("record") && length(path) == 1L) {
        expect_identical(value[[path]], fields[[field]]$empty, info = field)
      } else if (length(path) == 2L && fields[[path[[1]]]]$type == "record") {
        expect_identical(value[[path[[1]]]][[path[[2]]]], fields[[field]]$empty, info = field)
      }
    }
    for (outer in names(Filter(function(field) field$type == "record", fields))) {
      expect_identical(names(value[[outer]]), inside(names(fields), outer), info = outer)
    }
  }

  it("gives each input's fields with their empty values, as the handlers give them", {
    expect_empties(sm_pick_value(list(), NULL, ""), "pick")
    expect_empties(sm_state_value(list(), NULL, ""), "state")
    for (input in c("selected", "hovered")) {
      expect_identical(sm_ids_value(list(), NULL, ""), shiny_inputs[[input]]$value$empty)
    }
    # The engine's `still` is `kept` in R.
    kept <- sm_pick_value(list(still = list()), NULL, "")$kept
    expect_identical(names(kept), inside(names(shiny_inputs$pick), "kept"))
    for (field in names(kept)) {
      expect_identical(kept[[field]], shiny_inputs$pick[[paste0("kept$", field)]]$empty, info = field)
    }
  })

  it("fills, for each kind of pick, the fields the registry says and no other", {
    # The engine's events as the page sends them: a card picked while a stage stays, a stage picked, all let go, a
    # link, a bundle and an item picked
    events <- list(
      card = list(
        kind = "card",
        id = "b",
        ids = list("a", "b"),
        items = list("p1"),
        from = "a",
        label = "B",
        by = "reader",
        still = list(kind = "stage", id = "s", ids = list("s"))
      ),
      stage = list(
        kind = "stage",
        ids = list(),
        stage = "s",
        from = "t",
        label = "S",
        by = "reader",
        still = list(kind = "card", id = "a", ids = list("a"))
      ),
      all = list(kind = "all", ids = list(), from = "a", by = "reader"),
      link = list(
        kind = "link",
        ids = list("a", "b"),
        links = list("1"),
        items = list("p1"),
        from = "a",
        label = "A to B",
        by = "reader",
        still = list(kind = "stage", id = "s", ids = list("s"))
      ),
      bundle = list(
        kind = "bundle",
        ids = list("a", "b", "c"),
        links = list("1", "2"),
        items = list("p1"),
        label = "2 links",
        by = "reader",
        still = list(kind = "stage", id = "s", ids = list("s"))
      ),
      item = list(
        kind = "item",
        ids = list("a", "b"),
        items = list("p1"),
        from = "p2",
        label = "Parcel",
        by = "reader",
        still = list(kind = "stage", id = "s", ids = list("s"))
      )
    )
    expect_setequal(names(shiny_pick_kinds), names(events))
    for (kind in names(events)) {
      value <- sm_pick_value(events[[kind]], NULL, "")
      filled <- Filter(function(field) !identical(value[[field]], shiny_inputs$pick[[field]]$empty), pick_fields)
      expect_setequal(filled, c("kind", shiny_pick_kinds[[kind]]))
    }
  })
})

describe("sm_style_hooks()", {
  it("gives the names a style can reach: the colour roles, the contract's tokens and the root's attribute", {
    hooks <- sm_style_hooks()
    expect_identical(names(hooks), c("colour_roles", "tokens", "root_attribute"))
    expect_identical(hooks$colour_roles, theme_role_names())
    expect_true("--stagemap-stage-map-card-radius" %in% hooks$tokens)
    expect_identical(hooks$root_attribute, "data-stagemap-visual")
  })
})
