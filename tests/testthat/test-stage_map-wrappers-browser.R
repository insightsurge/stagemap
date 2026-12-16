skip_without_chrome()

# --- The wrapper maps in a Shiny app (tests/testthat/apps/stage-map-wrappers/) ---------------------------------

open_wrappers <- function(env = parent.frame()) {
  app <- app_driver(test_path("apps", "stage-map-wrappers"), env = env)
  wait_page(
    app,
    "document.querySelectorAll('#grid [data-card], #relay [data-card], #dates [data-card]').length === 12"
  )
  dump_wait(app, "d.grid.state && d.relay.state && d.dates.state")
  app
}

# Clicks the card `card` of the map `map_id` and waits until the server has counted the pick.
wrap_pick <- function(app, map_id, card, output = "dump", path = map_id) {
  before <- dump_read(app, output)[[path]]$picks %||% dump_read(app, output)$picks
  card_click(app, map_id, card)
  if (output == "dump") {
    dump_wait(app, sprintf("d.%s.picks === %d", path, before + 1L))
  } else {
    dump_wait(app, sprintf("d.picks === %d", before + 1L), output = output)
  }
}

# Uses the map `id`, drawn somewhere in the app, the way a reader and the server do: its theme, a hover, a pick, every
# verb of verb_buttons() and what each input then says. `output` is the text output that says what the server saw, and
# `path` where this map is in it.
drive_map <- function(app, id, accent, output = "dump", path = paste0("d.", id), folds = FALSE) {
  read <- function() {
    d <- dump_read(app, output)
    if (output == "dump") d[[id]] else d
  }
  press <- function(suffix, then) {
    dump_press(app, paste0(id, "_", suffix), output)
    dump_wait(app, gsub("@", path, then), output)
  }
  wait_page(app, sprintf("document.querySelectorAll('#%s [data-card]').length === 4", id))
  dump_wait(app, paste0(path, ".state"), output)
  expect_identical(map_accent(app, id), accent, info = id)
  app$run_js(sprintf(
    "document.querySelector('#%s [data-card=\"a\"]').dispatchEvent(new PointerEvent('pointerenter'))",
    id
  ))
  dump_wait(app, paste0(path, ".hovered[0] === 'a'"), output)
  before <- read()$picks
  card_click(app, id, "b")
  dump_wait(app, sprintf("%s.picks === %d", path, before + 1L), output)
  d <- read()
  expect_identical(unlist(d$selected), "b", info = id)
  expect_identical(unlist(d$pick$id), "b", info = id)
  expect_identical(unlist(d$pick$by), "reader", info = id)
  press("select_c", "@.selected[0] === 'c'")
  press("light_ab", "@.state.highlight.ids.length === 2")
  press("hide_b", "@.state.hidden[0] === 'b'")
  press("show_b", "@.state.hidden.length === 0")
  press("disable_d", "@.state.disabled[0] === 'd'")
  press("enable_d", "@.state.disabled.length === 0")
  press("filter_ann", "@.state.focus.values[0] === 'Ann'")
  press("filter_clear", "@.state.focus.values.length === 0")
  if (folds) {
    press("fold", "@.state.folded.stages[0] === 'check' && @.state.folded.lanes[0] === 'code'")
    press("unfold", "@.state.folded.stages.length === 0 && @.state.folded.lanes.length === 0")
  }
  expect_identical(page_console(app), character(), info = id)
}

# Covers the window with the map `id` and lets it go again, telling the server each time.
full_screen_round <- function(app, id) {
  button <- sprintf("#%s [data-k=full-screen]", id)
  click_now(app, button)
  dump_wait(app, sprintf("d.%s.state.full_screen[0] === true", id))
  expect_true(app$get_js(sprintf("document.querySelector('#%s .v-sm-full') !== null", id)), info = id)
  click_now(app, button)
  dump_wait(app, sprintf("d.%s.state.full_screen[0] === false", id))
  wait_page(app, "document.documentElement.style.overflow === ''")
}

theme_a_accent <- "rgb(138, 59, 107)"
theme_b_accent <- "rgb(27, 107, 90)"

describe("a grid stage_map(), relay_map() and date_map() in a plain Shiny app", {
  it("draws each with map_theme(), answers picks and hovers, runs the sm_* verbs and covers the window", {
    app <- open_wrappers()
    for (id in c("grid", "relay", "dates")) {
      drive_map(app, id, theme_a_accent, folds = id == "grid")
      full_screen_round(app, id)
    }
    expect_identical(page_console(app), character())
  })
})

describe("a grid stage_map(), relay_map() and date_map() built by the server while the app runs", {
  it("draws, answers and runs the verbs in a tab not shown when the page loads, also one sent meanwhile", {
    app <- open_wrappers()
    for (kind in c("grid", "relay", "dates")) {
      id <- paste0("tab_", kind)
      expect_identical(app$get_js(sprintf("document.querySelectorAll('#%s [data-card]').length", id)), 0L)
      # Sent while the tab has never been shown
      dump_press(app, paste0(id, "_select_c"))
      app$run_js(sprintf("document.querySelector('a[data-value=\"Tab %s\"]').click()", kind))
      dump_wait(app, sprintf("d.%s.selected?.[0] === 'c'", id))
      drive_map(app, id, theme_b_accent, folds = kind == "grid")
      full_screen_round(app, id)
    }
  })

  it("draws, answers and runs the verbs in a tab added while the app runs, and again after the tab is removed", {
    app <- open_wrappers()
    for (kind in c("grid", "relay", "dates")) {
      id <- paste0("added_", kind)
      click_now(app, paste0("#append_", kind))
      drive_map(app, id, theme_b_accent, folds = kind == "grid")
      click_now(app, "#remove_tab")
      wait_page(app, sprintf("document.getElementById('%s') === null", id))
    }
    expect_identical(page_console(app), character())
  })

  it("draws, answers, runs the verbs and covers the window in a modal, and leaves nothing when it closes", {
    app <- open_wrappers()
    for (kind in c("grid", "relay", "dates")) {
      id <- paste0("modal_", kind)
      click_now(app, paste0("#open_modal_", kind))
      drive_map(app, id, theme_b_accent, folds = kind == "grid")
      full_screen_round(app, id)
      # Closed while the map covers the window
      click_now(app, sprintf("#%s [data-k=full-screen]", id))
      wait_page(app, "document.documentElement.style.overflow === 'hidden'")
      click_now(app, "#close_modal")
      wait_page(app, sprintf("document.getElementById('%s') === null", id))
      wait_page(app, "document.documentElement.style.overflow === ''")
      expect_identical(app$get_js("document.querySelectorAll('.v-sm-full').length"), 0L)
    }
    expect_identical(page_console(app), character())
  })

  it("draws, answers and runs the verbs in a module added while the app runs, and after it is removed", {
    app <- open_wrappers()
    for (kind in c("grid", "relay", "dates")) {
      module <- sprintf("run-%s-1", kind)
      click_now(app, paste0("#add_mod_", kind))
      wait_page(app, sprintf("document.getElementById('%s-dump') !== null", module))
      dump <- paste0(module, "-dump")
      drive_map(app, paste0(module, "-map"), theme_b_accent, output = dump, path = "d", folds = kind == "grid")
      click_now(app, "#remove_mod")
      wait_page(app, sprintf("document.getElementById('%s-map') === null", module))
    }
    expect_identical(page_console(app), character())
  })

  it("draws date_map() inside insertUI() and relay_map() inside conditionalPanel()", {
    app <- open_wrappers()
    click_now(app, "#insert_dates")
    wait_page(app, "document.querySelectorAll('#ins_dates [data-card]').length === 4")
    wrap_pick(app, "ins_dates", "a")
    expect_identical(unlist(dump_read(app)$ins_dates$selected), "a")
    click_now(app, "#remove_wrap")
    wait_page(app, "document.getElementById('ins_dates') === null")
    dump_press(app, "cond_relay_select_b")
    click_now(app, "#show_cond")
    wait_page(app, "document.querySelectorAll('#cond_relay [data-card]').length === 4")
    dump_wait(app, "d.cond_relay.selected[0] === 'b'")
    expect_identical(map_accent(app, "cond_relay"), theme_b_accent)
    wrap_pick(app, "cond_relay", "a")
    expect_identical(unlist(dump_read(app)$cond_relay$selected), "a")
    expect_identical(page_console(app), character())
  })
})

describe("a grid stage_map(), relay_map() and date_map() in dynamic UI, modules and conditionalPanel()", {
  it("switch kinds inside renderUI(), draw and clean up inside insertUI() and removeUI(), keep static nested hyphenated modules apart, and draw in conditionalPanel() with sm_select() sent while hidden", {
    app <- open_wrappers()
    # Switching wrapper kinds inside renderUI() with map_theme(), keeping verbs working
    wait_page(app, "document.querySelectorAll('#dyn_map [data-card]').length === 4")
    expect_identical(map_accent(app, "dyn_map"), "rgb(27, 107, 90)")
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
      expect_identical(map_accent(app, "dyn_map"), "rgb(27, 107, 90)")
      # The new map starts with nothing chosen, so the wait for "c" can only pass on the command sent now.
      dump_wait(app, "d.dyn_map.selected.length === 0")
      dump_press(app, "dyn_map_select_c")
      dump_wait(app, "d.dyn_map.selected[0] === 'c'")
    }
    expect_identical(page_console(app), character())
    # A relay_map() drawn and cleaned up inside insertUI() and removeUI()
    click_now(app, "#insert_wrap")
    wait_page(app, "document.querySelectorAll('#ins_map [data-card]').length === 4")
    dump_press(app, "ins_select_b")
    dump_wait(app, "d.ins_map.selected[0] === 'b'")
    wrap_pick(app, "ins_map", "a")
    expect_identical(unlist(dump_read(app)$ins_map$selected), "a")
    click_now(app, "#remove_wrap")
    wait_page(app, "document.getElementById('ins_map') === null")
    expect_identical(page_console(app), character())
    # Static nested hyphenated modules, kept apart with distinct map_theme()s and verbs
    wait_page(
      app,
      "document.querySelectorAll('#wrap-mod-map [data-card], #wrap-mod-inner-dates-map [data-card]').length === 8"
    )
    expect_identical(map_accent(app, "wrap-mod-map"), "rgb(138, 59, 107)")
    expect_identical(map_accent(app, "wrap-mod-inner-dates-map"), "rgb(27, 107, 90)")
    dump_press(app, "wrap-mod-select_a", "wrap-mod-dump")
    dump_wait(app, "d.selected[0] === 'a'", "wrap-mod-dump")
    dump_press(app, "wrap-mod-fold_check", "wrap-mod-dump")
    dump_wait(app, "d.state.folded.stages[0] === 'check'", "wrap-mod-dump")
    dump_press(app, "wrap-mod-unfold_check", "wrap-mod-dump")
    dump_wait(app, "d.state.folded.stages.length === 0", "wrap-mod-dump")
    dump_press(app, "wrap-mod-inner-dates-select_b", "wrap-mod-inner-dates-dump")
    dump_wait(app, "d.selected[0] === 'b'", "wrap-mod-inner-dates-dump")
    dump_press(app, "wrap-mod-inner-dates-filter_ann", "wrap-mod-inner-dates-dump")
    dump_wait(app, "d.state.focus.values[0] === 'Ann'", "wrap-mod-inner-dates-dump")
    expect_identical(unlist(dump_read(app, "wrap-mod-dump")$selected), "a")
    expect_identical(unlist(dump_read(app, "wrap-mod-inner-dates-dump")$selected), "b")
    expect_identical(page_console(app), character())
    drive_map(app, "wrap-mod-inner-relay-map", theme_b_accent, output = "wrap-mod-inner-relay-dump", path = "d")
    # A date_map() in conditionalPanel(), with sm_select() sent while it is hidden
    dump_press(app, "cond_select_b")
    click_now(app, "#show_cond")
    wait_page(app, "document.querySelectorAll('#cond_dates [data-card]').length === 4")
    dump_wait(app, "d.cond_dates.selected[0] === 'b'")
    expect_identical(map_accent(app, "cond_dates"), "rgb(27, 107, 90)")
    expect_identical(page_console(app), character())
  })
})
