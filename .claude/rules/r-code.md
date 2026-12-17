---
paths:
  - "R/**/*.R"
  - "tools/**/*.R"
  - "inst/examples/**/*.R"
---

# R code

Labels: **CRAN** = CRAN policy, Writing R Extensions or R CMD check (no exceptions); **house** = our standard
(a justified exception needs a comment saying why). Reasons and sources: `docs/standards.md`.

## Formatting
- **house:** after editing R files, run `air format .`; the gate's `air` step fails on unformatted code.

## Arguments and messages
- **house:** every function (exported and internal) starts with `checkmate::assert_*()` calls, one per argument,
  before any other work. Use the strictest check that fits (`assert_string()`, `assert_flag()`, `assert_count()`,
  `assert_number(lower =, upper =)`, `assert_choice(kind, link_kinds)`, `assert_character(min.chars = 1,
  any.missing = FALSE)`, `assert_class()`, `assert_function()`, `assert_list(names = "unique")`,
  `assert_file_exists()`, `assert_path_for_output()`) and say what `NULL` means with `null.ok = TRUE`. Several
  arguments can share `checkmate::makeAssertCollection()`. Functions without arguments need none.
- **house (exception):** an internal helper that runs once per node or per recursion step, and is called only
  from a function that has already asserted the same inputs (for example a per-node check inside a layout
  function), may skip its own assertions to keep large checks fast. Top-level helpers need a one-line
  comment above the function. Inner closures (named helpers and anonymous callbacks) inherit this exception
  when consuming their enclosing function's checked inputs; they need no repeated comment. Entry points
  and every other function keep their assertions.
- **house:** every other message, warning and error uses cli (`cli::cli_abort()`, `cli::cli_warn()`,
  `cli::cli_inform()`), with the argument or value named in the message. Give cli conditions package-specific classes:
  `stagemap_error`, `stagemap_warning`, `stagemap_message`. Checkmate assertion errors keep their own classes.
- **CRAN (Cookbook):** no `print()` or `cat()` for messages (lintr flags them; a `print()` method may print with
  `# nolint: undesirable_function_linter.` and a reason).

## Dependencies
- **house:** call other packages as `pkg::fn()`. `@importFrom` only for operators (such as `%||%`), and only in
  `R/stagemap-package.R`; never `@import` a whole package.
- **CRAN:** every package used is declared in `DESCRIPTION` (R CMD check warns otherwise); strong dependencies
  must be on CRAN. **house:** keep `Imports` minimal; each additional import needs a reason.
- **house:** code, examples and tests run on the oldest R in `Depends` (now 4.1.0): no base R functions added later,
  such as `%||%` (base R from 4.4; take it from a package, as above). Only CI's oldest-R jobs catch them.
  Optional features use `Suggests` and check with `rlang::check_installed()` or `requireNamespace()` before use
  (CRAN also checks without Suggests).
- **CRAN:** no `library()`, `require()` or `attach()` in package code.

## Behaviour
- **CRAN:** write only to `tempdir()` or a path the user passes; never the home directory or the clipboard.
- **CRAN:** no side effects on load or attach (`.onLoad()` registers things only); do not modify the global
  environment. Restore anything you change (`options()`, `par()`, working directory, environment variables)
  with `on.exit()` or `withr::local_*()`.
- **CRAN:** no network access in code, examples, tests or vignettes; nothing is downloaded at runtime.
  All assets ship in `inst/` (no CDN).
- **CRAN:** no `:::` into other packages, no `.Internal()`, no changing another package's namespace, and no `<<-`
  into the global environment. Use at most 2 cores, `TRUE`/`FALSE` rather than `T`/`F`, and no `q()`.
  Do not call `set.seed()` inside functions (take a `seed` argument), `options(warn = -1)` or `installed.packages()`.
- **CRAN:** send no data about the user's session anywhere.
- **CRAN:** R code is ASCII only: write other characters as `"\uXXXX"`.
- **house:** every map is themeable with `map_theme()`: a new map function, layout or change to a map takes `theme`
  (its own argument, or through `...` to `stage_map()`) and draws in the theme's colours and font in light and dark.
  The test "the rule that every kind of map is themeable" in `tests/testthat/test-map_theme.R` fails for a map
  function without it; add the new map to the browser test in `tests/testthat/test-map_theme-browser.R`.
- **house:** every map function takes `class` (its own argument, or through `...` to `stage_map()`), checked and
  passed to the widget's root element. The test "the rule that every kind of map takes class" in
  `tests/testthat/test-stage_map.R` fails for a map function without it; add the new map to the browser test in
  `tests/testthat/test-stage_map-browser.R`.
- **house:** names: snake case, no camelCase aliases; `use_*()` is only for project setup. Check each new exported
  name against base R, shiny, bslib and ggplot2 first. Functions that draw a map are `<kind>_map()`; functions that
  act on a map are `sm_*` (`add_*()` adds layers; `map_theme()` themes; `stagemap_example()` runs examples).

## The surface
What a developer's code can depend on only grows. Reasons and the pass rules:
[tools/README.md](../../tools/README.md#the-surface-baseline).
- **house:** `R/registry.R` holds what the engine's contract does not say: which lists of values may grow, which
  arguments change the drawing, the reserved column names and the fields of the Shiny inputs. A new argument, value
  list, reserved name or Shiny field goes there first; `tests/testthat/test-registry.R` checks it against the code.
- **house:** a new argument goes after `...`, or at the end of a function without `...`, and has a default.
- **house:** after an addition, run `Rscript tools/surface-accept.R` and commit
  `tests/testthat/_surface/baseline.json`; never edit it by hand. `tools/check-release.R` fails on a baseline that
  lacks an addition.
- **house:** anything else fails `tests/testthat/test-surface.R`. A deliberate break needs the package creator's word,
  `--break "<reason>"`, which writes `tests/testthat/_surface/breaks.md`, and a NEWS entry.

## Shiny apps (the widget in Shiny, and any app the package ships)
The page changes at once and the server answers a moment later, so a click can act on an earlier state. Debounced
inputs, Copy of code the server generates, controls the server sets back and frames that load later all open that gap.
Reasons: `docs/standards.md`, section 3, "Shiny apps". The page side of each rule is in `js-css.md`.
1. **house:** the server holds the truth: what the app copies, builds or shows as a result (code, a map, a check)
   comes from server state, never from values read in the page. A control may show a choice the server hasn't had
   yet. Example: Copy copies the text of `output$map_code`, drawn from the server's `map()`, not the controls' values.
2. **house:** an action collects waiting inputs first: Copy, Download, Build and Check send any input still waiting
   (a debounced input, typing that hasn't paused) before their own event, and so does a choice that redraws those
   inputs (another map or theme); the server applies them first (a higher observer `priority`) and answers the action
   only after that.
3. **house:** never echo the control the user just used: when two controls show the same choice, the server updates
   only the other one. Only the user's own changes count as choices: not a value the server set, not the value a
   control reports when it is drawn again, and not an input nested inside a linked control (only the control's own
   input counts). Example: a change of `input$stage` calls `updateSelectInput(session, "stage_list", selected =
   input$stage)` and leaves `stage` alone.
4. **house:** a late answer can't undo a newer choice: an update the server sends to a control carries the revision of
   the choice it answers, and the page ignores one older than its latest choice; a control that has sent no revision
   yet counts as revision 0. Inputs drawn again carry the number of their drawing, so the server drops an edit from
   an older one. Example: `session$sendInputMessage("stage_list", list(value = stage(), revision = revision))`.
5. **house:** busy means "until my own result is drawn": a busy button stays busy until its output shows the mark of
   its own click and any frame in it has loaded, or the output shows an error; not until Shiny goes idle. The click
   number is kept with the result it built, never read again from the input.

The test for these rules ("do X, then Y at once") is in `tests.md`.
