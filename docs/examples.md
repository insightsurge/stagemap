# Example apps and test apps

For contributors: which app shows what, which test covers it, and what to update with it. The rules for Shiny apps are
in the [R code rules](../.claude/rules/r-code.md#shiny-apps-the-widget-in-shiny-and-any-app-the-package-ships), the
[JS and CSS rules](../.claude/rules/js-css.md) and the [test rules](../.claude/rules/tests.md); how the tests are
organised and run is in [`tests/testthat/README.md`](../tests/testthat/README.md).

## The apps

Example apps ship with the package, in `inst/examples/`; `stagemap_example()` lists them and runs one by name. Test
apps live in `tests/testthat/apps/` and exist for the browser tests.

| App | Folder | What it shows | Needs | Covered by |
|---|---|---|---|---|
| `recipes` | `inst/examples/recipes/` | pick a recipe and draw it as each kind of map it lists (stage map, dates, relay), two side by side; see its map and code, change the arguments and the look, copy the code or a Shiny module; the Data view marks the columns each kind needs, draws or leaves out; the inputs a map sends, the checks with the map read back (`sm_tables()`, `sm_code()`), and buttons for the Shiny verbs | `shiny` | `tests/testthat/test-recipes.R`, `tests/testthat/test-recipes-app.R`, `test-recipes-app-extended.R`, `tests/testthat/test-recipes-layout-browser.R`, `test-recipes-controls-browser.R`, `test-recipes-races-browser.R`, `tests/testthat/test-example.R` |
| `shiny-demo` | `inst/examples/shiny-demo/` | a made-up garden shed: the grid, dates and relay layouts, with items on the relay; the select, highlight, show, hide, enable and disable verbs, the three checks and the inputs, by hand | `shiny` | "the demo app" in `tests/testthat/test-stage_map-shiny-browser.R`; `tests/testthat/test-example.R` |
| `stage-map-verbs` | `tests/testthat/apps/stage-map-verbs/` | one map with moments and two variants, a button for each of those six verbs and for `sm_moment()` and `sm_variant()`, and every input written as JSON | `shiny`, `jsonlite` | `tests/testthat/test-stage_map-shiny-browser.R` |
| `stage-map-start` | `tests/testthat/apps/stage-map-start/` | a map whose first draw the verbs set on the widget (a pick, a fold, a focus and a moment), with every input written as JSON | `shiny`, `jsonlite` | `tests/testthat/test-stage_map-shiny-browser.R` |
| `stage-map-engine` | `tests/testthat/apps/stage-map-engine/` | focus, fold, focus_column, flow, density and full screen | `shiny`, `jsonlite` | `tests/testthat/test-stage_map-shiny-browser.R` |
| `shiny-practices` | `tests/testthat/apps/shiny-practices/` | maps built on the server: `renderUI()`, `insertUI()`, modules, tabs (also ones hidden when the page loads, with 150 queued commands), hidden containers (an accordion panel among them), a modal, background tasks, page scripts, a Content-Security-Policy, bookmarking and leak counts, also for `relay_map()` and `date_map()` | `shiny`, `jsonlite`, `htmlwidgets`, `promises` | `tests/testthat/test-shiny-browser.R` |
| `stage-map-keep-pick` | `tests/testthat/apps/stage-map-keep-pick/` | a pick kept across folds and moments: numeric ids, moments that hide, move and restyle cards | `shiny`, `jsonlite` | `tests/testthat/test-stage_map-shiny-browser.R` |
| `stage-map-drop` | `tests/testthat/apps/stage-map-drop/` | a map with the default `outside_click = "drop"` beside two buttons whose observers send `sm_select()` | `shiny`, `jsonlite` | `tests/testthat/test-stage_map-shiny-browser.R` |
| `stage-map-wrappers` | `tests/testthat/apps/stage-map-wrappers/` | a grid `stage_map()`, `relay_map()` and `date_map()` in plain UI, `renderUI()`, `insertUI()`/`removeUI()`, `conditionalPanel()`, nested modules, modules added while the app runs, a tab hidden at load, a tab added later and a modal, each with `map_theme()`, the verbs and every input; full screen in the plain app, the tabs and the modal | `shiny`, `jsonlite` | `tests/testthat/test-stage_map-wrappers-browser.R` |

The browser tests also need `shinytest2`, `chromote`, `withr` and Chrome or Chromium, and skip without them.

To run an app from a source checkout, load the package first:

```r
devtools::load_all()
stagemap_example("recipes")
shiny::runApp("tests/testthat/apps/stage-map-verbs")
```

## Add an app

An example app:

1. `inst/examples/<name>/app.R`, using made-up data and nothing from the network.
2. In `R/example.R`: a line in `example_about` and a bullet in the help of `stagemap_example()`; then
   `devtools::document()`.
3. In `tests/testthat/test-example.R`, the app names written out in the tests.
4. Tests of what a user sees, with `app_driver()`, and one "do X, then Y at once" test for each action
   ([test rules](../.claude/rules/tests.md)).
5. `inst/COPYRIGHTS` and the
   [acceptance checklist](../.claude/rules/bundled-files.md#acceptance-checklist-for-every-new-shipped-file).
6. `README.md`, `vignettes/stagemap.Rmd` where they name the apps, `NEWS.md`, and a row in the table above.

A test app:

1. `tests/testthat/apps/<name>/app.R`, with a header comment that says what it is for, writing what the server saw to a
   text output.
2. Tests in a `-browser.R` file that open it (`open_app()` in `tests/testthat/test-stage_map-shiny-browser.R`).
3. A row in the table above.

## Change an exported function

Go through these in order; skip a step the change does not touch.

1. The function in `R/`, its argument checks and roxygen; then `devtools::document()`. Never edit `man/` or
   `NAMESPACE` by hand.
2. Its tests: `tests/testthat/test-<name>.R`, with the `-browser.R`, `-snap.R` or `-extended.R` file where it fits.
3. A new argument of `stage_map()` or an `add_*()` function: `R/sm_tables.R` and `R/sm_code.R`, so a map
   reads back and its code is written again.
4. A new use of an engine command, event or file: `kit_relied_on` in `tests/testthat/helper-kit.R`.
5. The recipes app: a new argument of `stage_map()` or an `add_*()` function gets a note in `recipe_arg_notes()`
   (`inst/examples/recipes/recipes.R`). A new map function or layout is a row of `recipe_kinds`, with what it sets
   aside in `recipe_kind_effects`, and recipes list it in their `kinds`.
6. The other apps that call it: `inst/examples/shiny-demo/app.R` and the test apps, with their tests.
7. `_pkgdown.yml` (a new help topic), the table of exports and the other text in `README.md`,
   `vignettes/stagemap.Rmd`, `docs/scope.md`, `NEWS.md`.
8. The surface: a new argument, value list, reserved column or Shiny field in `R/registry.R`, then
   `Rscript tools/surface-accept.R` ([the surface baseline](../tools/README.md#the-surface-baseline)).

## Which test catches what

| Miss | What fails |
|---|---|
| `man/` or `NAMESPACE` not regenerated; an export without `@returns` | the gate's `fast` mode (`tools/README.md`) |
| a new help topic left out of `_pkgdown.yml` | the pkgdown index check in the gate's `fast` mode |
| an added line in `R/` that no test runs | `new_lines` in the gate's `tests` mode |
| a new argument of `stage_map()` that does not read back | "map_parts()" in `tests/testthat/test-sm_tables.R` |
| a new argument of `stage_map()` or `add_links()` with no note in the recipes app | "recipe_args()" in `tests/testthat/test-recipes.R` |
| a changed list of `stage_map()` arguments, seen in its error message | the snapshot in `tests/testthat/test-stage_map-snap.R` |
| the bundled engine no longer has a name listed in `kit_relied_on` | `tests/testthat/test-kit.R` |
| an argument of a map or theme function with no entry in `R/registry.R`; a Shiny field or its empty value left out of it | `tests/testthat/test-registry.R` |
| an argument, default, value, column or Shiny field renamed, removed or changed | `tests/testthat/test-surface.R` |
| an addition not yet written to the surface baseline (only before a release) | `Rscript tools/check-release.R` |
| an example app with no line in `example_about`, or whose app object cannot be built | `tests/testthat/test-example.R` |
| a recipe that no longer builds, or whose copied code does not run | `tests/testthat/test-recipes.R` |
| a recipe that does not draw in a kind it lists, or does not come back the same after a switch | "recipe_set_kind()" in `tests/testthat/test-recipes.R` |

Nothing fails when a new function or verb is missing from an app, from the table of exports in `README.md`, from
`NEWS.md` or from this page, or when a path named on this page no longer exists, and until the release check runs
nothing fails on an addition missing from the surface baseline. Check those by hand.
