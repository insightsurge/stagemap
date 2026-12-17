# A session that records what the proxy does: its namespace prefix, the inputs it has seen, the flush callbacks it was
# given and the custom messages it sent (`raw`, as sent; `sent`, one entry for each command, a batch taken apart). It stands in for Shiny's session, which the proxy only talks to through these.
fake_session <- function(prefix = "mod-", input = list()) {
  session <- new.env()
  session$ns <- function(id) paste0(prefix, id)
  session$userData <- new.env()
  session$input <- input
  session$flush_callbacks <- list()
  session$flush_requests <- 0L
  session$sent <- list()
  session$raw <- list()
  session$onFlushed <- function(fun, once = TRUE) {
    session$flush_callbacks[[length(session$flush_callbacks) + 1L]] <- fun
  }
  session$requestFlush <- function() session$flush_requests <- session$flush_requests + 1L
  session$sendCustomMessage <- function(type, message) {
    session$raw[[length(session$raw) + 1L]] <- list(type = type, message = message)
    each <- if (is.null(names(message))) message else list(message)
    for (one in each) {
      session$sent[[length(session$sent) + 1L]] <- list(type = type, message = one)
    }
  }
  session$flush <- function() {
    callbacks <- session$flush_callbacks
    session$flush_callbacks <- list()
    for (callback in callbacks) {
      callback()
    }
  }
  session
}

# --- What a test app's server saw -----------------------------------------------------------------------------------
# The Shiny test apps (tests/testthat/apps/ and the ones a test writes) write what the server saw as JSON in a text
# output, "dump" unless a module has its own; a vector is always an array there. These read it, wait on it, and press
# the apps' buttons and cards as a person does.

# What the text output `output` says the server saw, as a list.
dump_read <- function(app, output = "dump") {
  checkmate::assert_string(output, min.chars = 1L)
  jsonlite::fromJSON(app$get_js(sprintf("document.getElementById('%s').textContent", output)), simplifyVector = FALSE)
}

# Waits until the JavaScript expression `condition` is true of `d`, what the text output `output` says the server saw
# (wait_page(): on two polls in a row).
dump_wait <- function(app, condition, output = "dump") {
  checkmate::assert_string(condition, min.chars = 1L)
  checkmate::assert_string(output, min.chars = 1L)
  wait_page(
    app,
    sprintf(
      "(() => { try { const d = JSON.parse(document.getElementById('%s').textContent); return Boolean(%s); } catch (e) { return false; } })()",
      output,
      condition
    )
  )
}

# Clicks the button `id` and waits until the server has had the click: the count `count` writes (a JavaScript
# expression of `d`, what the text output `output` says the server saw; a missing count is 0) has gone up by one.
dump_press <- function(app, id, output = "dump", count = "d.sent") {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(count, min.chars = 1L)
  before <- app$get_js(sprintf(
    "(() => { const d = JSON.parse(document.getElementById('%s').textContent); return %s ?? 0; })()",
    output,
    count
  ))
  click_now(app, paste0("#", id))
  dump_wait(app, sprintf("%s === %d", count, as.integer(before) + 1L), output = output)
}

# Clicks the card `card` of the map `map`, as a person's click is (the engine reads a click event on the card), without
# waiting for the server.
card_click <- function(app, map, card) {
  checkmate::assert_string(map, min.chars = 1L)
  checkmate::assert_string(card, min.chars = 1L)
  app$run_js(sprintf(
    "document.querySelector('#%s [data-card=\"%s\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))",
    map,
    card
  ))
  invisible(app)
}

# The accent colour the map `map` draws with, as the browser computes `var(--stagemap-accent)` inside its root.
map_accent <- function(app, map) {
  checkmate::assert_string(map, min.chars = 1L)
  app$get_js(sprintf(
    "(() => { const r = document.querySelector('#%s > div'); const p = r.appendChild(document.createElement('span')); p.style.color = 'var(--stagemap-accent)'; const c = getComputedStyle(p).color; p.remove(); return c; })()",
    map
  ))
}

# Which layout drew the map `id`, from what only that layout draws: "dates" its table, "grid" its fold buttons,
# "relay" its stage columns with neither; "none" where no map is drawn.
drawn_kind <- function(app, id) {
  checkmate::assert_string(id, min.chars = 1L)
  app$get_js(sprintf(
    "(() => { const m = document.getElementById('%s');
       if (m?.querySelector('.v-sm-table')) return 'dates';
       if (m?.querySelector('.v-sm-foldbtn')) return 'grid';
       return m?.querySelector('.v-sm-stage') ? 'relay' : 'none'; })()",
    id
  ))
}

# TRUE when the page holds a Tab key pressed with the focus outside any map, as a map over the window does to bring the
# focus back inside it.
tab_held <- function(app) {
  app$get_js(
    "(() => { document.activeElement?.blur();
       const e = new KeyboardEvent('keydown', { key: 'Tab', bubbles: true, cancelable: true });
       document.body.dispatchEvent(e); return e.defaultPrevented; })()"
  )
}

# What the page wrote to its console at the levels `levels`, since its app opened or, for a shared app, since the
# page was opened again for the current test (shared_app()).
page_console <- function(app, levels = "error") {
  checkmate::assert_subset(levels, c("error", "warning", "info", "log", "debug"))
  logs <- as.data.frame(app$get_logs())
  since <- shared_app_env$opened[[rlang::obj_address(app)]]
  keep <- logs$location == "chromote" & logs$level %in% levels
  if (!is.null(since)) {
    keep <- keep & logs$timestamp >= since
  }
  logs$message[keep]
}

# --- One app for many tests -----------------------------------------------------------------------------------------
# Starting an app costs an R process and a page. A file whose tests drive the same app can share one: shared_app()
# gives a function that returns the app, started the first time it is asked for (and stopped when the file ends) and
# opened again on every later ask. Opening again loads the page anew from the same R process, which starts a new Shiny
# session, so the server's state starts again, and drops all the page held: its elements, its scripts' state, focus
# and scroll. What a new page does not undo is set back too: the window size, emulated media features (colour scheme,
# forced colours) and the console a test reads with page_console(). An app that does not open afresh, or no longer
# answers, is stopped and a new one started, with a warning that says why, so one broken page cannot fail the rest of
# the file; past `shared_app_restart_limit` such restarts in one file the test fails instead, so a defect in opening a
# new session cannot hide behind restarts. A test of what happens as an app starts, of what two quick actions do
# together ("do X, then Y at once") or of what is left behind over many rounds opens its own.
shared_app_env <- new.env(parent = emptyenv())
shared_app_env$opened <- list()

# How many times one shared app may be replaced in a file before the test that asks for it fails.
shared_app_restart_limit <- 2L

# `start(env, width, height)` starts the app (with app_driver(), so it is stopped when `env` ends: give the file's own
# environment). The function returned takes the window size (NULL: the size the app started with) and `query`, a query
# string to open the page with; `stop = TRUE` stops the app instead, for a file that shares more than one app and keeps
# one running at a time. It takes and ignores the arguments a function that starts a fresh app for each test takes
# (`env`), so a file can pass either to the same helpers.
shared_app <- function(start, env) {
  checkmate::assert_function(start, args = c("env", "width", "height"))
  checkmate::assert_environment(env)
  held <- new.env(parent = emptyenv())
  held$restarts <- 0L
  function(width = 1440, height = 900, query = "", stop = FALSE, ...) {
    checkmate::assert_number(width, lower = 1, null.ok = TRUE)
    checkmate::assert_number(height, lower = 1, null.ok = TRUE)
    checkmate::assert_string(query)
    checkmate::assert_flag(stop)
    app <- held$app
    if (stop) {
      if (!is.null(app)) {
        tryCatch(app$stop(), error = function(e) NULL)
      }
      held$app <- NULL
      return(invisible(NULL))
    }
    if (!is.null(app)) {
      why <- if (!shared_app_alive(app)) {
        "it no longer answers"
      } else {
        tryCatch(
          {
            shared_app_open(app, paste0(held$url, query), width %||% held$size[[1]], height %||% held$size[[2]])
            NULL
          },
          error = function(e) gsub("\\s+", " ", conditionMessage(e))
        )
      }
      if (is.null(why)) {
        return(app)
      }
      tryCatch(app$stop(), error = function(e) NULL)
      held$app <- NULL
      held$restarts <- held$restarts + 1L
      if (held$restarts > shared_app_restart_limit) {
        cli::cli_abort(c(
          "The shared app did not open afresh, after {shared_app_restart_limit} restarts in this file.",
          "x" = why
        ))
      }
      cli::cli_alert_warning(
        "The shared app did not open afresh ({why}); a new one is started (restart {held$restarts} of {shared_app_restart_limit})."
      )
    }
    app <- start(env = env, width = width, height = height)
    held$app <- app
    held$url <- sub("[?#].*$", "", app$get_url())
    held$size <- unlist(app$get_window_size())
    if (!identical(query, "")) {
      shared_app_open(app, paste0(held$url, query), width %||% held$size[[1]], height %||% held$size[[2]])
    }
    app
  }
}

# TRUE when the shared app's R process and its page still answer.
shared_app_alive <- function(app) {
  tryCatch(
    isTRUE(app$get_js("true")) && isTRUE(app$get_chromote_session()$parent$is_alive()),
    error = function(e) FALSE
  )
}

# Opens the page of `app` at `url` again, as shinytest2 opens it the first time. What the browser keeps across pages
# is set back: the page's storage, the media features, the window size and the pointer (moved to the corner, off
# anything a test points at). The page goes by a blank one, so the browser restores no scroll position, and then
# shinytest2's tracer is put in again and the new session waited for.
shared_app_open <- function(app, url, width, height) {
  session <- app$get_chromote_session()
  # The limit of every call to the browser here, the same as the waits'.
  limit <- browser_wait()
  before <- app$get_js(
    "(() => { localStorage.clear(); sessionStorage.clear(); return Shiny.shinyapp.config.sessionId; })()"
  )
  session$Emulation$setEmulatedMedia(media = "", features = list(), timeout_ = limit)
  session$Input$dispatchMouseEvent(type = "mouseMoved", x = 0, y = 0, timeout_ = limit)
  # A page holding an edit asks before it is left (beforeunload): the answer is yes.
  stop_answering <- session$Page$javascriptDialogOpening(
    callback_ = function(dialog) session$Page$handleJavaScriptDialog(accept = TRUE, wait_ = FALSE)
  )
  on.exit(stop_answering(), add = TRUE)
  # Each page is waited for by polling, with wait_page()'s limit, not for Chrome's load event: a wait for that event
  # once ran on for over ten minutes, past its own limit, when the event did not come.
  for (address in c("about:blank", url)) {
    if (!identical(address, "about:blank")) {
      # The console a test reads starts here, once the page before has gone (page_console()).
      shared_app_env$opened[[rlang::obj_address(app)]] <- Sys.time()
    }
    session$Page$navigate(address, timeout_ = limit)
    wait_page(
      app,
      sprintf(
        "location.href === new URL(%s).href && document.readyState === 'complete'",
        encodeString(address, quote = "'")
      )
    )
  }
  tracer <- system.file("internal", "js", "shiny-tracer.js", package = "shinytest2")
  session$Runtime$evaluate(paste(readLines(tracer, warn = FALSE), collapse = "\n"), timeout_ = limit)
  app$wait_for_js("window.shinytest2 && window.shinytest2.ready === true")
  wait_page(app, sprintf("Shiny.shinyapp?.config?.sessionId && Shiny.shinyapp.config.sessionId !== '%s'", before))
  # The window size last, on the new page, and without shinytest2's own wait for Shiny: page_settle() waits.
  if (!all(unlist(app$get_window_size()) == c(width, height))) {
    app$set_window_size(width, height, wait = FALSE)
  }
  page_settle(app)
  invisible(app)
}
