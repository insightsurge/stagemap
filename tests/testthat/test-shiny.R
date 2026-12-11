skip_if_not_installed("shiny")

describe("new_sm_proxy()", {
  it("is a value object that holds the namespaced id, the session and the flush choice", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    expect_s3_class(proxy, "stagemap_proxy")
    expect_identical(proxy$id, "mod-map")
    expect_identical(proxy$session, session)
    expect_true(proxy$defer)
  })

  it("does not add the namespace twice when the id already has it", {
    session <- fake_session()
    expect_identical(new_sm_proxy("map", session = session)$id, new_sm_proxy(session$ns("map"), session = session)$id)
  })

  it("leaves the id alone in a session with no namespace", {
    expect_identical(new_sm_proxy("map", session = fake_session(prefix = ""))$id, "map")
  })

  it("follows Shiny's own namespace in a module, plain or already namespaced", {
    shiny::testServer(
      function(id) {
        shiny::moduleServer(id, function(input, output, session) {
          session$userData$ids <- c(new_sm_proxy("map")$id, new_sm_proxy(session$ns("map"))$id)
          session$userData$prefix <- session$ns("")
        })
      },
      {
        expect_identical(session$userData$ids, paste0(session$userData$prefix, c("map", "map")))
        expect_match(session$userData$ids[1], "-map$")
      },
      args = list(id = "inner")
    )
  })

  it("waits for the flush by default, and not when asked", {
    expect_true(new_sm_proxy("map", session = fake_session())$defer)
    expect_false(new_sm_proxy("map", session = fake_session(), defer_until_flush = FALSE)$defer)
  })

  it("prints and formats itself", {
    proxy <- new_sm_proxy("map", session = fake_session())
    expect_identical(format(proxy), c("<stagemap_proxy>", "  id: mod-map"))
    expect_output(print(proxy), "<stagemap_proxy>", fixed = TRUE)
  })

  it("checks its arguments", {
    expect_error(new_sm_proxy(1, session = fake_session()), "id")
    expect_error(new_sm_proxy("", session = fake_session()), "id")
    expect_error(new_sm_proxy("map", session = NULL), "session")
    expect_error(new_sm_proxy("map", session = fake_session(), defer_until_flush = "yes"), "defer_until_flush")
  })
})

describe("sm_send()", {
  it("sends nothing until the flush, then every command in call order", {
    # Given two commands in one observer
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    sm_send(proxy, "select", data = list(kind = "card", id = "a"))
    sm_send(proxy, "moments")
    # Then nothing has left, and one flush callback is waiting
    expect_length(session$sent, 0L)
    expect_length(session$flush_callbacks, 1L)
    expect_identical(session$flush_requests, 1L)
    # When the flush happens
    session$flush()
    # Then both leave in order, as one custom message each
    expect_identical(vapply(session$sent, function(m) m$type, ""), c("stagemap:command", "stagemap:command"))
    expect_identical(vapply(session$sent, function(m) m$message$command, ""), c("select", "moments"))
    expect_identical(unclass(session$sent[[1]]$message$data), "{\"kind\":\"card\",\"id\":\"a\"}")
    expect_identical(session$sent[[1]]$message$id, "mod-map")
  })

  it("sends every command of a flush as one message, a list in call order", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    for (id in c("a", "b", "c")) {
      sm_send(proxy, "hide", data = list(id = id))
    }
    session$flush()
    expect_length(session$raw, 1L)
    expect_identical(session$raw[[1]]$type, "stagemap:command")
    expect_null(names(session$raw[[1]]$message))
    expect_identical(vapply(session$raw[[1]]$message, function(m) m$command, ""), rep("hide", 3L))
    expect_identical(vapply(session$raw[[1]]$message, function(m) as_list(m$data)$id, ""), c("a", "b", "c"))
  })

  it("sends nothing for a flush that has no command", {
    session <- fake_session()
    queue <- new.env()
    queue$pending <- list()
    send_pending(session, queue)
    expect_length(session$raw, 0L)
  })

  it("starts a new batch after a flush", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    sm_send(proxy, "moments")
    session$flush()
    sm_send(proxy, "moments")
    session$flush()
    expect_length(session$sent, 2L)
  })

  it("returns the proxy invisibly, so calls pipe", {
    proxy <- new_sm_proxy("map", session = fake_session())
    expect_invisible(result <- sm_send(proxy, "moments"))
    expect_identical(result, proxy)
  })

  it("stamps each command with the latest revision of the reader's choice that R has seen", {
    session <- fake_session(input = list(map_stagemap_revision = 3L))
    proxy <- new_sm_proxy("map", session = session)
    sm_send(proxy, "select", data = list(kind = "card", id = "a"))
    session$flush()
    expect_identical(session$sent[[1]]$message$revision, 3L)
  })

  it("counts revision 0 when the reader has chosen nothing, and ignores a value that is not a count", {
    session <- fake_session()
    sm_send(new_sm_proxy("map", session = session), "select")
    session$flush()
    expect_identical(session$sent[[1]]$message$revision, 0L)
    for (odd in list(NA_integer_, "3", c(1L, 2L), list(revision = 3L))) {
      session <- fake_session(input = list(map_stagemap_revision = odd))
      expect_identical(latest_revision(new_sm_proxy("map", session = session)), 0L)
    }
  })

  it("does not read the revision from the selection input, which holds ids", {
    session <- fake_session(input = list(map_selected = "a", map_pick = list(revision = 5L)))
    expect_identical(latest_revision(new_sm_proxy("map", session = session)), 0L)
  })

  it("reads the revision under the name the module sees", {
    session <- fake_session(prefix = "mod-", input = list(map_stagemap_revision = 2L))
    sm_send(new_sm_proxy("map", session = session), "select")
    session$flush()
    expect_identical(session$sent[[1]]$message$revision, 2L)
  })

  it("sends at once, past the flush, for a proxy made with defer_until_flush = FALSE", {
    session <- fake_session()
    sm_send(new_sm_proxy("map", session = session, defer_until_flush = FALSE), "select")
    expect_length(session$sent, 1L)
    expect_length(session$flush_callbacks, 0L)
    expect_identical(session$sent[[1]]$type, "stagemap:command")
  })

  it("sends every command the contract lists, among them the ones the package relies on", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    for (command in kit_relied_on$commands) {
      expect_no_warning(sm_send(proxy, command))
    }
    session$flush()
    expect_identical(vapply(session$sent, function(m) m$message$command, ""), kit_relied_on$commands)
  })

  it("warns and sends nothing for a command the contract does not list", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    warning <- expect_warning(sm_send(proxy, "selct"), class = "stagemap_warning_command")
    expect_match(conditionMessage(warning), "Commands it takes: .*select")
    expect_length(session$flush_callbacks, 0L)
  })

  it("follows the contract's list, not one of its own", {
    local_spec(list(commands = c("select", "hosted")))
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    sm_send(proxy, "select")
    expect_warning(sm_send(proxy, "moments"), class = "stagemap_warning_command")
    session$flush()
    expect_identical(vapply(session$sent, function(m) m$message$command, ""), "select")
  })

  it("sends nothing when the contract lists no commands", {
    local_spec(list(commands = character()))
    session <- fake_session()
    warning <- expect_warning(
      sm_send(new_sm_proxy("map", session = session), "select"),
      class = "stagemap_warning_command"
    )
    expect_match(conditionMessage(warning), "It takes no commands.", fixed = TRUE)
    expect_no_match(conditionMessage(warning), "Commands it takes", fixed = TRUE)
    expect_length(session$flush_callbacks, 0L)
  })

  it("writes a named vector as an object, so c(kind = , id = ) selects", {
    session <- fake_session()
    sm_send(new_sm_proxy("map", session = session), "select", data = c(kind = "card", id = "a"))
    session$flush()
    expect_identical(unclass(session$sent[[1]]$message$data), "{\"kind\":\"card\",\"id\":\"a\"}")
  })

  it("sends a command with a highlight's ids and links as the engine reads them", {
    session <- fake_session()
    sm_send(
      new_sm_proxy("map", session = session),
      "highlight",
      data = list(ids = I("a"), links = data.frame(from = "a", to = "b"))
    )
    session$flush()
    expect_identical(
      unclass(session$sent[[1]]$message$data),
      "{\"ids\":[\"a\"],\"links\":[{\"from\":\"a\",\"to\":\"b\"}]}"
    )
  })

  it("warns and sends nothing when the data cannot be written as JSON", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    expect_warning(sm_send(proxy, "select", data = new.env()), class = "stagemap_warning_command")
    expect_length(session$flush_callbacks, 0L)
    expect_length(session$sent, 0L)
  })

  it("shows the message of a data error as it is, with its braces", {
    local_mocked_bindings(convert_json = function(...) stop("bad {x}", call. = FALSE))
    session <- fake_session()
    warning <- expect_warning(
      sm_send(new_sm_proxy("map", session = session), "select", data = 1),
      class = "stagemap_warning_command"
    )
    expect_match(conditionMessage(warning), "bad {x}", fixed = TRUE)
    expect_no_match(conditionMessage(warning), "{{", fixed = TRUE)
  })

  it("names the function that called it in a warning, so a caller's own function is shown", {
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    select_card <- function() sm_send(proxy, "selct")
    warning <- expect_warning(select_card(), class = "stagemap_warning_command")
    expect_identical(warning$call, quote(select_card()))
    pick <- function() sm_send(proxy, "select", data = new.env())
    expect_identical(expect_warning(pick(), class = "stagemap_warning_command")$call, quote(pick()))
  })

  it("checks its arguments", {
    proxy <- new_sm_proxy("map", session = fake_session())
    expect_error(sm_send("map", "select"), "proxy")
    expect_error(sm_send(proxy, "select", call = 1), "call")
    expect_error(sm_send(proxy, c("a", "b")), "command")
    expect_error(sm_send(proxy, "select", dat = 1), class = "stagemap_error_dots")
  })
})

describe("sm_state()", {
  held <- list(selected = c("adae", "adsl"), hidden = character())

  it("reads the whole state, one field of it, or a field the state does not have", {
    session <- fake_session(prefix = "", input = list(view_state = held))
    expect_identical(sm_state("view", session = session), held)
    expect_identical(sm_state("view", "selected", session = session), c("adae", "adsl"))
    expect_null(sm_state("view", "nothing", session = session))
  })

  it("gives NULL before the page has answered", {
    session <- fake_session(prefix = "")
    expect_null(sm_state("view", session = session))
    expect_null(sm_state("view", "selected", session = session))
  })

  it("takes a plain or a namespaced id in a module, and reads the name the module sees", {
    session <- fake_session(prefix = "mod-", input = list(view_state = held))
    expect_identical(sm_state("view", "selected", session = session), c("adae", "adsl"))
    expect_identical(sm_state("mod-view", "selected", session = session), c("adae", "adsl"))
  })

  it("reads one input in a reactive, sends nothing, and runs again only when the state changes", {
    shiny::testServer(
      function(id) {
        shiny::moduleServer(id, function(input, output, session) {
          runs <- 0L
          seen <- shiny::reactive({
            runs <<- runs + 1L
            sm_state("view", "selected")
          })
          shiny::observe(seen())
          session$userData$runs <- function() runs
          session$userData$seen <- seen
        })
      },
      {
        # Given a reactive that reads the state before the page has answered
        session$flushReact()
        expect_null(session$userData$seen())
        before <- session$userData$runs()
        # When the page answers, and the server then flushes again with no new answer
        session$setInputs(view_state = list(selected = c("a", "b")))
        session$flushReact()
        session$flushReact()
        session$flushReact()
        # Then the reactive saw the answer, ran once more for it, and queued no command
        expect_identical(session$userData$seen(), c("a", "b"))
        expect_identical(session$userData$runs(), before + 1L)
        expect_null(session$userData$stagemap_queue)
      },
      args = list(id = "inner")
    )
  })

  it("checks its arguments", {
    session <- fake_session()
    expect_error(sm_state(1, session = session), "output_id")
    expect_error(sm_state("view", name = c("a", "b"), session = session), "name")
    expect_error(sm_state("view", name = "", session = session), "name")
    expect_error(sm_state("view", session = NULL), "session")
  })
})

# The fields of a registry input that are not inside another.
top_fields <- function(fields) grep("$", names(fields), fixed = TRUE, value = TRUE, invert = TRUE)

# `x` with the fields in `...` replaced (a NULL stays as a NULL field, and a list is not merged).
replaced <- function(x, ...) {
  changes <- list(...)
  for (name in names(changes)) {
    x[name] <- list(changes[[name]])
  }
  x
}

describe("the stagemap.state input type", {
  # What the engine answers to `state`, as Shiny hands it over (arrays are lists).
  answered <- function(...) {
    state <- list(
      kind = "card",
      id = "b",
      ids = list("a", "b"),
      items = list(),
      links = list(),
      stage = NULL,
      moment = NULL,
      variant = NULL,
      highlight = list(ids = list(), links = list(), items = list()),
      hidden = list(),
      disabled = list("c"),
      host_changes = list(list(id = "c", hidden = NULL, disabled = TRUE, reason = "no"))
    )
    replaced(state, ...)
  }

  it("gives the fields in order, without the host changes", {
    out <- sm_state_value(answered(), NULL, "view_state")
    expect_identical(
      names(out),
      c(
        "kind",
        "id",
        "ids",
        "items",
        "links",
        "stage",
        "moment",
        "variant",
        "highlight",
        "hidden",
        "disabled",
        "focus",
        "folded",
        "full_screen",
        "paused"
      )
    )
    expect_identical(names(out), top_fields(shiny_inputs$state))
    expect_identical(out$ids, c("a", "b"))
    expect_identical(c(out$kind, out$id), c("card", "b"))
    expect_identical(out[c("kind", "id", "ids", "items", "links", "stage")], sm_pick_value(answered(), NULL, "p")[1:6])
    expect_identical(out$disabled, "c")
    expect_identical(names(out$highlight), c("ids", "links", "items"))
  })

  it("gives no ids as character(0), and a stage, moment or variant that is not there as NULL", {
    out <- sm_state_value(answered(kind = NULL, id = NULL, ids = list()), NULL, "view_state")
    expect_identical(out$ids, character())
    expect_null(out$kind)
    expect_null(out$id)
    expect_identical(out$hidden, character())
    expect_null(out$stage)
    expect_null(out$moment)
    expect_null(out$variant)
    expect_identical(out$highlight, list(ids = character(), links = character(), items = character()))
    out <- sm_state_value(answered(stage = "s", moment = "m2", variant = "v1"), NULL, "view_state")
    expect_identical(c(out$stage, out$moment, out$variant), c("s", "m2", "v1"))
  })

  it("gives the links and items behind a pick, and the lit link and item ids", {
    out <- sm_state_value(
      answered(
        links = list("1"),
        items = list("p1", "p2"),
        highlight = list(ids = list("a", "b"), links = list("ab"), items = list("p1"))
      ),
      NULL,
      "view_state"
    )
    expect_identical(out$links, "1")
    expect_identical(out$items, c("p1", "p2"))
    expect_identical(out$highlight, list(ids = c("a", "b"), links = "ab", items = "p1"))
  })

  it("gives the focus with its column, the folds and full screen", {
    out <- sm_state_value(
      answered(
        focus = list(kinds = list(), statuses = list("done"), column = "owner", values = list("Ann")),
        folded = list(stages = list("w"), lanes = list()),
        full_screen = TRUE
      ),
      NULL,
      "view_state"
    )
    expect_identical(out$focus, list(kinds = character(), statuses = "done", values = "Ann", column = "owner"))
    expect_identical(out$folded, list(stages = "w", lanes = character()))
    expect_true(out$full_screen)
  })

  it("gives nothing focused on or folded as character(0), and full screen as FALSE", {
    out <- sm_state_value(answered(focus = list(column = NULL)), NULL, "view_state")
    expect_identical(
      out$focus,
      list(kinds = character(), statuses = character(), values = character(), column = NULL)
    )
    expect_identical(out$folded, list(stages = character(), lanes = character()))
    expect_false(out$full_screen)
  })

  it("gives back to sm_focus() what it holds", {
    focus <- list(kinds = list("hand"), statuses = list(), column = "owner", values = list("Ann"))
    for (held in list(focus, list(kinds = list(), statuses = list(), column = NULL, values = list()))) {
      state <- sm_state_value(answered(focus = held), NULL, "view_state")$focus
      session <- fake_session()
      do.call(sm_focus, c(list(new_sm_proxy("map", session = session)), state))
      session$flush()
      sent <- as_list(session$sent[[1]]$message$data)
      expect_identical(
        sent,
        if (length(held$values) > 0L) list(kinds = list("hand"), column = "owner", values = list("Ann"))
      )
    }
  })

  it("passes an answer that is not a list through as it is", {
    expect_identical(sm_state_value("idle", NULL, "view_state"), "idle")
    expect_null(sm_state_value(NULL, NULL, "view_state"))
  })

  it("gives back to sm_highlight() what it holds, so the state can be put back as it is", {
    held <- sm_state_value(
      answered(highlight = list(ids = list("a", "b", "c"), links = list("ab", "2"), items = list())),
      NULL,
      "view_state"
    )
    session <- fake_session()
    proxy <- new_sm_proxy("map", session = session)
    sm_highlight(proxy, held$highlight$ids, links = held$highlight$links)
    session$flush()
    expect_identical(
      as_list(session$sent[[1]]$message$data),
      list(ids = list("a", "b", "c"), links = list("ab", "2"))
    )
    # A state with nothing lit lets go
    none <- sm_state_value(answered(), NULL, "view_state")
    sm_highlight(proxy, none$highlight$ids, links = none$highlight$links)
    session$flush()
    expect_identical(unclass(session$sent[[2]]$message$data), "null")
  })
})

describe("the stagemap.ids input type", {
  it("gives a character vector, and character(0) for the empty list Shiny makes of an empty array", {
    expect_identical(sm_ids_value(list("a", "b"), NULL, "map_selected"), c("a", "b"))
    expect_identical(sm_ids_value("a", NULL, "map_selected"), "a")
    expect_identical(sm_ids_value(list(), NULL, "map_selected"), character())
    expect_identical(sm_ids_value(NULL, NULL, "map_selected"), character())
  })

  it("makes req() wait for an empty selection", {
    expect_error(shiny::req(sm_ids_value(list(), NULL, "map_selected")), class = "shiny.silent.error")
  })
})

describe("the stagemap.state input type's paused", {
  it("is TRUE only while the engine says the dots of flow are paused", {
    paused <- function(flow) sm_state_value(list(flow = flow), NULL, "view_state")$paused
    expect_true(paused("paused"))
    expect_false(paused("active"))
    expect_false(paused("off"))
    expect_false(paused(NULL))
  })
})

describe("the stagemap.pick input type", {
  # What the page sends for a pick: the engine's event without its details, plus whatever else it carries.
  picked <- function(...) {
    pick <- list(
      kind = "card",
      id = "a",
      ids = list("b", "a"),
      items = list("p1"),
      links = list(),
      from = "b",
      label = "Card A",
      still = list(kind = "stage", id = NULL, ids = list(), stage = "s", details = list(title = "S")),
      by = "reader",
      details = list(title = "A"),
      about = NULL,
      via = "key",
      at = "2026-03-03T10:15:00.000Z",
      seq = 4,
      part = "stage-map",
      name = NULL,
      revision = 3
    )
    replaced(pick, ...)
  }

  it("passes the ten fields, in order, with the engine's from and still as previous and kept, and no other", {
    out <- sm_pick_value(picked(), NULL, "map_pick")
    expect_identical(names(out), pick_fields)
    expect_identical(
      pick_fields,
      c("kind", "id", "ids", "items", "links", "stage", "previous", "label", "kept", "by", "cleared")
    )
    expect_identical(c(out$kind, out$id, out$previous, out$label, out$by), c("card", "a", "b", "Card A", "reader"))
    expect_identical(out$ids, c("b", "a"))
    expect_null(out$stage)
    expect_false(out$cleared)
    expect_identical(out$links, character())
    expect_identical(out$items, "p1")
    expect_identical(
      out$kept,
      list(kind = "stage", id = NULL, ids = character(), items = character(), links = character(), stage = "s")
    )
  })

  it("passes a link pick's links and items, with its two cards in ids and no id", {
    out <- sm_pick_value(
      list(kind = "link", id = NULL, ids = list("a", "b"), links = list("ab"), items = list(), from = "a"),
      NULL,
      "p"
    )
    expect_identical(out$kind, "link")
    expect_null(out$id)
    expect_identical(out$ids, c("a", "b"))
    expect_identical(out$links, "ab")
    expect_identical(out$items, character())
  })

  it("gives NULL, not NA, for a field with nothing to say, and character(0) for no ids", {
    out <- sm_pick_value(
      list(kind = "all", id = NULL, ids = list(), from = "a", still = NULL, by = "reader"),
      NULL,
      "p"
    )
    expect_identical(names(out), pick_fields)
    expect_null(out$id)
    expect_null(out$label)
    expect_null(out$kept)
    expect_identical(out$ids, character())
    expect_identical(out$previous, "a")
    expect_false(anyNA(unlist(out)))
  })

  it("keeps the names of the NULL fields, so a pick always has eleven", {
    expect_length(sm_pick_value(list(), NULL, "p"), 11L)
  })

  it("gives a stage pick its stage in stage, and no ids: ids holds card ids only", {
    # The engine sends a stage pick no id and no ids; whatever the page sends there, neither is a card id
    for (id in list(NULL, "s")) {
      out <- sm_pick_value(picked(kind = "stage", id = id, ids = as.list(id), stage = "s", still = NULL), NULL, "p")
      expect_identical(out$stage, "s")
      expect_identical(out$ids, character())
      expect_null(out$id)
      expect_identical(names(out), pick_fields)
    }
  })

  it("gives what stays picked like the pick itself: card ids in ids, a stage in stage", {
    still <- function(...) sm_pick_value(picked(still = list(...)), NULL, "p")$kept
    expect_identical(
      still(kind = "card", id = "b", ids = list("a", "b")),
      list(kind = "card", id = "b", ids = c("a", "b"), items = character(), links = character(), stage = NULL)
    )
    # The engine sends a stage that stays no id and no ids; whatever the page sends there, neither is a card id
    for (id in list(NULL, "s")) {
      expect_identical(
        still(kind = "stage", id = id, ids = as.list(id), stage = "s"),
        list(kind = "stage", id = NULL, ids = character(), items = character(), links = character(), stage = "s")
      )
    }
  })

  it("passes the stage field of a pick through as the page sent it", {
    out <- sm_pick_value(picked(stage = "s"), NULL, "p")
    expect_identical(out$stage, "s")
    expect_identical(out$ids, c("b", "a"))
  })

  it("reads a field the page left out as empty, not as a field whose name starts the same", {
    out <- sm_pick_value(list(kind = "all", ids = list("a")), NULL, "p")
    expect_null(out$id)
    kept <- sm_pick_value(list(still = list(kind = "card", ids = list("a"))), NULL, "p")$kept
    expect_null(kept$id)
    expect_identical(sm_state_value(list(ids = list("a", "b")), NULL, "view_state")$id, NULL)
  })

  it("keeps one id as a vector of one", {
    expect_identical(sm_pick_value(picked(ids = "a"), NULL, "p")$ids, "a")
  })

  it("says a pick is cleared only when nothing is left picked or kept", {
    expect_true(sm_pick_value(list(kind = "all", ids = list(), by = "reader"), NULL, "p")$cleared)
    expect_true(sm_pick_value(list(kind = "link", ids = list(), links = list()), NULL, "p")$cleared)
    expect_false(sm_pick_value(list(kind = "stage", stage = "s"), NULL, "p")$cleared)
    expect_false(sm_pick_value(list(kind = "item", ids = list("a"), items = list("p1")), NULL, "p")$cleared)
    kept <- sm_pick_value(list(kind = "card", ids = list(), still = list(kind = "stage", stage = "s")), NULL, "p")
    expect_false(kept$cleared)
  })

  it("keeps the links and items of what stays picked, as a full pick record", {
    still <- list(kind = "link", id = NULL, ids = list("a", "b"), links = list("L1"), items = list("p1"))
    kept <- sm_pick_value(list(kind = "stage", stage = NULL, still = still), NULL, "p")$kept
    expect_identical(kept, list(kind = "link", id = NULL, ids = c("a", "b"), items = "p1", links = "L1", stage = NULL))
  })

  it("gives a kept pick with no ids as character(0)", {
    out <- sm_pick_value(picked(still = list(kind = "card", id = "x")), NULL, "p")
    expect_identical(
      out$kept,
      list(kind = "card", id = "x", ids = character(), items = character(), links = character(), stage = NULL)
    )
  })

  it("reads only fields the engine's contract lists for a select, under R's names for from and still", {
    listed <- names(sm_spec()$event_data[["stagemap:select"]])
    engine_names <- c(previous = "from", kept = "still")
    # `cleared` is R's own, worked out from the rest.
    read <- setdiff(pick_fields, "cleared")
    read <- ifelse(read %in% names(engine_names), engine_names[read], read)
    expect_true(all(read %in% listed))
  })
})

describe("the input handlers", {
  it("are registered with Shiny when the package loads: ids, a pick and the state", {
    # Shiny refuses a second handler for a type unless it is forced, so a refusal shows the type is registered
    .onLoad("", "stagemap")
    for (type in c("stagemap.ids", "stagemap.pick", "stagemap.state")) {
      expect_error(shiny::registerInputHandler(type, identity), "already an input handler", info = type)
    }
  })

  it("are the ones Shiny calls: a pick, an id list and the state reach the server shaped", {
    shiny::testServer(
      function(input, output, session) {
        session$userData$seen <- shiny::reactive(list(input$map_pick, input$map_selected, input$map_state))
      },
      {
        session$setInputs(
          map_pick = sm_pick_value(list(kind = "card", id = "a", ids = list("a"), by = "reader"), NULL, ""),
          map_selected = sm_ids_value(list("a"), NULL, ""),
          map_state = sm_state_value(list(ids = list("a")), NULL, "")
        )
        seen <- session$userData$seen()
        expect_identical(seen[[1]]$ids, "a")
        expect_identical(seen[[2]], "a")
        expect_identical(seen[[3]]$ids, "a")
      }
    )
  })
})
