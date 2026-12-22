---
paths:
  - "tests/**/*.R"
---

# Tests

Labels as in `r-code.md` (CRAN / house). Reasons and sources: `docs/standards.md`. How the tests are organised (the
four kinds of test file, their first lines, where each runs, how to run them): `tests/testthat/README.md`. Tests that
drive a browser: also `browser-tests.md`.

- **house:** coverage of at least 70% of lines (the gate's `tests` mode; the limit is
  `Config/quality-gate/coverage` in `DESCRIPTION`, which CI reads too; CRAN itself does not check coverage); a PR never
  lowers it. Every added runnable line in `R/` must run in a test (`new_lines`). `# nocov` is only for code that truly
  cannot run in a test, with the reason beside it. covr measures R code only; Shiny behaviour tests cover JS.
- **house:** testthat 3rd edition, BDD style: one test file per R file (`R/trace.R` → `tests/testthat/test-trace.R`);
  `describe("sm_trace()", { it("follows a link downstream", { ... }) })`, with `describe()` naming the function or
  behaviour and `it()` stating the expected behaviour in plain words; `# Given / # When / # Then` where it helps. Cover
  the happy path, edge cases, every bug fix and every argument check of an exported function (a test that it fails
  with a clear message), wherever the check is written. A plain checkmate type or choice check that only package code
  can trip, in an internal helper or in a helper of the recipes example app, needs no such test: no user reads its
  message and the test changes only when the assertion does. The assertion itself stays ([R code](r-code.md)). A
  refusal that is part of what a helper does (bad data, a step the map cannot take, an argument the app keeps) is
  behaviour and is tested.
- **house:** `expect_snapshot()` for printed output, generated HTML and error messages; review snapshot changes
  in the PR like code. Keep snapshots small (text, not images).
- **house:** `shiny::testServer()` for server logic; shinytest2 for what a user sees, and one "do X, then
  Y at once" test for each action (`browser-tests.md`).
- **house:** the tests CRAN skips live in files of their own, and nothing else does: `test-<name>-browser.R` (anything
  that starts Chrome), `test-<name>-snap.R` (`expect_snapshot()` only) and `test-<name>-extended.R` (long, detailed
  tests, and checks too slow for CRAN). A browser or extended file starts with its skip; a snapshot file has none. The
  table and the reasons are in the README; `test-helper-layout.R` fails a file that breaks this. An argument check
  inside `expect_error()` may stay in the plain file: it fails before Chrome starts.
- **house:** R CMD check on CI fails when the tests take longer than 180 s on Ubuntu with R release
  (`r-cmd-check.yaml`, its `test-time-limit`): move detailed tests to an `-extended.R` file or speed them up.
- **CRAN:** tests use only declared packages and guard Suggests (`skip_if_not_installed()`); no network; files go
  to `withr::local_tempdir()`; nothing is left behind; at most 2 cores (`tests/testthat.R` lowers `getOption("Ncpus")`,
  which testthat reads first, to two when a session has it higher).
- **house:** keep JS logic small and push decisions into R, where they can be unit-tested.
- **house:** each test file runs on its own: testthat runs the files in two processes at once
  (`Config/testthat/parallel`), in any order, so a file never relies on what another file set up or left behind.

## Merge evidence
- **house:** before a pull request, run `fast` and the test files of what changed (`gate tests --filter <name>`), and
  name them in it. Its CI then runs R CMD check on every system, all the tests, coverage and the check without
  Suggests, and must be green before the merge.
- **house:** a whole `tests` run that exits 0 is needed only for a big pull request, one that bundles several merged
  ones, or a branch CI does not cover ([CI rules](ci.md)). Only that run checks `new_lines`.
- `--steps` and `--no-coverage` runs are not evidence. Exit code 3 means all failing tests passed on re-run: it needs
  the package creator's acceptance. Before an agent reports done, run the evidence the change needs; report summary
  lines, failures and anything not run with its reason. Local results do not replace CI.
