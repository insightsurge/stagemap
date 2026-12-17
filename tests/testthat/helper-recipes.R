# The recipes app (inst/examples/recipes/) in a real browser: what its three browser test files share. Its areas and
# how they fold, resize and stack are in test-recipes-layout-browser.R; its controls (Checks, Events, the keyboard, the
# theme, Reset, the picker, Compare) in test-recipes-controls-browser.R; and "do X, then Y at once" in
# test-recipes-races-browser.R. Nothing here starts a browser until a test asks.
#
# Each file says how it gets the app, as `page`: the first two share one app for the file (shared_app(),
# helper-shiny.R), opened afresh for each test; the races file starts a fresh app for each test (recipes_fresh()).

# The folder of the recipes app.
recipes_dir <- function() system.file("examples", "recipes", package = "stagemap")

# The title of the recipe `id`, as its code writes it.
recipes_title <- function(id) {
  recipes <- new.env(parent = asNamespace("stagemap"))
  sys.source(file.path(recipes_dir(), "recipes.R"), envir = recipes)
  recipes$recipes_all()[[id]]$parts$args$title
}

# Starts the recipes app, stopped when `env` ends. The app's own file names the package by asNamespace(), which the
# test driver's local-package loading does not cover, so a small app of its own attaches the package first and then
# runs the example's folder.
recipes_start <- function(env, width, height) {
  wrapper <- withr::local_tempdir(.local_envir = env)
  writeLines(
    c("library(stagemap)", sprintf("shiny::shinyAppDir(%s)", deparse(normalizePath(recipes_dir())))),
    file.path(wrapper, "app.R")
  )
  app_driver(wrapper, env = env, width = width, height = height)
}

# A `page` that starts a fresh app for the calling test, stopped when the test ends.
recipes_fresh <- function(width = 1440, height = 900, env = parent.frame(), ...) {
  recipes_start(env, width, height)
}

# The app from `page` on the recipe `recipe`, once its code is drawn.
open_recipes <- function(page, recipe = "overnight", width = 1440, height = 900, env = parent.frame()) {
  app <- page(width = width, height = height, env = env)
  app$set_inputs(recipe = recipe, wait_ = FALSE)
  app$wait_for_js("document.querySelector('#rc-code button.rc-key[data-key=\"2\"]') !== null")
  app
}

# The recipe "validation" once its map is drawn.
open_validation <- function(page, width = 1440, height = 900, env = parent.frame()) {
  app <- open_recipes(page, "validation", width = width, height = height, env = env)
  app$wait_for_js("document.querySelector('#map [data-card=\\\"code_fn\\\"]') !== null")
  page_settle(app)
  app
}

# The app from `page` on any recipe, also one whose chain is a single call (open_recipes() waits for a second).
open_on <- function(page, recipe, width = 1440, height = 900, env = parent.frame()) {
  app <- page(width = width, height = height, env = env)
  app$wait_for_js("document.querySelectorAll('#map [data-card]').length > 0")
  if (recipe != "sample") {
    app$set_inputs(recipe = recipe, wait_ = FALSE)
    app$wait_for_js(sprintf("document.querySelector('#recipe').value === '%s'", recipe))
  }
  page_settle(app)
  app
}

# What the JavaScript `js` returns as JSON text, as a list.
page_json <- function(app, js) jsonlite::fromJSON(app$get_js(js), simplifyVector = FALSE)

# The box of the element `selector` names: left, top, width, height, bottom and right, rounded.
area_box <- function(app, selector) {
  page_json(
    app,
    sprintf(
      "(() => { const r = document.querySelector('%s').getBoundingClientRect();
      return JSON.stringify({ left: Math.round(r.left), top: Math.round(r.top), width: Math.round(r.width),
        height: Math.round(r.height), bottom: Math.round(r.bottom), right: Math.round(r.right) }); })()",
      selector
    )
  )
}

# TRUE when the element `selector` names is in the page and drawn.
shown_now <- function(app, selector) {
  app$get_js(sprintf(
    "(() => { const e = document.querySelector('%s'); return e !== null && e.getClientRects().length > 0; })()",
    selector
  ))
}

# The id of the element that has focus, or its text when it has no id.
focused_on <- function(app) app$get_js("document.activeElement.id || document.activeElement.textContent.trim()")

# A click as a person's click is, on the element `selector` names.
tap <- function(app, selector) {
  app$run_js(sprintf(
    "(() => { const e = document.querySelector('%s'); e.focus(); e.dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 })); })()",
    selector
  ))
}

# The title of the recipe, as the code shows it.
shown_title_js <- "document.querySelector('#rc-code button.rc-key[data-key=\"1:title\"]').textContent"

# TRUE when a card of the map is wholly inside the phone's pinned map block.
card_in_view_js <- paste0(
  "(() => { const c = document.querySelector('#map [data-card]'); if (!c) return false; ",
  "const r = c.getBoundingClientRect(); const m = document.querySelector('#rc-mapblock').getBoundingClientRect(); ",
  "return r.top >= m.top && r.bottom <= m.bottom + 1; })()"
)

# Draws the recipe as a stage map (a recipe of more than one kind may open as another), once its code says so.
as_stage_map <- function(app) {
  tap(app, "button.rc-kind[data-kind=stage]")
  wait_page(app, "document.querySelector('#rc-code pre')?.textContent.startsWith('stage_map(')")
}
