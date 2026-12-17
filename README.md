# stagemap

<!-- badges: start -->
[![R-CMD-check](https://github.com/insightsurge/stagemap/actions/workflows/r-cmd-check.yaml/badge.svg)](https://github.com/insightsurge/stagemap/actions/workflows/r-cmd-check.yaml)
[![Development stage: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![R code coverage](https://codecov.io/gh/insightsurge/stagemap/graph/badge.svg)](https://app.codecov.io/gh/insightsurge/stagemap)
<!-- badges: end -->

A missing arrow is easy to overlook in a flowchart, and a tracking table can fall behind the specification. `stagemap` keeps cards, links and stages in R tables, draws them as a map and checks them in code. The map shows in the R console viewer, in Quarto and R Markdown documents and in Shiny apps.

<img src="man/figures/readme-pharma.png" width="720" alt="A map titled Analysis traceability with five stage columns (Requirement, Specification, Program, Test, Result) and four lane rows (Dosing, Safety, Efficacy, Reporting), shown at moment 5 of 5. Arrows of four kinds join the cards, and several cross from one lane to another. A player at the top right, marked in orange, has Play, Back, Next and Reset buttons and a list of five moments. The Severity check run card shows failed.">

The map plays as a story: press Play, or moment through it with Back and Next, and the cards change as each stage is reached. Two cards stand out: "List subjects by site" has no link, and the Efficacy program has no test. Several arrows cross from one lane to another.

## Installation

stagemap needs R 4.1.0 or later. Install the development version from GitHub.

```r
# install.packages("pak")
pak::pak("insightsurge/stagemap")
```

## A first map

Where each card follows at most one other, one table makes a map: in the cards, `after` holds the id of the card that a card follows, and each id there draws a plain arrow from that card. `add_links()` adds arrows with a kind or a label, arrows that go back and a second arrow into a card.

```r
library(stagemap)

cards <- data.frame(
  id = c("draw", "label", "test", "report"),
  label = c("Take the blood sample", "Label the tube", "Run the test", "Send the result"),
  stage = c("Collect", "Collect", "Test", "Report"),
  lane = c("Clinic", "Clinic", "Lab", "Clinic"),
  after = c(NA, "draw", "label", "test")
)

stage_map(cards)
```

A larger map takes more tables. Six small tables describe the map: the cards, the links between them, the kinds of link, the stages, the moments of the player and the changes each moment makes to the cards.

```r
library(stagemap)

cards <- data.frame(
  id = c(
    "req_dur", "req_ae", "req_eff", "req_site",
    "spec_dur", "spec_ae", "spec_eff",
    "prog_adsl", "prog_adae", "prog_adeff",
    "test_dur", "test_ae", "test_tbl",
    "run_dur", "run_ae", "run_tbl"
  ),
  label = c(
    "Treatment duration in days", "Flag severe adverse events", "Response at week 12", "List subjects by site",
    "ADSL: TRTDURD", "ADAE: severity flag", "ADEFF: response flag",
    "adsl.R", "adae.R", "adeff.R",
    "One-day stay gives 1", "Grade 3 and above is severe", "AE table matches the listing",
    "Duration check run", "Severity check run", "Table check run"
  ),
  stage = rep(c("requirement", "specification", "program", "test", "result"), c(4, 3, 3, 3, 3)),
  lane = c(
    "Dosing", "Safety", "Efficacy", "Reporting",
    "Dosing", "Safety", "Efficacy",
    "Dosing", "Safety", "Efficacy",
    "Dosing", "Safety", "Reporting",
    "Dosing", "Safety", "Reporting"
  ),
  status = c("done", "done", "done", "waiting", rep("waiting", 12))
)
links <- data.frame(
  from = c(
    "req_dur", "req_ae", "req_eff",
    "spec_dur", "spec_ae", "spec_eff", "spec_dur", "prog_adsl",
    "prog_adsl", "prog_adae", "prog_adae", "prog_adsl",
    "test_dur", "test_ae", "test_tbl"
  ),
  to = c(
    "spec_dur", "spec_ae", "spec_eff",
    "prog_adsl", "prog_adae", "prog_adeff", "prog_adae", "prog_adeff",
    "test_dur", "test_ae", "test_tbl", "test_tbl",
    "run_dur", "run_ae", "run_tbl"
  ),
  kind = c(
    rep("specified", 3),
    rep("built", 5),
    rep("tested", 4),
    rep("result", 3)
  )
)
kinds <- data.frame(
  id = c("specified", "built", "tested", "result"),
  label = c("Specified by", "Built as", "Tested by", "Run gave"),
  line = c("solid", "dashdot", "dotted", "dashed")
)
stages <- data.frame(
  id = c("requirement", "specification", "program", "test", "result"),
  label = c("Requirement", "Specification", "Program", "Test", "Result")
)
moments <- data.frame(
  id = c("agreed", "specified", "built", "tested", "run"),
  label = c("Requirements agreed", "Specifications written", "Programs built", "Tests written", "Tests run"),
  stage = stages$id,
  text = c(
    "Four requirements are agreed with the study team.",
    "Three of them get a specification. One has none yet.",
    "Each specification becomes a program. ADAE also uses the duration rule, and ADEFF reads ADSL.",
    "Each program gets a test. One program has none.",
    "The duration check passes, the severity check fails and the table check is still running."
  )
)
changes <- data.frame(
  moment = c(rep("specified", 3), rep("built", 3), rep("tested", 3), rep("run", 3)),
  card = c(
    "spec_dur", "spec_ae", "spec_eff", "prog_adsl", "prog_adae", "prog_adeff",
    "test_dur", "test_ae", "test_tbl", "run_dur", "run_ae", "run_tbl"
  ),
  status = c(rep("done", 9), "done", "failed", "active")
)
map <- stage_map(cards, stages, title = "Analysis traceability") |>
  add_links(links, kinds = kinds) |>
  add_moments(moments, changes = changes, intro = "Follow one analysis from requirement to result.")

map
```

## Your own colours

A map follows the colours of the page it is on. To give it your own, pass `map_theme()` to any map: three colours and a font are enough, and the other colours, for light and dark, are worked out from them.

```r
stage_map(cards, stages, theme = map_theme(accent = "#b03a2e", font = "Inter"))
```

Set `options(stagemap.theme = map_theme(...))` once to theme every map in a document or app.

A themed map follows the page's light or dark mode too. To keep one mode whatever the page does, such as a dark map on a light page, add `mode = "dark"` (or `"light"`) to `map_theme()`.

## One moment more

Ask the same `map` object which requirement has no specification, which program has no test, or what one requirement reaches downstream.

```r
sm_unlinked(map, stages = "requirement", linked_to = "specification")
#>         id                 label       stage      lane
#> 1 req_site List subjects by site requirement Reporting

sm_unlinked(map, stages = "program", linked_to = "test")
#>           id   label   stage     lane
#> 1 prog_adeff adeff.R program Efficacy

sm_trace(map, "req_ae")[, c("id", "stage", "direction", "distance")]
#>          id         stage  direction distance
#> 1    req_ae   requirement      start        0
#> 2   spec_ae specification downstream        1
#> 3 prog_adae       program downstream        2
#> 4   test_ae          test downstream        3
#> 5  test_tbl          test downstream        3
#> 6    run_ae        result downstream        4
#> 7   run_tbl        result downstream        4
```

## Why

A week before a review, a programmer is asked which study requirements have no test. When the links live in a slide and a spreadsheet, the answer means cross-checking by hand. With cards and links in R, the map and the checks read the same tables, so the answer is a function call and a highlighted card. The map and the checks help reviewers inspect links; qualification of the software stays with your own procedures.

## Exports

| Job | Functions |
| --- | --- |
| Draw | `stage_map()`, `date_map()` (experimental), `relay_map()` (experimental), `add_links()`, `add_zones()`, `add_moments()`, `add_variants()` (experimental), `add_items()` (experimental) |
| Theme | `map_theme()`: a map's colours, fonts and corner radius, as `theme =` on any map, or once with `options(stagemap.theme = )` |
| Switches | `map_options()`: how a map looks and behaves (orientation, motion, legend, density and more), as `options =` on any map, or once with `options(stagemap.options = )` |
| Ask | `sm_trace()`, `sm_unlinked()`, `sm_path()`, `sm_check()`, `sm_compare()`, `summary()` |
| Read back | `sm_tables()` (the tables a map holds), `sm_code()` (the R code that builds it) |
| Shiny | `sm_output()`, `sm_render()`, `sm_proxy()`, `sm_select()`, `sm_highlight()`, `sm_show()` (experimental), `sm_hide()` (experimental), `sm_enable()` (experimental), `sm_disable()` (experimental), `sm_focus()` (experimental), `sm_fold()` (experimental), `sm_unfold()` (experimental), `sm_moment()`, `sm_variant()` |
| Examples | `stagemap_example()`: list the example apps, or run one by name |

Read the [Get started](https://insightsurge.github.io/stagemap/articles/stagemap.html) article (`vignette("stagemap")`) for zones, moments and Shiny, or run the demo app with `stagemap_example("shiny-demo")`; `stagemap_example()` lists the example apps, such as `"recipes"`, where you draw a recipe as a stage map, a date map or a relay over the same data (two side by side with Compare), change a map's code and theme beside the map, copy it with "Copy code" or as a whole app with the map in a Shiny module with "Copy Shiny module", and see the inputs a Shiny app receives, what the map's checks find, the map read back with `sm_tables()` and `sm_code()`, and what the Shiny verbs do.

## Status

Early development; `stagemap` is the working name, and the package is not on CRAN. Experimental: `date_map()`, `relay_map()`, `add_variants()`, `add_items()`, the `"dates"` and `"relay"` layouts, the `focus_column` argument of `stage_map()`, the `flow`, `density`, `full_screen`, `routing` and `item_bands` switches of `map_options()`, `sm_focus()`, `sm_fold()`, `sm_unfold()`, `sm_moment()`, `sm_variant()`, `sm_show()`, `sm_hide()`, `sm_enable()`, `sm_disable()`, the `focus`, `folded`, `full_screen` and `paused` fields of `input$<id>_state`, and the `input$<id>_hovered` Shiny input. The rest is meant to stay, but names and arguments can still change before the first release. The package does not write static images; [the scope page](https://github.com/insightsurge/stagemap/blob/main/docs/scope.md) lists what is planned and not built.

The coverage badge counts the R code the tests run. The JavaScript engine that draws the maps in the browser is tested there and is not part of that figure.

## Contributing

Open an issue with one of the issue forms before starting work. The contributing guide is in
[`.github/CONTRIBUTING.md`](https://github.com/insightsurge/stagemap/blob/main/.github/CONTRIBUTING.md).

## Licence

MIT © Harsh Verma.
