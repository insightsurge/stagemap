skip_without_chrome()

# The recipes app in a real browser (inst/examples/recipes/; what the three browser files share is in
# helper-recipes.R): "do X, then Y at once". Each test changes something and fires an action without waiting for the
# server in between, then checks that the action used the change (tests.md). Each starts an app of its own, as does a
# test that stops the app or starts the script it copies.

# A fresh app for each test (recipes_fresh(), helper-recipes.R).
recipes_page <- recipes_fresh

faded_cards <- function(app) app$get_js("document.querySelectorAll('#map [data-card].v-sm-dim').length")

describe("a card picked while a title is typed", {
  it("keeps the typed title, though the pick draws the Inspector again at once", {
    app <- open_validation(recipes_page)
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    app$run_js(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then picked'; i.dispatchEvent(new Event('input', { bubbles: true })); const c = document.querySelector('#map [data-card=\\\"code_fn\\\"]'); c.focus(); c.dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }));"
    )
    app$wait_for_js("document.querySelector('#rc-inspector button[id^=rc_down_]') !== null")
    wait_page(app, "document.querySelector('#rc-copy-text').textContent.includes('Typed then picked')")
    expect_match(app$get_js("document.querySelector('#map').textContent"), "Typed then picked", fixed = TRUE)
  })
})

describe("the Checks tab", {
  it("sends one answer for three presses of Check, fills the tab, lights a result's card until Clear highlight, and stays on Checks when a card is picked after it", {
    app <- open_validation(recipes_page)
    # Three presses at once send nothing more while the first waits for its answer
    app$run_js("const b = document.querySelector('#rc-check'); b.click(); b.click(); b.click();")
    wait_page(
      app,
      "document.querySelector('#rc-checks .rc-results') !== null && !document.querySelector('#rc-check').hasAttribute('aria-busy')"
    )
    page_settle(app)
    expect_identical(app$get_js("document.querySelector('#rc-checks .rc-results').dataset.answered"), "1")
    # The tab is filled by Check, and a result lights its card until Clear highlight
    expect_true(shown_now(app, "#rc-checks"))
    expect_equal(faded_cards(app), 0L)
    tap(app, "#rc-checks button.rc-result[data-light=req_in]")
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-dim').length > 5")
    expect_identical(
      app$get_js(
        "document.querySelector('#rc-checks button.rc-result[data-light=req_in]').getAttribute('aria-pressed')"
      ),
      "true"
    )
    lit <- faded_cards(app)
    # A pointer on the data lights its own card, and leaves the result's lit when it goes.
    app$run_js("document.querySelector('#rc-data td[data-id=\\\"cards:code_fn\\\"]').focus()")
    wait_page(app, "!document.querySelector('#map [data-card=\\\"code_fn\\\"]').classList.contains('v-sm-dim')")
    app$run_js("document.activeElement.blur()")
    wait_page(app, "document.querySelector('#map [data-card=\\\"code_fn\\\"]').classList.contains('v-sm-dim')")
    expect_equal(faded_cards(app), lit)
    tap(app, "#rc-clear")
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-dim').length === 0")
    expect_identical(app$get_js("document.querySelectorAll('#rc-checks button[aria-pressed=true]').length"), 0L)
    # The sidebar's tab stays on Checks when a card is picked after a check
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    app$wait_for_js("document.querySelector('#rc-events .rc-log') !== null")
    page_settle(app)
    expect_true(shown_now(app, "#rc-checks"))
    expect_false(shown_now(app, "#rc-events"))
  })

  it("checks the map as just changed when a call is taken out and Check follows at once", {
    app <- open_validation(recipes_page)
    app$run_js(
      "document.querySelector('#rc-code button.rc-drop[data-drop=add_links]').click(); document.querySelector('#rc-check').click();"
    )
    wait_page(app, "document.querySelector('#rc-checks .rc-results[data-answered=\\\"1\\\"]') !== null")
    page_settle(app)
    expect_match(
      app$get_js("document.querySelector('#rc-checks').textContent"),
      "The map has no links, so there is nothing to check.",
      fixed = TRUE
    )
  })
})

describe("Copy with the new areas", {
  it("copies a title typed just before the click, with the code panel folded afterwards", {
    app <- open_validation(recipes_page)
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    app$run_js(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then copied'; i.dispatchEvent(new Event('input', { bubbles: true })); document.querySelector('#rc-copy').click();"
    )
    wait_page(app, "document.querySelector('#rc-copy-text').dataset.answered === '1'")
    expect_match(app$get_js("document.querySelector('#rc-copy-text').textContent"), "Typed then copied", fixed = TRUE)
    tap(app, "#rc-side-fold")
    expect_match(app$get_js("document.querySelector('#rc-copy-text').textContent"), "Typed then copied", fixed = TRUE)
  })
})

describe("the first view of a map on a phone", {
  it("shows a card when a recipe is chosen while the one before is still on its way", {
    app <- open_recipes(recipes_page, "overnight", width = 390, height = 844)
    page_settle(app)
    app$run_js(paste0(
      "(() => { const s = document.querySelector('#recipe').selectize; s.setValue('sample'); ",
      "setTimeout(() => s.setValue('logistics'), 20); })()"
    ))
    wait_page(app, sprintf("document.querySelector('#rc-code').textContent.includes('%s')", recipes_title("logistics")))
    as_stage_map(app)
    wait_page(app, card_in_view_js)
    succeed()
  })
})

describe("Reset this recipe", {
  it("asks about a title still waiting to be sent when it is pressed at once", {
    app <- open_on(recipes_page, "sample")
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
    page_settle(app)
    # Typed and Reset pressed in one go: the box holds focus, and nothing has waited for the server.
    app$run_js(
      "const box = document.querySelector('#rc-inspector input[type=text][id$=title]');
      box.focus();
      box.value = 'Typed at once';
      box.dispatchEvent(new Event('input', { bubbles: true }));
      document.querySelector('#rc_reset').click();"
    )
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    expect_match(app$get_js(shown_title_js), "Typed at once", fixed = TRUE)
  })
})

# The text the module button's source holds once the server has answered the page's click number `n`.
module_after <- function(app, n) {
  wait_page(app, sprintf("document.querySelector('#rc-module-text').dataset.answered === '%d'", n))
  app$get_js("document.querySelector('#rc-module-text').textContent")
}

# Runs the copied script as pasted, in a Chrome of its own, and waits for its map's cards.
run_copied <- function(script, env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  writeLines(script, file.path(dir, "app.R"), useBytes = TRUE)
  app <- app_driver(dir, env = env, width = 1440, height = 900)
  app$wait_for_js("document.querySelectorAll('#first-map [data-card]').length > 0")
  app
}

describe("Copy Shiny module", {
  it("copies a title typed just before the click", {
    app <- open_recipes(recipes_page)
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
    page_settle(app)
    app$run_js(
      "const box = document.querySelector('#rc-inspector input[type=text][id$=title]');
      box.focus();
      box.value = 'Typed then copied';
      box.dispatchEvent(new Event('input', { bubbles: true }));
      document.querySelector('#rc-copy-module').click();"
    )
    copied <- module_after(app, 1L)
    expect_match(copied, "title = \"Typed then copied\"", fixed = TRUE)
    expect_match(copied, "my_map_module_server <- function", fixed = TRUE)
  })

  for (recipe in c("overnight", "validation")) {
    it(sprintf("gives a script that runs and draws the %s recipe's map, picked cards and all", recipe), {
      app <- open_on(recipes_page, recipe)
      click_now(app, "#rc-copy-module")
      copied <- module_after(app, 1L)
      cards <- app$get_js("document.querySelectorAll('#map [data-card]').length")
      app$stop()
      ran <- run_copied(copied)
      expect_identical(ran$get_js("document.querySelectorAll('#first-map [data-card]').length"), cards)
      first <- ran$get_js("document.querySelector('#first-map [data-card]').dataset.card")
      tap(ran, "#first-map [data-card]")
      wait_page(ran, sprintf("document.querySelector('#picked').textContent.includes('%s')", first))
      succeed()
    })
  }
})

describe("a kind chosen while a title is typed", {
  it("keeps the typed title and draws the map and its code as the new kind", {
    app <- open_recipes(recipes_page, "qc")
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    # The title and the kind in one go: the page sends the waiting title before the kind.
    app$run_js(paste(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then relay';",
      "i.dispatchEvent(new Event('input', { bubbles: true }));",
      "document.querySelector('button.rc-kind[data-kind=\"relay\"]').click();"
    ))
    wait_page(
      app,
      "document.querySelector('button.rc-kind[data-kind=\"relay\"]')?.getAttribute('aria-pressed') === 'true'"
    )
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.startsWith('relay_map(')")
    code <- app$get_js("document.querySelector('#rc-code pre').textContent")
    expect_match(code, "Typed then relay", fixed = TRUE)
    expect_false(app$get_js("document.querySelector('#rc-map .shiny-output-error') !== null"))
  })
})

describe("a look and a verb chosen while a title is typed", {
  type_title <- function(app, title) {
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    sprintf(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = '%s'; i.dispatchEvent(new Event('input', { bubbles: true }));",
      title
    )
  }

  it("keeps the typed title with the look, and with the verb", {
    app <- open_recipes(recipes_page, "qc")
    app$run_js(paste(
      type_title(app, "Typed then violet"),
      "document.querySelector('button.rc-look[data-look=\"violet\"]').click();"
    ))
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.includes('map_theme')")
    expect_match(app$get_js("document.querySelector('#rc-code pre').textContent"), "Typed then violet", fixed = TRUE)
    tap(app, "#rc-sidebar-open")
    tap(app, "button[data-side=\"verbs\"]")
    # The title's control is still open from the edit above: type into it again, without a new drawing.
    app$run_js(paste(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then hidden';",
      "i.dispatchEvent(new Event('input', { bubbles: true }));",
      "document.querySelector('button.rc-verb[data-verb=\"hide\"]').click();"
    ))
    wait_page(app, "document.querySelector('.rc-verb-ran')?.textContent.includes('sm_hide')")
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.includes('Typed then hidden')")
  })
})

describe("the Theme panel", {
  it("copies a colour typed in the panel just before Copy, and a look redraws the panel", {
    app <- open_recipes(recipes_page, "qc")
    tap(app, "#rc-theme-btn")
    wait_page(app, "document.querySelector('#rc-theme-panel input.rc-th-hex[data-part=accent]') !== null")
    # The colour and Copy in one go: the box is left (change) before the copy is asked for.
    app$run_js(paste(
      "const h = document.querySelector('#rc-theme-panel input.rc-th-hex[data-part=accent]'); h.focus();",
      "h.value = '#1d4ed8'; h.dispatchEvent(new Event('change', { bubbles: true }));",
      "document.querySelector('#rc-copy').click();"
    ))
    wait_page(app, "document.querySelector('#rc-copy-text').dataset.answered === '1'")
    expect_match(
      app$get_js("document.querySelector('#rc-copy-text').textContent"),
      'theme = map_theme(accent = "#1d4ed8")',
      fixed = TRUE
    )
    tap(app, "#rc-theme-panel button.rc-look[data-look=\"serif\"]")
    wait_page(
      app,
      paste0(
        "document.querySelector('#rc-theme-panel input.rc-th-hex[data-part=accent]')?.value === '#9a3412'"
      )
    )
    succeed()
  })
})
