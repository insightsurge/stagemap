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

# Chooses row `n` in the list of rows to remove.
pick_row <- function(app, n) {
  app$run_js(sprintf(
    "(() => { const s = document.querySelector('#rc_row_pick'); s.selectedIndex = %d; s.dispatchEvent(new Event('change', { bubbles: true })); })()",
    n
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
    expect_match(
      app$get_js("document.querySelector('#rc_notice, #rc-entry').textContent"),
      "Reloading or closing the page"
    )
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
    wait_page(app, "document.querySelector('#rc_row_pick')?.options.length === 7")
    pick_row(app, 6)
    press_button(app, "#rc_remove_row")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 5")
    # Focus goes to the list of the rows that are left, not to the page.
    wait_page(app, "document.activeElement?.id === 'rc_row_pick' && document.activeElement.options.length === 6")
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
    # The changes are asked about, with focus on the answer that keeps them.
    wait_page(app, "document.activeElement?.id === 'rc_no'")
    expect_identical(cards_drawn(app), 1L)
    press_button(app, "#rc_no")
    wait_page(app, "document.querySelector('#rc_no') === null && document.activeElement?.id === 'rc_reset'")
    expect_identical(cards_drawn(app), 1L)
    press_button(app, "#rc_reset")
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    press_button(app, "#rc_yes")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 5")
    succeed()
  })

  it("removes nothing when the table is changed and Remove row pressed at once", {
    app <- open_builder()
    # A recipe whose links table has rows too, so a press on the wrong list would take one.
    app$set_inputs(recipe = "validation", wait_ = FALSE)
    wait_page(app, "document.querySelectorAll('#map [data-card]').length > 5")
    wait_page(app, "document.querySelector('#rc_row_pick')?.options.length > 3")
    page_settle(app)
    rows <- "document.querySelector('#rc_row_pick').options.length"
    cards <- cards_drawn(app)
    card_rows <- app$get_js(rows)
    choose(app, "#rc_table", "links")
    wait_page(app, "document.querySelector('#rc-data table[data-table=links]') !== null")
    page_settle(app)
    link_rows <- app$get_js(rows)
    expect_gt(link_rows, 3)
    choose(app, "#rc_table", "cards")
    wait_page(app, "document.querySelector('#rc-data table[data-table=cards]') !== null")
    page_settle(app)
    pick_row(app, 2)
    app$run_js(
      "(() => { const s = document.querySelector('#rc_table'); s.value = 'links'; s.dispatchEvent(new Event('change', { bubbles: true })); window.jQuery(s).trigger('change.selectInputBinding'); document.querySelector('#rc_remove_row').click(); })()"
    )
    wait_page(app, "document.querySelector('#rc-data table[data-table=links]') !== null")
    page_settle(app)
    expect_identical(app$get_js(rows), link_rows)
    expect_identical(cards_drawn(app), cards)
    choose(app, "#rc_table", "cards")
    wait_page(app, "document.querySelector('#rc-data table[data-table=cards]') !== null")
    page_settle(app)
    expect_identical(app$get_js(rows), card_rows)
  })

  it("removes one row for two presses, and none on the new list with nothing chosen", {
    app <- open_builder()
    pick_row(app, 2)
    # Two presses sent one after the other, then one on the new list.
    app$run_js(
      "(() => { const b = document.querySelector('#rc_remove_row'); b.click(); setTimeout(() => b.click(), 5); })()"
    )
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 4")
    wait_page(app, "document.querySelector('#rc_row_pick')?.options.length === 5")
    page_settle(app)
    press_button(app, "#rc_remove_row")
    wait_page(app, "document.querySelector('#rc-entry .rc-refused')?.textContent.includes('No row is chosen')")
    expect_identical(cards_drawn(app), 4L)
  })

  it("adds nothing from the file before while a newly chosen one is uploading", {
    app <- open_builder()
    first <- withr::local_tempfile(fileext = ".csv")
    writeLines("id,label,stage,lane\nfirst,The first file,One,Only", first)
    press_button(app, "input[name=rc_way][value=upload]")
    app$upload_file(rc_file = first, wait_ = FALSE)
    wait_page(app, "document.querySelector('#rc-entry .progress-bar')?.textContent.includes('complete')")
    page_settle(app)
    # The next upload never arrives.
    app$run_js("window.XMLHttpRequest.prototype.send = function () {};")
    second <- withr::local_tempfile(fileext = ".csv")
    writeLines("id,label,stage,lane\nsecond,The second file,Two,Only", second)
    app$upload_file(rc_file = second, wait_ = FALSE)
    wait_page(app, "document.querySelector('#rc-entry .progress-bar')?.textContent.includes('complete') === false")
    press_button(app, "#rc_replace")
    wait_page(app, "document.querySelector('#rc-entry .rc-refused')?.textContent.includes('not finished uploading')")
    expect_identical(cards_drawn(app), 5L)
  })

  it("keeps the table chosen right after a tab of the Data view is clicked", {
    app <- open_builder()
    choose(app, "#rc_table", "links")
    wait_page(app, "document.querySelector('#rc-data').textContent.includes('links table has no rows')")
    page_settle(app)
    # The click asks the server for the cards; the choice is made before its answer is back.
    app$run_js(
      "(() => { document.querySelector('#rc-data button[data-table=cards]').click(); const s = document.querySelector('#rc_table'); s.value = 'zones'; s.dispatchEvent(new Event('change', { bubbles: true })); })()"
    )
    wait_page(app, "document.querySelector('#rc-data').textContent.includes('zones table has no rows')")
    page_settle(app)
    expect_identical(app$get_js("document.querySelector('#rc_table').value"), "zones")
  })

  it("shows why Add row added nothing beside it, and opens again after the Data panel is collapsed", {
    app <- open_builder()
    press_button(app, "input[name=rc_way][value=row]")
    app$wait_for_js("document.querySelector('#rc_row_form input') !== null")
    page_settle(app)
    press_button(app, "#rc_add_row")
    inside <- "(() => { const p = document.querySelector('#rc-entry .rc-refused'); if (!p) return false; const r = p.getBoundingClientRect(); const e = document.querySelector('#rc-entry').getBoundingClientRect(); return r.top >= e.top - 1 && r.bottom <= Math.min(e.bottom, window.innerHeight) + 1; })()"
    wait_page(app, inside)
    press_button(app, "#rc-bottom-fold")
    expect_identical(app$get_js("document.querySelector('#rc-entry-open').getAttribute('aria-expanded')"), "false")
    press_button(app, "#rc-entry-open")
    wait_page(app, "document.querySelector('#rc-entry').getClientRects().length > 0")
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

  it("scrolls a box that gets focus behind the pinned map at 390 clear of it", {
    app <- open_builder(width = 390, height = 844)
    app$run_js(
      "(() => { const box = document.querySelector('#rc_paste'); const top = box.getBoundingClientRect().top + window.scrollY; window.scrollTo(0, top - 40); box.focus({ preventScroll: true }); box.blur(); box.focus(); })()"
    )
    wait_page(
      app,
      "document.querySelector('#rc_paste').getBoundingClientRect().top >= document.querySelector('#rc-mapblock').getBoundingClientRect().bottom - 1"
    )
    succeed()
  })

  it("warns before the page is left only while it holds typed data", {
    app <- open_builder()
    leaving <- "(() => { const e = new Event('beforeunload', { cancelable: true }); window.dispatchEvent(e); return e.defaultPrevented; })()"
    expect_false(app$get_js(leaving))
    app$run_js("document.querySelector('#rc_paste').value = 'id'")
    expect_true(app$get_js(leaving))
    app$run_js("document.querySelector('#rc_paste').value = ''")
    paste_text(app, new_card)
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 6")
    wait_page(app, "document.querySelector('#rc_paste').value === ''")
    wait_page(app, leaving)
    succeed()
  })

  it("keeps the paste box with its recipe, and Reset clears it", {
    app <- open_builder()
    paste_text(app, "id,label")
    app$run_js("document.querySelector('#recipe').selectize.setValue('lineage')")
    wait_page(app, "document.querySelector('#rc_paste').value === ''")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length > 5")
    page_settle(app)
    app$run_js("document.querySelector('#recipe').selectize.setValue('sample')")
    wait_page(app, "document.querySelector('#rc_paste').value === 'id,label'")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 5")
    page_settle(app)
    press_button(app, "#rc_reset")
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    press_button(app, "#rc_yes")
    wait_page(app, "document.querySelector('#rc_paste').value === ''")
    succeed()
  })

  it("keeps the paste box with its table too, and Reset asks for text that waits for another", {
    app <- open_builder()
    paste_text(app, "id,label")
    choose(app, "#rc_table", "links")
    wait_page(app, "document.querySelector('#rc_paste').value === ''")
    page_settle(app)
    press_button(app, "#rc_reset")
    wait_page(app, "document.querySelector('#rc_no') !== null")
    press_button(app, "#rc_no")
    # A tab of the Data view changes the table too.
    wait_page(app, "document.querySelector('#rc_no') === null")
    press_button(app, "#rc-data button[data-table=cards]")
    wait_page(app, "document.querySelector('#rc_paste').value === 'id,label'")
    choose(app, "#rc_table", "links")
    wait_page(app, "document.querySelector('#rc_paste').value === ''")
    page_settle(app)
    press_button(app, "#rc_reset")
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    press_button(app, "#rc_yes")
    wait_page(app, "document.querySelector('#rc_table').value === 'cards'")
    page_settle(app)
    expect_identical(app$get_js("document.querySelector('#rc_paste').value"), "")
    expect_false(app$get_js(
      "(() => { const e = new Event('beforeunload', { cancelable: true }); window.dispatchEvent(e); return e.defaultPrevented; })()"
    ))
  })

  it("answers the question before data is dropped with Escape, keeping the data", {
    app <- open_builder()
    paste_text(app, new_card)
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 6")
    page_settle(app)
    press_button(app, "#rc_reset")
    wait_page(app, "document.activeElement?.id === 'rc_no'")
    app$run_js(
      "document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true, cancelable: true }))"
    )
    wait_page(app, "document.querySelector('#rc_no') === null && document.activeElement?.id === 'rc_reset'")
    expect_identical(cards_drawn(app), 6L)
  })

  it("empties the file box once its file is added", {
    app <- open_builder()
    path <- withr::local_tempfile(fileext = ".csv")
    writeLines("id,label,stage,lane\nfile,From a file,Collect,Clinic", path)
    press_button(app, "input[name=rc_way][value=upload]")
    app$upload_file(rc_file = path, wait_ = FALSE)
    wait_page(app, "document.querySelector('#rc-entry .progress-bar')?.textContent.includes('complete')")
    page_settle(app)
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 6")
    wait_page(app, "document.querySelector('#rc_file').value === ''")
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelector('#rc-entry .rc-refused')?.textContent.includes('No file is chosen')")
    expect_identical(cards_drawn(app), 6L)
  })

  it("says why a file over the upload limit is not added", {
    app <- open_builder()
    path <- withr::local_tempfile(fileext = ".csv")
    writeLines(c("id,label", rep(paste0("a,", strrep("x", 1000)), 6000)), path)
    press_button(app, "input[name=rc_way][value=upload]")
    app$upload_file(rc_file = path, wait_ = FALSE)
    page_settle(app)
    press_button(app, "#rc_add_rows")
    wait_page(app, "document.querySelector('#rc-entry .rc-refused')?.textContent.includes('larger than 1 MB')")
    expect_identical(cards_drawn(app), 5L)
  })

  it("adds the one-row form on Enter in a box", {
    app <- open_builder()
    press_button(app, "input[name=rc_way][value=row]")
    app$wait_for_js("document.querySelector('#rc_row_form input') !== null")
    page_settle(app)
    app$run_js(
      "(() => { const values = { id: 'hand', label: 'By hand', stage: 'Collect', lane: 'Clinic' }; let last; for (const group of document.querySelectorAll('#rc_row_form .form-group')) { const name = group.querySelector('label').textContent.replace(' (needed)', ''); const box = group.querySelector('input'); if (box && values[name]) { box.focus(); box.value = values[name]; box.dispatchEvent(new Event('input', { bubbles: true })); last = box; } } last.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true })); })()"
    )
    wait_page(app, "document.querySelectorAll('#map [data-card]').length === 6")
    # Focus is in the form for the next row, on its first box, which is empty again.
    wait_page(
      app,
      "document.activeElement === document.querySelector('#rc_row_form input') && document.activeElement.value === ''"
    )
    succeed()
  })

  it("asks for the id of a row of a long table, with no list of a thousand", {
    app <- open_builder()
    paste_text(app, paste(c("id,label,stage,lane", sprintf("c%d,Card,s,l", 1:1000)), collapse = "\n"))
    press_button(app, "#rc_replace")
    box <- "document.querySelector('#rc_remove_ui input')"
    wait_page(app, paste(box, "!== null"))
    page_settle(app)
    expect_true(app$get_js("document.querySelector('#rc_row_pick') === null"))
    app$run_js(sprintf(
      "(() => { const b = %s; b.focus(); b.value = 'c500'; b.dispatchEvent(new Event('input', { bubbles: true })); document.querySelector('#rc_remove_row').click(); })()",
      box
    ))
    wait_page(app, "document.querySelector('#rc-data').textContent.includes('999 rows')")
    wait_page(app, "document.activeElement?.id.startsWith('rc_row_find_')")
    succeed()
  })

  it("gives each way of adding rows a target at least 24 pixels high at 390", {
    app <- open_builder(width = 390, height = 844)
    heights <- unlist(app$get_js(
      "[...document.querySelectorAll('#rc-entry .radio-inline')].map((l) => l.getBoundingClientRect().height)"
    ))
    expect_length(heights, 3L)
    expect_gte(min(heights), 24)
  })

  it("stacks at 390 with nothing scrolling sideways", {
    app <- open_builder(width = 390, height = 844)
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    expect_true(app$get_js(
      "document.querySelector('#rc-entry').getBoundingClientRect().bottom <= document.querySelector('#rc-data').getBoundingClientRect().top + 1"
    ))
  })
})
