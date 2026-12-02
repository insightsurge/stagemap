# Waits a slow machine cannot beat. Every browser test shares them: a shinytest2 AppDriver, a chromote tab
# (local_chrome_session()) or a page from open_widget() is a "page" here. They are generic: nothing in this file knows
# this package.
#
# The rules they hold up:
# - Every tab behaves as the one in front (page_stay_visible()). A tab behind another is hidden: Chrome runs no
#   animation frame there and slows its timers to one a second, so a page that draws on a frame never finishes.
# - A wait answers from what its polls saw, and wants the condition on two polls in a row (wait_polls()): a condition
#   that is true for one poll while the page is still changing is not an answer.
# - After a change nothing announces (a new window width, a redraw), wait until the page is quiet (page_settle()).
# - Read a position as late as possible and only once it has stopped moving (wait_spot()).

# The chromote session behind `page`.
page_session <- function(page) {
  if (inherits(page, "AppDriver")) {
    return(page$get_chromote_session())
  }
  if (inherits(page, "ChromoteSession")) {
    return(page)
  }
  checkmate::assert_list(page)
  checkmate::assert_class(page$session, "ChromoteSession")
  page$session
}

# Makes the tab behave as the focused, visible one for as long as it lives, whichever tab is really in front.
page_stay_visible <- function(page) {
  page_session(page)$Emulation$setFocusEmulationEnabled(enabled = TRUE)
  invisible(page)
}

# The limit, in seconds, of every wait here. Only a test of a wait's own failure shortens it, with
# `withr::local_options(test.browser_wait = 1)`.
browser_wait <- function() getOption("test.browser_wait", browser_timeout / 1000)

# Polls `check()` every `poll` seconds until it is TRUE on `holds` polls in a row, and says so; FALSE when `seconds`
# pass first. The answer is what the polls saw, never a fresh look after the loop.
wait_polls <- function(check, seconds = browser_wait(), poll = 0.05, holds = 2L) {
  checkmate::assert_function(check)
  checkmate::assert_number(seconds, lower = 0, finite = TRUE)
  checkmate::assert_number(poll, lower = 0, finite = TRUE)
  checkmate::assert_count(holds, positive = TRUE)
  deadline <- Sys.time() + seconds
  run <- 0L
  repeat {
    run <- if (isTRUE(check())) run + 1L else 0L
    if (run >= holds) {
      return(TRUE)
    }
    if (Sys.time() >= deadline) {
      return(FALSE)
    }
    Sys.sleep(poll) # the polling interval
  }
}

# Polls `read()` until it gives the same value, not NULL, on `holds` polls in a row, and returns that value; NULL when
# `seconds` pass first. For something with no "done" signal of its own: a position, a count.
wait_stable <- function(read, seconds = browser_wait(), poll = 0.05, holds = 3L) {
  checkmate::assert_function(read)
  checkmate::assert_count(holds, positive = TRUE)
  last <- NULL
  run <- 0L
  steady <- wait_polls(
    function() {
      now <- read()
      run <<- if (is.null(now)) {
        0L
      } else if (identical(now, last)) {
        run + 1L
      } else {
        1L
      }
      last <<- now
      run >= holds
    },
    seconds = seconds,
    poll = poll,
    holds = 1L
  )
  if (steady) last else NULL
}

# Evaluates `js` in the page: `value`, or `problem` (why there is none: the script threw, or the page did not answer).
page_try <- function(page, js, seconds = browser_wait()) {
  checkmate::assert_string(js, min.chars = 1L)
  reply <- tryCatch(
    page_session(page)$Runtime$evaluate(js, awaitPromise = TRUE, returnByValue = TRUE, timeout_ = seconds),
    error = function(e) e
  )
  if (inherits(reply, "error")) {
    return(list(value = NULL, problem = paste("the page did not answer:", conditionMessage(reply))))
  }
  if (!is.null(reply$exceptionDetails)) {
    thrown <- reply$exceptionDetails$exception$description %||% reply$exceptionDetails$text
    return(list(value = NULL, problem = paste("the script threw:", thrown)))
  }
  list(value = reply$result$value, problem = NULL)
}

# Fails the test with what the wait was for, why, and an app's last log lines.
page_wait_failed <- function(page, what, problem = NULL) {
  logs <- if (inherits(page, "AppDriver")) app_logs_text(page)
  cli::cli_abort(c(
    "{what}",
    "x" = if (!is.null(problem)) "{problem}",
    "i" = if (!is.null(logs)) "App logs:\n{logs}"
  ))
}

# Waits until the JavaScript expression `js` is true in the page on `holds` polls in a row (a script that throws counts
# as not yet), and fails the test naming it when it never is. `holds = 1L` is only for a state that is meant to be
# brief, with a comment saying so.
wait_page <- function(page, js, holds = 2L) {
  checkmate::assert_string(js, min.chars = 1L)
  seconds <- browser_wait()
  problem <- NULL
  ok <- wait_polls(
    function() {
      reply <- page_try(page, sprintf("!!(%s)", js), seconds)
      problem <<- reply$problem
      isTRUE(reply$value)
    },
    seconds = seconds,
    holds = holds
  )
  if (!ok) {
    what <- sprintf("The page never showed this on %d polls in a row within %s s: %s", holds, format(seconds), js)
    page_wait_failed(page, what, problem)
  }
  invisible(page)
}

# Waits until the page has gone quiet: for `quiet` seconds nothing in the DOM changed, Shiny was not busy and no
# animation that ends was running, and then three animation frames passed without a change (a redraw on a
# ResizeObserver takes two). Use it after a change that nothing announces, such as a new window width. It is not the
# signal for a server's answer: an answer that starts late is not under way yet. A page that never goes quiet fails the
# test, saying what kept it busy. It times with the browser's own setTimeout where a test counts timers.
page_settle <- function(page, quiet = 0.25) {
  checkmate::assert_number(quiet, lower = 0, finite = TRUE)
  seconds <- browser_wait()
  js <- sprintf(
    "new Promise((resolve) => {
      const later = window.__smsRawTimeout || window.setTimeout.bind(window);
      let timer = 0, changes = 0, why = 'nothing', over = false;
      const name = (n) => n && n.nodeType === 1 ? n.tagName.toLowerCase() + (n.id ? '#' + n.id : '') +
        (typeof n.className === 'string' && n.className ? '.' + n.className.trim().split(/\\s+/).join('.') : '') : 'text';
      const busy = () => {
        if (document.documentElement.classList.contains('shiny-busy')) return 'Shiny was busy';
        const running = document.getAnimations().find((a) => a.playState === 'running' &&
          a.effect && a.effect.getComputedTiming().iterations !== Infinity);
        return running ? 'an animation ran on ' + name(running.effect.target) : null;
      };
      const done = (ok) => { over = true; clearTimeout(timer); observer.disconnect(); resolve({ ok, why }); };
      const arm = () => { clearTimeout(timer); timer = later(check, %d); };
      const check = () => {
        if (over) return;
        const now = busy();
        if (now) { why = now; arm(); return; }
        const seen = changes;
        const frames = (left) => requestAnimationFrame(() => {
          if (over) return;
          if (changes !== seen) return;
          if (left > 1) { frames(left - 1); return; }
          const after = busy();
          if (after) { why = after; arm(); } else done(true);
        });
        frames(3);
      };
      const observer = new MutationObserver((list) => {
        changes += 1; why = 'the page kept changing at ' + name(list[0].target); arm();
      });
      observer.observe(document, { subtree: true, childList: true, attributes: true, characterData: true });
      later(() => { if (!over) done(false); }, %d);
      arm();
    })",
    as.integer(quiet * 1000),
    as.integer(seconds * 1000)
  )
  reply <- page_try(page, js, seconds + 10)
  if (!isTRUE(reply$value$ok)) {
    what <- sprintf("The page did not go quiet within %s s.", format(seconds))
    page_wait_failed(page, what, reply$problem %||% reply$value$why)
  }
  invisible(page)
}

# Where to point at the element `selector`: the middle of its box, as c(x, y), once the element itself is what lies
# there and the box is the same on three polls in a row. It scrolls the element into view while something else is
# there. Fails the test, naming the selector, when it never comes to rest.
wait_spot <- function(page, selector) {
  checkmate::assert_string(selector, min.chars = 1L)
  js <- sprintf(
    "(() => { const n = document.querySelector(%s); if (!n) return null;
       const r = n.getBoundingClientRect(); const x = r.left + r.width / 2, y = r.top + r.height / 2;
       const at = document.elementFromPoint(x, y);
       if (!at || !n.contains(at)) { n.scrollIntoView({ block: 'center', inline: 'nearest', behavior: 'instant' }); return null; }
       return JSON.stringify([x, y]); })()",
    jsonlite::toJSON(selector, auto_unbox = TRUE)
  )
  seconds <- browser_wait()
  problem <- NULL
  spot <- wait_stable(
    function() {
      reply <- page_try(page, js, seconds)
      problem <<- reply$problem
      reply$value
    },
    seconds = seconds
  )
  if (is.null(spot)) {
    what <- sprintf("The element %s did not come to rest where it can be pointed at within %s s.", selector, seconds)
    page_wait_failed(page, what, problem)
  }
  as.numeric(jsonlite::fromJSON(spot))
}
