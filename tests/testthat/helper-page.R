# Helpers for the tests that draw a widget in a real browser page (the binding's and the stage map's browser tests). They
# start no Chrome themselves: the calling test file begins with skip_without_chrome().

# Saves `widget` as a page with its files beside it, opens it in the shared Chrome and returns the page, with its
# console messages (warnings and errors) collected in `$messages`.
# `before` is JavaScript that runs before the page's own scripts: a stand-in for the parts of Shiny the binding talks to.
# `viewport`, as c(width, height) in pixels, sets the window's size before the page loads, so the first draw is at it.
open_widget <- function(widget, before = NULL, env = parent.frame(), viewport = NULL) {
  checkmate::assert_integerish(viewport, lower = 1, len = 2L, any.missing = FALSE, null.ok = TRUE)
  dir <- withr::local_tempdir(.local_envir = env)
  file <- file.path(dir, "map.html")
  htmlwidgets::saveWidget(widget, file, selfcontained = FALSE)
  page <- local_chrome_session(env)
  messages <- new.env()
  messages$seen <- character()
  page$Runtime$enable()
  page$Runtime$consoleAPICalled(function(message) {
    if (message$type %in% c("error", "warning")) {
      messages$seen <- c(
        messages$seen,
        paste(vapply(message$args, function(a) as.character(a$value %||% a$description %||% ""), ""), collapse = " ")
      )
    }
  })
  page$Runtime$exceptionThrown(function(message) {
    messages$seen <- c(messages$seen, paste("exception:", message$exceptionDetails$text))
  })
  if (!is.null(before)) {
    page$Page$enable()
    page$Page$addScriptToEvaluateOnNewDocument(source = before)
  }
  if (!is.null(viewport)) {
    page$Emulation$setDeviceMetricsOverride(
      width = viewport[[1]],
      height = viewport[[2]],
      deviceScaleFactor = 1,
      mobile = FALSE
    )
  }
  page$go_to(paste0("file://", file), timeout = browser_timeout / 1000)
  list(session = page, messages = messages)
}

# The value of a JavaScript expression in the page.
page_js <- function(page, js) {
  page$session$Runtime$evaluate(js, returnByValue = TRUE, awaitPromise = TRUE)$result$value
}

# Waits until the expression is true in the page: the page's own signal, never a fixed sleep.
wait_for_page <- function(page, js, timeout = browser_timeout) {
  deadline <- Sys.time() + timeout / 1000
  while (!isTRUE(page_js(page, js))) {
    if (Sys.time() > deadline) {
      stop(sprintf("The page never showed: %s", js), call. = FALSE)
    }
    Sys.sleep(0.05)
  }
  invisible(page)
}

# Default virtual key codes for common keys when `key_code` is not supplied explicitly.
key_codes <- c(
  Backspace = 8L,
  Tab = 9L,
  Enter = 13L,
  Escape = 27L,
  Space = 32L,
  ArrowLeft = 37L,
  ArrowUp = 38L,
  ArrowRight = 39L,
  ArrowDown = 40L
)

# A real key press (keyDown, then keyUp) through the browser's input domain, sent to the element with focus.
# `modifiers` is any subset of c("alt", "ctrl", "meta", "shift").
press_key <- function(app, key, modifiers = character(), code = key, key_code = 0L) {
  checkmate::assert_r6(app, "AppDriver")
  checkmate::assert_string(key, min.chars = 1L)
  checkmate::assert_character(modifiers, any.missing = FALSE)
  checkmate::assert_subset(modifiers, c("alt", "ctrl", "meta", "shift"))
  checkmate::assert_string(code, min.chars = 1L)
  checkmate::assert_count(key_code)
  if (key_code == 0L) {
    if (key %in% names(key_codes)) {
      key_code <- key_codes[[key]]
    } else if (nchar(key) == 1L) {
      key_code <- as.integer(charToRaw(toupper(key))[[1L]])
    }
  }
  mod_bits <- c(alt = 1L, ctrl = 2L, meta = 4L, shift = 8L)
  mod_mask <- sum(mod_bits[modifiers])
  session <- app$get_chromote_session()
  key_text <- if (identical(key, "Enter")) {
    "\r"
  } else if (identical(key, " ")) {
    " "
  } else {
    ""
  }
  for (type in c("keyDown", "keyUp")) {
    args <- list(
      type = type,
      key = key,
      code = code,
      modifiers = as.integer(mod_mask),
      windowsVirtualKeyCode = as.integer(key_code)
    )
    if (identical(type, "keyDown") && nzchar(key_text)) {
      args$text <- key_text
      args$unmodifiedText <- key_text
    }
    do.call(session$Input$dispatchKeyEvent, args)
  }
  invisible(app)
}
