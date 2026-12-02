# The shared waits' own rules (helper-wait.R), tested without a browser.

# A check that answers from a script, then repeats its last answer; `calls()` says how often it was asked.
scripted <- function(answers) {
  n <- 0L
  list(
    check = function() {
      n <<- n + 1L
      answers[[min(n, length(answers))]]
    },
    calls = function() n
  )
}

describe("wait_polls()", {
  it("answers TRUE for a condition that holds, after two polls", {
    page <- scripted(list(TRUE))
    expect_true(wait_polls(page$check, seconds = 5, poll = 0.01))
    expect_identical(page$calls(), 2L)
  })

  it("waits for two in a row: one true poll that changes back is not an answer", {
    page <- scripted(list(TRUE, FALSE, TRUE, TRUE))
    expect_true(wait_polls(page$check, seconds = 5, poll = 0.01))
    expect_identical(page$calls(), 4L)
  })

  it("answers FALSE at the limit for a condition that is true once only, and treats NULL and NA as not yet", {
    page <- scripted(list(TRUE, FALSE))
    expect_false(wait_polls(page$check, seconds = 0.2, poll = 0.01))
    expect_false(wait_polls(function() NULL, seconds = 0.1, poll = 0.01))
    expect_false(wait_polls(function() NA, seconds = 0.1, poll = 0.01))
  })

  it("checks its arguments", {
    expect_error(wait_polls(TRUE), "check")
    expect_error(wait_polls(function() TRUE, seconds = -1), "seconds")
    expect_error(wait_polls(function() TRUE, poll = "a"), "poll")
    expect_error(wait_polls(function() TRUE, holds = 0), "holds")
  })
})

describe("wait_stable()", {
  it("returns the value once it is the same on three polls in a row", {
    page <- scripted(list(1, 2, 2, 3, 3, 3))
    expect_identical(wait_stable(page$check, seconds = 5, poll = 0.01), 3)
    expect_identical(page$calls(), 6L)
  })

  it("does not count NULL as a value, and starts again after one", {
    page <- scripted(list("a", "a", NULL, "a", "a", "a"))
    expect_identical(wait_stable(page$check, seconds = 5, poll = 0.01), "a")
    expect_identical(page$calls(), 6L)
  })

  it("returns NULL at the limit for a value that keeps changing", {
    n <- 0L
    expect_null(wait_stable(function() n <<- n + 1L, seconds = 0.2, poll = 0.01))
  })

  it("checks its arguments", {
    expect_error(wait_stable(1), "read")
    expect_error(wait_stable(function() 1, holds = 0), "holds")
  })
})

describe("the waits on a page", {
  it("check their arguments before they reach a browser", {
    expect_error(page_session("x"), "list")
    expect_error(page_session(list()), "ChromoteSession")
    expect_error(page_try(list(), ""), "js")
    expect_error(wait_page(list(), ""), "js")
    expect_error(page_settle(list(), quiet = -1), "quiet")
    expect_error(wait_spot(list(), ""), "selector")
  })
})

# Read as text, so it runs without a browser.
describe("the pages the browser tests open", {
  it("come from app_driver() or local_chrome_session(), which keep every tab visible", {
    # The helpers' own tests open a bare tab to show what the helpers add.
    own <- c("test-helper-chrome-browser.R", "test-helper-wait-browser.R")
    files <- setdiff(list.files(test_path(), pattern = "^test-.*-browser[.]R$"), own)
    expect_gt(length(files), 0L)
    direct <- Filter(
      function(file) any(grepl("(AppDriver|ChromoteSession)\\$new\\(", readLines(test_path(file), warn = FALSE))),
      files
    )
    expect_identical(unname(direct), character())
  })
})
