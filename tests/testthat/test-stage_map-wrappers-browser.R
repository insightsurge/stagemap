skip_without_chrome()

describe("board_map() in a browser", {
  it("draws the status columns in order, with their words and each card in the column of its status", {
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("Draft", "Review", "Publish"),
      lane = "docs",
      status = c("done", "active", "waiting")
    )
    map <- board_map(
      cards,
      columns = c("waiting", "active", "done", "failed"),
      statuses = c(done = "Over"),
      element_id = "map"
    )
    page <- open_widget(map)
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    heads <- page_js(page, "[...document.querySelectorAll('#map [data-stage]')].map((e) => e.dataset.stage).join(' ')")
    expect_identical(heads, "waiting active done failed")
    expect_match(
      page_js(page, "document.querySelector('#map [data-stage=\"done\"]').textContent"),
      "Over",
      fixed = TRUE
    )
    left <- function(id) {
      page_js(page, sprintf("document.querySelector('#map [data-card=\"%s\"]').getBoundingClientRect().left", id))
    }
    expect_lt(left("c"), left("b"))
    expect_lt(left("b"), left("a"))
    expect_identical(page$messages$seen, character())
  })

  it("draws a card in its new status's column at the moment that changes it", {
    cards <- data.frame(id = c("a", "b"), label = c("A", "B"), lane = "l", status = c("waiting", "active"))
    map <- board_map(cards, columns = c("waiting", "active", "done"), element_id = "map") |>
      add_moments(
        data.frame(id = c("one", "two"), label = c("One", "Two")),
        changes = data.frame(moment = "one", card = "a", status = "done")
      ) |>
      sm_moment("one")
    page <- open_widget(map)
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 2")
    left <- function(selector) {
      page_js(page, sprintf("document.querySelector('#map %s').getBoundingClientRect().left", selector))
    }
    # The card that was waiting is now right of the active one, under the head of the done column.
    wait_for_page(
      page,
      paste0(
        "document.querySelector('#map [data-card=\"a\"]').getBoundingClientRect().left > ",
        "document.querySelector('#map [data-card=\"b\"]').getBoundingClientRect().left"
      )
    )
    expect_lt(abs(left("[data-card=\"a\"]") - left("[data-stage=\"done\"]")), 120)
    expect_identical(page$messages$seen, character())
  })
})

# --- The wrapper maps in a Shiny app (tests/testthat/apps/stage-map-wrappers/) ---------------------------------

open_wrappers <- function(env = parent.frame()) {
  app <- app_driver(test_path("apps", "stage-map-wrappers"), env = env)
  wait_page(
    app,
    "document.querySelectorAll('#board [data-card], #levels [data-card], #dates [data-card]').length === 12"
  )
  wait_page(
    app,
    "(() => { try { const d = JSON.parse(document.getElementById('dump').textContent); return Boolean(d.board.state && d.levels.state && d.dates.state); } catch (e) { return false; } })()"
  )
  app
}

wrap_seen <- function(app, output = "dump") {
  jsonlite::fromJSON(app$get_js(sprintf("document.getElementById('%s').textContent", output)), simplifyVector = FALSE)
}

wrap_wait <- function(app, condition, output = "dump") {
  wait_page(
    app,
    sprintf(
      "(() => { try { const d = JSON.parse(document.getElementById('%s').textContent); return Boolean(%s); } catch (e) { return false; } })()",
      output,
      condition
    )
  )
}

wrap_press <- function(app, id, output = "dump") {
  before <- wrap_seen(app, output)$sent
  click_now(app, paste0("#", id))
  wrap_wait(app, sprintf("d.sent === %d", before + 1L), output = output)
}

wrap_pick <- function(app, map_id, card, output = "dump", path = map_id) {
  before <- wrap_seen(app, output)[[path]]$picks %||% wrap_seen(app, output)$picks
  app$run_js(sprintf(
    "document.querySelector('#%s [data-card=\"%s\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))",
    map_id,
    card
  ))
  if (output == "dump") {
    wrap_wait(app, sprintf("d.%s.picks === %d", path, before + 1L))
  } else {
    wrap_wait(app, sprintf("d.picks === %d", before + 1L), output = output)
  }
}

wrap_accent <- function(app, map_id) {
  app$get_js(sprintf(
    "(() => { const r = document.querySelector('#%s > div'); const p = r.appendChild(document.createElement('span')); p.style.color = 'var(--stagemap-accent)'; const c = getComputedStyle(p).color; p.remove(); return c; })()",
    map_id
  ))
}

wrap_errors <- function(app) {
  logs <- app$get_logs()
  logs$message[logs$level == "error" & logs$location == "chromote"]
}

describe("board_map(), level_map() and date_map() in a plain Shiny app", {
  for (kind in list(
    list(id = "board", has_folds = TRUE),
    list(id = "levels", has_folds = FALSE),
    list(id = "dates", has_folds = FALSE)
  )) {
    it(paste("draws", kind$id, "with map_theme(), answers picks and hovers, and runs the sm_* verbs"), {
      app <- open_wrappers()
      # Given the themed map on the page
      expect_identical(wrap_accent(app, kind$id), "rgb(138, 59, 107)")
      # When the reader hovers and picks a card
      app$run_js(sprintf(
        "document.querySelector('#%s [data-card=\"a\"]').dispatchEvent(new PointerEvent('pointerenter'))",
        kind$id
      ))
      wrap_wait(app, sprintf("d.%s.hovered[0] === 'a'", kind$id))
      wrap_pick(app, kind$id, "b")
      d <- wrap_seen(app)[[kind$id]]
      expect_identical(unlist(d$selected), "b")
      expect_identical(unlist(d$pick$id), "b")
      expect_identical(unlist(d$pick$by), "reader")
      # When each sm_* verb runs from the server
      wrap_press(app, paste0(kind$id, "_select_c"))
      wrap_wait(app, sprintf("d.%s.selected[0] === 'c'", kind$id))
      wrap_press(app, paste0(kind$id, "_light_ab"))
      wrap_wait(app, sprintf("d.%s.state.highlight.ids.length === 2", kind$id))
      wrap_press(app, paste0(kind$id, "_hide_b"))
      wrap_wait(app, sprintf("d.%s.state.hidden[0] === 'b'", kind$id))
      wrap_press(app, paste0(kind$id, "_show_b"))
      wrap_wait(app, sprintf("d.%s.state.hidden.length === 0", kind$id))
      wrap_press(app, paste0(kind$id, "_disable_d"))
      wrap_wait(app, sprintf("d.%s.state.disabled[0] === 'd'", kind$id))
      wrap_press(app, paste0(kind$id, "_enable_d"))
      wrap_wait(app, sprintf("d.%s.state.disabled.length === 0", kind$id))
      wrap_press(app, paste0(kind$id, "_filter_ann"))
      wrap_wait(app, sprintf("d.%s.state.focus.values[0] === 'Ann'", kind$id))
      wrap_press(app, paste0(kind$id, "_filter_clear"))
      wrap_wait(app, sprintf("d.%s.state.focus.values.length === 0", kind$id))
      if (kind$has_folds) {
        wrap_press(app, paste0(kind$id, "_fold"))
        wrap_wait(
          app,
          sprintf(
            "d.%s.state.folded.stages[0] === 'waiting' && d.%s.state.folded.lanes[0] === 'code'",
            kind$id,
            kind$id
          )
        )
        wrap_press(app, paste0(kind$id, "_unfold"))
        wrap_wait(
          app,
          sprintf("d.%s.state.folded.stages.length === 0 && d.%s.state.folded.lanes.length === 0", kind$id, kind$id)
        )
      }
      expect_identical(wrap_errors(app), character())
    })
  }
})

describe("board_map(), level_map() and date_map() in dynamic UI, modules and conditionalPanel()", {
  it("switches wrapper kinds inside renderUI() with map_theme() and keeps verbs working", {
    app <- open_wrappers()
    wait_page(app, "document.querySelectorAll('#dyn_map [data-card]').length === 4")
    expect_identical(wrap_accent(app, "dyn_map"), "rgb(27, 107, 90)")
    # The first kind is chosen again at the end, so every kind arrives in a slot drawn again.
    for (kind in c("levels", "dates", "board")) {
      app$set_inputs(dyn_kind = kind)
      wait_page(
        app,
        sprintf(
          "document.querySelector('#dyn_slot [data-kind=\"%s\"] #dyn_map .sm-head')?.textContent.includes('Dynamic %s')",
          kind,
          kind
        )
      )
      expect_identical(wrap_accent(app, "dyn_map"), "rgb(27, 107, 90)")
      # The new map starts with nothing chosen, so the wait for "c" can only pass on the command sent now.
      wrap_wait(app, "d.dyn_map.selected.length === 0")
      wrap_press(app, "dyn_map_select_c")
      wrap_wait(app, "d.dyn_map.selected[0] === 'c'")
    }
    expect_identical(wrap_errors(app), character())
  })

  it("draws and cleans up level_map() inside insertUI() and removeUI()", {
    app <- open_wrappers()
    click_now(app, "#insert_wrap")
    wait_page(app, "document.querySelectorAll('#ins_map [data-card]').length === 4")
    wrap_press(app, "ins_select_b")
    wrap_wait(app, "d.ins_map.selected[0] === 'b'")
    wrap_pick(app, "ins_map", "a")
    expect_identical(unlist(wrap_seen(app)$ins_map$selected), "a")
    click_now(app, "#remove_wrap")
    wait_page(app, "document.getElementById('ins_map') === null")
    expect_identical(wrap_errors(app), character())
  })

  it("keeps static nested hyphenated modules apart with distinct map_theme()s and verbs", {
    app <- open_wrappers()
    wait_page(
      app,
      "document.querySelectorAll('#wrap-mod-map [data-card], #wrap-mod-inner-dates-map [data-card]').length === 8"
    )
    expect_identical(wrap_accent(app, "wrap-mod-map"), "rgb(138, 59, 107)")
    expect_identical(wrap_accent(app, "wrap-mod-inner-dates-map"), "rgb(27, 107, 90)")
    wrap_press(app, "wrap-mod-select_a", "wrap-mod-dump")
    wrap_wait(app, "d.selected[0] === 'a'", "wrap-mod-dump")
    wrap_press(app, "wrap-mod-fold_wait", "wrap-mod-dump")
    wrap_wait(app, "d.state.folded.stages[0] === 'waiting'", "wrap-mod-dump")
    wrap_press(app, "wrap-mod-unfold_wait", "wrap-mod-dump")
    wrap_wait(app, "d.state.folded.stages.length === 0", "wrap-mod-dump")
    wrap_press(app, "wrap-mod-inner-dates-select_b", "wrap-mod-inner-dates-dump")
    wrap_wait(app, "d.selected[0] === 'b'", "wrap-mod-inner-dates-dump")
    wrap_press(app, "wrap-mod-inner-dates-filter_ann", "wrap-mod-inner-dates-dump")
    wrap_wait(app, "d.state.focus.values[0] === 'Ann'", "wrap-mod-inner-dates-dump")
    expect_identical(unlist(wrap_seen(app, "wrap-mod-dump")$selected), "a")
    expect_identical(unlist(wrap_seen(app, "wrap-mod-inner-dates-dump")$selected), "b")
    expect_identical(wrap_errors(app), character())
  })

  it("draws date_map() in conditionalPanel() and applies sm_select() sent while hidden", {
    app <- open_wrappers()
    wrap_press(app, "cond_select_b")
    click_now(app, "#show_cond")
    wait_page(app, "document.querySelectorAll('#cond_dates [data-card]').length === 4")
    wrap_wait(app, "d.cond_dates.selected[0] === 'b'")
    expect_identical(wrap_accent(app, "cond_dates"), "rgb(27, 107, 90)")
    expect_identical(wrap_errors(app), character())
  })
})
