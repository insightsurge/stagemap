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

# The studio on its example map, drawn, and with the start card closed.
open_example <- function(env = parent.frame()) {
  app <- studio_driver("none", env = env)
  click_now(app, ".sms-start [data-sms-open='example']")
  wait_page(app, "document.querySelector('.sms-start').hidden === true")
  studio_wait_step(app)
  studio_wait_drawn(app)
  app
}

# Has the map draw while the sheet overflows (something tall in it, and another width), then takes the tall thing away.
# `sheet_css` is CSS for the sheet's scrollbar, so that both kinds of machine are tried on any one. Returns the room the
# scrollbar took while the sheet overflowed, in pixels, for the test to check it tried the kind it means.
draw_while_overflowing <- function(app, sheet_css) {
  app$run_js(sprintf(
    "document.head.insertAdjacentHTML('beforeend', '<style>%s</style>');
     document.querySelector('.sms-sheet').insertAdjacentHTML('beforeend', '<div id=\"tall\" style=\"height: 3000px\"></div>')",
    sheet_css
  ))
  studio_emulate(app, "width", 1100L)
  bar <- app$get_js(
    "(() => { const s = document.querySelector('.sms-sheet'); return s.offsetWidth - s.clientWidth; })()"
  )
  app$run_js("document.getElementById('tall').remove()")
  page_settle(app)
  bar
}

describe("studio_snapshot()", {
  it("counts the same after a draw made while the sheet overflowed, where the overflow leaves no trace", {
    # A scrollbar that takes no room: nothing makes the map draw again when the overflow goes
    app <- open_example()
    settled <- studio_snapshot(app)
    expect_identical(draw_while_overflowing(app, ".sms-sheet { scrollbar-width: none }"), 0L)
    # What the old drawing left is exactly the listeners a snapshot takes off as the layout's: a new name for one of
    # them in the engine or the studio fails here
    left <- studio_growth(list(dump = settled$dump), studio_read_counts(app))
    expect_setequal(sub(": .*$", "", left), studio_layout_listeners)
    expect_identical(studio_snapshot(app)$counts$listeners, settled$counts$listeners)
  })

  it("counts the same where the scrollbar takes room, and its going draws the map once more", {
    app <- open_example()
    settled <- studio_snapshot(app)
    expect_gt(draw_while_overflowing(app, ".sms-sheet::-webkit-scrollbar { width: 15px; height: 15px }"), 0L)
    expect_identical(studio_snapshot(app)$counts$listeners, settled$counts$listeners)
  })

  it("shows a leak on the page, inside the map's drawing, and among the listeners a draw adds for the layout", {
    app <- open_example()
    # What each planted line adds: to `as_is` listeners, to `redrawn` listeners and to nodes
    plants <- list(
      page = list(js = "document.body.addEventListener('click', () => {});", as_is = 5L, redrawn = 5L, nodes = 0L),
      drawing = list(
        js = "{ const card = document.querySelector('#studio-map [data-card]'); card.addEventListener('dblclick', () => {});
                card.append(document.createElementNS('http://www.w3.org/2000/svg', 'desc')); }",
        as_is = 5L,
        redrawn = 0L,
        nodes = 5L
      ),
      # One of those on the page may be the layout's own, so `as_is` may show one fewer
      layout = list(js = "window.addEventListener('beforeprint', () => {});", as_is = 4L, redrawn = 5L, nodes = 0L)
    )
    for (name in names(plants)) {
      plant <- plants[[name]]
      before <- studio_snapshot(app)
      for (i in seq_len(5L)) {
        app$run_js(plant$js)
      }
      after <- studio_snapshot(app)
      grown <- after$counts$listeners - before$counts$listeners
      expect_identical(grown[["redrawn"]], plant$redrawn, info = name)
      if (name == "layout") {
        expect_gte(grown[["as_is"]], plant$as_is)
      } else {
        expect_identical(grown[["as_is"]], plant$as_is, info = name)
      }
      expect_identical(after$counts$nodes - before$counts$nodes, plant$nodes, info = name)
      expect_gt(length(setdiff(studio_growth(before, after), "no listener target changed")), 0L)
    }
  })
})
