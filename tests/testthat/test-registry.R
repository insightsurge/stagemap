reserved <- c("parent", "gate", "item", "group", "order", "actor", "planned_stage", "state", "effect", "need")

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
  it("are these ten", {
    expect_identical(reserved_columns, reserved)
  })

  it("says so once for each table and name, and keeps the column in R without sending it", {
    # Given cards with two reserved names and a lane table with one of them
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", order = 1:2, actor = "x", owner = "y")
    lanes <- data.frame(id = "l", label = "L", parent = "p")
    out <- reserved_messages(stage_map(cards, lanes = lanes))
    # Then there is one message for each, however many rows
    expect_length(out$messages, 3L)
    expect_match(out$messages[[1]], "cards$order", fixed = TRUE)
    expect_match(out$messages[[2]], "cards$actor", fixed = TRUE)
    expect_match(out$messages[[3]], "lanes$parent", fixed = TRUE)
    # And none of them is sent, while the R data keeps them; another unknown column says nothing
    expect_identical(names(data_of(out$value)$cards[[1]]), c("id", "label", "stage", "lane"))
    expect_identical(names(data_of(out$value)$lanes[[1]]), c("id", "label"))
    expect_identical(sm_tables(out$value)$cards$actor, c("x", "x"))
  })

  it("says how to send the column where lens can name it, and only there", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", state = "x")
    expect_match(reserved_messages(slim(cards = cards))$messages, "in `lens` to send it")
    lanes <- data.frame(id = "l", label = "L", parent = "p")
    expect_no_match(reserved_messages(slim(lanes = lanes))$messages, "lens")
  })

  it("is a message of the package's class", {
    expect_message(
      slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", state = "x")),
      class = "stagemap_message_reserved_column"
    )
    expect_message(
      slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", state = "x")),
      class = "stagemap_message"
    )
  })

  it("speaks of a layer's tables in the call that adds them, and of the cards no more", {
    map <- suppressMessages(
      slim(cards = data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", group = "g"))
    )
    links <- reserved_messages(add_links(map, data.frame(from = "a", to = "b", need = "n")))
    expect_length(links$messages, 1L)
    expect_match(links$messages, "links$need", fixed = TRUE)
    expect_identical(names(data_of(links$value)$links[[1]]), c("from", "to"))
    steps <- reserved_messages(add_steps(links$value, data.frame(id = "p", label = "P", effect = "e")))
    expect_length(steps$messages, 1L)
    expect_match(steps$messages, "steps$effect", fixed = TRUE)
    expect_length(reserved_messages(sm_highlight(steps$value, "a"))$messages, 0L)
  })

  it("keeps a reserved column out even when a later copy of the engine lists it", {
    fields <- sm_spec()$fields
    fields$cards$fields$gate <- list(type = "string", required = FALSE)
    local_spec(list(fields = fields))
    out <- reserved_messages(slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", gate = "g")))
    expect_null(data_of(out$value)$cards[[1]]$gate)
  })

  it("sends the column that lens names, whatever its name, without a message", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", group = "g")
    out <- reserved_messages(slim(cards = cards, lens = "group"))
    expect_length(out$messages, 0L)
    expect_identical(data_of(out$value)$cards[[1]]$group, "g")
  })

  it("says nothing of a column renamed away with column_names", {
    cards <- data.frame(id = "a", state = "A", stage = "s", lane = "l")
    expect_length(reserved_messages(slim(cards = cards, column_names = list(cards = c(label = "state"))))$messages, 0L)
  })

  it("checks the arguments of its helpers", {
    expect_error(inform_reserved_columns("cards"), "tables")
    expect_error(inform_reserved_columns(list(), lens = 1), "lens")
    expect_error(sm_unreserved_fields("cards"), "fields")
  })
})

describe("the registry's arguments", {
  # The functions that draw, extend or theme a map, from the exports themselves
  makers <- function() grep("_map$|^add_|^map_theme$", getNamespaceExports("stagemap"), value = TRUE)

  it("has every argument of every function that makes, extends or themes a map, but for the tables and ...", {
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
    expect_identical(values[["stage_map(layout)"]], c("grid", "levels", "dates"))
    expect_identical(values[["stage_map(orientation)"]], c("landscape", "portrait"))
    expect_true(sm_value_lists()[["stage_map(orientation)"]]$may_grow)
    expect_identical(values[["stage_map(motion)"]], c("on", "off"))
    expect_identical(values[["stage_map(bundle_links)"]], c("none", "trunk"))
    expect_identical(values[["stage_map(flow)"]], c("off", "on"))
    expect_identical(values[["sm_trace(direction)"]], eval(formals(sm_trace)$direction))
    expect_identical(values[["stage_map(density)"]], sm_spec()$fields$options$fields$density$values)
    expect_identical(values[["input$<id>_pick$kind"]], c("card", "stage", "all"))
    expect_identical(values[["input$<id>_pick$by"]], c("reader", "data"))
  })

  it("has a list for every column of a map's table whose values the engine's contract lists", {
    lists <- sm_value_lists()
    contract <- sm_read("stage-map.json")$data
    for (table in intersect(names(contract), map_table_names)) {
      for (column in setdiff(names(contract[[table]]$fields), reserved_columns)) {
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
  it("has the contract's fields in use, but for the reserved names, which every table sets aside", {
    states <- sm_column_states()
    expect_identical(names(states), map_table_names)
    for (table in map_table_names) {
      contract <- names(current_fields(sm_read("stage-map.json")$data[[table]]$fields))
      expect_setequal(names(states[[table]])[states[[table]] == "in use"], setdiff(contract, reserved))
      expect_setequal(names(states[[table]])[states[[table]] == "reserved"], reserved)
    }
    expect_identical(states$links[["item"]], "reserved")
    expect_identical(states$cards[["label"]], "in use")
  })

  it("names the feature of every reserved name", {
    expect_identical(names(reserved_features), reserved)
    expect_true(all(nzchar(reserved_features)))
    expect_identical(unreserved_names(c("id", "gate")), "id")
    expect_error(used_columns("items"), "table")
    expect_error(unreserved_names(1), "names")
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
    still <- sm_pick_value(list(still = list()), NULL, "")$still
    expect_identical(names(still), inside(names(shiny_inputs$pick), "still"))
    for (field in names(still)) {
      expect_identical(still[[field]], shiny_inputs$pick[[paste0("still$", field)]]$empty, info = field)
    }
  })

  it("fills, for each kind of pick, the fields the registry says and no other", {
    # The engine's events as the page sends them: a card picked while a stage stays, a stage picked, and all let go
    events <- list(
      card = list(
        kind = "card",
        id = "b",
        ids = list("a", "b"),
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
      all = list(kind = "all", ids = list(), from = "a", by = "reader")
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
