skip_without_chrome()

# The studio's browser helpers (helper-studio.R) on the real app: what must not carry over from one app to the next,
# and what a count must not depend on.

describe("studio_driver()", {
  it("starts with nothing an earlier app kept in the browser, also on the same port", {
    # The studio keeps its theme in localStorage, and the same port again is the same origin.
    stored <- "window.localStorage.getItem('stagemap-studio-theme')"
    first <- studio_driver("small")
    first_url <- first$get_url()
    port <- as.integer(sub("^.*:([0-9]+)/?$", "\\1", first_url))
    click_now(first, ".sms-theme")
    wait_page(first, sprintf("%s === 'dark'", stored))
    first$stop()
    second <- studio_driver("small", shiny_args = list(port = port))
    expect_identical(second$get_url(), first_url)
    expect_null(second$get_js(stored))
    expect_identical(second$get_js(sprintf("%s.dataset.theme", studio_root_js)), "auto")
    click_now(second, ".sms-theme")
    wait_page(second, sprintf("%s.dataset.theme === 'dark'", studio_root_js))
  })
})

describe("studio_snapshot()", {
  it("counts the same after a draw made while the sheet overflowed, and still shows a planted leak", {
    app <- studio_driver("none")
    click_now(app, ".sms-start [data-sms-open='example']")
    wait_page(app, "document.querySelector('.sms-start').hidden === true")
    studio_wait_step(app)
    settled <- studio_snapshot(app)

    # The map draws while the sheet overflows, and the overflow is gone again before the count
    app$run_js(
      "document.querySelector('.sms-sheet').insertAdjacentHTML('beforeend', '<div id=\"tall\" style=\"height: 3000px\"></div>')"
    )
    studio_emulate(app, "width", 1100L)
    app$run_js("document.getElementById('tall').remove()")
    page_settle(app)
    expect_gt(studio_counts(app)$listeners, settled$counts$listeners)

    before <- studio_snapshot(app)
    expect_identical(before$counts$listeners, settled$counts$listeners)
    for (i in seq_len(5L)) {
      app$run_js("document.body.addEventListener('click', () => {})")
    }
    after <- studio_snapshot(app)
    expect_identical(after$counts$listeners, before$counts$listeners + 5L)
    expect_match(paste(studio_growth(before, after), collapse = "; "), "BODY click: +5", fixed = TRUE)
  })
})
