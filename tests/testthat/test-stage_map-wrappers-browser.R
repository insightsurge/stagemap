skip_without_chrome()

# --- The wrapper maps in a Shiny app (tests/testthat/apps/stage-map-wrappers/) ---------------------------------

open_wrappers <- function(env = parent.frame()) {
  app <- app_driver(test_path("apps", "stage-map-wrappers"), env = env)
  wait_page(
    app,
    "document.querySelectorAll('#grid [data-card], #relay [data-card], #dates [data-card]').length === 12"
  )
  wait_page(
    app,
    "(() => { try { const d = JSON.parse(document.getElementById('dump').textContent); return Boolean(d.grid.state && d.relay.state && d.dates.state); } catch (e) { return false; } })()"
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

describe("a grid stage_map(), relay_map() and date_map() in a plain Shiny app", {
  it("draws each with map_theme(), answers picks and hovers, and runs the sm_* verbs", {
    app <- open_wrappers()
    for (kind in list(
      list(id = "grid", has_folds = TRUE),
      list(id = "relay", has_folds = FALSE),
      list(id = "dates", has_folds = FALSE)
    )) {
      # Given the themed map on the page
      expect_identical(wrap_accent(app, kind$id), "rgb(138, 59, 107)", info = kind$id)
      # When the reader hovers and picks a card
      app$run_js(sprintf(
        "document.querySelector('#%s [data-card=\"a\"]').dispatchEvent(new PointerEvent('pointerenter'))",
        kind$id
      ))
      wrap_wait(app, sprintf("d.%s.hovered[0] === 'a'", kind$id))
      wrap_pick(app, kind$id, "b")
      d <- wrap_seen(app)[[kind$id]]
      expect_identical(unlist(d$selected), "b", info = kind$id)
      expect_identical(unlist(d$pick$id), "b", info = kind$id)
      expect_identical(unlist(d$pick$by), "reader", info = kind$id)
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
            "d.%s.state.folded.stages[0] === 'check' && d.%s.state.folded.lanes[0] === 'code'",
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
      expect_identical(wrap_errors(app), character(), info = kind$id)
    }
  })
})

describe("a grid stage_map(), relay_map() and date_map() in dynamic UI, modules and conditionalPanel()", {
  it("switch kinds inside renderUI(), draw and clean up inside insertUI() and removeUI(), keep static nested hyphenated modules apart, and draw in conditionalPanel() with sm_select() sent while hidden", {
    app <- open_wrappers()
    # Switching wrapper kinds inside renderUI() with map_theme(), keeping verbs working
    wait_page(app, "document.querySelectorAll('#dyn_map [data-card]').length === 4")
    expect_identical(wrap_accent(app, "dyn_map"), "rgb(27, 107, 90)")
    # The first kind is chosen again at the end, so every kind arrives in a slot drawn again.
    for (kind in c("relay", "dates", "grid")) {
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
    # A relay_map() drawn and cleaned up inside insertUI() and removeUI()
    click_now(app, "#insert_wrap")
    wait_page(app, "document.querySelectorAll('#ins_map [data-card]').length === 4")
    wrap_press(app, "ins_select_b")
    wrap_wait(app, "d.ins_map.selected[0] === 'b'")
    wrap_pick(app, "ins_map", "a")
    expect_identical(unlist(wrap_seen(app)$ins_map$selected), "a")
    click_now(app, "#remove_wrap")
    wait_page(app, "document.getElementById('ins_map') === null")
    expect_identical(wrap_errors(app), character())
    # Static nested hyphenated modules, kept apart with distinct map_theme()s and verbs
    wait_page(
      app,
      "document.querySelectorAll('#wrap-mod-map [data-card], #wrap-mod-inner-dates-map [data-card]').length === 8"
    )
    expect_identical(wrap_accent(app, "wrap-mod-map"), "rgb(138, 59, 107)")
    expect_identical(wrap_accent(app, "wrap-mod-inner-dates-map"), "rgb(27, 107, 90)")
    wrap_press(app, "wrap-mod-select_a", "wrap-mod-dump")
    wrap_wait(app, "d.selected[0] === 'a'", "wrap-mod-dump")
    wrap_press(app, "wrap-mod-fold_check", "wrap-mod-dump")
    wrap_wait(app, "d.state.folded.stages[0] === 'check'", "wrap-mod-dump")
    wrap_press(app, "wrap-mod-unfold_check", "wrap-mod-dump")
    wrap_wait(app, "d.state.folded.stages.length === 0", "wrap-mod-dump")
    wrap_press(app, "wrap-mod-inner-dates-select_b", "wrap-mod-inner-dates-dump")
    wrap_wait(app, "d.selected[0] === 'b'", "wrap-mod-inner-dates-dump")
    wrap_press(app, "wrap-mod-inner-dates-filter_ann", "wrap-mod-inner-dates-dump")
    wrap_wait(app, "d.state.focus.values[0] === 'Ann'", "wrap-mod-inner-dates-dump")
    expect_identical(unlist(wrap_seen(app, "wrap-mod-dump")$selected), "a")
    expect_identical(unlist(wrap_seen(app, "wrap-mod-inner-dates-dump")$selected), "b")
    expect_identical(wrap_errors(app), character())
    # A date_map() in conditionalPanel(), with sm_select() sent while it is hidden
    wrap_press(app, "cond_select_b")
    click_now(app, "#show_cond")
    wait_page(app, "document.querySelectorAll('#cond_dates [data-card]').length === 4")
    wrap_wait(app, "d.cond_dates.selected[0] === 'b'")
    expect_identical(wrap_accent(app, "cond_dates"), "rgb(27, 107, 90)")
    expect_identical(wrap_errors(app), character())
  })
})
