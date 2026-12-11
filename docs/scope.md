# stagemap: scope

stagemap draws **relation maps**: things placed by stage and, where it helps, by lane, joined by
**typed links** (each kind of link has its own style and a legend entry). The package is an `htmlwidgets` widget: it
draws the map in the browser with a bundled JavaScript (D3) engine, and R functions trace and check the map. This page
says what the package does, what is planned but not built, and what it leaves to other tools.

## Views

| View | How | Examples |
|---|---|---|
| Column map and swimlanes | `stage_map()`: stages across and lanes down, or stages down with `map_options(orientation = "portrait")`; links may go backwards | Who built each piece of work and who reviewed it; a study's programming flow across teams; a pull request's path |
| Traceability map | `stage_map()` with a status on each card; `sm_unlinked()` lists the gaps | Requirements to specifications, programs, tests and results; endpoints to analyses, datasets and outputs |
| Board (experimental) | `board_map()`: one column for each status (a row in portrait) | Where each piece of work stands |
| Levels (experimental) | `level_map()`: each lane a band flowing into one card | Workstreams that feed one release |
| Dates (experimental) | `date_map()`: lanes by days, without links | A study's start-up over a few weeks |
| Relay (experimental) | `relay_map()` with `add_items()`: items passing from card to card, one line for each pair of cards | Parcels between depots; garments through a laundry; repairs between benches |

## Questions answered in code

| Question | Function |
|---|---|
| What is upstream or downstream of a card, and so what a change to it can affect? | `sm_trace()` |
| Which cards have no link? | `sm_unlinked()` |
| Which cards of a stage have no direct link to another stage? | `sm_unlinked(stages =, linked_to =)` |
| How does one card lead to another? | `sm_path()` |
| Where are the gaps: no link, a dead end, a loop, a card done before its input? | `sm_check()` |
| What changes between two variants? | `sm_compare()` |

Each returns a data frame, so it can go into a report or a test.

## Where maps show

The R console viewer, Quarto and R Markdown documents, Shiny apps (with inputs the map sends and functions that change
it from the server) and pkgdown articles. The package works offline: the drawing engine and everything else it draws
with ship inside it. A map follows the page's colours and font, or takes its own from `map_theme()`; built-in styles
are planned as presets of that function.

## Planned, not built

None of these is in the package:

- a tree or org chart view (levels as columns, one parent for each card);
- the map as a matrix (the traceability grid, also a printable view);
- coverage figures, such as the share of requirements whose tests passed;
- the difference between two versions of a map;
- finding cycles;
- a timeline with links between tasks;
- a small map inside a table cell;
- writing a static image for slides and documents.

## Not in scope

Force-layout network graphs, sankey and flow quantities, diagram editors (drag to edit), graphs with thousands of
nodes, and CONSORT diagrams (the consort and flowchart packages draw those).

## Who it is for

Shiny developers, Quarto and pkgdown authors, pharma teams documenting validation and traceability, and anyone who
explains who does what across stages.
