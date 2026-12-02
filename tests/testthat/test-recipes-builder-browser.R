skip_without_chrome()

# The recipe builder of the recipes app in a real browser: rows from a paste, a file and the form, a row removed, the
# mistakes in the data, Copy right after an addition, a recipe left and come back to, and the controls' names.

builder_app_dir <- system.file("examples", "recipes", package = "stagemap")

# The app, its first map drawn, with the data entry open.
open_builder <- function(env = parent.frame(), width = 1440, height = 900) {
  wrapper <- withr::local_tempdir(.local_envir = env)
  writeLines(
    c("library(stagemap)", sprintf("shiny::shinyAppDir(%s)", deparse(normalizePath(builder_app_dir)))),
    file.path(wrapper, "app.R")
  )
  app <- app_driver(wrapper, env = env, width = width, height = height)
  app$wait_for_js("document.querySelectorAll('#map [data-card]').length === 5")
  press_button(app, "#rc-entry-open")
  app$wait_for_js("document.querySelector('#rc_remove_row') !== null")
  page_settle(app)
  app
}

press_button <- function(app, selector) {
  app$run_js(sprintf("(() => { const b = document.querySelector('%s'); b.focus(); b.click(); })()", selector))
}

# Types `text` into the paste box, as a paste does.
paste_text <- function(app, text) {
  app$run_js(sprintf(
    "(() => { const box = document.querySelector('#rc_paste'); box.focus(); box.value = %s; box.dispatchEvent(new Event('input', { bubbles: true })); })()",
    jsonlite::toJSON(text, auto_unbox = TRUE)
  ))
}

choose <- function(app, selector, value) {
  app$run_js(sprintf(
    "(() => { const s = document.querySelector('%s'); s.value = '%s'; s.dispatchEvent(new Event('change', { bubbles: true })); })()",
    selector,
    value
  ))
}

cards_drawn <- function(app) app$get_js("document.querySelectorAll('#map [data-card]').length")

new_card <- "id,label,stage,lane\nextra,Pasted card,Collect,Clinic"

describe("the data entry of the recipes app", {
  it("adds pasted rows: the map, the table and the code gain them", {
    app <- open_builder()
    paste_text(app, new_card)
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 6")
    wait_page(app, "document.querySelector('#rc-data').textContent.includes('Pasted card')")
    wait_page(app, "document.querySelector('#rc-copy-text').textContent.includes('Pasted card')")
    wait_page(app, "document.querySelector('#rc_paste').value === ''")
    expect_match(app$get_js("document.querySelector('#rc_notice, #rc-entry').textContent"), "kept while the app runs")
  })

  it("copies a pasted row when Add rows and Copy are pressed at once", {
    app <- open_builder()
    app$run_js(sprintf(
      "(() => { const box = document.querySelector('#rc_paste'); box.focus(); box.value = %s; box.dispatchEvent(new Event('input', { bubbles: true })); document.querySelector('#rc_add_rows').click(); document.querySelector('#rc-copy').click(); })()",
      jsonlite::toJSON(new_card, auto_unbox = TRUE)
    ))
    wait_page(app, "document.querySelector('#rc-copy-text').dataset.answered === '1'")
    expect_match(app$get_js("document.querySelector('#rc-copy-text').textContent"), "Pasted card", fixed = TRUE)
  })

  it("reads an uploaded CSV file and replaces a table with it", {
    app <- open_builder()
    path <- withr::local_tempfile(fileext = ".csv")
    writeLines("id,label,stage,lane\nfile,From a file,One,Only", path)
    press_button(app, "input[name=rc_way][value=upload]")
    app$upload_file(rc_file = path, wait_ = FALSE)
    wait_page(app, "document.querySelector('#rc-entry .progress-bar')?.textContent.includes('complete')")
    press_button(app, "#rc_replace")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 1")
    expect_match(app$get_js("document.querySelector('#map').textContent"), "From a file", fixed = TRUE)
  })

  it("adds one row from the form and removes a row", {
    app <- open_builder()
    press_button(app, "input[name=rc_way][value=row]")
    app$wait_for_js("document.querySelector('#rc_row_form input') !== null")
    page_settle(app)
    app$run_js(
      "(() => { const values = { id: 'hand', label: 'By hand', stage: 'Collect', lane: 'Clinic' }; for (const group of document.querySelectorAll('#rc_row_form .form-group')) { const name = group.querySelector('label').textContent.replace(' (needed)', ''); const box = group.querySelector('input'); if (box && values[name]) { box.value = values[name]; box.dispatchEvent(new Event('input', { bubbles: true })); } } document.querySelector('#rc_add_row').click(); })()"
    )
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 6")
    wait_page(app, "document.querySelector('#rc_row_pick')?.options.length === 6")
    choose(app, "#rc_row_pick", "6")
    press_button(app, "#rc_remove_row")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 5")
    succeed()
  })

  it("keeps a half typed row while another recipe is shown", {
    app <- open_builder()
    press_button(app, "input[name=rc_way][value=row]")
    app$wait_for_js("document.querySelector('#rc_row_form input') !== null")
    page_settle(app)
    box <- "document.querySelector('#rc_row_form input')"
    first <- app$get_js("document.querySelector('#recipe').value")
    ids <- unlist(app$get_js("Object.keys(document.querySelector('#recipe').selectize.options)"))
    # Typed and left at once: the box has not sent its value when the recipe changes.
    app$run_js(sprintf(
      "(() => { const box = %s; box.focus(); box.value = 'half'; box.dispatchEvent(new Event('input', { bubbles: true })); box.blur(); document.querySelector('#recipe').selectize.setValue('%s'); })()",
      box,
      setdiff(ids, first)[[1L]]
    ))
    wait_page(app, "!document.querySelector('#rc-data').textContent.includes('Take the blood sample')")
    wait_page(app, sprintf("%s?.value === ''", box))
    app$run_js(sprintf("document.querySelector('#recipe').selectize.setValue('%s')", first))
    wait_page(app, sprintf("%s?.value === 'half'", box))
    succeed()
  })

  it("keeps the map as it was while the data is wrong, says so, and lists the mistake in Checks", {
    app <- open_builder()
    choose(app, "#rc_table", "links")
    wait_page(app, "document.querySelector('#rc-data').textContent.includes('no rows yet')")
    paste_text(app, "from,to\ndraw,nobody")
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelector('#rc-show-checks') !== null")
    wait_page(app, "document.querySelector('#rc-data table[data-table=links]') !== null")
    expect_identical(cards_drawn(app), 5L)
    expect_false(grepl("nobody", app$get_js("document.querySelector('#rc-copy-text').textContent"), fixed = TRUE))
    # The first mistake opens Checks, and focus stays in the entry.
    wait_page(app, "document.querySelector('#rc-checks').getClientRects().length > 0")
    expect_true(app$get_js("document.querySelector('#rc-entry').contains(document.activeElement)"))
    wait_page(
      app,
      "document.querySelector('#rc-mapblock').textContent.includes('The map shows the last data that built')"
    )
    wait_page(
      app,
      "document.querySelector('#rc-sec-code').textContent.includes('The code shows the last data that built')"
    )
    press_button(app, "#rc-copy")
    wait_page(
      app,
      "document.querySelector('.rc-status').textContent.includes('last data that built, not your latest edit')"
    )
    expect_identical(app$get_js("document.querySelector('#rc-copy-text').dataset.earlier"), "true")
    press_button(app, "#rc-show-checks")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    expect_match(app$get_js("document.querySelector('#rc-checks').textContent"), "no card has that id", fixed = TRUE)
    # What cannot be read stays in its box.
    paste_text(app, "nonsense")
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelector('#rc-entry').textContent.includes('Nothing was added')")
    expect_identical(app$get_js("document.querySelector('#rc_paste').value"), "nonsense")
  })

  it("starts from empty tables, and keeps them when another recipe is chosen and left", {
    app <- open_builder()
    press_button(app, "#rc_empty")
    wait_page(app, "document.querySelector('#rc-map').textContent.includes('Add a card to see the map')")
    press_button(app, "#rc-copy")
    wait_page(app, "document.querySelector('.rc-status').textContent === 'Nothing to copy yet: add a card first.'")
    paste_text(app, new_card)
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 1")
    app$set_inputs(recipe = "lineage", wait_ = FALSE)
    wait_page(app, "document.querySelectorAll('#map [data-card]').length > 1")
    page_settle(app)
    app$set_inputs(recipe = "sample", wait_ = FALSE)
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 1")
    expect_match(app$get_js("document.querySelector('#map').textContent"), "Pasted card", fixed = TRUE)
    press_button(app, "#rc_reset")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 5")
    succeed()
  })

  it("says that typed cards with a mistake have no map yet, on the map and on Copy", {
    app <- open_builder()
    press_button(app, "#rc_empty")
    wait_page(app, "document.querySelector('#rc-map').textContent.includes('Add a card to see the map')")
    paste_text(app, "id,label\na,A")
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelector('#rc-map').textContent.includes('Your cards have a mistake')")
    press_button(app, "#rc-copy")
    wait_page(
      app,
      "document.querySelector('.rc-status').textContent === 'Nothing to copy yet: your cards have a mistake, see Checks.'"
    )
    succeed()
  })

  it("gives every control a name, and folds away with its button", {
    app <- open_builder()
    unnamed <- "[...document.querySelectorAll('#rc-entry :is(input, select, textarea, button)')].filter((c) => c.type !== 'hidden' && !(c.getAttribute('aria-label') || c.textContent.trim() || c.labels?.length || c.closest('.input-group')?.parentElement.querySelector('label'))).map((c) => c.outerHTML.slice(0, 80))"
    expect_length(app$get_js(unnamed), 0L)
    press_button(app, "input[name=rc_way][value=row]")
    app$wait_for_js("document.querySelector('#rc_row_form input') !== null")
    expect_length(app$get_js(unnamed), 0L)
    press_button(app, "#rc-entry-open")
    expect_false(app$get_js("document.querySelector('#rc-entry').getClientRects().length > 0"))
  })

  it("stacks at 390 with nothing scrolling sideways", {
    app <- open_builder(width = 390, height = 844)
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    expect_true(app$get_js(
      "document.querySelector('#rc-entry').getBoundingClientRect().bottom <= document.querySelector('#rc-data').getBoundingClientRect().top + 1"
    ))
  })
})
