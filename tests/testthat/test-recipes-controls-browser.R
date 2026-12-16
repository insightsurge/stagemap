skip_without_chrome()

# The recipes app in a real browser (inst/examples/recipes/; what the three browser files share is in
# helper-recipes.R): its controls. The Events and Checks sidebar, the keyboard and focus, the map's Full screen, the
# theme buttons, Reset, the recipe picker, the kinds a recipe offers with Compare, and the Theme panel.

# One app for the tests of this file, opened afresh for each (shared_app(), helper-shiny.R).
recipes_page <- shared_app(recipes_start, env = environment())

pick_card <- function(app, id) tap(app, sprintf("#map [data-card=\\\"%s\\\"]", id))
log_entries <- function(app) {
  app$get_js("[...document.querySelectorAll('#rc-events .rc-log li')].map((li) => li.textContent)")
}

describe("Events after another recipe is chosen", {
  it("logs the first filter, once, and opens the sidebar with it", {
    app <- open_validation(recipes_page)
    app$set_inputs(recipe = "overnight", wait_ = FALSE)
    app$wait_for_js(
      "document.querySelector('#rc-about').textContent.includes('night') && document.querySelector('#map .v-sm-legbtn[data-group=statuses]') !== null"
    )
    page_settle(app)
    tap(app, "#map .v-sm-legbtn[data-group=statuses]")
    wait_page(app, "document.querySelector('#rc-events .rc-log') !== null")
    page_settle(app)
    expect_length(log_entries(app), 1L)
    expect_true(shown_now(app, "#rc-events"))
  })

  it("opens with the first event, stays closed once the reader closes it, and holds no entry, no filter and no empty pick after another recipe is chosen", {
    app <- open_validation(recipes_page)
    pick_card(app, "code_fn")
    wait_page(app, "document.querySelector('#rc-events .rc-log') !== null")
    expect_true(shown_now(app, "#rc-events"))
    log <- app$get_js("document.querySelector('#rc-events').textContent")
    expect_match(log, "input$map_pick", fixed = TRUE)
    expect_match(log, "sm_select(\"code_fn\")", fixed = TRUE)
    tap(app, "#rc-sidebar-fold")
    expect_identical(focused_on(app), "rc-sidebar-open")
    tap(app, "#map .v-sm-legbtn[data-group=statuses][data-id=done]")
    app$wait_for_js("document.querySelector('#rc-events').textContent.includes('sm_focus')")
    expect_false(shown_now(app, "#rc-sidebar-body"))
    tap(app, "#rc-sidebar-open")
    expect_true(shown_now(app, "#rc-events .rc-log"))
    # Another recipe is chosen, after a pick and a filter: nothing is filtered, and the log holds nothing
    app$set_inputs(recipe = "overnight", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.includes('night')")
    page_settle(app)
    Sys.sleep(0.5) # nothing announces that no entry is coming
    expect_equal(app$get_js("document.querySelectorAll('#map .v-sm-legbtn[aria-pressed=true]').length"), 0L)
    expect_false(any(grepl("map_state", unlist(log_entries(app)))))
    expect_length(log_entries(app), 0L)
  })
})

describe("the Checks tab", {
  it("traces a card from its details in the Inspector, lights the path and lists it, and takes the details away when the card is let go", {
    app <- open_validation(recipes_page)
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector button[id^=rc_down_]') !== null")
    expect_match(app$get_js("document.querySelector('#rc-inspector').textContent"), "A card of the map", fixed = TRUE)
    page_settle(app)
    click_now(app, "#rc-inspector button[id^=rc_down_]")
    wait_page(app, "document.querySelector('#rc-checks').textContent.includes('Downstream of')")
    expect_true(shown_now(app, "#rc-checks button.rc-result"))
    # The button is busy until the answer to its own click: the stamp carries the click's number.
    trace <- "#rc-inspector button[id^=rc_down_]"
    for (click in 2:3) {
      page_settle(app)
      click_now(app, trace)
      wait_page(
        app,
        sprintf(
          "document.querySelector('#rc-checks .rc-results[data-answered$=\\\"-downstream-%d\\\"]') !== null",
          click
        )
      )
      expect_false(app$get_js(sprintf("document.querySelector('%s').hasAttribute('aria-busy')", trace)), info = click)
    }
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-dim').length > 0")
    # A card the reader lets go of leaves the Inspector, with its trace buttons
    page_settle(app)
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    wait_page(app, "document.querySelector('#rc-inspector button[id^=rc_down_]') === null")
  })
})

describe("focus that can be seen", {
  it("tells a focused pressed result and tab from pressed ones under forced colours", {
    app <- open_validation(recipes_page)
    tap(app, "#rc-check")
    wait_page(app, "document.querySelector('#rc-checks button.rc-result') !== null")
    tap(app, "#rc-checks button.rc-result")
    app$get_chromote_session()$Emulation$setEmulatedMedia(
      features = list(list(name = "forced-colors", value = "active"))
    )
    for (selector in c("#rc-checks button.rc-result[aria-pressed=true]", "#rc-sidebar button[data-side=checks]")) {
      ring <- sprintf(
        "(() => { const s = getComputedStyle(document.querySelector('%s')); return [s.outlineStyle, s.outlineWidth, s.outlineOffset].join(' '); })()",
        selector
      )
      app$run_js("document.activeElement.blur()")
      resting <- app$get_js(ring)
      app$run_js(sprintf("document.querySelector('%s').focus({ focusVisible: true })", selector))
      expect_false(identical(app$get_js(ring), resting), info = selector)
    }
  })
})

describe("the tip above the map, and another recipe's code", {
  it("speaks of stage names only where they are buttons, and starts the code of another recipe at its beginning", {
    app <- open_on(recipes_page, "lineage")
    expect_identical(app$get_js("document.querySelector('#rc-mapblock .rc-tip').textContent.trim()"), "Click a card.")
    app$set_inputs(recipe = "overnight", wait_ = FALSE)
    wait_page(
      app,
      "document.querySelector('#rc-mapblock .rc-tip').textContent.trim() === 'Click a card or a stage name.'"
    )
    # The code panel scrolled, and then another recipe
    page_settle(app)
    app$run_js(
      "const p = document.querySelector('#rc-code pre'); p.scrollTop = 200; p.dispatchEvent(new Event('scroll'))"
    )
    app$set_inputs(recipe = "scheduler", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-code').textContent.toLowerCase().includes('schedul')")
    page_settle(app)
    expect_equal(app$get_js("document.querySelector('#rc-code pre').scrollTop"), 0)
  })
})

describe("the first map of the validation recipe", {
  it("gives the Check button a ring outside its colour, keeps focus in the Data panel on Escape, takes the keyboard to Check's results, says the legend is above the cards, draws the picker's group headings dark and opens the folded Data panel on a table clicked in the code", {
    app <- open_validation(recipes_page)
    # The Check button's ring is drawn outside its own colour
    app$run_js("document.querySelector('#rc-check').focus({ focusVisible: true })")
    expect_gt(
      as.numeric(app$get_js("parseFloat(getComputedStyle(document.querySelector('#rc-check')).outlineOffset)")),
      0
    )
    # Focus stays in the Data panel on Escape
    app$run_js("document.querySelector('#rc-data td[data-id]').focus()")
    press_key(app, "Escape")
    page_settle(app)
    expect_true(app$get_js("document.querySelector('#rc-data').contains(document.activeElement)"))
    # The keyboard is taken to the results of Check
    app$run_js("document.querySelector('#rc-check').focus()")
    press_key(app, "Enter")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    # The legend's note in the Inspector says the legend is above the cards
    tap(app, "#rc-code button.rc-add[data-add=\"1:legend\"]")
    app$wait_for_js("document.querySelector('#rc-inspector .rc-inspector-effect') !== null")
    expect_match(
      app$get_js("document.querySelector('#rc-inspector .rc-inspector-effect').textContent"),
      "above",
      fixed = TRUE
    )
    # The recipe picker draws its group headings dark
    app$run_js(
      "window.__theme = document.documentElement.getAttribute('data-bs-theme'); document.documentElement.setAttribute('data-bs-theme', 'dark'); document.querySelector('#recipe').selectize.open()"
    )
    page_settle(app)
    light <- app$get_js(
      "(() => { const c = getComputedStyle(document.querySelector('#rc-picker .optgroup-header')).backgroundColor.match(/[0-9.]+/g).map(Number); return c.length > 3 && c[3] === 0 ? 0 : (c[0] + c[1] + c[2]) / 3; })()"
    )
    expect_lt(light, 100)
    # The page's own theme comes back before the checks that follow
    app$run_js(
      "document.querySelector('#recipe').selectize.close(); document.querySelector('#recipe').selectize.blur(); window.__theme === null ? document.documentElement.removeAttribute('data-bs-theme') : document.documentElement.setAttribute('data-bs-theme', window.__theme)"
    )
    # A table clicked in the code opens the folded Data panel on it
    tap(app, "#rc-bottom-fold")
    tap(app, "#rc-code button.rc-key.rc-tbl[data-key=\"1:stages\"]")
    wait_page(app, "document.querySelector('#rc-data table[data-table=stages]') !== null")
    expect_true(shown_now(app, "#rc-data table[data-table=stages]"))
  })
})

describe("the keyboard", {
  it("keeps focus on a card picked with Enter, goes to its trace buttons on T and back on Escape", {
    app <- open_validation(recipes_page)
    app$run_js("document.querySelector('#map [data-card=\"code_fn\"]').focus()")
    press_key(app, "Enter")
    wait_page(app, "document.querySelector('#rc-inspector button[data-of=code_fn]') !== null")
    page_settle(app)
    expect_identical(app$get_js("document.activeElement.dataset.card"), "code_fn")
    press_key(app, "t")
    wait_page(app, "document.activeElement.id.startsWith('rc_up_')")
    press_key(app, "Escape")
    wait_page(app, "document.activeElement.dataset.card === 'code_fn'")
    # From the results of a trace, Escape comes back too.
    press_key(app, "t")
    wait_page(app, "document.activeElement.id.startsWith('rc_up_')")
    app$run_js("document.activeElement.click()")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    press_key(app, "Escape")
    wait_page(app, "document.activeElement.dataset.card === 'code_fn'")
    # With the panel hidden and the Inspector folded, T opens them.
    app$run_js(
      "document.querySelector('#rc-sec-inspector .rc-sechead').click(); document.querySelector('#rc-side-fold').click()"
    )
    app$run_js("document.querySelector('#map [data-card=\"code_fn\"]').focus()")
    press_key(app, "t")
    wait_page(
      app,
      "document.activeElement.id.startsWith('rc_up_') && document.activeElement.getClientRects().length > 0"
    )
    succeed()
  })
})

describe("the map's Full screen button", {
  it("covers the window at 1440 and at 390 wide with an opaque map, light and dark, and gives the page back", {
    # Given a map with the button, which no recipe writes
    app <- open_recipes(recipes_page, width = 1440, height = 900)
    click_now(app, "#rc-code button.rc-add[data-add=\"1:full_screen\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=checkbox][id$=full_screen]') !== null")
    click_now(app, "#rc-inspector input[type=checkbox][id$=full_screen]")
    app$wait_for_js("document.querySelector('#map [data-k=full-screen]') !== null")
    for (size in list(c(1440, 900), c(390, 844))) {
      app$set_window_size(size[[1L]], size[[2L]])
      page_settle(app)
      ground <- "getComputedStyle(document.querySelector('#map [data-stagemap-visual]')).backgroundColor"
      expect_equal(app$get_js(ground), "rgba(0, 0, 0, 0)")
      for (theme in c("light", "dark")) {
        app$run_js(sprintf("document.documentElement.setAttribute('data-bs-theme', '%s')", theme))
        wait_page(
          app,
          sprintf("document.querySelector('#map [data-stagemap-mode]').dataset.stagemapMode === '%s'", theme)
        )
        # When the map is put over the window
        click_now(app, "#map [data-k=full-screen]")
        wait_page(app, "document.querySelector('#map .v-sm-full') !== null")
        # Then it fills the window and nothing of the app shows through it
        full <- page_json(
          app,
          "(() => {
          const map = document.querySelector('#map .v-sm-full');
          const box = map.getBoundingClientRect();
          const colour = getComputedStyle(map).backgroundColor.match(/[0-9.]+/g).map(Number);
          return JSON.stringify({
            width: box.width - innerWidth,
            height: box.height - innerHeight,
            alpha: colour.length > 3 ? colour[3] : 1,
            light: (colour[0] + colour[1] + colour[2]) / 3 > 128,
            corners: [[5, 5], [innerWidth - 20, 5], [5, innerHeight - 20], [innerWidth - 20, innerHeight - 20]]
              .every(([x, y]) => map.contains(document.elementFromPoint(x, y)))
          });
        })()"
        )
        expect_equal(full$width, 0)
        expect_equal(full$height, 0)
        expect_equal(full$alpha, 1)
        expect_identical(full$light, theme == "light")
        expect_true(full$corners)
        # And leaving it puts the map back on the page
        click_now(app, "#map [data-k=full-screen]")
        wait_page(app, "document.querySelector('#map .v-sm-full') === null")
        expect_equal(app$get_js(ground), "rgba(0, 0, 0, 0)")
      }
    }
  })
})

# The elements outside the map that are drawn on a light ground, by name. Check is left out: it is filled with the
# accent, which is light in dark.
light_grounds_js <- "[...document.querySelectorAll('body *')].filter((node) => {
  if (node.closest('#map, #rc-check') || !node.getClientRects().length) return false;
  const colour = getComputedStyle(node).backgroundColor.match(/[0-9.]+/g).map(Number);
  return (colour.length < 4 || colour[3] > 0.5) && (colour[0] + colour[1] + colour[2]) / 3 > 170 &&
    node.getBoundingClientRect().width > 6;
}).map((node) => node.tagName + '#' + node.id + '.' + node.className).join(' ')"

# The theme the page asks for, the pressed button, the map's mode and whether the page's ground is dark.
theme_js <- "JSON.stringify({
  asked: document.documentElement.getAttribute('data-bs-theme'),
  pressed: [...document.querySelectorAll('button[data-scheme][aria-pressed=true]')].map((b) => b.dataset.scheme),
  map: document.querySelector('#map [data-stagemap-mode]').dataset.stagemapMode,
  dark: getComputedStyle(document.body).backgroundColor.match(/[0-9]+/g).slice(0, 3).reduce((a, b) => a + +b, 0) < 200
})"

expect_theme <- function(app, pressed, shown) {
  wait_page(app, sprintf("document.querySelector('#map [data-stagemap-mode]').dataset.stagemapMode === '%s'", shown))
  seen <- page_json(app, theme_js)
  expect_identical(seen$asked, shown)
  expect_identical(unlist(seen$pressed), pressed)
  expect_identical(seen$map, shown)
  expect_identical(seen$dark, shown == "dark")
}

describe("the theme buttons in the bar", {
  it("start on System and follow the system's setting as it changes, and turn every panel and the map dark, keeping them so through another recipe", {
    app <- open_recipes(recipes_page)
    system_is <- function(value) {
      app$get_chromote_session()$Emulation$setEmulatedMedia(
        features = list(list(name = "prefers-color-scheme", value = value))
      )
    }
    system_is("dark")
    expect_theme(app, "system", "dark")
    system_is("light")
    expect_theme(app, "system", "light")
    # A choice of the reader's holds whatever the system says
    click_now(app, "button[data-scheme=dark]")
    expect_theme(app, "dark", "dark")
    system_is("dark")
    click_now(app, "button[data-scheme=light]")
    expect_theme(app, "light", "light")
    click_now(app, "button[data-scheme=system]")
    expect_theme(app, "system", "dark")
    # Every panel and the map are dark, and stay so through another recipe
    click_now(app, "button[data-scheme=dark]")
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    click_now(app, "#rc-check")
    app$wait_for_js("document.querySelector('#rc-checks .rc-results') !== null")
    page_settle(app)
    expect_identical(app$get_js(light_grounds_js), "")
    app$set_inputs(recipe = "lineage", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.length > 0")
    page_settle(app)
    expect_theme(app, "dark", "dark")
    expect_identical(app$get_js(light_grounds_js), "")
  })
})

# Whether the page would ask before it is left.
leaving_js <- "(() => { const e = new Event('beforeunload', { cancelable: true }); window.dispatchEvent(e); return e.defaultPrevented; })()"

# The sample recipe with a new title typed and drawn.
open_edited <- function(title, env = parent.frame()) {
  app <- open_on(recipes_page, "sample", env = env)
  click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
  app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
  app$run_js(sprintf(
    "$('#rc-inspector input[type=text][id$=title]').val('%s').trigger('input').trigger('change')",
    title
  ))
  wait_page(app, sprintf("%s.includes('%s')", shown_title_js, title))
  app
}

describe("Reset this recipe", {
  it("asks about an edit with focus on keeping it, takes Escape as no, and resets on yes", {
    app <- open_edited("Edited title")
    wait_page(app, leaving_js)
    click_now(app, "#rc_reset")
    wait_page(app, "document.activeElement?.id === 'rc_no'")
    app$run_js(
      "document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true, cancelable: true }))"
    )
    wait_page(app, "document.querySelector('#rc_no') === null && document.activeElement?.id === 'rc_reset'")
    expect_match(app$get_js(shown_title_js), "Edited title", fixed = TRUE)
    click_now(app, "#rc_reset")
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    click_now(app, "#rc_yes")
    wait_page(app, sprintf("!%s.includes('Edited title')", shown_title_js))
    wait_page(app, sprintf("!(%s)", leaving_js))
    expect_match(app$get_js(shown_title_js), recipes_title("sample"), fixed = TRUE)
    expect_identical(app$get_js("document.activeElement?.id"), "rc_reset")
  })
})

describe("the first map of the sample recipe", {
  it("fits the map's box, offers no way to add data, and wraps every chip into view at 1440 and 1024", {
    app <- open_on(recipes_page, "sample")
    # The first map at 1440 fits the map's box
    expect_equal(
      app$get_js(
        "[...document.querySelectorAll('#map *')].filter((e) => e.scrollWidth > e.clientWidth + 1 && ['auto', 'scroll'].includes(getComputedStyle(e).overflowX)).map((e) => e.className.baseVal ?? e.className).length + (document.querySelector('#map').scrollWidth > document.querySelector('#map').clientWidth + 1 ? 1 : 0)"
      ),
      0L
    )
    # The app offers no data entry, only the recipes' tables
    expect_identical(
      app$get_js(
        "[...document.querySelectorAll('button, input[type=file], textarea')].filter((c) => /add data|upload|paste|empty tables/i.test(c.textContent + c.type)).length"
      ),
      0L
    )
    expect_true(app$get_js("document.querySelector('#rc-data table[data-table=cards]') !== null"))
    expect_gt(app$get_js("document.querySelector('#rc-data').getBoundingClientRect().height"), 100)
    expect_false(app$get_js(leaving_js))
    # The chips of the code wrap, so every one is in view
    for (width in c(1440, 1024)) {
      app$set_window_size(width, 800)
      page_settle(app)
      expect_equal(
        app$get_js(
          "(() => { const pre = document.querySelector('#rc-code pre').getBoundingClientRect(); return [...document.querySelectorAll('#rc-code button.rc-add')].filter((b) => { const r = b.getBoundingClientRect(); return r.right > pre.right + 1 || r.left < pre.left - 1; }).length; })()"
        ),
        0L,
        info = width
      )
    }
  })
})

# The points of the open picker's list, as far as the window shows it, where something else is on top of it.
covered_js <- "(() => {
  const list = document.querySelector('#rc-picker .selectize-dropdown');
  const box = list.getBoundingClientRect();
  const bottom = Math.min(box.bottom, innerHeight) - 3;
  const out = [];
  for (let y = box.top + 3; y < bottom; y += 12) {
    for (const x of [box.left + 3, box.left + box.width / 2, box.right - 3]) {
      const hit = document.elementFromPoint(x, y);
      if (!list.contains(hit)) out.push(Math.round(x) + ',' + Math.round(y) + ' ' + hit?.className);
    }
  }
  return JSON.stringify({ height: bottom - box.top, covered: out.slice(0, 3).join('; ') });
})()"

# Chooses the recipe, opens the picker's list over its drawn map and expects nothing on top of the list.
expect_list_on_top <- function(app, recipe) {
  app$run_js(sprintf("document.querySelector('#recipe').selectize.setValue('%s')", recipe))
  app$wait_for_js(sprintf("document.querySelector('#recipe').value === '%s'", recipe))
  page_settle(app)
  app$run_js("document.querySelector('#recipe').selectize.open()")
  wait_page(app, "document.querySelector('#rc-picker .selectize-dropdown').getClientRects().length > 0")
  seen <- page_json(app, covered_js)
  expect_gt(seen$height, 100)
  expect_identical(seen$covered, "", info = recipe)
  app$run_js("document.querySelector('#recipe').selectize.close(); document.querySelector('#recipe').selectize.blur()")
}

describe("the recipe picker's list", {
  it("opens over the map of every recipe, and over grid and dates maps in dark and on a phone's pinned map", {
    app <- open_recipes(recipes_page)
    for (recipe in app$get_js("Object.keys(document.querySelector('#recipe').selectize.options).join()") |>
      strsplit(",") |>
      unlist()) {
      expect_list_on_top(app, recipe)
    }
    click_now(app, "button[data-scheme=dark]")
    for (size in list(c(1440, 900), c(390, 844))) {
      app$set_window_size(size[[1L]], size[[2L]])
      page_settle(app)
      for (recipe in c("startup", "validation", "scheduler")) {
        expect_list_on_top(app, recipe)
      }
    }
  })
})

describe("the kinds a recipe is not written for, and the kind beside the map", {
  it("says why a dimmed kind is not drawn, and draws the kind chosen beside the map at once", {
    app <- open_recipes(recipes_page, "qc")
    # A dimmed kind keeps the map as it is and says why, in words a screen reader reads too.
    tap(app, "button.rc-kind[data-kind=\"dates\"]")
    wait_page(app, "document.querySelector('.rc-kind-note')?.textContent.includes('not offered')")
    expect_true(app$get_js("document.querySelector('#rc-code pre').textContent.startsWith('stage_map(')"))
    # Compare in a recipe of three kinds: the map beside starts on the stage map, with lanes, then shows the relay
    # chosen, which has none.
    app$set_inputs(recipe = "startup", wait_ = FALSE)
    wait_page(
      app,
      "document.querySelector('button.rc-kind[data-kind=\"dates\"]')?.getAttribute('aria-pressed') === 'true'"
    )
    tap(app, "button.rc-compare")
    wait_page(
      app,
      paste0(
        "document.querySelector('button.rc-beside[data-beside=\"stage\"]')?.getAttribute('aria-pressed') === 'true' && ",
        "document.querySelectorAll('#rc-map2 .v-sm-lane').length > 0"
      )
    )
    app$run_js("document.querySelector('button.rc-beside[data-beside=\"relay\"]').click();")
    wait_page(
      app,
      paste0(
        "document.querySelectorAll('#rc-map2 [data-card]').length > 0 && ",
        "document.querySelectorAll('#rc-map2 .v-sm-lane').length === 0"
      )
    )
    expect_identical(
      app$get_js("document.querySelector('button.rc-beside[data-beside=\"relay\"]').getAttribute('aria-pressed')"),
      "true"
    )
  })
})

describe("the map's head and the Theme panel of one recipe", {
  it("keeps the chosen recipe on one line, opens the Theme panel beside the map, draws a second kind only while Compare is pressed, keeps focus on Compare and on a verb, and covers the window with both maps", {
    app <- open_recipes(recipes_page, "qc")
    # The recipe picker keeps the chosen recipe, its title and kinds, on one line
    lines <- app$get_js(paste0(
      "(() => { const i = document.querySelector('#rc-picker .selectize-input > .item'); ",
      "return Math.round(i.getBoundingClientRect().height / parseFloat(getComputedStyle(i).lineHeight)); })()"
    ))
    expect_identical(lines, 1L)
    # The Theme panel opens beside the map without covering it, and closes with Escape back to its button
    before <- app$get_js("document.querySelector('#rc-map').getBoundingClientRect().width")
    tap(app, "#rc-theme-btn")
    wait_page(app, "!document.querySelector('#rc-theme-panel').hidden")
    seen <- page_json(
      app,
      paste0(
        "JSON.stringify((() => { const p = document.querySelector('#rc-theme-panel').getBoundingClientRect(); ",
        "const m = document.querySelector('#rc-map').getBoundingClientRect(); ",
        "return { apart: m.right <= p.left + 1, width: m.width }; })())"
      )
    )
    expect_true(seen$apart)
    expect_lt(seen$width, before)
    expect_identical(app$get_js("document.querySelector('#rc-theme-btn').getAttribute('aria-expanded')"), "true")
    app$run_js(paste0(
      "document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));"
    ))
    wait_page(app, "document.querySelector('#rc-theme-panel').hidden")
    wait_page(app, "document.activeElement?.id === 'rc-theme-btn'")
    # A second kind is drawn beside the map while Compare is pressed, and only then
    expect_identical(app$get_js("getComputedStyle(document.querySelector('#rc-map2')).display"), "none")
    tap(app, "button.rc-compare")
    wait_page(app, "document.querySelectorAll('#rc-map2 [data-card]').length > 0")
    expect_identical(app$get_js("getComputedStyle(document.querySelector('#rc-map2')).display"), "block")
    tap(app, "button.rc-compare")
    wait_page(app, "getComputedStyle(document.querySelector('#rc-map2')).display === 'none'")
    # Focus stays on Compare and on a verb after their own row is drawn again
    app$run_js("const b = document.querySelector('button.rc-compare'); b.focus(); b.click();")
    wait_page(app, "document.querySelector('button.rc-compare')?.getAttribute('aria-pressed') === 'true'")
    wait_page(app, "document.activeElement?.matches('button.rc-compare')")
    tap(app, "#rc-sidebar-open")
    tap(app, "button[data-side=\"verbs\"]")
    app$run_js("const v = document.querySelector('button.rc-verb[data-verb=\"select\"]'); v.focus(); v.click();")
    wait_page(app, "document.querySelector('.rc-verb-ran') !== null")
    wait_page(app, "document.activeElement?.dataset.verb === 'select'")
    # The map covers the window with both maps while Compare is on, and Escape brings the page back: Compare is
    # pressed here if the steps above did not leave it so
    compare_pressed <- "document.querySelector('button.rc-compare')?.getAttribute('aria-pressed') === 'true'"
    if (!isTRUE(app$get_js(compare_pressed))) {
      tap(app, "button.rc-compare")
    }
    wait_page(app, compare_pressed)
    wait_page(app, "document.querySelectorAll('#rc-map2 [data-card]').length > 0")
    tap(app, "#rc-full")
    wait_page(app, "document.querySelector('#rc-mapblock').classList.contains('rc-full')")
    box <- page_json(
      app,
      paste0(
        "JSON.stringify((() => { const r = document.querySelector('#rc-mapblock').getBoundingClientRect(); ",
        "return { w: r.width, h: r.height, two: getComputedStyle(document.querySelector('#rc-map2')).display }; })())"
      )
    )
    expect_gte(box$w, 1439)
    expect_gte(box$h, 899)
    expect_identical(box$two, "block")
    expect_identical(app$get_js("document.querySelector('#rc-full').getAttribute('aria-pressed')"), "true")
    app$run_js("document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));")
    wait_page(app, "!document.querySelector('#rc-mapblock').classList.contains('rc-full')")
    expect_identical(app$get_js("document.querySelector('#rc-full').getAttribute('aria-pressed')"), "false")
  })
})
