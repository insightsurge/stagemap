skip_without_chrome()

# The shared waits (helper-wait.R) on real pages: what a tab behind another does, a page that is not yet quiet, an
# element that is still moving, and the failure each wait reports.

# A tab of the shared Chrome showing `body`.
local_tab <- function(body, env = parent.frame()) {
  session <- local_chrome_session(env)
  file <- withr::local_tempfile(fileext = ".html", .local_envir = env)
  writeLines(c("<!doctype html><meta charset=\"utf-8\"><body style=\"margin: 0\">", body), file)
  session$go_to(paste0("file://", file), timeout = browser_timeout / 1000)
  session
}

# Whether the tab runs an animation frame within two seconds.
frame_js <- "new Promise((resolve) => {
  requestAnimationFrame(() => resolve(true));
  setTimeout(() => resolve(false), 2000);
})"

describe("page_stay_visible()", {
  it("keeps a tab visible and drawing when another tab is opened after it", {
    first <- local_tab("<p>One</p>")
    second <- local_tab("<p>Two</p>")
    expect_identical(page_try(first, "document.visibilityState")$value, "visible")
    expect_true(page_try(first, frame_js)$value)
    expect_true(page_try(second, frame_js)$value)
  })

  it("is what keeps it so: a tab without it is hidden behind a newer one", {
    skip_without_chrome()
    plain <- chromote::ChromoteSession$new(parent = test_browser())
    withr::defer(plain$close())
    local_tab("<p>In front</p>")
    expect_identical(page_try(plain, "document.visibilityState")$value, "hidden")
    page_stay_visible(plain)
    expect_identical(page_try(plain, "document.visibilityState")$value, "visible")
  })
})

describe("wait_page()", {
  it("returns once the condition holds, and counts a script that throws as not yet", {
    tab <- local_tab(
      "<script>setTimeout(() => document.body.insertAdjacentHTML('beforeend', '<p id=late>x</p>'), 300)</script>"
    )
    wait_page(tab, "document.getElementById('late').textContent === 'x'")
    expect_true(page_try(tab, "document.getElementById('late') !== null")$value)
  })

  it("fails a condition that never holds, naming it and the script's error", {
    tab <- local_tab("<p>Still</p>")
    withr::local_options(test.browser_wait = 1)
    expect_error(wait_page(tab, "document.title === 'never'"), "on 2 polls in a row within 1 s", fixed = TRUE)
    expect_error(wait_page(tab, "document.querySelector('#no').textContent"), "TypeError")
  })
})

describe("page_settle()", {
  it("waits for a redraw that comes two frames after a width change", {
    tab <- local_tab(c(
      "<div id=\"box\" style=\"width: 100%\">x</div><script>",
      "const box = document.getElementById('box');",
      "new ResizeObserver(() => requestAnimationFrame(() => { box.dataset.drawn = box.offsetWidth; })).observe(box);",
      "</script>"
    ))
    page_settle(tab)
    tab$Emulation$setDeviceMetricsOverride(width = 321L, height = 600L, deviceScaleFactor = 1, mobile = FALSE)
    page_settle(tab)
    expect_identical(page_try(tab, "document.getElementById('box').dataset.drawn")$value, "321")
  })

  it("fails a page that keeps changing, naming where", {
    tab <- local_tab("<p id=\"tick\">0</p><script>setInterval(() => { tick.textContent = Date.now(); }, 20)</script>")
    withr::local_options(test.browser_wait = 1)
    expect_error(page_settle(tab), "did not go quiet within 1 s")
    expect_error(page_settle(tab), "the page kept changing at")
  })
})

describe("wait_spot()", {
  it("gives the middle of an element once it has stopped moving, scrolling it into view", {
    tab <- local_tab(c(
      "<div style=\"height: 2000px\"></div>",
      "<button id=\"go\" style=\"position: relative; width: 100px; height: 40px; transition: left 0.5s; left: 0\">Go</button>",
      "<div style=\"height: 2000px\"></div>",
      "<script>requestAnimationFrame(() => requestAnimationFrame(() => { go.style.left = '200px'; }))</script>"
    ))
    spot <- wait_spot(tab, "#go")
    expect_equal(spot[[1L]], 250, tolerance = 0.001)
    expect_identical(page_try(tab, sprintf("document.elementFromPoint(%f, %f).id", spot[[1L]], spot[[2L]]))$value, "go")
  })

  it("fails an element that is missing or covered, naming the selector", {
    tab <- local_tab("<button id=\"under\">Under</button><div style=\"position: fixed; inset: 0\"></div>")
    withr::local_options(test.browser_wait = 1)
    expect_error(wait_spot(tab, "#under"), "#under did not come to rest")
    expect_error(wait_spot(tab, "#missing"), "#missing did not come to rest")
  })
})
