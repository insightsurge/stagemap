skip_without_chrome()

# The map in real Shiny apps (tests/testthat/apps/): what the reader does reaches the server's inputs, the verbs change
# the page and the state. Maps that come late (in renderUI(), a module or a hidden tab) are in test-shiny-browser.R.
# Each app writes what the server saw as JSON in the text output "dump" (read with dump_read(), helper-shiny.R).

# Each app is shared by the tests of this file that use it, opened afresh for each (shared_app(), helper-shiny.R), one
# app running at a time: asking for another stops the one before. A test of what the page holds back, of a late
# answer, of two steps in one breath or of the first draw has its own app.
file_env <- environment()
shared_pages <- new.env(parent = emptyenv())

# The shared app of the folder `path`, at the size the app starts with.
app_page <- function(path) {
  for (other in setdiff(names(shared_pages), path)) {
    shared_pages[[other]](stop = TRUE)
  }
  if (is.null(shared_pages[[path]])) {
    shared_pages[[path]] <- shared_app(
      function(env, width, height) app_driver(path, env = env, width = width, height = height),
      env = file_env
    )
  }
  shared_pages[[path]](width = NULL, height = NULL)
}

# Opens one of the apps (`fresh`: an app of the test's own) and waits until its map is drawn and the server has had
# the first state.
open_app <- function(name, map = "map", env = parent.frame(), fresh = FALSE) {
  path <- test_path("apps", name)
  app <- if (fresh) app_driver(path, env = env) else app_page(path)
  wait_drawn(app, map)
  app$run_js(
    "window.__commands = 0; $(document).on('shiny:message', (e) => { if (e.message.custom?.['stagemap:command']) window.__commands += 1; });"
  )
  app
}

# Waits until the map `map` has drawn its cards.
wait_drawn <- function(app, map = "map") {
  app$wait_for_js(sprintf("document.querySelectorAll('#%s [data-card]').length > 0", map))
}

# Clicks the Shiny button `id`, one that runs a verb, and waits for the server's answer: the count of verbs it has run
# goes up, and then the verb's command, which comes after the outputs, has reached the page.
press <- function(app, id) {
  commands <- app$get_js("window.__commands")
  dump_press(app, id)
  wait_page(app, sprintf("window.__commands > %d", as.integer(commands)))
  invisible(app)
}

ids <- function(x) unlist(x)

describe("the map in a Shiny app: what the reader does reaches the server", {
  it("starts with nothing selected as character(0), and nothing hovered, with the state at the start", {
    app <- open_app("stage-map-verbs")
    dump_wait(app, "d.state !== null")
    d <- dump_read(app)
    expect_identical(ids(d$selected), NULL)
    expect_identical(d$selected, list())
    expect_identical(d$hovered, list())
    expect_null(d$pick)
    expect_identical(
      names(d$state),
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
    expect_identical(d$state$paused, list(FALSE))
    expect_null(d$state$moment)
    expect_null(d$state$stage)
    expect_identical(d$state$highlight$links, list())
  })

  it("puts the selected cards in input$map_selected and the reader's pick in input$map_pick, eleven fields", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "b")
    dump_wait(app, "d.picks === 1")
    d <- dump_read(app)
    expect_identical(ids(d$selected), "b")
    expect_identical(
      names(d$pick),
      c("kind", "id", "ids", "items", "links", "stage", "previous", "label", "kept", "by", "cleared")
    )
    expect_null(d$pick$stage)
    expect_identical(ids(d$pick[c("kind", "id", "previous", "by")]), c(kind = "card", id = "b", by = "reader"))
    expect_identical(ids(d$pick$ids), "b")
    expect_identical(ids(d$pick$label), "Review")
    expect_null(d$pick$kept)
    expect_identical(ids(d$state$ids), "b")
  })

  it("sends the new selection in the same message as the pick, so an observer of the pick reads it", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "b")
    dump_wait(app, "d.picks === 1")
    expect_identical(ids(dump_read(app)$seen), "b")
    # A second click on another card, and one that lets go
    card_click(app, "map", "c")
    dump_wait(app, "d.picks === 2")
    d <- dump_read(app)
    expect_identical(ids(d$seen), "c")
    expect_identical(ids(d$pick$previous), "b")
    card_click(app, "map", "c")
    dump_wait(app, "d.picks === 3")
    d <- dump_read(app)
    expect_identical(d$seen, list())
    expect_identical(d$selected, list())
    expect_null(d$pick$id)
    expect_null(d$pick$label)
    expect_identical(d$pick$ids, list())
  })

  it("reports the same pick twice in a row, so a repeat click reaches the server", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "c")
    dump_wait(app, "d.picks === 1")
    first <- dump_read(app)$pick
    # A verb lets go of the card, which is no pick; the reader then picks it again
    press(app, "select_none")
    dump_wait(app, "d.selected.length === 0")
    card_click(app, "map", "c")
    dump_wait(app, "d.picks === 2")
    expect_identical(dump_read(app)$pick, first)
  })

  it("sends the selection and the pick in one message even when the page holds the rest back", {
    app <- open_app("stage-map-verbs", fresh = TRUE)
    # Given a page that keeps every input of the map apart until released, as one batch
    app$run_js(
      "window.__held = []; window.__set = Shiny.setInputValue;
       Shiny.setInputValue = (name, value, options) => {
         if (name.startsWith('map_')) window.__held.push([name, value, options]);
         else window.__set.call(Shiny, name, value, options);
       };"
    )
    card_click(app, "map", "b")
    app$wait_for_js("window.__held.some(([name]) => name.startsWith('map_pick'))")
    # Then nothing of the click has reached the server
    expect_identical(dump_read(app)$picks, 0L)
    names_held <- app$get_js("window.__held.map(([name]) => name)")
    # And the pick is the last of what is held: the plain inputs go before it, so they travel with it
    expect_match(names_held[[length(names_held)]], "^map_pick")
    expect_true(any(grepl("^map_selected", names_held)))
    app$run_js("Shiny.setInputValue = window.__set; for (const held of window.__held) Shiny.setInputValue(...held);")
    dump_wait(app, "d.picks === 1")
    expect_identical(ids(dump_read(app)$seen), "b")
  })

  it("reports a stage pick in stage, with no id or ids, and gives the stage in the state", {
    app <- open_app("stage-map-verbs")
    app$run_js(
      "document.querySelector('#map [data-stage=\"check\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))"
    )
    dump_wait(app, "d.picks === 1")
    d <- dump_read(app)
    expect_identical(ids(d$pick$kind), "stage")
    expect_null(d$pick$id)
    expect_identical(d$pick$ids, list())
    expect_identical(ids(d$pick$stage), "check")
    expect_identical(ids(d$pick$label), "Check")
    expect_identical(ids(d$state$stage), "check")
    expect_identical(d$selected, list())
    # A card picked and let go again leaves the stage picked: still holds it, in stage and not in ids
    card_click(app, "map", "a")
    dump_wait(app, "d.picks === 2")
    card_click(app, "map", "a")
    dump_wait(app, "d.picks === 3")
    d <- dump_read(app)
    expect_identical(ids(d$pick$kind), "card")
    expect_identical(d$pick$ids, list())
    expect_null(d$pick$stage)
    expect_identical(ids(d$pick$kept$kind), "stage")
    expect_null(d$pick$kept$id)
    expect_identical(ids(d$pick$kept$stage), "check")
    expect_identical(d$pick$kept$ids, list())
  })

  it("reports a chosen stage beside the card pick it keeps, in the state's pick record", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "a")
    dump_wait(app, "d.selected.length === 1")
    app$run_js(
      "document.querySelector('#map [data-stage=\"check\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))"
    )
    # A chosen stage is its own field of the pick record, beside the cards picked
    dump_wait(app, "d.state.stage && d.state.stage[0] === 'check'")
    d <- dump_read(app)
    expect_identical(ids(d$state$stage), "check")
    expect_identical(ids(d$state$ids), "a")
    expect_identical(ids(d$selected), "a")
  })

  it("reports the card under the pointer in input$map_hovered, and none once it leaves", {
    app <- open_app("stage-map-verbs")
    app$run_js("document.querySelector('#map [data-card=\"a\"]').dispatchEvent(new PointerEvent('pointerenter'))")
    dump_wait(app, "d.hovered.length === 1")
    expect_identical(ids(dump_read(app)$hovered), "a")
    app$run_js("document.querySelector('#map [data-card=\"a\"]').dispatchEvent(new PointerEvent('pointerleave'))")
    dump_wait(app, "d.hovered.length === 0")
    expect_identical(dump_read(app)$hovered, list())
  })

  it("does not report a stage under the pointer in input$map_hovered", {
    app <- open_app("stage-map-verbs")
    app$run_js(
      "window.__hovers = [];
       document.getElementById('map').addEventListener('stagemap:hover', (e) => window.__hovers.push(e.detail));
       document.querySelector('#map [data-stage=\"check\"]').dispatchEvent(new PointerEvent('pointerenter'));"
    )
    # The engine announces the stage; the server must not hear a card
    app$wait_for_js("window.__hovers.some((hover) => hover.kind === 'stage' && hover.id === 'check')")
    # A verb after it, so the server has had everything the page said before
    press(app, "select_none")
    expect_identical(dump_read(app)$hovered, list())
    # And a card after the stage is reported again
    app$run_js("document.querySelector('#map [data-card=\"a\"]').dispatchEvent(new PointerEvent('pointerenter'))")
    dump_wait(app, "d.hovered.length === 1")
  })

  it("sends input$map_selected only when the selection changes, not for a hide, a highlight or a stage pick", {
    app <- open_app("stage-map-verbs")
    dump_wait(app, "d.state !== null")
    runs <- dump_read(app)$selected_runs
    press(app, "hide_b")
    press(app, "light")
    app$run_js(
      "document.querySelector('#map [data-stage=\"check\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))"
    )
    dump_wait(app, "d.state.stage.length === 1")
    press(app, "show_b")
    # The map has run the command once it reports nothing hidden
    dump_wait(app, "d.state.hidden.length === 0")
    expect_identical(dump_read(app)$selected_runs, runs)
    # A change of the selection does count
    press(app, "select_c")
    dump_wait(app, "d.selected.length === 1")
    expect_identical(dump_read(app)$selected_runs, runs + 1L)
  })

  it("leaves via, at and seq out of the engine's event on a lone map", {
    app <- open_app("stage-map-verbs")
    app$run_js(
      "window.__events = [];
       document.getElementById('map').addEventListener('stagemap:select', (e) => window.__events.push(e.detail));"
    )
    card_click(app, "map", "b")
    card_click(app, "map", "b")
    app$wait_for_js("window.__events.length === 2")
    fields <- app$get_js(
      "window.__events.map((detail) => Object.keys(detail).filter((key) => ['via', 'at', 'seq'].includes(key) && detail[key] != null))"
    )
    expect_identical(unlist(fields), NULL)
    expect_identical(
      app$get_js("window.__events.every((detail) => detail.via == null && detail.at == null && detail.seq == null)"),
      TRUE
    )
  })
})

describe("the map in a Shiny app: verbs change the page and the state", {
  it("selects from the server, changes input$map_selected and the state, and leaves input$map_pick alone", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "a")
    dump_wait(app, "d.picks === 1")
    press(app, "select_c")
    dump_wait(app, "d.selected.length === 1 && d.selected[0] === 'c'")
    d <- dump_read(app)
    expect_identical(ids(d$state$ids), "c")
    # The pick is still the reader's click on a, and no pick came for the verb
    expect_identical(d$picks, 1L)
    expect_identical(ids(d$pick$id), "a")
    expect_identical(app$get_js("document.querySelectorAll('#map .sm-on').length"), 1L)
    press(app, "select_none")
    dump_wait(app, "d.selected.length === 0")
    expect_identical(dump_read(app)$picks, 1L)
  })

  it("hides and shows a card, and disables and enables one, as the state says", {
    app <- open_app("stage-map-verbs")
    press(app, "hide_b")
    dump_wait(app, "d.state.hidden.length === 1")
    expect_identical(ids(dump_read(app)$state$hidden), "b")
    press(app, "show_b")
    dump_wait(app, "d.state.hidden.length === 0")
    press(app, "disable_c")
    dump_wait(app, "d.state.disabled.length === 1")
    expect_identical(ids(dump_read(app)$state$disabled), "c")
    expect_identical(
      app$get_js("document.querySelector('#map [data-card=\"c\"]').getAttribute('aria-disabled')"),
      "true"
    )
    press(app, "enable_c")
    dump_wait(app, "d.state.disabled.length === 0")
    expect_identical(dump_read(app)$picks, 0L)
  })

  it("fades a disabled card in a stage the moments have not reached", {
    # Given a map with two moments, and card c disabled by the server
    app <- open_app("stage-map-verbs")
    press(app, "disable_c")
    dump_wait(app, "d.state.disabled.length === 1")
    # When the reader goes to the first moment, whose stage comes before the stages of cards c and d
    click_now(app, "#map .v-sm-steps button")
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-later').length === 3")
    page_settle(app)
    # Then the box of the disabled card is faded, and the box of a later card that is not disabled keeps its fill solid
    opacity <- function(id) {
      app$get_js(sprintf("getComputedStyle(document.querySelector('#map [data-card=\"%s\"] .v-sm-card')).opacity", id))
    }
    expect_identical(opacity("c"), "0.6")
    expect_identical(opacity("d"), "1")
  })

  it("highlights from the server, and puts back from the state what the state holds", {
    app <- open_app("stage-map-verbs")
    press(app, "light")
    dump_wait(app, "d.state.highlight.ids.length === 3")
    d <- dump_read(app)
    expect_identical(ids(d$state$highlight$ids), c("a", "b", "c"))
    expect_identical(d$state$highlight$links, list("ab"))
    dimmed <- "[...document.querySelectorAll('#map .v-sm-node.v-sm-dim')].map((n) => n.dataset.card).join()"
    expect_identical(app$get_js(dimmed), "d")
    # Let go, then give back what the state held earlier (the state is read in the server when the button is pressed)
    press(app, "light_none")
    dump_wait(app, "d.state.highlight.ids.length === 0")
    expect_identical(app$get_js(dimmed), "")
    press(app, "light")
    dump_wait(app, "d.state.highlight.ids.length === 3")
    press(app, "restore")
    # The same state again: ids and the one link
    d <- dump_read(app)
    expect_identical(ids(d$state$highlight$ids), c("a", "b", "c"))
    expect_identical(d$state$highlight$links, list("ab"))
    expect_identical(app$get_js(dimmed), "d")
  })

  it("puts back a highlight of two cards and the link between them, as the state reports it", {
    app <- open_app("stage-map-verbs")
    press(app, "light_two")
    dump_wait(app, "d.state.highlight.ids.length === 2")
    first <- dump_read(app)$state$highlight
    expect_identical(first$links, list("ab"))
    press(app, "light_none")
    dump_wait(app, "d.state.highlight.ids.length === 0")
    press(app, "light_two")
    dump_wait(app, "d.state.highlight.ids.length === 2")
    press(app, "restore")
    expect_identical(dump_read(app)$state$highlight, first)
    expect_identical(app$get_js("document.querySelectorAll('#map .v-sm-node.v-sm-dim').length"), 2L)
  })

  it("shows a moment and a variant that the server names, and reports both in the state", {
    app <- open_app("stage-map-verbs")
    dump_wait(app, "d.state && d.state.variant !== undefined")
    expect_identical(ids(dump_read(app)$state$variant), "full")
    press(app, "moment_two")
    dump_wait(app, "d.state.moment && d.state.moment[0] === 'two'")
    press(app, "moment_start")
    dump_wait(app, "d.state.moment === null")
    press(app, "variant_short")
    dump_wait(app, "d.state.variant[0] === 'short'")
    # The short variant leaves card d out of the picture
    wait_page(app, "document.querySelector('#map [data-card=\"d\"]') === null")
    expect_identical(ids(dump_read(app)$state$variant), "short")
  })

  it("gives the id of the moment the player shows, and none at the start", {
    app <- open_app("stage-map-verbs")
    # The server's first report can land a moment after the cards draw
    dump_wait(app, "d.state && d.state.moment !== undefined")
    expect_null(dump_read(app)$state$moment)
    app$run_js("document.querySelector('#map [data-k=\"step-1\"]').click()")
    dump_wait(app, "d.state.moment[0] === 'two'")
    app$run_js("document.querySelector('#map [data-k=\"step-0\"]').click()")
    dump_wait(app, "d.state.moment[0] === 'one'")
    expect_identical(dump_read(app)$state$moment, list("one"))
  })

  it("ignores a late answer from the server that a newer click has overtaken", {
    app <- open_app("stage-map-verbs", fresh = TRUE)
    # Given a page that holds the reader's inputs back, so the server answers a button before it has seen the click
    app$run_js(
      "window.__held = []; window.__set = Shiny.setInputValue; window.__commands = 0;
       Shiny.setInputValue = (name, value, options) => {
         if (name.startsWith('map_')) window.__held.push([name, value, options]);
         else window.__set.call(Shiny, name, value, options);
       };
       $(document).on('shiny:message', (e) => { if (e.message.custom && e.message.custom['stagemap:command']) window.__commands += 1; });"
    )
    # When the reader picks b, and then the server (which has not seen that click) selects c
    card_click(app, "map", "b")
    click_now(app, "#select_c")
    app$wait_for_js("window.__commands >= 1")
    app$wait_for_js("new Promise((resolve) => setTimeout(() => resolve(true), 0))")
    # Then the page still shows b: the older command did not undo the newer click
    expect_identical(app$get_js("[...document.querySelectorAll('#map .sm-on')].map((n) => n.dataset.card).join()"), "b")
    # And the server, once it hears the click, agrees
    app$run_js("Shiny.setInputValue = window.__set; for (const held of window.__held) Shiny.setInputValue(...held);")
    dump_wait(app, "d.picks === 1")
    expect_identical(ids(dump_read(app)$selected), "b")
  })

  it("applies a command that the reader has not overtaken", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "b")
    dump_wait(app, "d.picks === 1")
    press(app, "select_c")
    dump_wait(app, "d.selected[0] === 'c'")
    expect_identical(app$get_js("[...document.querySelectorAll('#map .sm-on')].map((n) => n.dataset.card).join()"), "c")
  })

  it("draws a new map in the same output: a pick stays when its card is still there, and goes when it is not", {
    app <- open_app("stage-map-verbs")
    card_click(app, "map", "b")
    dump_wait(app, "d.picks === 1")
    # A map without card b (the redraw button takes a card out on its odd presses)
    click_now(app, "#redraw")
    dump_wait(app, "d.selected.length === 0 && d.picks === 2")
    d <- dump_read(app)
    expect_identical(ids(d$pick$by), "data")
    expect_identical(ids(d$pick$previous), "b")
    expect_identical(app$get_js("document.querySelectorAll('#map > div').length"), 1L)
    card_click(app, "map", "c")
    dump_wait(app, "d.selected[0] === 'c'")
    # And the next press brings card b back, with c still picked
    click_now(app, "#redraw")
    app$wait_for_js("document.querySelectorAll('#map [data-card]').length === 4")
    # Read from the new map: the server's copy already said c before it was drawn
    wait_page(app, "document.querySelector('#map [data-card=\"c\"].sm-on') !== null")
    expect_identical(ids(dump_read(app)$selected), "c")
  })

  it("keeps what verbs set across a new map for the cards still there, and lets go of the rest", {
    app <- open_app("stage-map-verbs")
    # Given a card hidden, a card disabled, three cards lit with a link between two, and one card selected
    press(app, "hide_b")
    press(app, "disable_c")
    press(app, "light")
    card_click(app, "map", "a")
    dump_wait(app, "d.state.hidden.length === 1 && d.state.disabled.length === 1 && d.state.ids[0] === 'a'")
    # When a new map comes without card b
    click_now(app, "#redraw")
    dump_wait(app, "d.state.hidden.length === 0 && d.state.highlight.ids.length === 2")
    d <- dump_read(app)
    # Then the disabled card, the lit cards that are still there and the selection stay; the hidden card is gone with
    # the lit link that had it at an end
    expect_identical(ids(d$state$disabled), "c")
    expect_identical(ids(d$state$highlight$ids), c("a", "c"))
    expect_identical(d$state$highlight$links, list())
    expect_identical(ids(d$state$ids), "a")
    # And when card b comes back, it is not hidden any more, and it is lit again with its link
    click_now(app, "#redraw")
    dump_wait(app, "d.state.highlight.ids.length === 3")
    d <- dump_read(app)
    expect_identical(ids(d$state$hidden), NULL)
    expect_identical(ids(d$state$disabled), "c")
    expect_identical(ids(d$state$highlight$ids), c("a", "b", "c"))
    expect_identical(d$state$highlight$links, list("ab"))
  })

  it("takes the output's size by position, and writes no warning to the console", {
    app <- open_app("stage-map-verbs")
    expect_match(app$get_js("document.getElementById('map').getAttribute('style')"), "height: 480px", fixed = TRUE)
    press(app, "hide_b")
    dump_wait(app, "d.state.hidden.length === 1")
    expect_identical(page_console(app, c("warning", "error")), character())
  })
})

describe("the demo app", {
  demo_dir <- system.file("examples", "shiny-demo", package = "stagemap")
  demo <- function(env = parent.frame(), fresh = FALSE) {
    app <- if (fresh) app_driver(demo_dir, env = env) else app_page(demo_dir)
    wait_drawn(app, "shed")
    app
  }
  cards_drawn <- "document.querySelectorAll('#shed [data-card]').length"
  # The text of a readout (a verbatimTextOutput of the demo).
  readout <- function(app, id) app$get_js(sprintf("document.getElementById('%s').textContent", id))

  it("draws every kind of data in the grid, and the player, the zone and the legend with no console error", {
    app <- demo()
    expect_identical(app$get_js(cards_drawn), 8L)
    expect_true(app$get_js("document.querySelector('#shed .v-sm-steps') !== null"))
    expect_match(app$get_js("document.getElementById('shed').textContent"), "Needs sign-off", fixed = TRUE)
    expect_identical(page_console(app, c("warning", "error")), character())
  })

  it("draws in the dates and relay layouts, and back to the grid", {
    app <- demo()
    for (layout in c("dates", "relay", "grid")) {
      # Wait for the server's own render of the new layout: a new stamp, and the output no longer busy
      stamp <- app$get_js("Number(document.getElementById('shed').getAttribute('data-stagemap-stamp'))")
      app$set_inputs(layout = layout, wait_ = FALSE)
      app$wait_for_js(sprintf(
        "Number(document.getElementById('shed').getAttribute('data-stagemap-stamp')) > %d && !document.getElementById('shed').hasAttribute('aria-busy')",
        stamp
      ))
      expect_false(app$get_js("document.querySelector('#shed .sm-has-error') !== null"), info = layout)
      expect_gt(app$get_js(cards_drawn), 0L, label = layout)
    }
    expect_identical(page_console(app, c("warning", "error")), character())
  })

  it("selects the chosen cards when the choice and the button come in one breath", {
    app <- demo(fresh = TRUE)
    # Given the chosen cards set and Select pressed with no wait between
    app$run_js("Shiny.setInputValue('ids', ['frame', 'roof']); document.getElementById('select').click();")
    # Then the server selected both, and says so in its readout
    app$wait_for_js("document.getElementById('selected').textContent.includes('roof')")
    expect_match(readout(app, "selected"), "frame", fixed = TRUE)
    # The map marks the lead, the last of the cards
    expect_identical(
      app$get_js("[...document.querySelectorAll('#shed .sm-on')].map((n) => n.dataset.card).join()"),
      "roof"
    )
  })

  it("acts on the card picked on the map when the list is empty, and asks for cards when there are none", {
    app <- demo()
    # Given no card in the list and none picked, when Hide is pressed, then the note asks for cards
    click_now(app, "#hide")
    app$wait_for_js("document.getElementById('trace_note').textContent.includes('Choose cards first')")
    expect_match(readout(app, "state"), "hidden\\s+: chr\\(0\\)")
    # Given a card picked on the map, when Hide is pressed, then that card is hidden and the note goes
    card_click(app, "shed", "frame")
    app$wait_for_js("document.getElementById('pick').textContent.includes('frame')")
    click_now(app, "#hide")
    app$wait_for_js("document.getElementById('state').textContent.match(/hidden.*frame/s) !== null")
    expect_false(grepl("Choose cards first", readout(app, "trace_note"), fixed = TRUE))
  })

  it("asks for a reason when Disable is pressed with the reason blank", {
    app <- demo()
    app$run_js("Shiny.setInputValue('ids', ['paint'])")
    app$set_inputs(reason = "", wait_ = FALSE)
    click_now(app, "#disable")
    app$wait_for_js("document.getElementById('trace_note').textContent.includes('Give a reason first')")
    expect_match(readout(app, "state"), "disabled\\s+: chr\\(0\\)")
  })

  it("puts the map before the controls on a narrow screen", {
    app <- demo()
    app$set_window_size(width = 390, height = 800)
    page_settle(app)
    expect_true(app$get_js(
      "document.getElementById('shed').getBoundingClientRect().top < document.querySelector('form.well').getBoundingClientRect().top"
    ))
  })

  it("has a working control for each verb, and shows the pick, the hover and the state", {
    app <- demo()
    app$run_js("Shiny.setInputValue('ids', ['paint', 'inspect'])")
    click_now(app, "#highlight")
    app$wait_for_js("document.getElementById('state').textContent.includes('paint')")
    expect_gt(app$get_js("document.querySelectorAll('#shed .v-sm-node.v-sm-dim').length"), 0L)
    click_now(app, "#hide")
    app$wait_for_js("document.getElementById('state').textContent.match(/hidden.*inspect/s) !== null")
    click_now(app, "#show")
    click_now(app, "#disable")
    app$wait_for_js("document.getElementById('state').textContent.match(/disabled.*paint/s) !== null")
    click_now(app, "#enable")
    app$wait_for_js("!document.getElementById('state').textContent.match(/disabled.*paint/s)")
    click_now(app, "#clear")
    app$wait_for_js("document.querySelectorAll('#shed .v-sm-node.v-sm-dim').length === 0")
    card_click(app, "shed", "base")
    app$wait_for_js("document.getElementById('pick').textContent.includes('base')")
    app$run_js("document.querySelector('#shed [data-card=\"frame\"]').dispatchEvent(new PointerEvent('pointerenter'))")
    app$wait_for_js("document.getElementById('hovered').textContent.includes('frame')")
  })
})

# The ids of the cards of the map that are faded, in the order drawn.
faded <- function(app) {
  ids(app$get_js("[...document.querySelectorAll('#map [data-card].v-sm-dim')].map((e) => e.dataset.card).sort()"))
}

# The ids of the folded pills of the map, in the order drawn.
pills <- function(app) {
  ids(app$get_js("[...document.querySelectorAll('#map .v-sm-foldpill')].map((e) => e.dataset.card).sort()"))
}

# Opens the app of the filter, the folds and the engine's options.
open_engine_app <- function(env = parent.frame()) {
  app <- open_app("stage-map-engine", env = env)
  dump_wait(app, "d.state !== null")
  app
}

# A click on the first element of the map that `selector` finds, made in the page as a person's click is.
click_in_map <- function(app, selector) {
  app$run_js(sprintf(
    "document.querySelector('#map %s').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))",
    selector
  ))
}

describe("the engine's options in a Shiny app: what the reader sees", {
  it("runs a dot along the links with flow, and pauses and plays them with its button", {
    app <- open_engine_app()
    wait_page(app, "document.querySelectorAll('#map .v-sm-flow-core').length > 0")
    dots <- "[...new Set([...document.querySelectorAll('#map .v-sm-flow-core')].map((e) => getComputedStyle(e).animationPlayState))].join()"
    button <- "document.querySelector('#map [data-k=pause]').textContent"
    expect_identical(app$get_js(dots), "running")
    expect_identical(app$get_js(button), "Pause animation")
    click_in_map(app, "[data-k=pause]")
    wait_page(app, "document.querySelector('#map [data-k=pause]').textContent === 'Play animation'")
    expect_identical(app$get_js(dots), "paused")
    # The server hears of the pause, which no event of the engine announces
    dump_wait(app, "d.state.paused[0] === true")
    click_in_map(app, "[data-k=pause]")
    wait_page(app, "document.querySelector('#map [data-k=pause]').textContent === 'Pause animation'")
    expect_identical(app$get_js(dots), "running")
    dump_wait(app, "d.state.paused[0] === false")
  })

  it("lists the focus_column column's values, fades the rest on a pick and tells the server", {
    app <- open_engine_app()
    # Given a button for each value of the column
    values <- app$get_js(
      "[...document.querySelectorAll('#map .v-sm-legbtn[data-group=values]')].map((b) => b.dataset.id)"
    )
    expect_identical(ids(values), c("Ann", "Bo"))
    # When the reader picks one
    click_in_map(app, ".v-sm-legbtn[data-group=values][data-id=Bo]")
    # Then the others fade, and the state says what is filtered
    dump_wait(app, "d.state.focus.values[0] === 'Bo'")
    expect_identical(faded(app), c("a", "b"))
    expect_identical(ids(dump_read(app)$state$focus$column), "owner")
  })

  it("draws shorter cards with density = \"compact\"", {
    app <- open_engine_app()
    wait_drawn(app, "compact")
    height <- function(map) {
      app$get_js(sprintf("document.querySelector('#%s [data-card=\\\"a\\\"] .v-sm-card').getBBox().height", map))
    }
    expect_lt(height("compact"), height("map"))
  })

  it("tells the server what the reader filters in the legend, and when they let go", {
    app <- open_engine_app()
    click_in_map(app, ".v-sm-legbtn[data-group=statuses][data-id=done]")
    dump_wait(app, "d.state.focus.statuses[0] === 'done'")
    click_in_map(app, ".v-sm-legbtn[data-group=kinds][data-id=send]")
    dump_wait(app, "d.state.focus.kinds[0] === 'send'")
    click_in_map(app, ".v-sm-showall")
    dump_wait(app, "d.state.focus.kinds.length === 0 && d.state.focus.statuses.length === 0")
    expect_identical(faded(app), NULL)
    expect_identical(dump_read(app)$picks, 0L)
  })

  it("puts the map over the window from its Full screen button, and Escape closes it, with the state in moment", {
    app <- open_engine_app()
    click_in_map(app, "[data-k=full-screen]")
    dump_wait(app, "d.state.full_screen[0] === true")
    expect_true(app$get_js("document.querySelector('#map .v-sm-full') !== null"))
    app$run_js("document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }))")
    dump_wait(app, "d.state.full_screen[0] === false")
    expect_true(app$get_js("document.querySelector('#map .v-sm-full') === null"))
    expect_identical(dump_read(app)$picks, 0L)
  })
})

describe("sm_focus() in a Shiny app", {
  it("fades what the filter does not keep, replaces the reader's choice, and lets go with no argument", {
    app <- open_engine_app()
    # Given a value the reader picked in the focus_column list
    click_in_map(app, ".v-sm-legbtn[data-group=values][data-id=Bo]")
    dump_wait(app, "d.state.focus.values[0] === 'Bo'")
    # When the server filters by another value
    press(app, "by_owner")
    dump_wait(app, "d.state.focus.values[0] === 'Ann'")
    expect_identical(faded(app), c("c", "d"))
    # And by status, which replaces the whole filter
    press(app, "by_status")
    dump_wait(app, "d.state.focus.statuses[0] === 'done'")
    expect_identical(faded(app), c("b", "c", "d"))
    expect_identical(dump_read(app)$state$focus$values, list())
    # By kind, and by a column the engine reads
    press(app, "by_kind")
    dump_wait(app, "d.state.focus.kinds[0] === 'send'")
    expect_identical(faded(app), c("a", "b"))
    press(app, "by_stage")
    dump_wait(app, "d.state.focus.column[0] === 'stage'")
    expect_identical(faded(app), c("a", "d"))
    # Then no argument lets go of everything
    press(app, "all")
    dump_wait(app, "d.state.focus.values.length === 0")
    expect_identical(faded(app), NULL)
  })

  it("keeps the filter and the folds when the map is drawn again, in the picture and in the state", {
    app <- open_engine_app()
    press(app, "by_owner")
    press(app, "fold")
    dump_wait(app, "d.state.folded.stages[0] === 'write'")
    page_settle(app)
    folded <- pills(app)
    dimmed <- faded(app)
    expect_gt(length(folded), 0L)
    expect_gt(length(dimmed), 0L)
    click_now(app, "#redraw")
    wait_page(app, "document.querySelector('#map .sm-head').textContent.includes('Map 1')")
    page_settle(app)
    expect_identical(pills(app), folded)
    expect_identical(faded(app), dimmed)
    d <- dump_read(app)
    expect_identical(ids(d$state$focus$values), "Ann")
    expect_identical(ids(d$state$folded$stages), "write")
    expect_identical(ids(d$state$folded$lanes), "code")
  })

  for (button in c("no_lens", "other_lens")) {
    it(paste("lets go of the focus_column's values, and keeps the statuses, when the map is drawn with", button), {
      app <- open_engine_app()
      # Given a status the reader filters by, and a value of the focus_column
      click_in_map(app, ".v-sm-legbtn[data-group=statuses][data-id=done]")
      click_in_map(app, ".v-sm-legbtn[data-group=values][data-id=Ann]")
      dump_wait(app, "d.state.focus.values[0] === 'Ann' && d.state.focus.statuses[0] === 'done'")
      # When the map is drawn again without that focus_column
      click_now(app, paste0("#", button))
      # Then only the status filters
      dump_wait(app, "d.state.focus.values.length === 0")
      expect_identical(ids(dump_read(app)$state$focus$statuses), "done")
      page_settle(app)
      expect_identical(faded(app), c("b", "c", "d"))
    })
  }
})

describe("sm_fold() and sm_unfold() in a Shiny app", {
  it("fold a stage and a lane to counts and draw the cards again, with the state in moment", {
    app <- open_engine_app()
    press(app, "fold")
    dump_wait(app, "d.state.folded.stages[0] === 'write' && d.state.folded.lanes[0] === 'code'")
    pills <- "document.querySelectorAll('#map .v-sm-foldpill').length"
    expect_gt(app$get_js(pills), 0L)
    expect_identical(app$get_js("document.querySelectorAll('#map [data-card=\\\"a\\\"]').length"), 0L)
    press(app, "unfold")
    dump_wait(app, "d.state.folded.stages.length === 0 && d.state.folded.lanes.length === 0")
    expect_identical(app$get_js(pills), 0L)
  })

  it("fold every stage and every lane with TRUE, and open them all again", {
    app <- open_engine_app()
    pills <- "document.querySelectorAll('#map .v-sm-foldpill').length"
    # A fold pill carries data-card too, so the cards are counted without the pills.
    drawn <- "document.querySelectorAll('#map [data-card]:not(.v-sm-foldpill)').length"
    press(app, "fold_all")
    dump_wait(app, "d.state.folded.stages.length === 3 && d.state.folded.lanes.length === 2")
    state <- dump_read(app)$state$folded
    expect_setequal(ids(state$stages), c("write", "check", "ship"))
    expect_setequal(ids(state$lanes), c("docs", "code"))
    page_settle(app)
    # One pill for each cell that holds a card.
    expect_identical(app$get_js(pills), 4L)
    expect_identical(app$get_js(drawn), 0L)
    press(app, "unfold_all")
    dump_wait(app, "d.state.folded.stages.length === 0 && d.state.folded.lanes.length === 0")
    page_settle(app)
    expect_identical(app$get_js(pills), 0L)
    expect_identical(app$get_js(drawn), 4L)
  })

  it("report a fold the reader makes with the button on a stage heading, and an unfold by a click on a pill", {
    app <- open_engine_app()
    click_in_map(app, "[data-fold=\\\"stage:ship\\\"]")
    dump_wait(app, "d.state.folded.stages[0] === 'ship'")
    expect_identical(ids(dump_read(app)$state$folded$stages), "ship")
    click_in_map(app, ".v-sm-foldpill")
    dump_wait(app, "d.state.folded.stages.length === 0")
    expect_identical(app$get_js("document.querySelectorAll('#map .v-sm-foldpill').length"), 0L)
    expect_identical(dump_read(app)$picks, 0L)
  })
})

describe("a picked card that a fold or a moment takes from view, in a Shiny app", {
  # The app of a kept pick, with a listener on the page that writes every stagemap:select event the engine sends: R
  # never sees one by a command ("host"), so only the page can tell that none was sent.
  open_pick_app <- function(env = parent.frame()) {
    app <- open_app("stage-map-keep-pick", env = env)
    dump_wait(app, "d.state !== null")
    app$run_js(
      "window.__sel = []; document.getElementById('map').addEventListener('stagemap:select', (e) => window.__sel.push([e.detail.kind, e.detail.id, e.detail.from, e.detail.by].join('/')));"
    )
    app
  }
  # The events the engine has sent, as `kind/id/from/by`
  sent_events <- function(app) ids(app$get_js("window.__sel"))
  picked <- function(app) {
    card_click(app, "map", "2")
    dump_wait(app, "d.picks === 1 && d.selected[0] === '2'")
    page_settle(app)
    c(list(events = sent_events(app)), dump_read(app))
  }
  # Once the page rests, the server has the same pick as in `before`, the engine has sent no other event, and card 2 is
  # still selected
  expect_kept <- function(app, before) {
    page_settle(app)
    d <- dump_read(app)
    expect_identical(d$picks, before$picks)
    expect_identical(d$pick, before$pick)
    expect_identical(sent_events(app), before$events)
    expect_identical(ids(d$selected), "2")
    expect_identical(ids(d$state$ids), "2")
    expect_identical(d$selected_runs, before$selected_runs)
  }
  pill_names <- function(app) {
    ids(app$get_js("[...document.querySelectorAll('#map .v-sm-foldpill')].map((e) => e.getAttribute('aria-label'))"))
  }
  panel <- function(app) app$get_js("document.querySelector('#map .sm-detail').textContent")
  # Card 2 as drawn: its mark pressed or not, or absent (NULL), and the stage whose column holds its centre
  card_js <- "document.querySelector('#map [data-card=\"2\"]')"
  pressed <- paste0(card_js, "?.getAttribute('aria-pressed')")
  stage_of_card <- paste0(
    "(() => { const c = ",
    card_js,
    "; if (!c) return null; const r = c.getBoundingClientRect(); const x = (r.left + r.right) / 2;",
    " return [...document.querySelectorAll('#map [data-stage]')].find((h) => { const b = h.getBoundingClientRect();",
    " return x >= b.left && x <= b.right; })?.dataset.stage ?? null; })()"
  )
  step_to <- function(app, i) {
    app$run_js(sprintf("document.querySelector('#map [data-k=\"step-%d\"]').click()", i))
    # The moments of the app, in order: the player's step i shows the (i + 1)th
    dump_wait(app, sprintf("d.state.moment[0] === '%s'", c("start", "gone", "moved")[[i + 1L]]))
    page_settle(app)
  }

  it("keeps the pick when the reader folds its stage and opens it again, and shows it on the pill and the panel", {
    app <- open_pick_app()
    before <- picked(app)
    click_in_map(app, "[data-fold=\"stage:bench\"]")
    dump_wait(app, "d.state.folded.stages[0] === 'bench'")
    expect_kept(app, before)
    expect_identical(app$get_js(pressed), NULL)
    held <- grep("1 picked inside", pill_names(app), value = TRUE)
    expect_length(held, 1L)
    expect_match(held, "Cards: Lamp (picked)", fixed = TRUE)
    expect_match(panel(app), "Lamp", fixed = TRUE)
    expect_match(panel(app), "in the folded stage Bench", fixed = TRUE)
    # A click on the pill with the pick opens the stage
    click_in_map(app, ".v-sm-foldpill[aria-label*=\"picked inside\"]")
    dump_wait(app, "d.state.folded.stages.length === 0")
    expect_kept(app, before)
    expect_identical(app$get_js(pressed), "true")
  })

  it("keeps the pick when a lane is folded, through sm_fold() and a map drawn again with another stage folded", {
    app <- open_pick_app()
    before <- picked(app)
    press(app, "fold_desk")
    dump_wait(app, "d.state.folded.lanes[0] === 'desk'")
    expect_kept(app, before)
    expect_length(grep("1 picked inside", pill_names(app), value = TRUE), 1L)
    expect_match(panel(app), "in the folded lane Desk", fixed = TRUE)
    # A click on the pill opens the lane and the stage of the card
    click_in_map(app, ".v-sm-foldpill[aria-label*=\"picked inside\"]")
    dump_wait(app, "d.state.folded.lanes.length === 0")
    expect_kept(app, before)
    press(app, "fold_bench")
    dump_wait(app, "d.state.folded.stages[0] === 'bench'")
    expect_kept(app, before)
    click_now(app, "#fold_by_data")
    dump_wait(app, "d.folded_by_data && d.state.folded.stages.length === 2")
    expect_kept(app, before)
    press(app, "unfold_all")
    dump_wait(app, "d.state.folded.stages.length === 0")
    expect_kept(app, before)
  })

  it("keeps the pick while the player hides, moves and restyles its card, and the card leaves and enters the page", {
    app <- open_pick_app()
    before <- picked(app)
    expect_identical(app$get_js(stage_of_card), "bench")
    step_to(app, 1)
    expect_kept(app, before)
    # The card is gone from the page, picked still
    expect_identical(app$get_js(pressed), NULL)
    expect_match(panel(app), "Lamp", fixed = TRUE)
    step_to(app, 2)
    expect_kept(app, before)
    # It is back, moved to the stage "out", and picked
    expect_identical(app$get_js(pressed), "true")
    expect_identical(app$get_js(stage_of_card), "out")
    step_to(app, 0)
    expect_kept(app, before)
    expect_identical(app$get_js(pressed), "true")
    expect_identical(app$get_js(stage_of_card), "bench")
  })

  it("selects a card a moment hides, but not one the data hides, and opens the fold of a card on view only", {
    app <- open_pick_app()
    # A card the data hides cannot be selected until a moment shows it
    press(app, "select_6")
    page_settle(app)
    expect_identical(dump_read(app)$selected, list())
    expect_null(sent_events(app))
    step_to(app, 2)
    press(app, "select_6")
    dump_wait(app, "d.selected[0] === '6'")
    # Where the moment is left, the data hides the card again and the pick is let go of, by "data"
    step_to(app, 0)
    dump_wait(app, "d.picks === 1 && d.selected.length === 0")
    expect_identical(ids(dump_read(app)$pick[c("kind", "by")]), c(kind = "card", by = "data"))
    # A card a moment hides is selected, and stays hidden
    step_to(app, 1)
    press(app, "select_2")
    dump_wait(app, "d.selected[0] === '2'")
    expect_identical(app$get_js(pressed), NULL)
    expect_identical(dump_read(app)$picks, 1L)
    # With its stage folded, giving it back from the state does not open the fold while the moment hides it
    press(app, "fold_bench")
    dump_wait(app, "d.state.folded.stages[0] === 'bench'")
    press(app, "select_state")
    page_settle(app)
    expect_identical(ids(dump_read(app)$state$folded$stages), "bench")
    # Where the card is on view, it does
    step_to(app, 0)
    press(app, "select_state")
    dump_wait(app, "d.state.folded.stages.length === 0 && d.selected[0] === '2'")
    expect_identical(app$get_js(pressed), "true")
    expect_identical(dump_read(app)$picks, 1L)
  })

  it("lets go of a kept pick as of a drawn one on Escape, and sends no event when another card is hidden", {
    app <- open_pick_app()
    before <- picked(app)
    press(app, "fold_bench")
    dump_wait(app, "d.state.folded.stages[0] === 'bench'")
    # Hiding another card sends no event about the pick
    press(app, "hide_1")
    dump_wait(app, "d.state.hidden.includes('1')")
    expect_kept(app, before)
    app$run_js(
      "document.querySelector('#map .v-sm-foldpill').dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }))"
    )
    dump_wait(app, "d.picks === 2 && d.selected.length === 0")
    d <- dump_read(app)
    expect_identical(ids(d$pick[c("kind", "previous", "by")]), c(kind = "card", previous = "2", by = "reader"))
    expect_identical(d$pick$ids, list())
    expect_identical(sent_events(app), c(before$events, "card//2/reader"))
  })

  for (verb in c("hide_2", "disable_2")) {
    it(paste("says by host, once, that", verb, "took the held card, and R reads no pick in it"), {
      app <- open_pick_app()
      before <- picked(app)
      press(app, "fold_bench")
      dump_wait(app, "d.state.folded.stages[0] === 'bench'")
      press(app, verb)
      dump_wait(app, "d.selected.length === 0")
      page_settle(app)
      expect_identical(sent_events(app), c(before$events, "card//2/host"))
      expect_identical(dump_read(app)$picks, 1L)
    })
  }
})

describe("stage_map(class = ) in Shiny", {
  it("keeps the class on the widget root across Shiny updates, and updates or clears it when changed", {
    dir <- withr::local_tempdir()
    writeLines(
      c(
        "library(shiny)",
        "library(stagemap)",
        "cards <- data.frame(id = c('a', 'b'), label = c('Draft', 'Review'), stage = c('s', 't'), lane = 'docs')",
        "ui <- fluidPage(",
        "  sm_output('map'),",
        "  actionButton('redraw', 'Redraw'),",
        "  actionButton('reclass', 'Reclass'),",
        "  actionButton('clear', 'Clear')",
        ")",
        "server <- function(input, output, session) {",
        "  kind <- reactiveVal('keep')",
        "  observeEvent(input$reclass, kind('swap'))",
        "  observeEvent(input$clear, kind('none'))",
        "  output$map <- sm_render({",
        "    input$redraw",
        "    cls <- switch(kind(), keep = 'release-map wide', swap = 'draft-map', none = NULL)",
        "    stage_map(cards, title = paste('Draw', input$redraw), class = cls)",
        "  })",
        "}",
        "shinyApp(ui, server)"
      ),
      file.path(dir, "app.R")
    )
    app <- app_driver(dir)
    wait_drawn(app, "map")
    wait_page(app, "document.getElementById('map').getAttribute('data-stagemap-stamp') === '1'")
    classes <- function() unlist(app$get_js("[...document.getElementById('map').classList]"))
    expect_true(all(c("stage_map", "html-widget", "html-widget-output", "release-map", "wide") %in% classes()))

    # Redraw with new data and the same class: classes stay on the root.
    click_now(app, "#redraw")
    wait_page(app, "document.getElementById('map').getAttribute('data-stagemap-stamp') === '2'")
    expect_true(all(c("stage_map", "html-widget", "html-widget-output", "release-map", "wide") %in% classes()))

    # Update to another class: old classes are replaced, htmlwidgets classes stay.
    click_now(app, "#reclass")
    wait_page(app, "document.getElementById('map').getAttribute('data-stagemap-stamp') === '3'")
    expect_true(all(c("stage_map", "html-widget", "html-widget-output", "draft-map") %in% classes()))
    expect_false(any(c("release-map", "wide") %in% classes()))

    # Update to NULL: added class is removed, htmlwidgets classes stay.
    click_now(app, "#clear")
    wait_page(app, "document.getElementById('map').getAttribute('data-stagemap-stamp') === '4'")
    expect_true(all(c("stage_map", "html-widget", "html-widget-output") %in% classes()))
    expect_false("draft-map" %in% classes())
  })
})

describe("the default outside_click, \"drop\", beside the app's own buttons", {
  it("applies the sm_select() a button's observer sends, though the click on the button let go of the pick", {
    app <- open_app("stage-map-drop")
    card_click(app, "map", "a")
    dump_wait(app, "d.selected.length === 1 && d.selected[0] === 'a'")
    # The click on the button is a click outside the map: the map lets go of "a", then the observer selects "b"
    click_now(app, "#select_b")
    dump_wait(app, "d.sent === 1")
    dump_wait(app, "d.selected.length === 1 && d.selected[0] === 'b'")
    expect_identical(dump_read(app)$selected, list("b"))
  })

  it("lets the button's observer read the pick it was pressed for", {
    app <- open_app("stage-map-drop")
    card_click(app, "map", "a")
    dump_wait(app, "d.selected.length === 1 && d.selected[0] === 'a'")
    click_now(app, "#select_seen")
    dump_wait(app, "d.sent === 1")
    expect_identical(dump_read(app)$read, list("a"))
    expect_identical(dump_read(app)$selected, list("a"))
  })
})

describe("a map whose first draw the verbs set", {
  it("reports the start pick, fold, focus and moment in the state at the first draw", {
    app <- open_app("stage-map-start", fresh = TRUE)
    dump_wait(app, "d.state && d.state.moment !== undefined && d.selected !== null")
    d <- dump_read(app)
    expect_identical(ids(d$selected), "b")
    expect_identical(ids(d$state$moment), "two")
    expect_identical(ids(d$state$folded$lanes), "m")
    expect_identical(ids(d$state$focus$statuses), "done")
    # The start pick reaches input$map_pick once, as new data's pick, not the reader's
    expect_identical(d$picks, 1L)
    expect_identical(ids(d$pick[c("kind", "id", "by")]), c(kind = "card", id = "b", by = "data"))
  })
})
