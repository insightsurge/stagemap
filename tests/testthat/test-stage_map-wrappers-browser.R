skip_without_chrome()

# --- The wrapper maps in a Shiny app (tests/testthat/apps/stage-map-wrappers/) ---------------------------------

# One app for the tests of this file, opened afresh for each.
wrappers_page <- shared_app(
  function(env, width, height) {
    app_driver(test_path("apps", "stage-map-wrappers"), env = env, width = width, height = height)
  },
  env = environment()
)

open_wrappers <- function() {
  app <- wrappers_page(width = NULL, height = NULL)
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
  kinds <- c("grid", "relay", "dates")
  # The map `id` is drawn by the layout asked for, and works.
  drive_kind <- function(app, id, kind, ...) {
    wait_page(app, sprintf("document.querySelectorAll('#%s [data-card]').length === 4", id))
    expect_identical(drawn_kind(app, id), kind, info = id)
    drive_map(app, id, theme_b_accent, ...)
  }

  it("draws, answers and runs the verbs in a tab not shown when the page loads, also one sent meanwhile", {
    app <- open_wrappers()
    for (kind in kinds) {
      id <- paste0("tab_", kind)
      expect_identical(app$get_js(sprintf("document.querySelectorAll('#%s [data-card]').length", id)), 0L)
      # Sent while the tab has never been shown
      dump_press(app, paste0(id, "_select_c"))
      app$run_js(sprintf("document.querySelector('a[data-value=\"Tab %s\"]').click()", kind))
      dump_wait(app, sprintf("d.%s.selected?.[0] === 'c'", id))
      drive_kind(app, id, kind, folds = kind == "grid")
      full_screen_round(app, id)
    }
    expect_identical(page_console(app), character())
  })

  it("draws, answers and covers the window in a tab added while the app runs, also when it is added a second time", {
    app <- open_wrappers()
    for (kind in kinds) {
      id <- paste0("added_", kind)
      gone <- sprintf("document.getElementById('%s') === null", id)
      click_now(app, paste0("#append_", kind))
      drive_kind(app, id, kind, folds = kind == "grid")
      full_screen_round(app, id)
      click_now(app, "#remove_tab")
      wait_page(app, gone)
      # The same output id in a new tab draws and answers again
      click_now(app, paste0("#append_", kind))
      wait_page(app, sprintf("document.querySelectorAll('#%s [data-card]').length === 4", id))
      wrap_pick(app, id, "a")
      expect_identical(unlist(dump_read(app)[[id]]$selected), "a", info = id)
      click_now(app, "#remove_tab")
      wait_page(app, gone)
    }
    expect_identical(page_console(app), character())
  })

  it("draws, answers, runs the verbs and covers the window in a modal, and leaves nothing when it closes", {
    app <- open_wrappers()
    for (kind in kinds) {
      id <- paste0("modal_", kind)
      click_now(app, paste0("#open_modal_", kind))
      drive_kind(app, id, kind, folds = kind == "grid")
      full_screen_round(app, id)
      # Closed while the map covers the window and holds the keyboard
      click_now(app, sprintf("#%s [data-k=full-screen]", id))
      wait_page(app, "document.documentElement.style.overflow === 'hidden'")
      expect_true(tab_held(app), info = id)
      click_now(app, "#close_modal")
      wait_page(app, sprintf("document.getElementById('%s') === null", id))
      wait_page(app, "document.documentElement.style.overflow === ''")
      page_settle(app)
      expect_false(tab_held(app), info = id)
    }
    expect_identical(page_console(app), character())
  })

  it("draws, answers and runs the verbs in a module added while the app runs, and lets go when it is removed", {
    app <- open_wrappers()
    for (kind in kinds) {
      module <- sprintf("run-%s-1", kind)
      click_now(app, paste0("#add_mod_", kind))
      wait_page(app, sprintf("document.getElementById('%s-dump') !== null", module))
      dump <- paste0(module, "-dump")
      drive_kind(app, paste0(module, "-map"), kind, output = dump, path = "d", folds = kind == "grid")
      click_now(app, "#remove_mod")
      wait_page(app, sprintf("document.getElementById('%s-map') === null", module))
    }
    expect_identical(page_console(app), character())
  })

  it("draws, answers and runs the verbs inside insertUI(), and removeUI() takes the map away", {
    app <- open_wrappers()
    for (kind in kinds) {
      id <- paste0("ins_", kind)
      click_now(app, paste0("#insert_", kind))
      drive_kind(app, id, kind, folds = kind == "grid")
      click_now(app, paste0("#remove_", kind))
      wait_page(app, sprintf("document.getElementById('%s') === null", id))
    }
    expect_identical(page_console(app), character())
  })

  it("applies a verb sent while conditionalPanel() is hidden, then draws, answers and runs the verbs", {
    app <- open_wrappers()
    for (kind in kinds) {
      dump_press(app, paste0("cond_", kind, "_select_c"))
    }
    click_now(app, "#show_cond")
    for (kind in kinds) {
      id <- paste0("cond_", kind)
      dump_wait(app, sprintf("d.%s.selected?.[0] === 'c'", id))
      drive_kind(app, id, kind, folds = kind == "grid")
    }
    expect_identical(page_console(app), character())
  })

  it("switches kinds inside renderUI(), and each new map draws, answers and runs the verbs", {
    app <- open_wrappers()
    wait_page(app, "document.querySelectorAll('#dyn_map [data-card]').length === 4")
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
      # The new map starts with nothing chosen, so no wait below can pass on what the map before it held.
      dump_wait(app, "d.dyn_map.selected.length === 0")
      drive_kind(app, "dyn_map", kind)
    }
    expect_identical(page_console(app), character())
  })

  it("keeps a static module and the modules of each kind nested in it apart, with hyphenated ids", {
    app <- open_wrappers()
    wait_page(app, "document.querySelectorAll('#wrap-mod-map [data-card]').length === 4")
    expect_identical(map_accent(app, "wrap-mod-map"), theme_a_accent)
    dump_press(app, "wrap-mod-select_a", "wrap-mod-dump")
    dump_wait(app, "d.selected[0] === 'a'", "wrap-mod-dump")
    dump_press(app, "wrap-mod-fold_check", "wrap-mod-dump")
    dump_wait(app, "d.state.folded.stages[0] === 'check'", "wrap-mod-dump")
    dump_press(app, "wrap-mod-unfold_check", "wrap-mod-dump")
    dump_wait(app, "d.state.folded.stages.length === 0", "wrap-mod-dump")
    for (kind in kinds) {
      module <- paste0("wrap-mod-inner-", kind)
      dump <- paste0(module, "-dump")
      drive_kind(app, paste0(module, "-map"), kind, output = dump, path = "d", folds = kind == "grid")
    }
    # The outer module's own map was not touched by what the nested ones did.
    expect_identical(unlist(dump_read(app, "wrap-mod-dump")$selected), "a")
    expect_identical(page_console(app), character())
  })
})
