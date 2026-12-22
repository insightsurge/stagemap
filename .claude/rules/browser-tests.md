---
paths:
  - "tests/testthat/*-browser.R"
  - "tests/testthat/helper-{chrome,page,recipes,shiny,wait}.R"
  - "tests/testthat/apps/**"
---

# Browser tests

Labels as in `r-code.md` (CRAN / house). The rules for every test are in `tests.md`; the shared helpers and how to
widen the gap between page and server are in `tests/testthat/README.md`.

- **house:** **shinytest2** for every behaviour a user sees (renders, highlighting, selection, filtering, light/dark):
  apps in `tests/testthat/apps/<name>/app.R` or a function passed to `AppDriver$new()`; `withr::defer(app$stop())`.
  Assert on values, DOM state, `data-*` attributes, the `role="status"` text and engine state read with
  `app$get_js()`; screenshots only when nothing else can show it.
- **CRAN:** no shinytest2 or chromote test runs on CRAN or without Chrome: the file's first expression is
  `skip_without_chrome()`, and a shinytest2 test also skips without shinytest2. CRAN has asked that no package uses
  Chrome when tested on CRAN.
- **house:** wait for the server's answer, not for the page to change: an older page may already hold the text you
  wait for. Wait until the output is no longer busy (`aria-busy`) and carries the stamp of this request (`shiny.md`),
  with `wait_page()`; for a slow button, click it and read its click number in one `app$get_js()`, then wait for that
  number. A Shiny silent validation error (a `shiny:error` with an empty message) is not the answer. Never
  `app$set_inputs()` an input to the value it already has: shinytest2 then waits 30 s for an output change that never
  comes, silently; check the value instead. Wait until nothing else is drawing before a check, so another output's
  redraw can't make it pass by chance.
- **house:** a browser test never depends on how fast the machine is. Use the shared waits (`helper-wait.R`):
  - wait for the very thing the test reads next, not for a signal that comes with something else (a form being shown,
    not what it is about; the server's acknowledgement, not an output or a pick that has its own path);
  - `wait_page()` wants its condition on two polls in a row; `page_settle()` follows a change nothing announces (a new
    width, a redraw on a later frame); `wait_spot()` gives a position to click or tap once the element rests there;
  - compare counts (listeners, nodes) only between settled moments, and make what depends on the layout at the last
    draw the same at both, without dropping what a redraw would throw away;
  - open pages with `app_driver()` or `local_chrome_session()`, which keep every tab visible: a hidden tab runs no
    animation frame and slows its timers. A driver for an app that keeps something in the browser clears it before the
    page loads: tabs share one Chrome, and a port used again is the same origin;
  - a time limit that a test expects to pass leaves a slow machine room: seconds more than the fast case needs;
  - before fixing a flaky test, make it fail by forcing the late step (hold the frames, the messages or the answer),
    and say in the pull request how.
- **house:** "do X, then Y at once": every action in a Shiny app or view the package ships (Copy, Download, Build,
  Check, a busy button) gets one browser test that changes something and fires the action without waiting for the
  server in between, then checks the action used the change (the rules it tests: `shiny.md`). Example: set a colour
  input and click Copy in one `app$run_js()` call, then expect the copied code to have the new colour. A test that waits
  for each step to settle can't catch these bugs.
- **house:** the tests of a browser file that drive the same app may share it with `shared_app()` (`helper-shiny.R`),
  which opens it afresh for each test; they must then pass in any order (check: run them reversed and shuffled). A "do
  X, then Y at once" test, a leak count, a test of how an app starts and one that stops its app start their own, and so
  does an app that keeps state in its R process outside `server()`.
