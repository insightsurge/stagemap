skip_if_not_installed("shiny")

# The commands a session sent, one per message: the command name, and its data as a list (NULL for no data).
commands <- function(session) {
  session$flush()
  lapply(session$sent, function(sent) {
    list(command = sent$message$command, data = as_list(sent$message$data))
  })
}

# A proxy on a recording session, and the session.
fake_proxy <- function() {
  session <- fake_session()
  list(proxy = new_sm_proxy("map", session = session), session = session)
}

cards3 <- data.frame(id = c("a", "b", "c"), label = c("A", "B", "C"), stage = "s", lane = "l")

describe("sm_output()", {
  it("makes the markup a render function fills, with the widget's class and id", {
    html <- as.character(sm_output("map", "100%", "auto"))
    expect_match(html, "id=\"map\"", fixed = TRUE)
    expect_match(html, "stage_map", fixed = TRUE)
    expect_match(html, "html-widget-output", fixed = TRUE)
    expect_no_match(html, "overflow: auto", fixed = TRUE)
  })

  it("takes full width and the height of its content when called with the id alone", {
    html <- as.character(sm_output("map"))
    expect_match(html, "width:100%", fixed = TRUE)
    expect_match(html, "height:auto", fixed = TRUE)
    expect_no_match(html, "overflow: auto", fixed = TRUE)
  })

  it("takes the width and the height by position, as DT, plotly and leaflet do", {
    html <- as.character(sm_output("map", "50%", "480px"))
    expect_match(html, "width:50%", fixed = TRUE)
    expect_match(html, "height:480px", fixed = TRUE)
  })

  it("makes a fixed height a box that scrolls inside", {
    expect_match(as.character(sm_output("map", "100%", "300px")), "overflow: auto", fixed = TRUE)
  })

  it("loads the widget's files with the page", {
    deps <- htmltools::findDependencies(sm_output("map"))
    expect_true("stage_map-binding" %in% vapply(deps, function(dep) dep$name, ""))
  })

  it("brings the engine's files with the output, not only with the first map (a Content-Security-Policy)", {
    deps <- htmltools::findDependencies(sm_output("map", height = "300px"))
    expect_true("stagemap" %in% vapply(deps, function(dep) dep$name, ""))
  })

  it("checks its arguments", {
    expect_error(sm_output(1, "100%", "auto"), "output_id")
    expect_error(sm_output(""), "output_id")
    expect_error(sm_output("map", TRUE, "auto"), "width")
    expect_error(sm_output("map", height = TRUE), "height")
  })

  it("wants a width and a height, and refuses NULL for either", {
    expect_error(sm_output("map", width = NULL), "width")
    expect_error(sm_output("map", height = NULL), "height")
    expect_error(sm_output("map", NULL, NULL), "width")
  })
})

describe("sm_render()", {
  it("makes a render function from an expression, or from a quoted one", {
    expect_s3_class(sm_render(stage_map(cards3)), "shiny.render.function")
    expect_s3_class(sm_render(quote(stage_map(cards3)), quoted = TRUE), "shiny.render.function")
  })

  it("sends a portrait map to the output with its orientation", {
    shiny::testServer(
      function(input, output, session) {
        output$map <- sm_render(stage_map(cards3, options = map_options(orientation = "portrait")))
      },
      {
        x <- jsonlite::fromJSON(output$map, simplifyVector = FALSE)$x
        expect_identical(x$data$options$orientation, "portrait")
      }
    )
  })

  it("lets an output show nothing for NULL", {
    shiny::testServer(
      function(input, output, session) {
        output$map <- sm_render(NULL)
      },
      {
        expect_no_error(output$map)
      }
    )
  })

  it("draws the map the expression gives, in the environment given", {
    shiny::testServer(
      function(input, output, session) {
        scope <- new.env()
        scope$cards <- cards3
        output$map <- sm_render(stage_map(cards), env = scope)
      },
      {
        x <- jsonlite::fromJSON(output$map, simplifyVector = FALSE)$x
        expect_length(x$data$cards, 3L)
      }
    )
  })

  it("counts renders in the session and writes the number into the widget", {
    shiny::testServer(
      function(input, output, session) {
        again <- shiny::reactiveVal(0)
        output$map <- sm_render({
          again()
          stage_map(cards3)
        })
      },
      {
        stamp <- function() jsonlite::fromJSON(output$map, simplifyVector = FALSE)$x$stamp
        expect_identical(stamp(), 1L)
        again(1)
        session$flushReact()
        expect_identical(stamp(), 2L)
      }
    )
  })

  it("asks the engine to follow the colours of the page in Shiny, unless the widget has a look of its own", {
    shiny::testServer(
      function(input, output, session) {
        output$plain <- sm_render(stage_map(cards3))
        output$dark <- sm_render({
          widget <- stage_map(cards3)
          widget$x$look <- list(mode = "dark")
          widget
        })
      },
      {
        look <- function(id) jsonlite::fromJSON(output[[id]], simplifyVector = FALSE)$x$look
        expect_identical(look("plain"), list(mode = "host"))
        expect_identical(look("dark"), list(mode = "dark"))
      }
    )
  })

  it("refuses anything but this package's widget, with the class stagemap_error_widget", {
    shiny::testServer(
      function(input, output, session) {
        output$map <- sm_render(data.frame(a = 1))
      },
      {
        expect_error(output$map, class = "stagemap_error_widget")
      }
    )
  })

  it("draws a map that arrives as a promise, stamped in the session, and refuses a promise of something else", {
    skip_if_not_installed("promises")
    shiny::testServer(
      function(input, output, session) {
        output$late <- sm_render(promises::promise_resolve(stage_map(cards3)))
        output$wrong <- sm_render(promises::promise_resolve(data.frame(a = 1)))
      },
      {
        expect_identical(jsonlite::fromJSON(output$late, simplifyVector = FALSE)$x$stamp, 1L)
        expect_identical(
          jsonlite::fromJSON(output$late, simplifyVector = FALSE)$x$look,
          list(mode = "host")
        )
        expect_error(output$wrong, class = "stagemap_error_widget")
      }
    )
  })

  it("checks its arguments", {
    expect_error(sm_render(NULL, env = 1), "env")
    expect_error(sm_render(NULL, quoted = "yes"), "quoted")
  })
})

describe("sm_proxy()", {
  it("makes a proxy from the id and the session, as positional calls", {
    session <- fake_session()
    proxy <- sm_proxy("map", session)
    expect_s3_class(proxy, "stagemap_proxy")
    expect_identical(proxy$id, "mod-map")
    expect_identical(proxy$session, session)
    expect_true(proxy$defer)
  })

  it("takes defer_until_flush by name only", {
    expect_false(sm_proxy("map", fake_session(), defer_until_flush = FALSE)$defer)
    expect_error(sm_proxy("map", fake_session(), FALSE), class = "stagemap_error_dots")
  })

  it("takes the current session by default, and the plain or the namespaced id in a module", {
    shiny::testServer(
      function(id) {
        shiny::moduleServer(id, function(input, output, session) {
          session$userData$ids <- c(sm_proxy("map")$id, sm_proxy(session$ns("map"))$id)
          session$userData$prefix <- session$ns("")
        })
      },
      {
        expect_identical(session$userData$ids, paste0(session$userData$prefix, c("map", "map")))
      },
      args = list(id = "inner")
    )
  })

  it("checks its arguments, and says it needs a session outside the server", {
    expect_error(sm_proxy(1, fake_session()), "output_id")
    expect_error(sm_proxy("", fake_session()), "output_id")
    expect_error(sm_proxy("map", NULL), "session")
    expect_error(sm_proxy("map"), "session")
    expect_error(sm_proxy("map", fake_session(), defer_until_flush = NA), "defer_until_flush")
  })
})

describe("sm_select()", {
  it("sends the cards as one command, the last as the lead, and returns the proxy invisibly", {
    p <- fake_proxy()
    expect_invisible(result <- sm_select(p$proxy, c("a", "b")))
    expect_identical(result, p$proxy)
    expect_identical(
      commands(p$session),
      list(list(command = "select", data = list(kind = "card", ids = list("a", "b"))))
    )
  })

  it("sends one id as a list of one", {
    p <- fake_proxy()
    sm_select(p$proxy, "a")
    expect_identical(commands(p$session)[[1]]$data$ids, list("a"))
  })

  it("lets go for NULL and for a vector of length zero: the command goes with no data", {
    for (none in list(NULL, character(), integer())) {
      p <- fake_proxy()
      sm_select(p$proxy, none)
      expect_identical(commands(p$session), list(list(command = "select", data = NULL)))
    }
  })

  it("refuses an empty value of another type, as it refuses a full one, in every verb that takes ids or words", {
    p <- fake_proxy()
    for (wrong in list(list(), data.frame(), logical(0))) {
      expect_error(sm_select(p$proxy, wrong), "ids")
      expect_error(sm_highlight(p$proxy, wrong), "ids")
      expect_error(sm_hide(p$proxy, wrong), "ids")
      expect_error(sm_focus(p$proxy, kinds = wrong), "kinds")
      expect_error(sm_focus(p$proxy, values = wrong), "values")
      expect_error(sm_fold(p$proxy, stages = wrong), "stages")
    }
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("refuses blank text, the no-break space included, in words, reasons and the focus column", {
    p <- fake_proxy()
    expect_error(sm_focus(p$proxy, values = "\u00a0"), "values")
    expect_error(sm_disable(p$proxy, "a", reason = "\u00a0"), "reason")
    expect_error(sm_focus(p$proxy, values = "Ann", column = "   "), "column")
    expect_error(sm_focus(p$proxy, values = "Ann", column = "\u00a0"), "column")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("takes a pick record and sends it as the engine's select record, so a saved pick comes back as itself", {
    p <- fake_proxy()
    state <- sm_state_value(
      list(kind = "link", id = NULL, ids = list("a", "b"), links = list("ab"), items = list(), stage = NULL),
      NULL,
      "s"
    )
    sm_select(p$proxy, state)
    expect_identical(
      commands(p$session)[[1]],
      list(command = "select", data = list(kind = "link", ids = list("a", "b"), links = list("ab")))
    )
    pick <- sm_pick_value(list(kind = "stage", stage = "check", from = "a", by = "reader"), NULL, "p")
    sm_select(p$proxy, pick)
    expect_identical(commands(p$session)[[2]]$data, list(kind = "stage", stage = "check"))
    sm_select(p$proxy, list(kind = "item", id = NULL, ids = list("a"), items = list("p1")))
    expect_identical(commands(p$session)[[3]]$data, list(kind = "item", ids = list("a"), items = list("p1")))
    sm_select(p$proxy, list(kind = "card", id = "b", ids = c("a", "b")))
    expect_identical(commands(p$session)[[4]]$data, list(kind = "card", id = "b", ids = list("a", "b")))
  })

  it("picks a bundle's cards, and lets go for a record of all or of a bundle with no cards", {
    p <- fake_proxy()
    sm_select(p$proxy, list(kind = "bundle", ids = c("a", "b"), links = c("1", "2")))
    expect_identical(commands(p$session)[[1]]$data, list(kind = "card", ids = list("a", "b")))
    for (nothing in list(list(kind = "all"), list(kind = "bundle", ids = character()))) {
      sm_select(p$proxy, nothing)
    }
    expect_identical(vapply(commands(p$session)[-1], function(c) is.null(c$data), NA), c(TRUE, TRUE))
  })

  it("checks a pick record's fields", {
    p <- fake_proxy()
    expect_error(sm_select(p$proxy, list(kind = "zone")), "ids\\$kind")
    # A named list without a kind is no pick record: an error, never a silent let-go
    expect_error(sm_select(p$proxy, list(ids = "a")), "ids\\$kind")
    expect_error(sm_select(p$proxy, list(kind = NULL, ids = character())), "ids\\$kind")
    expect_error(sm_select(p$proxy, list(kind = "stage", stage = c("a", "b"))), "ids\\$stage")
    expect_error(sm_select(p$proxy, list(kind = "card", id = "", ids = "a")), "ids\\$id")
    expect_error(sm_select(p$proxy, list(kind = "link", links = list(TRUE))), "ids\\$links")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("takes whole numbers as text, and the same id once", {
    p <- fake_proxy()
    sm_select(p$proxy, c(7, 100000, 7))
    expect_identical(commands(p$session)[[1]]$data$ids, list("7", "100000"))
    p <- fake_proxy()
    sm_select(p$proxy, 3L)
    expect_identical(commands(p$session)[[1]]$data$ids, list("3"))
  })

  it("takes whole numbers of any size, as stage_map() does, and factors as their labels", {
    p <- fake_proxy()
    sm_select(p$proxy, c(3e9, 2^40))
    expect_identical(commands(p$session)[[1]]$data$ids, list("3000000000", "1099511627776"))
    p <- fake_proxy()
    sm_select(p$proxy, factor(c("b", "a"), levels = c("b", "a")))
    expect_identical(commands(p$session)[[1]]$data$ids, list("b", "a"))
    expect_error(sm_select(p$proxy, c(1, Inf)), "ids")
    expect_error(sm_select(p$proxy, NaN), "ids")
  })

  it("has no default for ids, so a forgotten argument is an error and never a clear", {
    p <- fake_proxy()
    expect_error(sm_select(p$proxy), "ids")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("refuses ids that are not text or whole numbers, or have a missing one or a blank", {
    p <- fake_proxy()
    expect_error(sm_select(p$proxy, 1.5), "ids")
    expect_error(sm_select(p$proxy, TRUE), "ids")
    expect_error(sm_select(p$proxy, NA), "ids")
    expect_error(sm_select(p$proxy, c("a", NA)), "ids")
    expect_error(sm_select(p$proxy, ""), "ids")
    expect_error(sm_select(p$proxy, list("a")), "ids")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("takes a widget too, and returns it with the pick for the first draw (see test-sm_start.R)", {
    expect_s3_class(sm_select(stage_map(cards3), "a"), "stagemap_widget")
  })

  it("stops with stagemap_error_widget for anything else as the map", {
    error <- expect_error(sm_select("map", "a"), class = "stagemap_error_widget")
    expect_match(conditionMessage(error), "character", fixed = TRUE)
    expect_error(sm_select(NULL, "a"), class = "stagemap_error_widget")
  })

  it("checks the map before the ids", {
    expect_error(sm_select("map", NA), class = "stagemap_error_widget")
  })

  it("stamps the command with the revision of the reader's choice that R has seen", {
    session <- fake_session(input = list(map_stagemap_revision = 4L))
    sm_select(new_sm_proxy("map", session = session), "a")
    session$flush()
    expect_identical(session$sent[[1]]$message$revision, 4L)
  })
})

describe("sm_highlight() on a proxy", {
  it("sends the ids as one command, and returns the proxy invisibly", {
    p <- fake_proxy()
    expect_invisible(result <- sm_highlight(p$proxy, c("a", "b")))
    expect_identical(result, p$proxy)
    expect_identical(commands(p$session), list(list(command = "highlight", data = list(ids = list("a", "b")))))
  })

  it("sends links as link ids, as text, with the ids", {
    p <- fake_proxy()
    sm_highlight(p$proxy, c("a", "b", "c"), links = c("ab", "bc"))
    expect_identical(commands(p$session)[[1]]$data, list(ids = list("a", "b", "c"), links = list("ab", "bc")))
    p <- fake_proxy()
    sm_highlight(p$proxy, c(1, 2), links = 1)
    expect_identical(commands(p$session)[[1]]$data$links, list("1"))
  })

  it("lets go for NULL and for a vector of length zero", {
    for (none in list(NULL, character(), integer())) {
      p <- fake_proxy()
      sm_highlight(p$proxy, none)
      expect_identical(commands(p$session), list(list(command = "highlight", data = NULL)))
    }
  })

  it("takes links of length zero as none, also with no ids, so the state's empty links go back as they are", {
    p <- fake_proxy()
    sm_highlight(p$proxy, c("a", "b"), links = character())
    sm_highlight(p$proxy, character(), links = character())
    sent <- commands(p$session)
    expect_identical(sent[[1]]$data, list(ids = list("a", "b")))
    expect_null(sent[[2]]$data)
  })

  it("refuses links with no ids, with stagemap_error_data", {
    p <- fake_proxy()
    error <- expect_error(sm_highlight(p$proxy, NULL, links = "ab"), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "ids", fixed = TRUE)
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("checks the links like ids, and that it has no stray arguments", {
    p <- fake_proxy()
    for (links in list(data.frame(from = "a", to = "b"), NA_character_, "", "  ", 1.5, TRUE)) {
      expect_error(sm_highlight(p$proxy, "a", links = links), "links")
    }
    expect_error(sm_highlight(p$proxy, "a", "ab"), class = "stagemap_error_dots")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("refuses empty and blank ids, and takes whole numbers of any size, in every verb", {
    p <- fake_proxy()
    expect_error(sm_select(p$proxy, ""), "ids")
    expect_error(sm_highlight(p$proxy, c("a", "  ")), "ids")
    expect_error(sm_show(p$proxy, " "), "ids")
    expect_error(sm_hide(p$proxy, ""), "ids")
    expect_error(sm_enable(p$proxy, "\t"), "ids")
    expect_error(sm_disable(p$proxy, "", "why"), "ids")
    expect_error(sm_highlight(p$proxy, c("a", "b"), links = " "), "links")
    expect_length(p$session$flush_callbacks, 0L)
    sm_select(p$proxy, c(3e9, 1e12))
    expect_identical(commands(p$session)[[1]]$data$ids, list("3000000000", "1000000000000"))
  })

  it("takes factors in the ids and the links", {
    p <- fake_proxy()
    sm_highlight(p$proxy, factor(c("a", "b")), links = factor("ab"))
    sent <- commands(p$session)[[1]]$data
    expect_identical(sent$ids, list("a", "b"))
    expect_identical(sent$links, list("ab"))
  })

  it("has no default for ids", {
    expect_error(sm_highlight(fake_proxy()$proxy), "ids")
  })

  it("stops with stagemap_error_widget for something that is neither a proxy nor a widget", {
    expect_error(sm_highlight(list(), "a"), class = "stagemap_error_widget")
  })
})

describe("sm_highlight() on a widget", {
  data_highlight <- function(map) data_of(map)$options$highlight

  it("sets what is lit from the first draw, with ids as text, and returns the widget", {
    map <- sm_highlight(stage_map(cards3), c("a", "b"))
    expect_s3_class(map, "stagemap_widget")
    expect_identical(data_highlight(map), list(ids = list("a", "b")))
  })

  it("sends links as link ids: a link's id, else its row number", {
    linked <- stage_map(cards3) |>
      add_links(data.frame(id = c("ab", NA), from = c("a", "b"), to = c("b", "c")))
    map <- sm_highlight(linked, c("a", "b", "c"), links = c("ab", "2"))
    expect_identical(data_highlight(map), list(ids = list("a", "b", "c"), links = list("ab", "2")))
    expect_identical(map_link_ids(sm_widget_data(linked)), c("ab", "2"))
  })

  it("names a link without an id row:<n> when another link has <n> as its id, as the engine does, both ways", {
    # Given the second link's own id is "1", the first link's row number
    map <- stage_map(data.frame(id = c("a", "b", "c"), label = c("A", "B", "C"), stage = "s", lane = "l")) |>
      add_links(data.frame(from = c("a", "b"), to = c("b", "c"), id = c(NA, "1")))
    # Then the first link is "row:1" and "1" is the second, so each lights its own pair
    expect_identical(map_link_ids(sm_widget_data(map)), c("row:1", "1"))
    expect_identical(data_highlight(sm_highlight(map, c("a", "b"), links = "row:1"))$links, list("row:1"))
    expect_identical(data_highlight(sm_highlight(map, c("b", "c"), links = "1"))$links, list("1"))
    expect_error(sm_highlight(map, c("a", "b"), links = "1"), class = "stagemap_error_data")
    # And a name that is taken twice over gets row: again
    taken <- add_links(
      stage_map(data.frame(id = c("a", "b", "c"), label = "X", stage = "s", lane = "l")),
      data.frame(from = c("a", "b", "a"), to = c("b", "c", "c"), id = c(NA, "1", "row:1"))
    )
    expect_identical(map_link_ids(sm_widget_data(taken)), c("row:row:1", "1", "row:1"))
  })

  it("refuses a link the map does not have, with stagemap_error_id", {
    linked <- stage_map(cards3) |> add_links(data.frame(id = "ab", from = "a", to = "b"))
    error <- expect_error(sm_highlight(linked, c("a", "b"), links = c("ab", "1")), class = "stagemap_error_id")
    expect_match(conditionMessage(error), "\"1\"", fixed = TRUE)
    expect_error(sm_highlight(stage_map(cards3), "a", links = "1"), class = "stagemap_error_id")
    expect_identical(map_link_ids(sm_widget_data(stage_map(cards3))), character())
  })

  it("takes ids given as numbers for cards whose ids are numbers", {
    map <- stage_map(data.frame(id = 1:2, label = c("A", "B"), stage = "s", lane = "l"))
    expect_identical(data_highlight(sm_highlight(map, c(1, 2))), list(ids = list("1", "2")))
  })

  it("replaces what an earlier call lit, and lets go for no ids", {
    map <- sm_highlight(stage_map(cards3), c("a", "b"))
    expect_identical(data_highlight(sm_highlight(map, "c")), list(ids = list("c")))
    expect_null(data_highlight(sm_highlight(map, NULL)))
    expect_null(data_highlight(sm_highlight(map, character())))
  })

  it("keeps the rest of the map: its layers, its size and its element id, and what a later layer adds", {
    map <- stage_map(cards3, height = 300, element_id = "mine", options = map_options(panels = FALSE)) |>
      sm_highlight("a") |>
      add_links(data.frame(from = "a", to = "b"))
    expect_identical(map$elementId, "mine")
    expect_identical(map$height, 300)
    expect_identical(data_highlight(map), list(ids = list("a")))
    expect_length(data_of(map)$links, 1L)
    expect_true(all(c("details", "stage", "zones") %in% hosted_of(map)))
  })

  it("checks the ids against the map, with stagemap_error_id, naming the ones it lacks", {
    error <- expect_error(sm_highlight(stage_map(cards3), c("a", "ghost", "x")), class = "stagemap_error_id")
    expect_match(conditionMessage(error), "ghost", fixed = TRUE)
    expect_match(conditionMessage(error), "x", fixed = TRUE)
    expect_identical(error$call[[1]], quote(sm_highlight))
  })

  it("refuses an NA among the ids and a link that leaves the ids, with the same errors as for a proxy", {
    map <- stage_map(cards3)
    expect_error(sm_highlight(map, c("a", NA)), "ids")
    linked <- add_links(map, data.frame(from = "a", to = "b"))
    error <- expect_error(sm_highlight(linked, "a", links = "1"), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "\"b\"", fixed = TRUE)
  })

  it("does not warn about names the map already dropped", {
    map <- stage_map(cards3, statuses = c(done = "Pass"))
    expect_no_warning(sm_highlight(map, "a"))
  })
})

describe("sm_show(), sm_hide() and sm_enable()", {
  it("send one command for each id, in order", {
    for (verb in c("show", "hide", "enable")) {
      p <- fake_proxy()
      expect_invisible(result <- get(paste0("sm_", verb))(p$proxy, c("a", "b", "c")))
      expect_identical(result, p$proxy)
      expect_identical(
        commands(p$session),
        lapply(c("a", "b", "c"), function(id) list(command = verb, data = list(id = id))),
        info = verb
      )
    }
  })

  it("do nothing for NULL and for a vector of length zero", {
    for (verb in c("show", "hide", "enable")) {
      p <- fake_proxy()
      get(paste0("sm_", verb))(p$proxy, NULL)
      get(paste0("sm_", verb))(p$proxy, character())
      expect_length(p$session$flush_callbacks, 0L)
      expect_length(p$session$sent, 0L)
    }
  })

  it("take whole numbers as text and send a repeated id once", {
    p <- fake_proxy()
    sm_hide(p$proxy, c(7, 7, 8))
    expect_identical(vapply(commands(p$session), function(x) x$data$id, ""), c("7", "8"))
  })

  it("have no default for ids, and refuse a missing one", {
    p <- fake_proxy()
    for (verb in c("show", "hide", "enable")) {
      expect_error(get(paste0("sm_", verb))(p$proxy), "ids", info = verb)
      expect_error(get(paste0("sm_", verb))(p$proxy, NA), "ids", info = verb)
    }
  })

  it("stop with stagemap_error_widget for what is neither a proxy nor a widget", {
    expect_error(sm_hide("a", "a"), class = "stagemap_error_widget")
  })

  it("send 5000 ids as 5000 commands, in one message at the flush", {
    p <- fake_proxy()
    ids <- sprintf("card-%d", seq_len(5000))
    sm_hide(p$proxy, ids)
    expect_length(p$session$flush_callbacks, 1L)
    p$session$flush()
    expect_length(p$session$sent, 5000L)
    expect_length(p$session$raw, 1L)
  })
})

describe("the ... of sm_select() and sm_disable()", {
  it("must stay empty, after ids and after reason", {
    p <- fake_proxy()
    expect_error(sm_select(p$proxy, "a", "b"), class = "stagemap_error_dots")
    expect_error(sm_select(p$proxy, "a", lead = "a"), "lead", class = "stagemap_error_dots")
    expect_error(sm_disable(p$proxy, "a", "No", "more"), class = "stagemap_error_dots")
    expect_error(sm_disable(p$proxy, "a", "No", why = "x"), "why", class = "stagemap_error_dots")
  })
})

describe("sm_disable()", {
  it("sends one command for each id with the reason, and returns the proxy invisibly", {
    p <- fake_proxy()
    expect_invisible(result <- sm_disable(p$proxy, c("a", "b"), "Waiting for review"))
    expect_identical(result, p$proxy)
    expect_identical(
      commands(p$session),
      list(
        list(command = "disable", data = list(id = "a", reason = "Waiting for review")),
        list(command = "disable", data = list(id = "b", reason = "Waiting for review"))
      )
    )
  })

  it("takes one reason for each id", {
    p <- fake_proxy()
    sm_disable(p$proxy, c("a", "b"), c("No data", "Not started"))
    expect_identical(
      vapply(commands(p$session), function(x) x$data$reason, ""),
      c("No data", "Not started")
    )
  })

  it("refuses reasons that are not one, or one for each id", {
    p <- fake_proxy()
    expect_error(sm_disable(p$proxy, c("a", "b", "c"), c("x", "y")), "reason")
    expect_error(sm_disable(p$proxy, NULL, c("x", "y")), "reason")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("refuses a reason that is blank after trimming, missing or not text, and has no default for it", {
    p <- fake_proxy()
    expect_error(sm_disable(p$proxy, "a", ""), "reason")
    expect_error(sm_disable(p$proxy, "a", "  \t "), "reason")
    expect_error(sm_disable(p$proxy, c("a", "b"), c("fine", " ")), "reason")
    expect_error(sm_disable(p$proxy, "a", NA_character_), "reason")
    expect_error(sm_disable(p$proxy, "a", 1), "reason")
    expect_error(sm_disable(p$proxy, "a", character()), "reason")
    expect_error(sm_disable(p$proxy, "a"), "reason")
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("does nothing for no ids, but still wants a reason", {
    p <- fake_proxy()
    sm_disable(p$proxy, NULL, "x")
    sm_disable(p$proxy, character(), "x")
    expect_length(p$session$flush_callbacks, 0L)
    expect_error(sm_disable(p$proxy, NULL), "reason")
  })

  it("counts the reasons against the ids as given, then sends a repeated id once", {
    p <- fake_proxy()
    sm_disable(p$proxy, c("a", "a", "b"), c("first", "second", "third"))
    expect_identical(
      lapply(commands(p$session), function(x) x$data),
      list(list(id = "a", reason = "first"), list(id = "b", reason = "third"))
    )
    expect_error(sm_disable(fake_proxy()$proxy, c("a", "a"), c("x", "y", "z")), "reason")
    expect_error(sm_disable(fake_proxy()$proxy, c("a", "a", "b"), c("x", "y")), "reason")
  })

  it("has no default for ids", {
    expect_error(sm_disable(fake_proxy()$proxy, reason = "x"), "ids")
    expect_error(sm_disable(stage_map(cards3), reason = "x"), "ids")
  })
})

describe("the verbs together", {
  it("pipe, and send their commands in call order in one flush", {
    p <- fake_proxy()
    p$proxy |>
      sm_select("a") |>
      sm_highlight(c("a", "b")) |>
      sm_hide("c") |>
      sm_disable("b", "No") |>
      sm_enable("b") |>
      sm_show("c")
    expect_length(p$session$flush_callbacks, 1L)
    expect_identical(
      vapply(commands(p$session), function(x) x$command, ""),
      c("select", "highlight", "hide", "disable", "enable", "show")
    )
  })

  it("send commands the engine's contract lists, and never warn", {
    p <- fake_proxy()
    expect_no_warning({
      sm_focus(p$proxy, kinds = "hand")
      sm_fold(p$proxy, stages = "w")
      sm_unfold(p$proxy, lanes = "docs")
      sm_select(p$proxy, "a")
      sm_highlight(p$proxy, "a")
      sm_show(p$proxy, "a")
      sm_hide(p$proxy, "a")
      sm_enable(p$proxy, "a")
      sm_disable(p$proxy, "a", "x")
    })
    expect_true(all(vapply(commands(p$session), function(x) x$command, "") %in% sm_spec()$commands))
  })

  it("name the verb a user called in a warning about a command", {
    local_spec(list(commands = "select"))
    p <- fake_proxy()
    warning <- expect_warning(sm_hide(p$proxy, "a"), class = "stagemap_warning_command")
    expect_identical(warning$call[[1]], quote(sm_hide))
  })
})

describe("sm_focus()", {
  it("sends the whole focus in one command, and returns the proxy invisibly", {
    p <- fake_proxy()
    expect_invisible(
      result <- sm_focus(p$proxy, kinds = "hand", statuses = c("done", "done"), values = "Ann", column = "owner")
    )
    expect_identical(result, p$proxy)
    expect_identical(
      commands(p$session),
      list(list(
        command = "focus",
        data = list(kinds = list("hand"), statuses = list("done"), column = "owner", values = list("Ann"))
      ))
    )
  })

  it("leaves out what focuses on nothing, and lets go of everything with no argument", {
    p <- fake_proxy()
    sm_focus(p$proxy, kinds = character(), values = "Ann")
    sm_focus(p$proxy)
    sm_focus(p$proxy, statuses = NULL, values = character(), column = "owner")
    p$session$flush()
    sent <- lapply(p$session$sent, function(one) unclass(one$message$data))
    expect_identical(sent, list("{\"values\":[\"Ann\"]}", "null", "null"))
  })

  it("sends names on its arguments as plain words", {
    p <- fake_proxy()
    sm_focus(
      p$proxy,
      kinds = c(k = "hand"),
      statuses = c(s = "done"),
      values = c(v = "Ann"),
      column = c(name = "owner")
    )
    p$session$flush()
    expect_identical(
      unclass(p$session$sent[[1]]$message$data),
      "{\"kinds\":[\"hand\"],\"statuses\":[\"done\"],\"column\":\"owner\",\"values\":[\"Ann\"]}"
    )
  })

  it("takes numbers and factors as words, written as the cards' column writes them", {
    p <- fake_proxy()
    sm_focus(p$proxy, kinds = factor("hand"), statuses = 7, values = c(100000, 2.5), column = character())
    expect_identical(
      commands(p$session)[[1]]$data,
      list(kinds = list("hand"), statuses = list("7"), values = list("100000", "2.5"))
    )
    sm_focus(p$proxy, values = factor("Bo"))
    expect_identical(commands(p$session)[[2]]$data, list(values = list("Bo")))
  })

  it("refuses what is not a proxy, a positional focus and arguments of the wrong kind", {
    proxy <- fake_proxy()$proxy
    expect_error(sm_focus("map"), class = "stagemap_error_widget")
    expect_error(sm_focus(proxy, "hand"), class = "stagemap_error_dots")
    expect_error(sm_focus(proxy, kinds = NA), "kinds")
    expect_error(sm_focus(proxy, statuses = ""), "statuses")
    expect_error(sm_focus(proxy, values = NA_character_), "values")
    expect_error(sm_focus(proxy, values = " "), "values")
    expect_error(sm_focus(proxy, values = Inf), "values")
    expect_error(sm_focus(proxy, values = TRUE), "values")
    expect_error(sm_focus(proxy, column = c("a", "b")), "column")
    expect_error(sm_focus(proxy, column = ""), "column")
    expect_error(sm_focus(proxy, column = 1), "column")
    expect_error(sm_focus(proxy, column = NA), "column")
    expect_error(sm_focus(proxy, column = NA_character_), "column")
  })
})

describe("sm_fold() and sm_unfold()", {
  it("send one command for each id, with its kind, stages first, and return the proxy invisibly", {
    for (verb in c("fold", "unfold")) {
      p <- fake_proxy()
      expect_invisible(result <- get(paste0("sm_", verb))(p$proxy, stages = c("w", "c", "w"), lanes = 7))
      expect_identical(result, p$proxy)
      expect_identical(
        commands(p$session),
        list(
          list(command = verb, data = list(id = "w", kind = "stage")),
          list(command = verb, data = list(id = "c", kind = "stage")),
          list(command = verb, data = list(id = "7", kind = "lane"))
        ),
        info = verb
      )
    }
  })

  it("send one command with no id for TRUE, which means every stage or lane", {
    for (verb in c("fold", "unfold")) {
      p <- fake_proxy()
      expect_invisible(result <- get(paste0("sm_", verb))(p$proxy, stages = TRUE, lanes = TRUE))
      expect_identical(result, p$proxy)
      expect_identical(
        commands(p$session),
        list(list(command = verb, data = list(kind = "stage")), list(command = verb, data = list(kind = "lane"))),
        info = verb
      )
      expect_identical(unclass(p$session$sent[[1]]$message$data), "{\"kind\":\"stage\"}", info = verb)
    }
  })

  it("take every one of a kind beside ids of the other", {
    p <- fake_proxy()
    sm_fold(p$proxy, stages = TRUE, lanes = "docs")
    sm_unfold(p$proxy, stages = "w", lanes = TRUE)
    expect_identical(
      commands(p$session),
      list(
        list(command = "fold", data = list(kind = "stage")),
        list(command = "fold", data = list(id = "docs", kind = "lane")),
        list(command = "unfold", data = list(id = "w", kind = "stage")),
        list(command = "unfold", data = list(kind = "lane"))
      )
    )
  })

  it("send nothing with no id, and return the proxy invisibly, so the folds of the state go back as they are", {
    p <- fake_proxy()
    none <- list(stages = character(), lanes = character())
    for (verb in list(sm_fold, sm_unfold)) {
      expect_invisible(result <- verb(p$proxy))
      expect_identical(result, p$proxy)
      expect_identical(do.call(verb, c(list(p$proxy), none)), p$proxy)
    }
    expect_length(p$session$flush_callbacks, 0L)
  })

  it("refuse what is not a proxy, positional ids and ids of the wrong kind", {
    proxy <- fake_proxy()$proxy
    for (verb in list(sm_fold, sm_unfold)) {
      expect_error(verb(stage_map(cards3), stages = "w"), class = "stagemap_error_id")
      expect_error(verb(proxy, "w"), class = "stagemap_error_dots")
      expect_error(verb(proxy, stages = NA), "stages")
      expect_error(verb(proxy, lanes = ""), "lanes")
      expect_error(verb(proxy, lanes = NA), "lanes")
      expect_error(verb(proxy, stages = FALSE), "stages.*Must be ids, or TRUE for every one")
      expect_error(verb(proxy, lanes = c(TRUE, TRUE)), "lanes.*Must be ids, or TRUE for every one")
      expect_error(verb(proxy, stages = list("w")), "stages.*Must be text or whole numbers")
    }
  })

  it("say only what is wrong with an id, with no word of TRUE", {
    error <- expect_error(sm_fold(fake_proxy()$proxy, stages = ""), "'stages' failed: Element 1 is not an id")
    expect_no_match(conditionMessage(error), "TRUE|following")
  })

  it("send nothing when one argument is refused", {
    p <- fake_proxy()
    expect_error(sm_fold(p$proxy, stages = TRUE, lanes = FALSE), "lanes")
    expect_length(p$session$flush_callbacks, 0L)
  })
})

describe("sm_send_folds()", {
  it("checks its arguments", {
    proxy <- fake_proxy()$proxy
    expect_error(sm_send_folds("map", "fold", NULL, NULL, environment()), "proxy")
    expect_error(sm_send_folds(proxy, "open", NULL, NULL, environment()), "command")
    expect_error(sm_send_folds(proxy, "fold", NULL, NULL, "call"), "call")
  })
})

describe("sm_fold_ids()", {
  it("gives TRUE for every one, ids as text, and character(0) for none", {
    expect_true(sm_fold_ids(TRUE, "stages"))
    expect_identical(sm_fold_ids(c(7, 7), "stages"), "7")
    expect_identical(sm_fold_ids(NULL, "lanes"), character())
  })

  it("checks its arguments", {
    expect_error(sm_fold_ids(FALSE, "stages"), "stages")
    expect_error(sm_fold_ids("w", arg = ""), "arg")
  })
})

describe("sm_send_fold_kind()", {
  it("checks its arguments", {
    proxy <- fake_proxy()$proxy
    expect_error(sm_send_fold_kind("map", "fold", "stage", TRUE, environment()), "proxy")
    expect_error(sm_send_fold_kind(proxy, "open", "stage", TRUE, environment()), "command")
    expect_error(sm_send_fold_kind(proxy, "fold", "card", TRUE, environment()), "kind")
    expect_error(sm_send_fold_kind(proxy, "fold", "stage", FALSE, environment()), "ids")
    expect_error(sm_send_fold_kind(proxy, "fold", "stage", TRUE, "call"), "call")
  })
})

describe("sm_words()", {
  it("gives text without repeats, and character(0) for none", {
    expect_identical(sm_words(c("a", "a", "b")), c("a", "b"))
    expect_identical(sm_words(NULL), character())
  })

  it("checks its arguments", {
    expect_error(sm_words(list("a")), "values")
    expect_error(sm_words("a", arg = ""), "arg")
  })
})

describe("sm_select() through a proxy, with stage and link", {
  it("sends the same record as the select command", {
    p <- fake_proxy()
    sm_select(p$proxy, "a", stage = "t")
    sm_select(p$proxy, stage = "s")
    sm_select(p$proxy, link = "ab")
    data <- lapply(commands(p$session), function(command) command$data)
    expect_identical(data[[1]], list(kind = "card", ids = list("a"), stage = "t"))
    expect_identical(data[[2]], list(kind = "stage", stage = "s"))
    expect_identical(data[[3]], list(kind = "link", links = list("ab")))
  })
})

describe("sm_moment() and sm_variant() through a proxy", {
  it("send the moment and variant commands, with no data for the start", {
    p <- fake_proxy()
    p$proxy |> sm_moment("two") |> sm_moment(NULL) |> sm_variant(7)
    sent <- commands(p$session)
    expect_identical(vapply(sent, function(command) command$command, ""), c("moment", "moment", "variant"))
    expect_identical(sent[[1]]$data, list(id = "two"))
    expect_null(sent[[2]]$data)
    expect_identical(sent[[3]]$data, list(id = "7"))
    expect_invisible(sm_moment(p$proxy, NULL))
  })
})
