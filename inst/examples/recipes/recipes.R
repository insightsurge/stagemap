# The recipes of the recipes app (inst/examples/recipes/app.R) and the functions that turn one into a map, its code
# and its argument list. The app and tests/testthat/test-recipes.R run this file with sys.source() in an environment
# under the package's namespace, so internal helpers (code_map(), code_tokens()) are in
# reach without `:::`.
#
# A recipe is `list(id, title, about, parts)`, where `parts` is `list(tables, args)`: the shape map_parts() returns and
# code_map() takes. The app keeps the chain as these parts; the map is built from them and the code is printed from
# them, never parsed back.
#
# nolint start: commented_code_linter.
# CONTRACT. The app and its tests rely on these names and return shapes.
#
# recipes_all()                      named list of recipes, names are the recipe ids; the first is the smallest. Each
#                                    is list(id, title, about, kinds, parts): `kinds` the ids of recipe_kinds it is
#                                    written for, the first the one it opens as (its parts are drawn as that kind).
# recipe_kinds                       data.frame(id, label, fn, layout): the kinds of map, in the order the app offers.
# recipe_set_kind(parts, kind)       parts drawn as the kind: what the kind does not take sits in parts$parked$kind,
#                                    and switching there and back gives the same parts.
# recipe_kind_problem(parts, kind)   why parts cannot be drawn as the kind, in one line of the package's words; NULL
#                                    when they can.
# recipe_column_marks(parts, name)   what the kind does with each column of a table: needed, drawn, details,
#                                    ignored or own.
# recipe_looks, recipe_set_look()    the looks of the Look row, each a map_theme() written as the map's `theme`.
# recipe_groups()                    list of recipe ids by picker group, in the order the groups show.
# recipe_build(parts)                the htmlwidget map; never errors for a recipe from recipes_all().
# recipe_code(parts)                 the chain only: every table is a variable declared apart (the Data view and Copy
#                                    hold the data frames), so the code panel shows `stage_map(cards, stages, lanes)
#                                    |> add_links(links, kinds = kinds) |> ...`. A list(lines = character(), spans =
#                                    list()): one entry of `spans` per line, each a list of `list(text, class, key)`.
#                                    `class` as code_tokens() gives it. `key` says which part of the chain the span
#                                    belongs to:
#                                      "<call>"        the function name of call number <call> (1 = the map's
#                                                      own function, which the kind gives);
#                                      "<call>:<arg>"  an argument of that call, name and value (`1:title`,
#                                                      `1:cards`, `2:links`);
#                                      NA              anything else (`|>`, blank lines).
#                                    Keys come from the call list (code_map_calls()), never from parsing the text.
#                                    paste0() of a line's span texts gives the line back.
# recipe_copy_text(parts)            character: `library(stagemap)`, every data frame, then the chain (what Copy code
#                                    copies, and what runs).
# recipe_module_text(parts)          character: a whole Shiny app that runs as pasted (what Copy Shiny module
#                                    copies): the libraries, every data frame, my_map_module_ui() and
#                                    my_map_module_server(), which takes each table as a reactive and returns the
#                                    reader's pick as one, and a small app that calls them.
# recipe_calls(parts)                data.frame, one row per call the app knows, in chain order: fn ("stage_map",
#                                    "add_links", "add_zones", "add_moments", "add_variants", "add_items"), present
#                                    (logical), key (its "<call>" key when present, NA otherwise), tables (list
#                                    column: the tables it takes, present or not), about (one plain line: what the call
#                                    does), removable (FALSE for stage_map). The map's call is "stage_map" here
#                                    whatever function the kind writes (recipe_map_fn()).
# recipe_args(parts, fn = "stage_map")
#                                    data.frame, one row per argument of the call `fn`, written or not, except `...`,
#                                    the map itself and, for the map's call, cards, stages and lanes, `layout` (the
#                                    kind sets it), the arguments its function sets itself and the switches its layout
#                                    does not draw (recipe_map_args()): name, written
#                                    (logical), value (the R text as written, or the default's text when not written),
#                                    kind ("text", "choice", "flag", "count", "table", "kept"), choices (list column;
#                                    character() when none), help (one line), grid_only (logical: of the layouts the app
#                                    draws, only the grid draws it), why (the reason a "kept" argument is not edited
#                                    here; NA otherwise). A layer's rows include its tables
#                                    (`links`, `kinds`, ...) as kind "table", so a chip can add one. An argument is
#                                    "written" when it is in `parts$args`: the code writes it even when it equals the
#                                    default. The kept arguments (column_names, statuses, motion, tone_labels,
#                                    outside_click, player, panels, theme, class, width, height and element_id)
#                                    belong to the map's call; no layer takes them.
# recipe_set_arg(parts, name, value, fn = "stage_map", keep_default = FALSE)
#                                    parts with the argument `name` of the call `fn` set; `name` may also be a table,
#                                    `intro` (needs add_moments() in the chain) or `highlight`. A value equal to the
#                                    default is removed, so the code stops writing it, unless `keep_default` (the
#                                    `+ <name>` chip). A table is set in `parts$tables`; NULL, or no rows, takes it
#                                    out, and for the table that makes a layer that is recipe_drop_call().
# recipe_drop_call(parts, fn)        parts without that call: its tables move to `parts$parked`, and the cards columns
#                                    that point at them (zone for add_zones, variants for add_variants) go too, so
#                                    the map never turns into an error card.
# recipe_add_call(parts, fn)         parts with that call back: parked tables and columns return if there are any,
#                                    otherwise a small starter table made from the recipe's own cards.
# recipe_add_table(parts, name)      parts with the optional table `name` (stages, lanes, kinds or changes) added:
#                                    what was parked when it was taken out returns, otherwise a starter table made
#                                    from the recipe's own tables (stages and lanes from the cards' own values, with a
#                                    line of text so the code writes them; kinds from the kinds the links name, or one
#                                    kind that every link gets; one change for the first moment). `kinds` needs `links`
#                                    and `changes` needs `moments` (recipe_needs). Taking one out is
#                                    recipe_set_arg(parts, name, NULL, fn), which parks it.
# recipe_id_columns()                data.frame(table, column, refers): the columns that hold a card, stage, lane or
#                                    link id, for the Data view's cross-table highlight (`refers` is the table whose
#                                    `id` the cell names, such as cards$stage -> "stages").
#
# What is parked sits in `parts$parked[[<fn> or <table>]]` with the columns and arguments that went with it, and is
# removed once put back (recipe_unparked()).
#
# How the keys are laid out:
#   - A key marks a run of characters, and a line is cut into one span at each change of key, so a span never holds
#     two keys. The space after a comma, the indentation of a line and a trailing comma have no key: they are spans of
#     class "op" or part of the neighbouring text with key NA, so a button made of one key never starts with a space.
#     (The page still draws a comma or closing bracket that follows a key inside its button: see rc_code_html().)
#   - A call's arguments are numbered by the call list, so taking out `add_links()` makes `add_zones()` call 2. An
#     argument that is written without its name (the first table of a call, `stages` and `lanes` of stage_map()) is
#     keyed by the table it takes (`1:cards`, `1:stages`, `2:links`, `4:moments`); `sm_highlight()`'s ids are
#     `<call>:ids`.
#   - A call that runs over several lines has its name on the first line (key "<call>"), each argument on its own
#     lines (key "<call>:<arg>", the same key on every line of that argument), and the closing bracket with no key.
#   - A table written as a variable (`cards <- data.frame(...)`) keys every line of it to the argument that takes it.

# nolint end

# --- The recipes --------------------------------------------------------------------------------------------------
# Each recipe's data is made up for this app. The first is the smallest (five cards in a grid). The clinical ones
# (lineage, qc, submission, startup, trial) each use one more part of the chain; overnight, logistics, manufacturing
# and scheduler are larger maps that tell a story with lanes, zones, links back to an earlier stage, link labels, mixed
# statuses and moments; validation shows variants. The eleven learn_ recipes tell the story of the first one
# step by step: each adds one input or option to the one before.

recipes_all <- function() {
  recipes <- c(
    list(
      recipe_sample(),
      recipe_lineage(),
      recipe_qc(),
      recipe_submission(),
      recipe_startup(),
      recipe_overnight(),
      recipe_trial(),
      recipe_logistics(),
      recipe_desk(),
      recipe_samples(),
      recipe_manufacturing(),
      recipe_validation(),
      recipe_after(),
      recipe_columns()
    ),
    recipe_learn(),
    list(recipe_scheduler())
  )
  names(recipes) <- vapply(recipes, function(recipe) recipe$id, "")
  recipes
}

# The groups of the picker, in the order they show: `list(<group> = <recipe ids>)`. Every recipe is in exactly one, and
# the first recipe of the first group is the one the app opens with.
recipe_groups <- function() {
  list(
    "Start here" = "sample",
    "Real work" = c(
      "lineage",
      "qc",
      "submission",
      "startup",
      "overnight",
      "trial",
      "logistics",
      "desk",
      "samples",
      "manufacturing",
      "validation",
      "after",
      "columns"
    ),
    "Learn step by step" = paste0("learn_", 1:11),
    "Big maps" = "scheduler"
  )
}

# One recipe: its id, title, one-line lesson and parts. The tables keep the order of map_table_names, so a recipe
# that has a call taken out and put back is the same recipe.
recipe_make <- function(id, title, about, tables, args, kinds) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(title, min.chars = 1L)
  checkmate::assert_string(about, min.chars = 1L)
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  checkmate::assert_list(args, names = "unique")
  checkmate::assert_subset(names(tables), map_table_names)
  checkmate::assert_character(kinds, min.len = 1L, any.missing = FALSE, unique = TRUE)
  checkmate::assert_subset(kinds, recipe_kinds$id)
  # The kind says the layout: the parts are written as a stage map, then drawn as the first kind.
  args$layout <- NULL
  parts <- recipe_set_kind(list(tables = recipe_sort_tables(tables), args = args), kinds[[1L]])
  list(id = id, title = title, about = about, kinds = kinds, parts = parts)
}

# `tables` in the order of map_table_names.
recipe_sort_tables <- function(tables) {
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  tables[c(intersect(map_table_names, names(tables)), setdiff(names(tables), map_table_names))]
}

# A table written as text, for the larger recipes: the first line names the columns, the lines after it hold the rows,
# cells are separated by a bar, and an empty cell is NA. Quotes and comment marks are plain text.
recipe_table <- function(text) {
  checkmate::assert_string(text, min.chars = 1L)
  utils::read.table(
    text = text,
    header = TRUE,
    sep = "|",
    quote = "",
    comment.char = "",
    na.strings = "",
    strip.white = TRUE,
    fill = TRUE,
    stringsAsFactors = FALSE
  )
}

# The smallest recipe: one table, a plain grid, five cards.
recipe_sample <- function() {
  recipe_make(
    id = "sample",
    title = "A lab sample's journey",
    about = "A plain grid: five cards placed by stage and lane, each with a status.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c("draw", "label", "receive", "test", "report"),
        label = c(
          "Take the blood sample",
          "Label the tube",
          "Receive it at the lab",
          "Run the test",
          "Send the result"
        ),
        stage = c("Collect", "Collect", "Receive", "Test", "Report"),
        lane = c("Clinic", "Clinic", "Lab", "Lab", "Clinic"),
        status = c("done", "done", "done", "active", "waiting")
      )
    ),
    args = list(title = "A lab sample's journey")
  )
}

# From the source data of a trial to its outputs: links of two kinds.
recipe_lineage <- function() {
  recipe_make(
    id = "lineage",
    title = "Trial analysis lineage",
    about = "Links of two kinds trace each output back through its analysis dataset to the source data.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c(
          "src_dm",
          "src_ae",
          "src_lb",
          "src_ef",
          "std_dm",
          "std_ae",
          "std_lb",
          "std_ef",
          "adsl",
          "adae",
          "adlb",
          "adef",
          "out_demog",
          "out_ae",
          "out_aelist",
          "out_lab",
          "out_ef",
          "out_eftab"
        ),
        label = c(
          "Demographics",
          "Adverse events",
          "Lab results",
          "Efficacy scores",
          "Demographics set",
          "Adverse events set",
          "Lab results set",
          "Efficacy scores set",
          "Subject-level analysis set",
          "Adverse event analysis set",
          "Lab analysis set",
          "Efficacy analysis set",
          "Demographics table",
          "Adverse event table",
          "Adverse event listing",
          "Lab shift table",
          "Efficacy figure",
          "Efficacy table"
        ),
        stage = rep(c("source", "study", "analysis", "output"), times = c(4, 4, 4, 6)),
        lane = c(
          c("pop", "safety", "safety", "efficacy"),
          c("pop", "safety", "safety", "efficacy"),
          c("pop", "safety", "safety", "efficacy"),
          c("pop", "safety", "safety", "safety", "efficacy", "efficacy")
        ),
        status = c(
          rep("done", 8),
          c("done", "done", "active", "active"),
          c("done", "active", "active", "waiting", "waiting", "waiting")
        )
      ),
      stages = data.frame(
        id = c("source", "study", "analysis", "output"),
        label = c("Source data", "Study datasets", "Analysis datasets", "Outputs")
      ),
      lanes = data.frame(
        id = c("pop", "safety", "efficacy"),
        label = c("Population", "Safety", "Efficacy"),
        tone = c("blue", "violet", "gold")
      ),
      links = data.frame(
        id = c(rep(NA, 14), "flag-ae", "flag-lab", "flag-eff"),
        text = c(rep(NA, 14), "The safety population flag comes from the subject-level set.", NA, NA),
        from = c(
          c("src_dm", "src_ae", "src_lb", "src_ef"),
          c("std_dm", "std_ae", "std_lb", "std_ef"),
          c("adsl", "adae", "adae", "adlb", "adef", "adef"),
          c("adsl", "adsl", "adsl")
        ),
        to = c(
          c("std_dm", "std_ae", "std_lb", "std_ef"),
          c("adsl", "adae", "adlb", "adef"),
          c("out_demog", "out_ae", "out_aelist", "out_lab", "out_ef", "out_eftab"),
          c("out_ae", "out_lab", "out_ef")
        ),
        kind = rep(c("flow", "pop"), times = c(14, 3))
      ),
      kinds = data.frame(
        id = c("flow", "pop"),
        label = c("Data flows on", "Population flags"),
        line = c("solid", "double"),
        strong = c(FALSE, TRUE),
        colour_from = c("to", "from")
      )
    ),
    args = list(title = "Trial analysis lineage")
  )
}

# Two programmers do the same job apart: a lane each, a comparison, a status of the recipe's own.
recipe_qc <- function() {
  recipe_make(
    id = "qc",
    title = "Double programming and QC",
    about = "Two lanes do the same job apart and a comparison joins them, with a status of your own for a mismatch.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c("sp14", "pr14", "qc14", "cm14", "sg14", "sp15", "pr15", "qc15", "cm15", "sg15"),
        label = c(
          "Write the spec for the first table",
          "Program the first table",
          "Program it again, apart",
          "Compare the two results",
          "Sign off the first table",
          "Write the spec for the second table",
          "Program the second table",
          "Program it again, apart",
          "Compare the two results",
          "Sign off the second table"
        ),
        stage = rep(c("spec", "prog", "prog", "compare", "signoff"), times = 2),
        lane = rep(c("lead", "prod", "qc", "lead", "lead"), times = 2),
        status = c(
          c("done", "done", "done", "done", "active"),
          c("done", "done", "mismatch", "mismatch", "waiting")
        ),
        appearance = c(rep(NA, 4), "tint", rep(NA, 4), "tint")
      ),
      stages = data.frame(
        id = c("spec", "prog", "compare", "signoff"),
        label = c("Specification", "Programming", "Comparison", "Sign-off")
      ),
      lanes = data.frame(
        id = c("lead", "prod", "qc"),
        label = c("Lead statistician", "Production programmer", "QC programmer")
      ),
      statuses = data.frame(id = "mismatch", label = "Results differ", tone = "bad", appearance = "tint dashed"),
      links = data.frame(
        from = c("sp14", "sp14", "pr14", "qc14", "cm14", "sp15", "sp15", "pr15", "qc15", "cm15"),
        to = c("pr14", "qc14", "cm14", "cm14", "sg14", "pr15", "qc15", "cm15", "cm15", "sg15"),
        kind = c("spec", "spec", "result", "result", NA, "spec", "spec", "result", "result", NA)
      ),
      kinds = data.frame(
        id = c("spec", "result"),
        label = c("Written spec", "Result to compare"),
        line = c("solid", "dashed"),
        end = c("arrow", "diamond")
      )
    ),
    args = list(title = "Double programming and QC")
  )
}

# Documents that wait on the same review sit in a zone.
recipe_submission <- function() {
  recipe_make(
    id = "submission",
    title = "Submission readiness",
    about = "Zones outline the documents that wait on the same review, with a note on what the reviewers check.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c(
          "protocol",
          "csr",
          "synopsis",
          "sap",
          "tables",
          "listings",
          "safety",
          "risk",
          "cover",
          "forms",
          "index"
        ),
        label = c(
          "Study protocol",
          "Study report",
          "Report synopsis",
          "Analysis plan",
          "Summary tables",
          "Patient listings",
          "Safety summary",
          "Risk plan",
          "Cover letter",
          "Application forms",
          "Submission index"
        ),
        stage = c("final", "review", "draft", "final", "review", "review", "draft", "draft", "draft", "review", "pack"),
        lane = c(
          "clin",
          "clin",
          "clin",
          "stats",
          "stats",
          "stats",
          "safe",
          "safe",
          "reg",
          "reg",
          "reg"
        ),
        status = c(
          "done",
          "active",
          "active",
          "done",
          "active",
          "waiting",
          "active",
          "waiting",
          "waiting",
          "active",
          "waiting"
        ),
        zone = c(NA, "medical", "medical", NA, "stats", "stats", "medical", NA, NA, NA, NA),
        tone = c(NA, "gold", "gold", NA, "gold", "gold", NA, NA, NA, NA, NA)
      ),
      stages = data.frame(
        id = c("draft", "review", "final", "pack"),
        label = c("Draft", "Review", "Final", "Packaged")
      ),
      lanes = data.frame(
        id = c("clin", "stats", "safe", "reg"),
        label = c("Clinical", "Statistics", "Safety", "Regulatory"),
        folded = c(FALSE, FALSE, FALSE, TRUE)
      ),
      zones = data.frame(
        id = c("medical", "stats"),
        label = c("Medical review", "Statistical review"),
        text = c(
          "A physician reads each of these before it goes on.",
          "A second statistician checks the numbers against the plan."
        ),
        tone = c("accent", "orange")
      )
    ),
    args = list(
      title = "Submission readiness",
      subtitle = "What waits on which review",
      alt = "Submission readiness: the documents by stage and team",
      tone_labels = c(gold = "Goes to the agency")
    )
  )
}

# Study start-up as a calendar: the dates layout, one stage a day.
recipe_startup <- function() {
  recipe_make(
    id = "startup",
    title = "Study start-up",
    about = "The dates layout draws one stage a day, so the plan reads as a calendar.",
    kinds = c("dates", "stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c(
          "ethics",
          "approval",
          "contract",
          "training",
          "visit",
          "pack",
          "ship",
          "store",
          "forms",
          "test",
          "live",
          "first"
        ),
        label = c(
          "Send the ethics file",
          "Ethics approval",
          "Sign the site contract",
          "Train the site team",
          "Site initiation visit",
          "Pack the study drug",
          "Ship to the site",
          "Check the site fridge",
          "Build the data forms",
          "Test the data forms",
          "Open the forms to the site",
          "Enrol the first patient"
        ),
        stage = c("d1", "d3", "d2", "d4", "d5", "d2", "d4", "d5", "d1", "d3", "d5", "d6"),
        lane = c(
          "reg",
          "reg",
          "sites",
          "sites",
          "sites",
          "supply",
          "supply",
          "supply",
          "data",
          "data",
          "data",
          "sites"
        ),
        status = c(
          "done",
          "done",
          "done",
          "active",
          "waiting",
          "done",
          "active",
          "waiting",
          "done",
          "done",
          "waiting",
          "waiting"
        )
      ),
      stages = data.frame(
        id = c("d1", "d2", "d3", "d4", "d5", "d6"),
        label = c("Mon", "Tue", "Wed", "Thu", "Fri", "Next Mon"),
        date = c("2026-03-02", "2026-03-03", "2026-03-04", "2026-03-05", "2026-03-06", "2026-03-09"),
        flag = c(NA, NA, NA, NA, NA, "Go"),
        tone = c(NA, NA, NA, NA, NA, "good")
      ),
      lanes = data.frame(
        id = c("reg", "sites", "supply", "data"),
        label = c("Regulatory", "Sites", "Supplies", "Data systems")
      )
    ),
    args = list(title = "Study start-up")
  )
}

# A night of agent work, the way a "who did what" picture tells it: an orchestrator splits the issues, builders write
# them, gates and CI check them, reviewers read each from one angle, a fix round answers the findings and the
# orchestrator merges. A finding that goes back to Build, one dropped item, and moments that replay the night.
recipe_overnight <- function() {
  recipe_make(
    id = "overnight",
    title = "Overnight AI build run",
    about = "An orchestrator, builders and reviewers work through the night, and moments replay it hour by hour.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = recipe_table(
        "
id|label|stage|lane|status|zone|text
pl_ui|Orchestrator: interface issues|plan|ui|done||Split by the orchestrator (large model).
pl_data|Orchestrator: data issues|plan|data|done||Split by the orchestrator (large model).
pl_docs|Orchestrator: docs issues|plan|docs|done||Split by the orchestrator (large model).
pl_speed|Orchestrator: speed issues|plan|speed|done||Split by the orchestrator (large model).
b_search|Builder A: search box|build|ui|done||Written by Builder A (large model).
b_theme|Builder B: dark theme|build|ui|done||Written by Builder B (medium model).
b_import|Builder C: import dates|build|data|done||Written by Builder C (medium model).
b_export|Builder D: CSV export|build|data|active||Written by Builder D (small model).
b_help|Builder E: help pages|build|docs|done||Written by Builder E (medium model).
b_start|Builder F: faster start-up|build|speed|done||Written by Builder F (large model).
g_search|Gates: search box|gates|ui|active|ci|Run by the build pipeline, with no agent.
g_theme|Gates: dark theme|gates|ui|active|ci|Run by the build pipeline, with no agent.
g_import|Gates: import dates|gates|data|active|ci|Run by the build pipeline, with no agent.
g_help|Gates: help pages|gates|docs|active|ci|Run by the build pipeline, with no agent.
g_start|Gates: faster start-up|gates|speed|active|ci|Run by the build pipeline, with no agent.
rv_search_bug|Reviewer 1, bugs: search box|review|ui|waiting|read|Read for bugs by Reviewer 1 (large model).
rv_search_api|Reviewer 2, API: search box|review|ui|waiting|read|Read for the API by Reviewer 2 (large model).
rv_theme_bug|Reviewer 1, bugs: dark theme|review|ui|waiting|read|Read for bugs by Reviewer 1 (large model).
rv_import_bug|Reviewer 1, bugs: import dates|review|data|waiting|read|Read for bugs by Reviewer 1 (large model).
rv_import_api|Reviewer 2, API: import dates|review|data|waiting|read|Read for the API by Reviewer 2 (large model).
rv_help_doc|Reviewer 3, docs: help pages|review|docs|waiting|read|Read for the docs by Reviewer 3 (medium model).
rv_start_bug|Reviewer 1, bugs: faster start-up|review|speed|waiting|read|Read for bugs by Reviewer 1 (large model).
fx_theme|Builder B: fix the contrast|fix|ui|waiting||Fixed by Builder B (medium model).
fx_import|Builder C: other date formats|fix|data|waiting||Fixed by Builder C (medium model).
fx_help|Builder E: reword two pages|fix|docs|waiting||Fixed by Builder E (medium model).
m_search|Orchestrator: merge search box|merge|ui|waiting||Merged by the orchestrator (large model).
m_theme|Orchestrator: merge dark theme|merge|ui|waiting||Merged by the orchestrator (large model).
m_import|Orchestrator: merge dates|merge|data|waiting||Merged by the orchestrator (large model).
m_export|CSV export dropped|merge|data|waiting||Dropped by the orchestrator (large model).
m_help|Orchestrator: merge help pages|merge|docs|waiting||Merged by the orchestrator (large model).
m_start|Orchestrator: merge start-up|merge|speed|waiting||Merged by the orchestrator (large model).
"
      ),
      stages = recipe_table(
        "
id|label|overline|text
plan|Plan|Evening|The orchestrator splits the issues into work items.
build|Build|All night|Six builder agents write the code, one item each; the size of each agent's model is on its card.
gates|Gates and CI|Automatic|The same checks run for every item.
review|Review|Three angles|Each reviewer reads an item for bugs, the API or the docs.
fix|Fix round|Builders|A finding goes back to the builder who wrote the item.
merge|Merge|Morning|The orchestrator merges what passed.
"
      ),
      lanes = data.frame(id = c("ui", "data", "docs", "speed"), label = c("Interface", "Data", "Docs", "Speed")),
      statuses = recipe_table(
        "
id|label|tone
found|Finding|warn
dropped|Dropped|muted
"
      ),
      links = recipe_table(
        "
from|to|kind|label
pl_ui|b_search|built|
pl_ui|b_theme|built|
pl_data|b_import|built|
pl_data|b_export|built|
pl_docs|b_help|built|
pl_speed|b_start|built|
b_theme|fx_theme|built|
b_import|fx_import|built|
b_help|fx_help|built|
b_search|g_search|checked|
b_theme|g_theme|checked|
b_import|g_import|checked|
b_help|g_help|checked|
b_start|g_start|checked|
fx_theme|m_theme|checked|
fx_import|m_import|checked|
fx_help|m_help|checked|
rv_search_bug|m_search|checked|
rv_search_api|m_search|checked|
rv_import_api|m_import|checked|
rv_start_bug|m_start|checked|
g_search|rv_search_bug|reviewed|
g_search|rv_search_api|reviewed|
g_theme|rv_theme_bug|reviewed|
g_import|rv_import_bug|reviewed|
g_import|rv_import_api|reviewed|
g_help|rv_help_doc|reviewed|
g_start|rv_start_bug|reviewed|
rv_theme_bug|fx_theme|reviewed|Low contrast
rv_help_doc|fx_help|reviewed|Unclear wording
rv_import_bug|b_import|reviewed|Date formats
b_export|m_export|dropped|Duplicate
"
      ),
      kinds = recipe_table(
        "
id|label|line|end|tone
built|Built|solid|arrow|
reviewed|Reviewed|dashed|arrow|
checked|Checked|dotted|ring|
dropped|Dropped|dashdot|arrow|bad
"
      ),
      zones = recipe_table(
        "
id|label|text|tone
ci|Automatic checks|No agent decides these: a failing check stops the item.|accent
read|Read by someone else|A reviewer never reviews code they wrote.|orange
"
      ),
      moments = recipe_table(
        "
id|label|overline|text|stage|snippet_title|snippet|snippet_lines
h01|Gates and CI|01:00|Five items run the checks; the date import fails once and is run again.|gates|||
h02|Reviews, and one drop|02:00|Two reviewers find problems; the orchestrator drops the CSV export as a copy.|review|||
h03|A finding goes back|03:00|The date item goes back; two fixes start.|fix|dates.R|as.Date(x, '%d/%m/%Y')|1
h04|The fix round|04:00|Two fixes land; the date fix starts.|fix|||
h05|Last checks|05:00|The clean items are merged; the fixed ones are checked again.|merge|||
h06|Merged|06:00|Everything that passed is merged.|merge|||
"
      ),
      changes = recipe_table(
        "
moment|card|status
h01|g_search|done
h01|g_theme|done
h01|g_import|failed
h01|g_help|done
h01|g_start|done
h01|rv_search_bug|active
h01|rv_search_api|active
h01|rv_theme_bug|active
h01|rv_help_doc|active
h01|rv_start_bug|active
h02|g_import|done
h02|rv_search_bug|done
h02|rv_search_api|done
h02|rv_start_bug|done
h02|rv_theme_bug|found
h02|rv_help_doc|found
h02|rv_import_bug|active
h02|rv_import_api|active
h02|b_export|dropped
h02|m_export|dropped
h03|rv_import_bug|found
h03|rv_import_api|done
h03|b_import|active
h03|fx_theme|active
h03|fx_help|active
h04|fx_theme|done
h04|fx_help|done
h04|b_import|done
h04|fx_import|active
h05|fx_import|done
h05|m_search|done
h05|m_start|done
h05|m_theme|active
h05|m_help|active
h05|m_import|active
h06|m_theme|done
h06|m_help|done
h06|m_import|done
"
      )
    ),
    args = list(title = "Overnight AI build run", flow = "on", intro = "Midnight to morning, hour by hour")
  )
}

# The validation of one function: variants, and every call of the chain.
recipe_validation <- function() {
  recipe_make(
    id = "validation",
    title = "Validating a function",
    about = "Variants show a lighter or a fuller route from requirements to release, through every call of the chain.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c(
          "req_in",
          "req_out",
          "code_fn",
          "code_err",
          "test_unit",
          "test_edge",
          "test_cmp",
          "rev_code",
          "rev_tests",
          "report",
          "release"
        ),
        label = c(
          "State what the function takes",
          "State what it returns",
          "Write the function",
          "Handle bad input",
          "Write the unit tests",
          "Test the edge cases",
          "Compare with an independent result",
          "Review the code",
          "Review the tests",
          "Write the validation report",
          "Release the function"
        ),
        stage = c(
          "spec",
          "spec",
          "build",
          "build",
          "test",
          "test",
          "test",
          "review",
          "review",
          "review",
          "ship"
        ),
        lane = c("reqs", "reqs", "code", "code", "tests", "tests", "tests", "code", "tests", "docs", "docs"),
        status = c(
          "done",
          "done",
          "done",
          "active",
          "active",
          "waiting",
          "waiting",
          "waiting",
          "waiting",
          "waiting",
          "waiting"
        ),
        zone = c(NA, NA, NA, NA, NA, NA, NA, "indep", "indep", NA, NA),
        variants = c(NA, NA, NA, NA, NA, "high", "high", NA, "high", NA, NA)
      ),
      stages = data.frame(
        id = c("spec", "build", "test", "review", "ship"),
        label = c("Specify", "Build", "Test", "Review", "Ship")
      ),
      lanes = data.frame(
        id = c("reqs", "code", "tests", "docs"),
        label = c("Requirements", "Code", "Tests", "Documents")
      ),
      links = data.frame(
        from = c(
          "code_fn",
          "req_in",
          "req_out",
          "test_unit",
          "test_cmp",
          "code_err",
          "rev_code",
          "rev_tests",
          "report"
        ),
        to = c(
          "test_unit",
          "test_unit",
          "test_edge",
          "rev_tests",
          "rev_tests",
          "rev_code",
          "report",
          "report",
          "release"
        ),
        kind = c("needs", "covers", "covers", "needs", "needs", "needs", "needs", "needs", "needs")
      ),
      kinds = data.frame(
        id = c("needs", "covers"),
        label = c("Needs first", "Covers a requirement"),
        line = c("solid", "dashed")
      ),
      zones = data.frame(
        id = "indep",
        label = "Independent review"
      ),
      moments = data.frame(
        id = c("v1", "v2", "v3", "v4", "v5"),
        label = c("Requirements agreed", "Function written", "Tests pass", "Review done", "Released"),
        stage = c("spec", "build", "test", "review", "ship")
      ),
      changes = data.frame(
        moment = c("v2", "v3", "v3", "v4", "v4", "v4", "v5"),
        card = c("code_err", "test_unit", "test_edge", "rev_code", "rev_tests", "report", "release"),
        status = rep("done", 7)
      ),
      variants = data.frame(id = c("low", "high"), label = c("Low risk", "High risk"))
    ),
    args = list(
      title = "Validating a function",
      variant = "high",
      intro = "From requirements to release"
    )
  )
}

# A trial analysis from specifications to sign-off, with every dataset programmed twice, a comparison, and one
# mismatch that sends a dataset back for rework. The moments run on from that mismatch.
recipe_trial <- function() {
  recipe_make(
    id = "trial",
    title = "Clinical trial analysis",
    about = "Each dataset is programmed twice and compared, one mismatch goes back, then review and sign-off.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = recipe_table(
        "
id|label|stage|lane|status|zone|milestone
sp_pop|Spec: subject data|spec|pop|done||
sp_ae|Spec: adverse events|spec|ae|done||
sp_lb|Spec: lab results|spec|lab|done||
sp_ef|Spec: efficacy scores|spec|efficacy|done||
ds_pop|ADSL|adam|pop|done||
ds_ae|ADAE|adam|ae|active||
ds_lb|ADLB|adam|lab|done||
ds_ef|ADEF|adam|efficacy|done||
qc_pop|ADSL, programmed again|qc|pop|done|indep|
qc_ae|ADAE, programmed again|qc|ae|done|indep|
qc_lb|ADLB, programmed again|qc|lab|done|indep|
qc_ef|ADEF, programmed again|qc|efficacy|done|indep|
cm_pop|Compare ADSL|compare|pop|done||
cm_ae|Compare ADAE|compare|ae|mismatch||
cm_lb|Compare ADLB|compare|lab|done||
cm_ef|Compare ADEF|compare|efficacy|active||
tb_demog|Demographics table|tfl|pop|active||
tb_ae|Adverse event table|tfl|ae|waiting||
tb_lab|Lab shift table|tfl|lab|waiting||
tb_eff|Efficacy table|tfl|efficacy|waiting||
rv_pop|Statistician: demographics|review|pop|waiting|read|
rv_ae|Statistician: adverse events|review|ae|waiting|read|
rv_med|Physician: adverse events|review|ae|waiting|read|
rv_lab|Statistician: lab shifts|review|lab|waiting|read|
rv_eff|Statistician: efficacy|review|efficacy|waiting|read|
so_pop|Sign off the demographics|signoff|pop|waiting||
so_ae|Sign off the adverse events|signoff|ae|waiting||
so_lab|Sign off the lab shifts|signoff|lab|waiting||
so_eff|Sign off the efficacy|signoff|efficacy|waiting||
so_study|Sign off the whole analysis|signoff|pop|waiting||TRUE
"
      ),
      stages = data.frame(
        id = c("spec", "adam", "qc", "compare", "tfl", "review", "signoff"),
        label = c(
          "Specification",
          "Analysis datasets",
          "Programmed again",
          "Comparison",
          "Tables",
          "Review",
          "Sign-off"
        )
      ),
      lanes = data.frame(
        id = c("pop", "ae", "lab", "efficacy"),
        label = c("Population", "Adverse events", "Labs", "Efficacy")
      ),
      statuses = data.frame(id = "mismatch", label = "Results differ", tone = "bad"),
      links = recipe_table(
        "
from|to|kind|label
sp_pop|ds_pop|spec|
sp_pop|qc_pop|spec|
sp_ae|ds_ae|spec|
sp_ae|qc_ae|spec|
sp_lb|ds_lb|spec|
sp_lb|qc_lb|spec|
sp_ef|ds_ef|spec|
sp_ef|qc_ef|spec|
ds_pop|cm_pop|result|
qc_pop|cm_pop|result|
ds_ae|cm_ae|result|
qc_ae|cm_ae|result|
ds_lb|cm_lb|result|
qc_lb|cm_lb|result|
ds_ef|cm_ef|result|
qc_ef|cm_ef|result|
cm_ae|ds_ae|rework|Mismatch
cm_pop|tb_demog|goes|
cm_ae|tb_ae|goes|
cm_lb|tb_lab|goes|
cm_ef|tb_eff|goes|
tb_demog|rv_pop|goes|
tb_ae|rv_ae|goes|
tb_ae|rv_med|goes|
tb_lab|rv_lab|goes|
tb_eff|rv_eff|goes|
rv_pop|so_pop|goes|
rv_ae|so_ae|goes|
rv_med|so_ae|goes|
rv_lab|so_lab|goes|
rv_eff|so_eff|goes|
so_pop|so_study|goes|
so_ae|so_study|goes|
so_lab|so_study|goes|
so_eff|so_study|goes|
"
      ),
      kinds = recipe_table(
        "
id|label|line|end|tone
spec|Written spec|solid|arrow|
result|Result to compare|dashed|tick|
goes|Goes on to|solid|none|muted
rework|Sent back for rework|dashdot|bar|bad
"
      ),
      zones = recipe_table(
        "
id|label|text|tone
indep|Independent programming|The QC programmer works from the spec alone and never sees the other code.|orange
read|Read by people|The statistician and the physician read the tables against the spec.|accent
"
      ),
      moments = recipe_table(
        "
id|label|overline|text|stage
t1|ADAE is reworked|Day 1|The production programmer fixes the visit rule in ADAE and runs it again.|adam
t2|The comparison matches|Day 2|ADAE and ADEF now match, and the tables can start.|compare
t3|The tables are built|Day 3|All four tables are made from datasets that matched.|tfl
t4|Review|Day 4|The statistician and the physician read the tables.|review
t5|Sign-off|Day 5|Each area is signed off, then the whole analysis.|signoff
"
      ),
      changes = recipe_table(
        "
moment|card|status
t1|ds_ae|done
t1|cm_ae|active
t2|cm_ae|done
t2|cm_ef|done
t2|tb_demog|done
t2|tb_ae|active
t2|tb_lab|active
t2|tb_eff|active
t3|tb_ae|done
t3|tb_lab|done
t3|tb_eff|done
t3|rv_pop|active
t3|rv_ae|active
t3|rv_med|active
t3|rv_lab|active
t3|rv_eff|active
t4|rv_pop|done
t4|rv_ae|done
t4|rv_med|done
t4|rv_lab|done
t4|rv_eff|done
t4|so_pop|active
t4|so_ae|active
t4|so_lab|active
t4|so_eff|active
t5|so_pop|done
t5|so_ae|done
t5|so_lab|done
t5|so_eff|done
t5|so_study|done
"
      )
    ),
    args = list(title = "Clinical trial analysis", intro = "From mismatch to sign-off")
  )
}

# A bicycle repair told in one table: each card names the one it follows, and add_links() brings the way back.
recipe_after <- function() {
  recipe_make(
    id = "after",
    title = "A bicycle repair, card by card",
    about = "Each card names the one it follows in its after column, and add_links() adds the way back with a label.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c("book", "inspect", "quote", "fit", "ride", "collect"),
        label = c(
          "Book the bicycle in",
          "Inspect the brakes",
          "Agree the price",
          "Fit the new pads",
          "Take a test ride",
          "Hand it back"
        ),
        stage = c("In", "Check", "Check", "Repair", "Test", "Out"),
        lane = c("Desk", "Bench", "Desk", "Bench", "Bench", "Desk"),
        status = c("done", "done", "done", "active", "waiting", "waiting"),
        after = c(NA, "book", "inspect", "quote", "fit", "ride")
      ),
      links = data.frame(from = "ride", to = "fit", kind = "again", label = "Still loose"),
      kinds = data.frame(id = "again", label = "Do again", line = "dashed")
    ),
    args = list(title = "A bicycle repair")
  )
}

# One order split over two warehouses, carried, held at customs and delivered: a storm delay, and an exception when the
# invoice is missing, which sends the paperwork back to the warehouse.
recipe_columns <- function() {
  recipe_make(
    id = "columns",
    title = "A team's own column names",
    about = paste(
      "The tables keep their own names: the map takes name, phase, team, source and target by itself,",
      "and column_names says that owner is the second line of a card."
    ),
    kinds = c("stage", "relay"),
    tables = list(
      cards = data.frame(
        id = c("survey", "pack", "label", "move", "shelve", "open"),
        name = c(
          "Survey the shelves",
          "Pack the books",
          "Label the crates",
          "Move the crates",
          "Shelve the books",
          "Open the new room"
        ),
        phase = c("plan", "pack", "pack", "move", "settle", "settle"),
        team = c("desk", "volunteers", "volunteers", "movers", "volunteers", "desk"),
        owner = c("Ann", "Bo", "Bo", "Cy", "Ann", "Ann"),
        status = c("done", "done", "active", "waiting", "waiting", "waiting")
      ),
      links = data.frame(
        source = c("survey", "survey", "pack", "label", "move", "shelve"),
        target = c("pack", "label", "move", "move", "shelve", "open")
      )
    ),
    args = list(column_names = list(cards = c(subtitle = "owner")), title = "Moving the reading room")
  )
}

recipe_logistics <- function() {
  cards <- recipe_table(
    "
id|label|subtitle|stage|lane|status|zone|milestone
o_place|Order placed|Five items|order|cust|done||TRUE
o_split|Split over two warehouses||order|east|done||
o_inv|Issue the invoice|Broker|order|customs|done||
p_east|Pick and pack three items||pick|east|done||
p_west|Pick and pack two items||pick|west|done||
h_east|Collect the east parcel||haul|carrier|active||
h_west|Collect the west parcel|Road shut|haul|carrier|late|storm|
h_hub|Sort at the hub||haul|carrier|waiting|storm|
h_warn|Warn the customer of the delay||haul|cust|waiting||
c_decl|Declare the goods||haul|customs|done||
c_look|Inspect the parcels||border|customs|waiting|border|
c_hold|Held: invoice missing||border|customs|waiting|border|
c_clear|Cleared for import||last|customs|waiting||
l_van|Load the delivery van||last|carrier|waiting||
l_tell|Tell the customer the day||last|cust|waiting||
l_door|Hand over at the door||done|carrier|waiting||
d_done|Delivered|Signed for|done|cust|waiting||TRUE
"
  )
  # The held parcel's card lines each item up with its own line across the map.
  cards$item_rows <- ifelse(cards$id == "c_hold", "aligned", NA)
  recipe_make(
    id = "logistics",
    title = "An order across a border",
    about = paste(
      "One order goes through two warehouses, a carrier and customs, with a late truck and a held parcel;",
      "as a relay, each card lists the parcels and papers that pass it."
    ),
    kinds = c("relay", "stage"),
    tables = list(
      cards = cards,
      stages = data.frame(
        id = c("order", "pick", "haul", "border", "last", "done"),
        label = c("Order and invoice", "Pick and pack", "Haul", "Border", "Cleared and out", "Delivered")
      ),
      lanes = data.frame(
        id = c("cust", "east", "west", "carrier", "customs"),
        label = c("Customer", "East warehouse", "West warehouse", "Carrier", "Customs and papers")
      ),
      statuses = recipe_table(
        "
id|label|tone|icon
late|Late|warn|
held|Held|bad|lock
"
      ),
      links = recipe_table(
        "
from|to|kind|label|item
o_place|o_split|paper||
o_place|o_inv|paper||invoice
o_split|p_east|goods||east
o_split|p_west|goods||west
p_east|h_east|goods||east
p_west|h_west|goods||west
h_east|h_hub|goods||east
h_west|h_hub|late|A day late|west
h_west|h_warn|tell||
o_inv|c_decl|paper||invoice
h_hub|c_look|goods||parcels
c_decl|c_look|paper||invoice
c_look|c_hold|problem||invoice
c_hold|o_inv|problem|No invoice|invoice
o_inv|c_clear|paper|New invoice|invoice
c_look|c_clear|goods||parcels
c_clear|l_van|goods||parcels
c_clear|l_tell|tell||
l_van|l_door|goods||parcels
l_tell|d_done|tell||
l_door|d_done|goods||parcels
"
      ),
      kinds = recipe_table(
        "
id|label|line|end|tone|effect
goods|Goods move|solid|arrow||
paper|Paperwork|dashed|arrow||
tell|Tells the customer|dotted|arrow|muted|note
late|Delay|dashdot|arrow|warn|
problem|Exception|dashdot|cross|bad|back
"
      ),
      zones = recipe_table(
        "
id|label|text|tone
storm|Storm delay|The west road is shut for a day, so the west parcel leaves late.|orange
border|At the border|Nothing passes until the officer has what is asked for.|blue
"
      ),
      items = data.frame(
        id = c("east", "west", "parcels", "invoice"),
        label = c("East parcel", "West parcel", "Both parcels", "Invoice"),
        group = c("Goods", "Goods", "Goods", "Papers"),
        text = c(
          "Three items from the east warehouse.",
          "Two items from the west warehouse.",
          NA,
          "Raised by the broker."
        ),
        status = c(NA, "late", NA, NA)
      ),
      stays = recipe_table(
        "
item|card|moment|until_moment|note|tone
invoice|o_inv|g2|g3|Wednesday: being corrected|warn
parcels|c_look|g2|g3|Wednesday: held at the border|bad
"
      ),
      moments = recipe_table(
        "
id|label|overline|text|stage
g1|The west truck is late|Tuesday|The east parcel is collected; the customer is told about the delay.|haul
g2|Customs holds the parcels|Wednesday|The officer finds no invoice, and the broker is asked for one.|border
g3|The invoice is corrected|Thursday|A new invoice clears the parcels, and the delivery is planned.|last
g4|Delivered|Friday|The van brings both parcels to the door.|done
"
      ),
      changes = recipe_table(
        "
moment|card|status
g1|h_east|done
g1|h_warn|done
g1|h_hub|active
g2|h_west|done
g2|h_hub|done
g2|c_look|done
g2|c_hold|held
g2|o_inv|active
g3|o_inv|done
g3|c_hold|done
g3|c_clear|done
g3|l_van|active
g3|l_tell|done
g4|l_van|done
g4|l_door|done
g4|d_done|done
"
      )
    ),
    args = list(
      title = "An order across a border",
      item_rows = TRUE,
      item_bands = TRUE,
      intro = "One order, Monday to Friday"
    )
  )
}

# A made-up help desk's week, drawn first by day: the stages are the days the tickets were opened, each with its date,
# and the moments change each ticket's status day by day.
recipe_desk <- function() {
  recipe_make(
    id = "desk",
    title = "A help desk's week",
    about = paste(
      "Nine tickets by the day they came in, one lane for each team: play the week and each ticket's status",
      "changes as it is worked on."
    ),
    kinds = c("dates", "stage"),
    tables = list(
      cards = recipe_table(
        "
id|label|subtitle|stage|lane|status
t1|Cannot sign in|Ana|mon|tech|active
t2|Invoice sent twice|Ben|mon|billing|active
t3|Change the plan|Cho|tue|accounts|waiting
t4|Export is slow|Dev|tue|tech|waiting
t5|Refund for March|Eli|wed|billing|waiting
t6|Add a second admin|Fay|wed|accounts|waiting
t7|Report has no totals|Gus|thu|tech|waiting
t8|Card declined|Hal|thu|billing|waiting
t9|Close the account|Ivy|fri|accounts|waiting
"
      ),
      stages = data.frame(
        id = c("mon", "tue", "wed", "thu", "fri"),
        label = c("Monday", "Tuesday", "Wednesday", "Thursday", "Friday"),
        date = c("2026-03-02", "2026-03-03", "2026-03-04", "2026-03-05", "2026-03-06")
      ),
      lanes = data.frame(id = c("tech", "billing", "accounts"), label = c("Technical", "Billing", "Accounts")),
      links = recipe_table(
        "
from|to|kind
t2|t5|waits
t4|t7|cause
t3|t6|waits
"
      ),
      kinds = data.frame(
        id = c("waits", "cause"),
        label = c("Waits on", "Same cause"),
        line = c("solid", "dashed")
      ),
      moments = data.frame(
        id = c("d2", "d3", "d4", "d5"),
        label = c("Tuesday", "Wednesday", "Thursday", "Friday"),
        text = c(
          "Sign-in and the double invoice are fixed; the plan change and the slow export start.",
          "The refund can start now that the invoice is right.",
          "The plan is changed, the refund is paid and the declined card is looked at.",
          "The export is faster, the report has totals again and the week's last ticket starts."
        )
      ),
      changes = recipe_table(
        "
moment|card|status
d2|t1|done
d2|t2|done
d2|t3|active
d2|t4|active
d3|t5|active
d4|t3|done
d4|t5|done
d4|t6|active
d4|t8|active
d5|t4|done
d5|t7|done
d5|t6|done
d5|t8|done
d5|t9|active
"
      )
    ),
    args = list(title = "A help desk's week", intro = "Monday morning")
  )
}

# Three made-up samples and their batch sheet through a lab, drawn first as a relay: the cards are the stations, and
# each card lists the items that stay there, with the time each came and a note.
recipe_samples <- function() {
  recipe_make(
    id = "samples",
    title = "Samples through a lab",
    about = paste(
      "Three samples and a batch sheet pass from station to station, and each station lists what stays there",
      "with the time it came and a note."
    ),
    kinds = c("relay", "stage"),
    tables = list(
      cards = recipe_table(
        "
id|label|stage|lane|status
reception|Reception desk|arrive|desk|done
spin|Centrifuge|prepare|bench|done
freezer|Freezer|store|bench|active
analyser_a|Analyser A|test|machines|active
analyser_b|Analyser B|test|machines|waiting
review|Scientist's review|check|office|waiting
report|Send the results|send|office|waiting
"
      ),
      stages = data.frame(
        id = c("arrive", "prepare", "store", "test", "check", "send"),
        label = c("Arrive", "Prepare", "Store", "Test", "Check", "Send")
      ),
      lanes = data.frame(
        id = c("desk", "bench", "machines", "office"),
        label = c("Front desk", "Bench", "Machines", "Office")
      ),
      links = recipe_table(
        "
from|to|kind|item
reception|spin|sample|s101
reception|spin|sample|s102
reception|spin|sample|s103
spin|analyser_a|sample|s101
spin|freezer|sample|s102
spin|analyser_a|sample|s103
freezer|analyser_b|sample|s102
analyser_a|review|sample|s101
analyser_a|review|sample|s103
analyser_b|review|sample|s102
reception|review|paper|sheet
review|report|paper|sheet
"
      ),
      kinds = data.frame(
        id = c("sample", "paper"),
        label = c("Sample moves", "Paperwork"),
        line = c("solid", "dashed")
      ),
      items = data.frame(
        id = c("s101", "s102", "s103", "sheet"),
        label = c("Sample 101", "Sample 102", "Sample 103", "Batch sheet"),
        group = c("Blood", "Blood", "Urine", "Papers")
      ),
      stays = recipe_table(
        "
item|card|start|end|note|status
s101|reception|09:00|09:05|Logged|done
s101|spin|09:05|09:20||done
s101|analyser_a|09:20||Running|active
s102|reception|09:00|09:05|Logged|done
s102|spin|09:05|09:20||done
s102|freezer|09:20||Waits for analyser B|waiting
s103|reception|09:10|09:15|Logged|done
s103|spin|09:15|09:30||done
s103|analyser_a|09:30||Queued|waiting
sheet|review|09:00||Waits for the results|waiting
"
      )
    ),
    args = list(title = "Samples through a lab", item_rows = TRUE)
  )
}

# A made-up room thermostat from design to field returns. A cracked hinge comes back from customers and opens a
# corrective action that goes back to design, then through re-test and a new mould.
recipe_manufacturing <- function() {
  cards <- recipe_table(
    "
id|label|subtitle|stage|lane|status|zone|milestone
d_req|Write the requirements|Quality|req|qual|done||
d_case|Design the case||design|mech|done||
ca_hinge|Corrective action: new hinge||design|mech|waiting||
d_board|Design the circuit board||design|elec|done||
d_fw|Write the firmware||design|soft|done||
v_drop|Drop and heat tests|Test lab|validate|mech|done|indep|
v_retest|Re-test the new hinge|Test lab|validate|mech|waiting|indep|
v_emc|Radio interference test|Test lab|validate|elec|done|indep|
v_fw|Firmware test run|Test lab|validate|soft|done|indep|
r_sign|Release to production|Quality|release|qual|done||TRUE
p_mould|Mould the cases|Factory|build|mech|done||
p_remould|Change the mould|Factory|build|mech|waiting||
p_board|Assemble the boards|Factory|build|elec|done||
p_flash|Load the firmware|Factory|build|soft|done||
p_check|Final inspection|Quality|build|qual|done||
f_hinge|Returns: cracked hinge|Support|field|mech|failed|home|
f_sensor|Returns: sensor drift|Support|field|elec|active|home|
f_review|Review the returns|Quality|response|qual|active||
f_update|Send a firmware update||response|soft|waiting||
"
  )
  # Who does each card, to pick cards by: its subtitle's team, else the engineers.
  cards$team <- ifelse(is.na(cards$subtitle), "Engineering", cards$subtitle)
  recipe_make(
    id = "manufacturing",
    title = "A product from design to returns",
    about = "A thermostat goes from design to production, and field returns open a corrective action.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = cards,
      stages = data.frame(
        id = c("req", "design", "validate", "release", "build", "field", "response"),
        label = c("Requirements", "Design", "Validation", "Release", "Production", "Field returns", "Response"),
        subtitle = c(NA, NA, "Independent lab", NA, "Factory floor", "Customers' homes", NA),
        width = c(NA, NA, 200, NA, NA, NA, NA),
        shade = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE),
        folded = c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE)
      ),
      lanes = data.frame(
        id = c("mech", "elec", "soft", "qual"),
        label = c("Case and hinge", "Electronics", "Firmware", "Quality"),
        height = c(200, NA, NA, NA),
        text = c("Mechanical design and the mould.", NA, NA, "Signs off and reviews.")
      ),
      statuses = data.frame(id = "action", label = "Corrective action", tone = "warn"),
      links = recipe_table(
        "
from|to|kind|label
d_req|d_case|flows|
d_req|d_board|flows|
d_req|d_fw|flows|
d_case|v_drop|tested|
d_board|v_emc|tested|
d_fw|v_fw|tested|
v_drop|r_sign|flows|
v_emc|r_sign|flows|
v_fw|r_sign|flows|
r_sign|p_mould|flows|
r_sign|p_board|flows|
r_sign|p_flash|flows|
r_sign|p_check|flows|
p_mould|f_hinge|evidence|Traced to the mould
p_board|f_sensor|evidence|
f_hinge|f_review|flows|
f_sensor|f_review|flows|
f_sensor|f_update|flows|
f_hinge|ca_hinge|capa|Fix opened
f_sensor|v_emc|capa|Drift test
ca_hinge|v_retest|flows|
v_retest|p_remould|flows|
"
      ),
      kinds = recipe_table(
        "
id|label|line|end|tone
flows|Work flows on|solid|arrow|
tested|Tested by|dashed|arrow|
evidence|Field evidence|dotted|arrow|warn
capa|Corrective action|dashdot|arrow|bad
"
      ),
      zones = data.frame(
        id = c("indep", "home"),
        label = c("Independent tests", "From customers' homes"),
        text = c("A team that did not design the part runs these.", "Nothing here was seen in the lab."),
        tone = c("accent", "orange")
      ),
      moments = recipe_table(
        "
id|label|overline|text|stage
m1|A corrective action opens|Month 10|The review traces the cracks to one hinge and opens a corrective action.|response
m2|The hinge is redesigned|Month 11|The case team draws a stronger hinge; a firmware update answers the drift.|design
m3|The new hinge passes|Month 12|The test lab drops and heats the new hinge; the factory starts on the mould.|validate
m4|The mould is changed|Month 13|New cases come off the line, and the returns are closed.|build
"
      ),
      changes = recipe_table(
        "
moment|card|status
m1|f_review|done
m1|ca_hinge|action
m2|ca_hinge|done
m2|v_retest|active
m2|f_update|done
m2|f_sensor|done
m3|v_retest|done
m3|p_remould|active
m4|p_remould|done
m4|f_hinge|done
"
      )
    ),
    args = list(
      title = "A product from design to returns",
      focus_column = "team",
      intro = "From the first returns to the fix"
    )
  )
}

# The release of version 2 of a small scheduling app: 60 cards in 8 stages and 5 lanes, every kind of link, two zones,
# a status of its own, and six moments from the end of the build to the first numbers. The people named are made
# up, and each lane's cards go to the person who owns it.
recipe_scheduler <- function() {
  recipe_make(
    id = "scheduler",
    title = "Releasing a scheduling app",
    about = "Sixty cards in eight stages and five lanes, with every kind of link, two zones and six moments.",
    kinds = c("stage", "relay"),
    tables = list(
      cards = recipe_table(
        "
id|label|stage|lane|status|text|milestone|zone|subtitle
interviews|Customer interviews|disc|prod|done|Twelve calls with people who use it every day.|||Ana
survey|Usage survey|disc|prod|done||||Ana
bench|Market scan|disc|prod|done||||Ana
research|Usability study|disc|dsn|done||||Cho
debt|Tech debt review|disc|eng|done||||Dev
audit|Support ticket review|disc|ops|done||||Ben
goals|Goals and measures|def|prod|done|What *success* looks like, in numbers.|TRUE||Ana
scope|Scope for 2.0|def|prod|done||||Ana
reqs|Requirements|def|prod|done||||Ana
flows|User flows|def|dsn|done||||Cho
arch|Architecture options|def|eng|done||||Dev
risks|Risk list|def|ops|done|Each risk has an owner and a plan.|||Ben
budget|Budget|def|ops|done||||Ben
wire|Wireframes|des|dsn|done||||Cho
visual|Visual design|des|dsn|done||||Cho
tokens|Design tokens|des|dsn|done||||Cho
api|Interface design|des|eng|done||||Dev
data|Data model|des|eng|done||||Dev
testplan|Test plan|des|qa|done||||Eli
privacy|Privacy review|des|ops|done|No personal data leaves the app without a reason.|||Ben
cps|Capacity plan|des|ops|done||||Ben
shell|App shell|bld|eng|done||||Dev
cal|Calendar view|bld|eng|active||||Dev
invite|Invitations|bld|eng|blocked|Waits for the privacy review.|||Dev
remind|Reminders|bld|eng|waiting||||Dev
sync|Sync service|bld|eng|active||||Dev
comps|Component library|bld|dsn|done||||Cho
copy|Interface text|bld|dsn|active||||Cho
autotest|Automated tests|bld|qa|active||||Eli
pipeline|Build pipeline|bld|ops|done||||Ben
unit|Unit tests pass|ver|qa|active||||Eli
integ|Integration tests|ver|qa|waiting||||Eli
access|Accessibility check|ver|qa|waiting|||checks|Eli
perf|Performance test|ver|qa|failed|Too slow with 5,000 events.||checks|Eli
bash|Bug bash|ver|qa|waiting|||checks|Eli
sec|Security review|ver|ops|waiting||||Ben
fixes|Fix list|ver|eng|waiting||||Dev
uat|Pilot users' feedback|ver|prod|waiting||||Ana
staging|Staging environment|stg|ops|waiting||||Ben
migrate|Data migration rehearsal|stg|eng|waiting||||Dev
rollback|Rollback plan|stg|ops|waiting||||Ben
docs|Help pages|stg|prod|waiting|||signoff|Ana
train|Support training|stg|ops|waiting||||Ben
notes|Release notes|stg|prod|waiting|||signoff|Ana
gonogo|Go / no-go meeting|stg|prod|waiting|Everyone with a veto is in the room.|TRUE|signoff|Ana
flag|Feature flags on|lch|eng|waiting||||Dev
deploy|Deploy|lch|ops|waiting||||Ben
rollout|Staged rollout|lch|ops|waiting||||Ben
mon|Monitoring watch|lch|ops|waiting||||Ben
hotfix|Hotfix window|lch|eng|skipped|Only used if monitoring finds a fault.|||Dev
announce|Announcement|lch|prod|waiting||||Ana
launch|Launch day|lch|prod|waiting||TRUE||Ana
metrics|Measure adoption|lrn|prod|waiting||||Ana
feedback|Collect feedback|lrn|prod|waiting||||Ana
retro|Retrospective|lrn|prod|waiting||||Ana
backlog|Next backlog|lrn|prod|waiting||||Ana
survey2|Follow-up survey|lrn|dsn|waiting||||Cho
fixes2|Performance follow-ups|lrn|eng|waiting||||Dev
incidents|Incident review|lrn|ops|waiting||||Ben
costs|Cost review|lrn|ops|waiting||||Ben
"
      ),
      stages = recipe_table(
        "
id|label|overline|text
disc|Discover|Month 1|Listen to customers and look at what they use.
def|Define|Month 1|Agree the goals, the scope and the risks.
des|Design|Month 2|Screens, interfaces and the data model.
bld|Build|Months 2 to 4|The features are written and tested as they go.
ver|Verify|Month 4|Testing, security and the pilot users.
stg|Stage|Month 5|A full rehearsal, and the go / no-go meeting.
lch|Launch|Month 5|The release goes out in stages.
lrn|Learn|Month 6|What the release did, and what comes next.
"
      ),
      lanes = recipe_table(
        "
id|label
prod|Product
dsn|Design
eng|Engineering
qa|Quality
ops|Operations
"
      ),
      statuses = recipe_table(
        "
id|label|tone|icon
blocked|Blocked|bad|lock
"
      ),
      links = recipe_table(
        "
from|to|kind|label|moment
interviews|goals|hand||
survey|goals|hand||
bench|scope|hand||
research|flows|hand||
debt|arch|hand||
audit|risks|hand||
goals|scope|||
scope|reqs|||
risks|reqs|check||
budget|scope|tie||
risks|budget|info||
reqs|flows|||
reqs|wire|||
flows|wire|||
arch|api|||
arch|data|||
reqs|testplan|||
risks|privacy|check||
budget|cps|info||
wire|visual|||
visual|tokens|||
api|data|tie||
tokens|comps|||
visual|comps|||
wire|copy|info||
api|shell|||
data|sync|||
cps|pipeline|info||
privacy|invite|block|Waits for review|
testplan|autotest|||
shell|cal|||
shell|invite|||
comps|cal|||
sync|cal|||
cal|remind|||
invite|remind|||
copy|remind|info||
pipeline|autotest|||
autotest|unit|||
pipeline|unit|||
cal|integ|||
invite|integ|||
remind|integ|||
sync|perf|||
comps|access|||
copy|access|info||
unit|integ|||
integ|bash|||
integ|sec|check||
invite|sec|check||
access|fixes|check||
perf|fixes|||
sec|fixes|||
bash|fixes|||
fixes|uat|||fixed
integ|staging|||
staging|migrate|||
migrate|rollback|check||
uat|docs|info||
docs|train|||
docs|notes|||
uat|gonogo|check|Sign-off|
sec|gonogo|check||
perf|gonogo|||
rollback|gonogo|||
train|gonogo|||
gonogo|flag|||
gonogo|deploy|||
flag|deploy|tie||
deploy|rollout|||
rollout|mon|||launched
mon|hotfix|check||
rollout|launch|||
notes|announce|||
announce|launch|||
launch|metrics|||
launch|feedback|||
mon|incidents|||
feedback|survey2|||
metrics|retro|||
feedback|retro|||
incidents|retro|||
retro|backlog|||
metrics|costs|||
hotfix|fixes2|||
fixes2|backlog|||
survey2|backlog|||
costs|backlog|||
"
      ),
      kinds = recipe_table(
        "
id|label|line|end|tone|quiet
hand|Hands over|solid|arrow||
check|Needs a check|dashed|ring|warn|
info|Informs|dotted|arrow|muted|TRUE
block|Waits for|dashdot|ring|bad|
tie|Belongs together|solid|none|accent|
"
      ),
      zones = recipe_table(
        "
id|label|text|tone
checks|Can stop the release|A failure here holds the release back. The three checks are re-run after every fix.|violet
signoff|Needs sign-off|Help pages, release notes and the meeting. A card here is done when its people say yes.|orange
"
      ),
      moments = recipe_table(
        "
id|label|overline|text|stage
built|The build wraps up|Month 4|Every feature is in, and the privacy review has let invitations through.|bld
verified|Verification|Month 4|Most tests pass; the performance test does not.|ver
fixed|The fixes go back to build|Month 4|The fix list is worked through, and the tests run again.|ver
rehearsed|Staging|Month 5|The rehearsal passes and the meeting says go.|stg
launched|Launch|Month 5|The release goes out in stages; the hotfix window is not needed.|lch
learned|Learning|Month 6|The first numbers and the first feedback come in.|lrn
"
      ),
      changes = recipe_table(
        "
moment|card|status|stage|hidden
built|cal|done||
built|invite|done||
built|remind|done||
built|sync|done||
built|copy|done||
built|autotest|done||
verified|unit|done||
verified|integ|active||
verified|access|active||
verified|sec|active||
fixed|perf|done||
fixed|fixes|active|bld|
fixed|integ|done||
fixed|access|done||
fixed|sec|done||
fixed|bash|done||
rehearsed|fixes|done|ver|
rehearsed|uat|done||
rehearsed|staging|done||
rehearsed|migrate|done||
rehearsed|rollback|done||
rehearsed|gonogo|done||
launched|flag|done||
launched|deploy|done||
launched|rollout|done||
launched|announce|done||
launched|launch|done||
launched|hotfix|||TRUE
learned|metrics|active||
learned|feedback|active||
learned|retro|active||
"
      )
    ),
    args = list(
      title = "Releasing version 2 of a scheduling app",
      bundle_links = "trunk",
      intro = "From the end of the build to the first numbers"
    )
  )
}

# --- The lab sample, step by step: a gallery of eleven recipes, each adding one input or option to the one before ----
# It is the story of the starter recipe, told in more detail. Everything is made up. A moment takes the columns and
# tables it needs from the full tables below, so the data is written once.

# The full tables of the lab sample: every column a card, stage, lane, link, kind, zone, moment or change can have here.
recipe_learn_data <- function() {
  list(
    cards = data.frame(
      id = c("choose", "form", "receive", "blood", "sugar", "label", "pack", "check", "send", "file"),
      label = c(
        "Choose the tests",
        "Fill in the request form",
        "Receive the tube",
        "Run the blood count",
        "Run the glucose test",
        "Print the result label",
        "Pack the result",
        "Check the report",
        "Send the result",
        "File the record"
      ),
      stage = c("collect", "collect", "test", "test", "test", "test", "test", "report", "report", "report"),
      lane = c("lab", "office", "office", "lab", "lab", "clinic", "clinic", "clinic", "clinic", "office"),
      subtitle = c("Ana", "Ana", "Ben", "Cho", "Cho", "Dev", "Dev", "Dev", "Eli", "Ben"),
      text = c(
        "Two tests, *blood count* and **glucose**.",
        NA,
        "Tube, label and form must match.",
        NA,
        NA,
        NA,
        "Eight results to a folder.",
        NA,
        "Goes out at ten.",
        NA
      ),
      tone = c("blue", NA, NA, NA, NA, NA, NA, NA, "accent", NA),
      milestone = c(NA, NA, NA, NA, NA, NA, NA, NA, TRUE, NA),
      status = c("done", "done", "active", "waiting", "waiting", "failed", "waiting", "waiting", "waiting", "blocked"),
      zone = c(NA, NA, NA, "readers", "readers", NA, NA, "release", "release", NA),
      variants = c(NA, NA, NA, NA, "full", "full", NA, NA, NA, NA),
      hidden = c(NA, NA, NA, NA, NA, TRUE, NA, NA, NA, NA),
      disabled = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, TRUE),
      reason = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, "Waiting for the system"),
      stringsAsFactors = FALSE
    ),
    stages = data.frame(
      id = c("collect", "test", "report"),
      label = c("Collect", "Test", "Report"),
      overline = c("Monday", "Tuesday", "Wednesday"),
      text = c("What to test, and what to collect.", "The lab is busy.", "The results go out."),
      date = c("2026-06-01", "2026-06-02", "2026-06-03"),
      flag = c(NA, "Busy", NA),
      tone = c(NA, "warn", NA),
      stringsAsFactors = FALSE
    ),
    lanes = data.frame(
      id = c("lab", "office", "clinic"),
      label = c("Lab", "Office", "Clinic"),
      tone = c("accent", "violet", "orange")
    ),
    links = data.frame(
      from = c("choose", "form", "receive", "receive", "blood", "sugar", "label", "pack", "check", "send", "choose"),
      to = c("form", "receive", "blood", "sugar", "pack", "pack", "pack", "check", "send", "file", "label"),
      kind = c("hand", "hand", NA, NA, "check", "check", "tie", NA, NA, "result", "note"),
      label = c(NA, NA, NA, NA, "Second reader", NA, NA, NA, NA, "Result filed", NA),
      variants = c(NA, NA, NA, "full", NA, "full", "full", NA, NA, NA, "full"),
      stringsAsFactors = FALSE
    ),
    kinds = data.frame(
      id = c("hand", "check", "tie", "note", "result"),
      label = c("Handed over", "Needs a check", "Belongs together", "For information", "Result"),
      line = c("dashed", "dotted", "solid", "dashdot", "solid"),
      end = c("arrow", "ring", "none", "arrow", "arrow"),
      tone = c(NA, "warn", NA, "muted", "good"),
      quiet = c(NA, NA, NA, TRUE, NA),
      stringsAsFactors = FALSE
    ),
    zones = data.frame(
      id = c("readers", "release"),
      label = c("Second reader", "Two to release"),
      text = c(
        "Nothing is reported unchecked. Two people read each result before it is packed.",
        "Never one person alone with a result. The report is checked and sent by two people."
      ),
      tone = c("orange", "good"),
      stringsAsFactors = FALSE
    ),
    moments = data.frame(
      id = c("collected", "tested", "reported"),
      label = c("The sample is collected", "The tests are done", "Report day"),
      overline = c("Monday", "Tuesday", "Wednesday"),
      text = c(
        "The tube and its form are in the lab.",
        "The results are packed.",
        "The results go to the clinic."
      ),
      stage = c("collect", "test", "report"),
      stringsAsFactors = FALSE
    ),
    changes = data.frame(
      moment = c("collected", "tested", "tested", "reported", "reported", "reported"),
      card = c("receive", "blood", "sugar", "pack", "form", "file"),
      status = c("done", "done", "done", "done", NA, "active"),
      stage = c(NA, NA, NA, "report", NA, NA),
      hidden = c(NA, NA, NA, NA, TRUE, NA),
      stringsAsFactors = FALSE
    ),
    variants = data.frame(id = c("full", "small"), label = c("Full panel", "Small panel")),
    statuses = data.frame(
      id = c("done", "blocked"),
      label = c("Finished", "Blocked"),
      tone = c(NA, "warn"),
      icon = c(NA, "lock"),
      stringsAsFactors = FALSE
    )
  )
}

# The lab sample's table `name` with only the columns `keep`.
recipe_learn_pick <- function(data, name, keep) {
  checkmate::assert_list(data, names = "unique")
  checkmate::assert_choice(name, names(data))
  table <- data[[name]]
  checkmate::assert_subset(keep, names(table))
  table[keep]
}

# The eleven moments of the gallery, in order: `list(title, about, tables, args)` for each.
recipe_learn_steps <- function() {
  data <- recipe_learn_data()
  pick <- function(name, keep) recipe_learn_pick(data, name, keep)
  basic <- c("id", "label", "stage", "lane", "status")
  basics <- list(
    stages = pick("stages", c("id", "label")),
    lanes = pick("lanes", c("id", "label"))
  )
  title <- list(title = "A lab sample")
  stages_code <- pick("stages", c("id", "label"))
  stages_code$snippet_title <- c("request-form.txt", NA, NA)
  stages_code$snippet <- c("blood count\nglucose\ncholesterol\nthyroid", NA, NA)
  stages_code$snippet_lines <- c("2-3", NA, NA)
  crowd_cards <- data.frame(
    id = 1:12,
    label = c(
      "Request form",
      "Blood tube",
      "Urine pot",
      "Swab",
      "Saliva tube",
      "Log them",
      "Spin",
      "Test",
      "Read",
      "Report",
      "Pack",
      "Send"
    ),
    stage = c(1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3),
    lane = c(1, 2, 2, 2, 2, 1, 1, 1, 1, 1, 2, 2),
    status = c("done", "done", "done", "done", "done", "active", rep("waiting", 6))
  )
  list(
    list(
      title = "A lab sample: cards only",
      about = "Only the cards: the stages and the lanes are taken from the cards' own stage and lane columns.",
      tables = list(cards = pick("cards", c("id", "label", "stage", "lane"))),
      args = list()
    ),
    list(
      title = "A lab sample: stages and lanes",
      about = "Tables for stages and lanes give them labels and words of their own, such as an overline and a flag.",
      tables = list(
        cards = pick("cards", c("id", "label", "stage", "lane")),
        stages = pick("stages", c("id", "label", "overline", "text", "flag", "tone")),
        lanes = pick("lanes", c("id", "label", "tone"))
      ),
      args = title
    ),
    list(
      title = "A lab sample: more on a card",
      about = "A card can have a subtitle line, a text read as Markdown, a tone and a milestone.",
      tables = c(
        list(cards = pick("cards", c("id", "label", "stage", "lane", "subtitle", "text", "tone", "milestone"))),
        basics
      ),
      args = title
    ),
    list(
      title = "A lab sample: statuses",
      about = "A status on each card, with a table for your own words and a status of your own such as blocked.",
      tables = c(list(cards = pick("cards", basic)), basics, list(statuses = data$statuses)),
      args = title
    ),
    list(
      title = "A lab sample: links and kinds",
      about = "Links join cards, and a kinds table gives each kind a line, an end, a tone and a quiet setting.",
      tables = c(
        list(cards = pick("cards", basic)),
        basics,
        list(
          statuses = data$statuses,
          links = pick("links", c("from", "to", "kind", "label")),
          kinds = data$kinds
        )
      ),
      args = title
    ),
    list(
      title = "A lab sample: zones",
      about = "A zone draws a labelled outline around the cards that name it in their zone column.",
      tables = c(
        list(cards = pick("cards", c(basic, "zone"))),
        basics,
        list(
          statuses = data$statuses,
          links = pick("links", c("from", "to", "kind", "label")),
          kinds = data$kinds,
          zones = data$zones
        )
      ),
      args = title
    ),
    list(
      title = "A lab sample: moments and the player",
      about = "Moments bring a player that changes the status or the stage of cards; a stage can show a snippet.",
      tables = list(
        cards = pick("cards", basic),
        stages = stages_code,
        lanes = basics$lanes,
        statuses = data$statuses,
        links = pick("links", c("from", "to", "kind", "label")),
        kinds = data$kinds,
        moments = pick("moments", c("id", "label", "overline", "text", "stage")),
        changes = pick("changes", c("moment", "card", "status", "stage", "hidden"))
      ),
      args = c(title, list(intro = "How the report comes together"))
    ),
    list(
      title = "A lab sample: variants",
      about = "Variants name versions of the map: each card and link says which versions it belongs to.",
      tables = c(
        list(cards = pick("cards", c(basic, "variants"))),
        basics,
        list(
          statuses = data$statuses,
          links = pick("links", c("from", "to", "kind", "variants")),
          kinds = data$kinds,
          variants = data$variants
        )
      ),
      args = c(title, list(variant = "full")),
      kinds = c("stage", "relay")
    ),
    list(
      title = "A lab sample: the dates layout",
      about = "The dates layout draws one stage a day from the stages' dates.",
      tables = c(
        list(cards = pick("cards", basic)),
        list(stages = pick("stages", c("id", "label", "date")), lanes = basics$lanes, statuses = data$statuses)
      ),
      args = title,
      kinds = c("dates", "stage", "relay")
    ),
    list(
      title = "A lab sample: hidden and disabled cards",
      about = "A hidden card is left out of the picture, and a disabled card is dimmed with its reason on the card.",
      tables = c(
        list(cards = pick("cards", c(basic, "hidden", "disabled", "reason"))),
        basics,
        list(statuses = data$statuses, links = pick("links", c("from", "to", "kind")), kinds = data$kinds)
      ),
      args = title
    ),
    list(
      title = "A lab sample: many cards in a cell",
      about = "Whole-number ids, two cards to a cell and links drawn as one trunk, with the other options.",
      tables = list(
        cards = crowd_cards,
        stages = data.frame(id = 1:3, label = c("Collect", "Test", "Report")),
        lanes = data.frame(id = 1:2, label = c("Lab", "Clinic")),
        links = data.frame(
          from = c(1, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11),
          to = c(2, 3, 4, 5, 6, 6, 6, 6, 7, 8, 9, 10, 11, 12)
        )
      ),
      args = list(
        title = "Many tubes in a cell",
        statuses = c(done = "Finished"),
        legend = FALSE,
        panels = FALSE,
        motion = "off",
        cell_columns = 2,
        bundle_links = "trunk",
        outside_click = "keep",
        player = TRUE
      )
    )
  )
}

# The gallery as recipes: ids `learn_1` to `learn_11`.
recipe_learn <- function() {
  moments <- recipe_learn_steps()
  lapply(seq_along(moments), function(i) {
    moment <- moments[[i]]
    recipe_make(
      id = paste0("learn_", i),
      title = moment$title,
      about = moment$about,
      tables = moment$tables,
      args = moment$args,
      kinds = moment$kinds %||% c("stage", "relay")
    )
  })
}

# --- Checks on the parts ------------------------------------------------------------------------------------------

# The parts a function here takes: `list(tables, args)`, as code_map() takes them, with the cards table (as stage_map()
# needs it). The error names the argument of the caller, `parts`.
recipe_assert_parts <- function(parts, cards = TRUE) {
  checkmate::assert_flag(cards)
  checkmate::assert_list(parts, names = "unique", .var.name = "parts")
  checkmate::assert_list(parts$tables, types = "data.frame", names = "unique", .var.name = "parts$tables")
  checkmate::assert_list(parts$args, names = "unique", .var.name = "parts$args")
  if (cards) {
    checkmate::assert_data_frame(parts$tables$cards, .var.name = "parts$tables$cards")
  }
  invisible(parts)
}

# The arguments of stage_map() that the app edits or shows: all but the tables and the dots.
recipe_arg_names <- function() {
  # The switches of map_options() are arguments of the map in the app, where stage_map() takes `options`.
  own <- setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "..."))
  at <- match("options", own)
  c(own[seq_len(at - 1L)], names(map_option_defaults), own[-seq_len(at)])
}

# `args` (named, in any order) with the switches of map_options() among them gathered into one `options` value, made by
# map_options(), at the place of `options` in stage_map()'s arguments. Callers: recipe_build() and recipe_chain_calls().
recipe_nest_switches <- function(args) {
  checkmate::assert_list(args)
  switch_names <- names(map_option_defaults)
  is_switch <- names(args) %in% switch_names
  if (!any(is_switch)) {
    return(args)
  }
  switches <- args[is_switch]
  switches <- switches[order(match(names(switches), switch_names))]
  rest <- args[!is_switch]
  own <- setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "..."))
  before <- names(rest) %in% own[seq_len(match("options", own) - 1L)] | !names(rest) %in% own
  c(rest[before], list(options = do.call(map_options, switches)), rest[!before])
}

# --- The map ------------------------------------------------------------------------------------------------------

# The map of `parts`: stage_map() and the layers the tables call for. An error in
# the data or an argument stops it (a recipe of recipes_all() has none); the app catches it where it shows the map.
recipe_build <- function(parts) {
  recipe_assert_parts(parts)
  tables <- parts$tables
  args <- parts$args
  has <- function(name) is.data.frame(tables[[name]]) && nrow(tables[[name]]) > 0L
  options <- drop_nulls(args[intersect(recipe_arg_names(), names(args))])
  if (has("statuses")) {
    options$statuses <- tables$statuses
  }
  options <- recipe_nest_switches(options)
  # The function of the kind the parts are drawn as, without the arguments it sets itself.
  fn <- recipe_map_fn(parts)
  options[code_map_refused[[fn]]] <- NULL
  map <- do.call(
    match.fun(fn),
    c(
      list(cards = tables$cards),
      if (!is.null(tables$stages)) list(stages = tables$stages),
      if (!is.null(tables$lanes)) list(lanes = tables$lanes),
      options
    )
  )
  if (has("links")) {
    map <- do.call(add_links, drop_nulls(list(map, links = tables$links, kinds = if (has("kinds")) tables$kinds)))
  }
  if (has("zones")) {
    map <- add_zones(map, zones = tables$zones)
  }
  if (has("moments")) {
    steps_args <- list(map, moments = tables$moments, changes = if (has("changes")) tables$changes, intro = args$intro)
    map <- do.call(add_moments, drop_nulls(steps_args))
  }
  if (has("variants")) {
    map <- add_variants(map, variants = tables$variants)
  }
  if (has("items")) {
    map <- do.call(add_items, drop_nulls(list(map, items = tables$items, stays = if (has("stays")) tables$stays)))
  }
  if (has("variants") && !is.null(args$variant)) {
    map <- sm_variant(map, args$variant)
  }
  if (!is.null(args$highlight) && length(args$highlight$ids) > 0L) {
    map <- do.call(sm_highlight, drop_nulls(list(map, ids = args$highlight$ids, links = args$highlight$links)))
  }
  map
}

# --- The code, with a key on every span ---------------------------------------------------------------------------

# The chain of `parts` as lines and spans: every table is a variable declared apart (recipe_copy_text() has them), so
# the lines are the calls only. Each span is `list(text, class, key)`, where the key comes from the call list, so it
# follows the chain and not the printed text (see the notes at the top).
recipe_code <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  laid <- recipe_layout(parts)
  lines <- laid$chain$lines
  tokens <- code_tokens(lines)
  spans <- lapply(seq_along(lines), function(i) recipe_key_line(tokens[[i]], laid$chain$keys[[i]]))
  list(lines = lines, spans = spans)
}

# What Copy code copies: `library(stagemap)`, every table as a `data.frame()` written in a variable, and the chain.
recipe_copy_text <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  laid <- recipe_layout(parts)
  c("library(stagemap)", "", laid$defined$lines, if (length(laid$defined$lines) > 0L) "", laid$chain$lines)
}

# `parts` as a Shiny app draws them: a map beside the app's own buttons and panels keeps the reader's pick on a click
# outside it, so `outside_click = "keep"` is set unless the recipe says what an outside click does. Callers: the app's
# map and recipe_module_text(), so the module draws the app's own map.
recipe_in_app <- function(parts) {
  recipe_assert_parts(parts)
  if (is.null(parts$args$outside_click)) {
    parts$args$outside_click <- "keep"
  }
  parts
}

# What Copy Shiny module copies (see the contract above). The tables and the chain are written by the same writer as
# the code, so values are quoted as they are there and every edit of the parts is in. Each table the chain takes is a
# `<name>_data` argument of the server function, and the chain reads it under its own name. The names of the two module
# functions start with `my_`, so they are not taken for the package's.
recipe_module_text <- function(parts) {
  recipe_assert_parts(parts)
  laid <- recipe_layout(recipe_in_app(parts), indent = 6L)
  tables <- laid$variables
  given <- paste0(tables, "_data")
  c(
    "# A Shiny app with this map in a module: save it as app.R and run it, or paste it into R.",
    "library(shiny)",
    "library(stagemap)",
    "",
    "# The tables of the map, as data.",
    laid$defined$lines,
    "",
    "# The module. Its server function takes the tables as reactives and returns the reader's pick as a reactive.",
    "my_map_module_ui <- function(id) {",
    "  ns <- NS(id)",
    "  sm_output(ns(\"map\"))",
    "}",
    "",
    recipe_wrap("my_map_module_server <- function(", c("id", given), ") {"),
    "  moduleServer(id, function(input, output, session) {",
    "    output$map <- sm_render({",
    sprintf("      %s <- %s()", tables, given),
    laid$chain$lines,
    "    })",
    "    reactive(input$map_pick)",
    "  })",
    "}",
    "",
    "# A small app that calls the module and prints the pick under the map.",
    "ui <- fluidPage(",
    "  my_map_module_ui(\"first\"),",
    "  verbatimTextOutput(\"picked\")",
    ")",
    "",
    "server <- function(input, output, session) {",
    recipe_wrap(
      "picked <- my_map_module_server(",
      c("\"first\"", sprintf("%s = reactive(%s)", given, tables)),
      ")",
      2L
    ),
    "  output$picked <- renderPrint(picked())",
    "}",
    "",
    "shinyApp(ui, server)"
  )
}

# `open`, the `items` with commas between them and `close`, at `indent`: on one line when it fits in the code's width,
# else one item on each line.
recipe_wrap <- function(open, items, close, indent = 0L) {
  checkmate::assert_string(open)
  checkmate::assert_character(items, min.len = 1L, any.missing = FALSE)
  checkmate::assert_string(close)
  checkmate::assert_count(indent)
  pad <- strrep(" ", indent)
  one <- paste0(pad, open, paste(items, collapse = ", "), close)
  if (nchar(one) <= code_width) {
    return(one)
  }
  c(paste0(pad, open), paste0(pad, "  ", items, c(rep(",", length(items) - 1L), "")), paste0(pad, close))
}

# One line's tokens (`list(text, class)`) cut wherever the key changes: `keys` has one key for each character of the
# line. A token that holds characters of two keys (the space before it, which belongs to the comma) is split; the
# part that is only spaces gets class "op".
recipe_key_line <- function(tokens, keys) {
  checkmate::assert_list(tokens, types = "list")
  checkmate::assert_character(keys)
  out <- list()
  at <- 0L
  for (token in tokens) {
    chars <- nchar(token$text)
    token_keys <- keys[at + seq_len(chars)]
    at <- at + chars
    cut <- c(0L, which(!mapply(identical, token_keys[-1L], token_keys[-chars])), chars)
    if (chars == 0L) {
      next
    }
    for (k in seq_len(length(cut) - 1L)) {
      text <- substr(token$text, cut[[k]] + 1L, cut[[k + 1L]])
      out[[length(out) + 1L]] <- list(
        text = text,
        class = if (!nzchar(trimws(text))) "op" else token$class,
        key = token_keys[[cut[[k]] + 1L]]
      )
    }
  }
  out
}

# The key of argument `j` of call `i`: "<call>:<name>", where an argument written without its name takes the name of
# its table (or "ids", for the ids of sm_highlight()).
recipe_arg_key <- function(call, i, j) {
  checkmate::assert_list(call)
  checkmate::assert_count(i, positive = TRUE)
  checkmate::assert_count(j, positive = TRUE)
  if (!is.null(call$arg_key)) {
    return(call$arg_key)
  }
  name <- names(call$args)[[j]]
  value <- call$args[[j]]
  if (!nzchar(name)) {
    name <- if (code_map_is_table(value)) value$table else "ids"
  }
  paste0(i, ":", name)
}

# `lines` with a key for each character: `key` for every character, none for the indentation, and none for the last
# `suffix` characters of the last line (its comma or `|>`).
recipe_keyed <- function(lines, key, suffix = "") {
  checkmate::assert_character(lines, min.len = 1L, any.missing = FALSE)
  checkmate::assert_string(key)
  checkmate::assert_string(suffix)
  keys <- lapply(lines, function(line) rep(key, nchar(line)))
  for (k in seq_along(lines)) {
    indent <- nchar(lines[[k]]) - nchar(sub("^ +", "", lines[[k]]))
    keys[[k]][seq_len(indent)] <- NA_character_
  }
  last <- length(lines)
  keys[[last]][nchar(lines[[last]]) - rev(seq_len(nchar(suffix))) + 1L] <- NA_character_
  keys
}

# The calls of the chain, as code_map_calls() lists them, with the arguments of stage_map() that the parts hold at their
# default put back (code_map_calls() leaves those out; a `+ <name>` chip writes one), among the options in the order
# of the function.
recipe_chain_calls <- function(tables, args) {
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  checkmate::assert_list(args, names = "unique")
  calls <- code_map_calls(tables, args)
  # The variant of sm_variant() is set in the app on add_variants(), so its span carries that call's key.
  fns <- vapply(calls, function(call) call$fn, "")
  if ("sm_variant" %in% fns) {
    calls[[match("sm_variant", fns)]]$arg_key <- paste0(match("add_variants", fns), ":variant")
  }
  first <- calls[[1L]]$args
  # The map's switches come back flat, so a default the parts hold is written too, then nest again in map_options().
  nested <- first[["options"]]
  first[["options"]] <- NULL
  if (!is.null(nested)) {
    first <- c(first, unclass(nested))
  }
  option <- names(first) %in% recipe_arg_names()
  given <- first[option]
  # The arguments the kind's function sets itself are never written (code_map_calls() leaves them out too).
  own <- setdiff(
    intersect(recipe_arg_names(), names(args)),
    c(names(given), code_map_refused[[recipe_map_fn(list(args = args))]])
  )
  extra <- drop_nulls(args[own])
  options <- c(given, extra)
  options <- options[order(match(names(options), recipe_arg_names()))]
  calls[[1L]]$args <- c(first[!option], recipe_nest_switches(options))
  calls
}

# The code of `parts` with a key for every character: `list(defined, chain, variables)`, the first two each
# `list(lines, keys)`. `defined` is every table the chain takes, written as a variable, and `variables` their names;
# `chain` is the calls, started at `indent` and laid out as code_map() lays them out, with
# code_lines() for each argument, and keeps the key of each piece as it goes. A table of `parts` that no call takes
# (`stages` taken from the cards, a table of a call that is out) is not written.
recipe_layout <- function(parts, indent = 0L) {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_count(indent)
  tables <- parts$tables
  tables$cards <- tables$cards %||% data.frame()
  calls <- lapply(recipe_chain_calls(tables, parts$args), function(call) {
    call$indent <- indent + (call$indent %||% 0L)
    call
  })
  variables <- intersect(map_table_names, unlist(lapply(calls, code_map_table_args)))
  # The key of each table: the argument that takes it.
  table_keys <- list()
  for (i in seq_along(calls)) {
    for (j in seq_along(calls[[i]]$args)) {
      if (code_map_is_table(calls[[i]]$args[[j]])) {
        table_keys[[calls[[i]]$args[[j]]$table]] <- recipe_arg_key(calls[[i]], i, j)
      }
    }
  }
  defined <- list(lines = character(), keys = list())
  for (name in variables) {
    block <- code_lines(code_frame(tables[[name]]), prefix = paste0(name, " <- "))
    defined$lines <- c(defined$lines, block)
    defined$keys <- c(defined$keys, recipe_keyed(block, table_keys[[name]]))
  }
  chain <- list(lines = character(), keys = list())
  for (i in seq_along(calls)) {
    laid <- recipe_layout_call(calls[[i]], i, tables, variables)
    chain$lines <- c(chain$lines, laid$lines)
    chain$keys <- c(chain$keys, laid$keys)
  }
  list(defined = defined, chain = chain, variables = variables)
}

# One call of the pipeline laid out as code_lines() does: on one line when it fits, else its name, one argument on
# each line (every line of an argument as code_lines() writes it), and the closing bracket.
recipe_layout_call <- function(call, i, tables, variables) {
  laid <- recipe_layout_call_plain(call, i, tables, variables)
  nested <- Filter(function(value) inherits(value, "stagemap_options"), call$args)
  if (length(nested) == 0L) {
    return(laid)
  }
  recipe_key_switches(laid, nested[[1L]], i)
}

# `laid` (lines and keys, see recipe_layout_call()) with each `name = value` of the switches `switches`, written inside
# `map_options()`, keyed `<i>:<name>`, so the app opens each switch as an argument of the map.
recipe_key_switches <- function(laid, switches, i) {
  checkmate::assert_list(laid)
  checkmate::assert_class(switches, "stagemap_options")
  checkmate::assert_count(i, positive = TRUE)
  line <- 1L
  for (name in names(switches)) {
    text <- paste0(code_name(name), " = ", code_flat(code_value(switches[[name]])))
    while (line <= length(laid$lines)) {
      at <- regexpr(text, laid$lines[[line]], fixed = TRUE)
      if (at > 0L) {
        laid$keys[[line]][seq(at, length.out = nchar(text))] <- paste0(i, ":", name)
        break
      }
      line <- line + 1L
    }
  }
  laid
}

# recipe_layout_call() before the switches are keyed: each argument of `call` keyed by recipe_arg_key().
recipe_layout_call_plain <- function(call, i, tables, variables) {
  checkmate::assert_list(call)
  checkmate::assert_count(i, positive = TRUE)
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  checkmate::assert_character(variables, any.missing = FALSE)
  node <- code_map_node(call, tables, variables)
  pad <- strrep(" ", call$indent)
  arg_keys <- vapply(seq_along(call$args), function(j) recipe_arg_key(call, i, j), "")
  arg_names <- names(node$args)
  fn_key <- as.character(i)
  one <- paste0(pad, code_flat(node), call$suffix)
  if (nchar(one) <= code_width || length(node$args) == 0L) {
    # One line, in pieces: each has its text and its key.
    texts <- c(pad, node$fn, "(")
    piece_keys <- c(NA_character_, fn_key, NA_character_)
    for (j in seq_along(node$args)) {
      text <- code_flat(node$args[[j]])
      if (nzchar(arg_names[[j]])) {
        text <- paste0(code_name(arg_names[[j]]), " = ", text)
      }
      texts <- c(texts, if (j > 1L) ", ", text)
      piece_keys <- c(piece_keys, if (j > 1L) NA_character_, arg_keys[[j]])
    }
    texts <- c(texts, ")", call$suffix)
    piece_keys <- c(piece_keys, NA_character_, NA_character_)
    keep <- nzchar(texts)
    return(list(
      lines = paste0(texts, collapse = ""),
      keys = list(rep(piece_keys[keep], nchar(texts[keep])))
    ))
  }
  n <- length(node$args)
  ends <- c(rep(",", n - 1L), "")
  lines <- paste0(pad, node$fn, "(")
  keys <- list(c(rep(NA_character_, nchar(pad)), rep(fn_key, nchar(node$fn)), NA_character_))
  for (j in seq_len(n)) {
    name <- arg_names[[j]]
    block <- code_lines(
      node$args[[j]],
      call$indent + 2L,
      prefix = if (nzchar(name)) paste0(code_name(name), " = ") else "",
      suffix = ends[[j]]
    )
    lines <- c(lines, block)
    keys <- c(keys, recipe_keyed(block, arg_keys[[j]], ends[[j]]))
  }
  close <- paste0(pad, ")", call$suffix)
  list(lines = c(lines, close), keys = c(keys, list(rep(NA_character_, nchar(close)))))
}

# --- The calls ----------------------------------------------------------------------------------------------------

# The calls the app knows, in chain order.
recipe_fns <- c("stage_map", "add_links", "add_zones", "add_moments", "add_variants", "add_items")

# The tables that are arguments (of stage_map() or of a layer), as they are named in `parts$tables`.
recipe_table_args <- c(
  "statuses",
  "stages",
  "lanes",
  "links",
  "kinds",
  "zones",
  "moments",
  "changes",
  "variants",
  "items",
  "stays"
)

# The tables each call takes.
recipe_call_tables <- list(
  stage_map = c("cards", "stages", "lanes", "statuses"),
  add_links = c("links", "kinds"),
  add_zones = "zones",
  add_moments = c("moments", "changes"),
  add_variants = "variants",
  add_items = c("items", "stays")
)

# The tables that need another table first: kinds name what links join, changes happen at moments.
recipe_needs <- c(kinds = "links", changes = "moments", stays = "items")

# The optional tables that a chip adds and a button takes out: the call that takes each.
recipe_optional_tables <- c(
  stages = "stage_map",
  lanes = "stage_map",
  kinds = "add_links",
  changes = "add_moments",
  stays = "add_items"
)

# The table that makes a layer's call: without it the call is not in the chain.
recipe_primary <- c(
  add_links = "links",
  add_zones = "zones",
  add_moments = "moments",
  add_variants = "variants",
  add_items = "items"
)

# One row for each call of recipe_fns: what it does, the tables it takes and whether it can be taken out.
recipe_calls <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  tables <- parts$tables
  tables$cards <- tables$cards %||% data.frame()
  chain <- vapply(recipe_chain_calls(tables, parts$args), function(call) call$fn, "")
  # The first call draws the map, with the function of the kind: the app knows it as stage_map().
  chain[[1L]] <- "stage_map"
  present <- recipe_fns %in% chain
  out <- data.frame(
    fn = recipe_fns,
    present = present,
    key = ifelse(present, as.character(match(recipe_fns, chain)), NA_character_),
    about = c(
      "Draws the map: cards placed in stages and lanes, each with a status.",
      "Adds links between cards, each of a kind that the legend names.",
      "Outlines groups of cards under a label and a note, such as those that wait on one review.",
      "Adds moments to play through, with a caption for each and the changes it makes to cards.",
      "Adds versions of the map that the reader switches between.",
      "Adds the items that travel along the links, and where each stays; a relay lists them on its cards."
    ),
    removable = recipe_fns != "stage_map",
    stringsAsFactors = FALSE
  )
  out$tables <- unname(recipe_call_tables[out$fn])
  out[c("fn", "present", "key", "tables", "about", "removable")]
}

# What taking a layer out takes with it besides its tables: the card and link columns that name its tables, and the
# arguments that only it uses. Putting the call back returns them.
recipe_effects <- list(
  add_links = list(tables = recipe_call_tables$add_links, columns = list(), args = character()),
  add_zones = list(tables = recipe_call_tables$add_zones, columns = list(c("cards", "zone")), args = character()),
  add_moments = list(
    tables = recipe_call_tables$add_moments,
    columns = list(c("links", "moment")),
    args = "intro"
  ),
  add_variants = list(
    tables = recipe_call_tables$add_variants,
    columns = list(c("cards", "variants"), c("links", "variants")),
    args = "variant"
  ),
  add_items = list(tables = recipe_call_tables$add_items, columns = list(c("links", "item")), args = character())
)

# `x` with its items in the order of `order` first (those it has), then the rest.
recipe_reorder <- function(x, order) {
  checkmate::assert_list(x)
  checkmate::assert_character(order)
  if (length(x) == 0L) {
    return(x)
  }
  x[c(intersect(order, names(x)), setdiff(names(x), order))]
}

# The keys that tell the rows of the table `name` apart, for a column parked from it: a card by its id, a link by its
# two ends (the n-th link between the same two cards is "from, to, n"), a change by its moment and card, a stay by its
# item and card. NULL when the table lacks the columns that tell.
recipe_row_keys <- function(name, table) {
  checkmate::assert_string(name)
  checkmate::assert_data_frame(table)
  columns <- switch(name, links = c("from", "to"), changes = c("moment", "card"), stays = c("item", "card"), "id")
  if (!all(columns %in% names(table)) || nrow(table) == 0L) {
    return(if (all(columns %in% names(table))) character() else NULL)
  }
  key <- do.call(paste, c(lapply(table[columns], as.character), sep = "\r"))
  paste0(key, "#", stats::ave(seq_along(key), key, FUN = seq_along))
}

# The order that parked things go back in: the one the parts had when the first of them was parked, kept in every
# record while any is parked (the order of the columns of each table, and of the arguments), so any order of
# taking out and putting back returns the same parts.
recipe_park_order <- function(parts) {
  checkmate::assert_list(parts)
  if (length(parts$parked) > 0L) {
    return(parts$parked[[1L]]$order)
  }
  list(
    columns = lapply(parts$tables, names),
    args = names(parts$args) %||% character()
  )
}

# Where the table `name` is: "tables" for a table of the chain, the name of a call for a table that call holds while it
# is out (its links, say), NA for none. A column of such a table is parked and put back there, so taking out the moments
# while the links are out still takes the moment column of the links.
recipe_table_home <- function(parts, name) {
  checkmate::assert_list(parts)
  checkmate::assert_string(name)
  if (is.data.frame(parts$tables[[name]])) {
    return("tables")
  }
  for (fn in names(parts$parked)) {
    if (is.data.frame(parts$parked[[fn]]$tables[[name]])) {
      return(fn)
    }
  }
  NA_character_
}

# The table `name` held at `home` (see recipe_table_home()).
recipe_home_get <- function(parts, home, name) {
  if (identical(home, "tables")) parts$tables[[name]] else parts$parked[[home]]$tables[[name]]
}

# `parts` with the table `name` at `home` set to `table`.
recipe_home_set <- function(parts, home, name, table) {
  if (identical(home, "tables")) {
    parts$tables[[name]] <- table
  } else {
    parts$parked[[home]]$tables[[name]] <- table
  }
  parts
}

# `parts` without the columns of `specs` (each `c(table, column)`), and what is needed to put them back: `list(parts,
# columns)`, where each column holds its values and the keys of the rows they came from.
recipe_park_columns <- function(parts, specs) {
  checkmate::assert_list(parts)
  checkmate::assert_list(specs)
  columns <- list()
  for (spec in specs) {
    home <- recipe_table_home(parts, spec[[1L]])
    table <- if (!is.na(home)) recipe_home_get(parts, home, spec[[1L]])
    # A column whose rows cannot be told apart could not be put back on them, so it stays.
    if (is.data.frame(table) && spec[[2L]] %in% names(table) && !is.null(recipe_row_keys(spec[[1L]], table))) {
      columns[[length(columns) + 1L]] <- list(
        table = spec[[1L]],
        name = spec[[2L]],
        values = table[[spec[[2L]]]],
        keys = recipe_row_keys(spec[[1L]], table)
      )
      table[[spec[[2L]]]] <- NULL
      parts <- recipe_home_set(parts, home, spec[[1L]], table)
    }
  }
  list(parts = parts, columns = columns)
}

# `parts` with the parked `columns` back, each value on the row it came from (found by the row's key): a row that was
# not there when the column was parked gets NA, and a column whose table has no keys, or has the column already, stays
# out. A table that is out itself gets its column back where it is held. `keep` limits the values to those in it, when
# it is given (a kind that the kinds do not have is not kept). The columns of each table go back in `order`.
recipe_unpark_columns <- function(parts, columns, order, keep = NULL) {
  checkmate::assert_list(parts)
  checkmate::assert_list(columns)
  checkmate::assert_list(order)
  checkmate::assert_character(keep, null.ok = TRUE)
  for (column in columns) {
    home <- recipe_table_home(parts, column$table)
    table <- if (!is.na(home)) recipe_home_get(parts, home, column$table)
    if (!is.data.frame(table) || column$name %in% names(table) || is.null(column$keys)) {
      next
    }
    keys <- recipe_row_keys(column$table, table)
    if (is.null(keys)) {
      next
    }
    values <- column$values[match(keys, column$keys)]
    if (!is.null(keep)) {
      values[!values %in% keep] <- NA
    }
    table[[column$name]] <- values
    wanted <- order$columns[[column$table]]
    table <- table[c(intersect(wanted, names(table)), setdiff(names(table), wanted))]
    parts <- recipe_home_set(parts, home, column$table, table)
  }
  parts
}

# `parts` without the call `fn`: its tables move to `parts$parked`, with the columns of the cards and links that name
# them (zone, moment, variants) and the arguments only it uses, so the map never turns into an error card.
recipe_drop_call <- function(parts, fn) {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_choice(fn, recipe_fns)
  if (identical(fn, "stage_map")) {
    cli::cli_abort("{.fn stage_map} draws the map and cannot be taken out.", class = "stagemap_error")
  }
  calls <- recipe_calls(parts)
  if (!calls$present[calls$fn == fn]) {
    return(parts)
  }
  effect <- recipe_effects[[fn]]
  order <- recipe_park_order(parts)
  record <- list(
    tables = parts$tables[intersect(effect$tables, names(parts$tables))],
    columns = list(),
    args = parts$args[intersect(effect$args, names(parts$args))],
    order = order
  )
  parts$tables[effect$tables] <- NULL
  parts$args[effect$args] <- NULL
  parked_columns <- recipe_park_columns(parts, effect$columns)
  parts <- parked_columns$parts
  record$columns <- parked_columns$columns
  parked <- parts$parked %||% list()
  parked[[fn]] <- record
  parts$parked <- parked
  parts
}

# `parts` with the call `fn` back: what was parked when it was taken out returns, and a call that was never there
# gets a small starter table made from the recipe's own cards.
recipe_add_call <- function(parts, fn) {
  recipe_assert_parts(parts)
  checkmate::assert_choice(fn, recipe_fns)
  if (identical(fn, "stage_map")) {
    return(parts)
  }
  calls <- recipe_calls(parts)
  if (calls$present[calls$fn == fn]) {
    return(parts)
  }
  record <- parts$parked[[fn]]
  parts <- if (is.null(record)) recipe_starter(parts, fn) else recipe_unpark(parts, record)
  recipe_unparked(parts, fn)
}

# `parts` without what is parked under `name`, a call or a table; no list is left once nothing is.
recipe_unparked <- function(parts, name) {
  checkmate::assert_list(parts)
  checkmate::assert_string(name)
  parts$parked[[name]] <- NULL
  if (length(parts$parked) == 0L) {
    parts$parked <- NULL
  }
  parts
}

# `parts` with what `record` holds (see recipe_drop_call()) put back where it was: the tables, the arguments, and the
# columns on the rows they came from.
recipe_unpark <- function(parts, record) {
  checkmate::assert_list(parts)
  checkmate::assert_list(record)
  parts$tables <- recipe_sort_tables(c(parts$tables, record$tables[setdiff(names(record$tables), names(parts$tables))]))
  parts$args <- recipe_reorder(
    c(parts$args, record$args[setdiff(names(record$args), names(parts$args))]),
    record$order$args
  )
  recipe_unpark_columns(parts, record$columns, record$order)
}

# The starter table of the layer `fn`, made from the cards of `parts`: a few links in the order of the cards, a zone
# round the first two cards, a moment for each of the first stages, two variants with the last card in one.
recipe_starter <- function(parts, fn) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(fn, names(recipe_primary))
  cards <- parts$tables$cards
  read <- recipe_read(parts)$tables$cards
  ids <- as.character(read$id)
  n <- length(ids)
  if (identical(fn, "add_links")) {
    if (n < 2L) {
      cli::cli_abort("{.fn add_links} needs two cards to link; there are {n}.", class = "stagemap_error")
    }
    k <- min(n, 4L)
    parts$tables$links <- data.frame(from = ids[seq_len(k - 1L)], to = ids[2:k])
  } else if (identical(fn, "add_zones")) {
    if ("zone" %in% names(cards) && !all(is.na(cards$zone))) {
      zones <- unique(as.character(cards$zone[!is.na(cards$zone)]))
      parts$tables$zones <- data.frame(id = zones, label = zones)
    } else {
      cards$zone <- ifelse(seq_len(n) <= 2L, "group", NA_character_)
      parts$tables$cards <- cards
      parts$tables$zones <- data.frame(id = "group", label = "A group of cards", text = "Cards in a zone share a note.")
    }
  } else if (identical(fn, "add_moments")) {
    stages <- parts$tables$stages
    stage_ids <- if (is.data.frame(stages)) as.character(stages$id) else unique(as.character(read$stage))
    stage_labels <- if (is.data.frame(stages)) as.character(stages$label) else stage_ids
    k <- min(length(stage_ids), 6L)
    parts$tables$moments <- data.frame(
      id = paste0("moment", seq_len(k)),
      label = stage_labels[seq_len(k)],
      stage = stage_ids[seq_len(k)]
    )
  } else if (identical(fn, "add_items")) {
    # One item that travels along every link, so a relay lists it on the cards it passes.
    parts$tables$items <- data.frame(id = "work", label = "The work")
    if (is.data.frame(parts$tables$links)) {
      parts$tables$links$item <- "work"
    }
  } else {
    parts$tables$variants <- data.frame(id = c("full", "short"), label = c("Full", "Short"))
    if (!"variants" %in% names(cards)) {
      cards$variants <- ifelse(seq_len(n) == n, "full", NA_character_)
      parts$tables$cards <- cards
    }
  }
  parts$tables <- recipe_sort_tables(parts$tables)
  parts
}

# `parts` with the optional table `name` ("stages", "lanes", "kinds" or "changes") added: what was parked when it was
# taken out returns, otherwise a starter table made from the recipe's own tables (see recipe_starter_table()). A table
# that is there already is left as it is.
recipe_add_table <- function(parts, name) {
  recipe_assert_parts(parts)
  checkmate::assert_choice(name, names(recipe_optional_tables))
  if (is.data.frame(parts$tables[[name]]) && nrow(parts$tables[[name]]) > 0L) {
    return(parts)
  }
  record <- parts$parked[[name]]
  if (is.null(record) && identical(name, "kinds")) {
    links <- parts$tables$links
    if (!is.data.frame(links) || nrow(links) == 0L) {
      cli::cli_abort("{.arg kinds} needs links to name a kind for; there are none.", class = "stagemap_error")
    }
    # No link names a kind yet: every link takes one kind, so the legend has something to say.
    if (!"kind" %in% names(links) || all(is.na(links$kind))) {
      parts$tables$links$kind <- "next"
    }
  }
  value <- if (is.null(record)) recipe_starter_table(parts, name) else record$tables[[name]]
  recipe_set_table(parts, unname(recipe_optional_tables[name]), name, value)
}

# The starter of an optional table, made from the tables of `parts`. A stage table has a line of text for each and a
# lane table a tone, so that the code writes it (a table of only the ids and labels the cards give is what stage_map()
# makes itself, and is left out of the code). Kinds are the ones the links name; changes is one change, at the first
# moment.
recipe_starter_table <- function(parts, name) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(name, names(recipe_optional_tables))
  tables <- recipe_read(parts)$tables
  if (name %in% c("stages", "lanes")) {
    if (identical(name, "stages")) {
      ids <- ids_from_cards(tables$cards, "stage")$id
      return(data.frame(id = ids, label = ids, text = sprintf("What happens in the %s stage.", ids)))
    }
    ids <- ids_from_cards(tables$cards, "lane")$id
    return(data.frame(id = ids, label = ids, tone = "accent"))
  }
  if (identical(name, "kinds")) {
    named <- unique(as.character(tables$links$kind[!is.na(tables$links$kind)]))
    return(data.frame(id = named, label = ifelse(named == "next", "Next step", named), line = "solid"))
  }
  if (identical(name, "stays")) {
    # The first item stays at the first card a link takes it to, else at the first card.
    item <- as.character(tables$items$id[[1L]])
    links <- tables$links
    at <- if (is.data.frame(links) && "item" %in% names(links)) {
      as.character(links$to[which(links$item == item)])
    } else {
      character()
    }
    card <- if (length(at) > 0L) at[[1L]] else as.character(tables$cards$id[[1L]])
    return(data.frame(item = item, card = card, note = "Waits here"))
  }
  moments <- tables$moments
  if (!is.data.frame(moments) || nrow(moments) == 0L) {
    cli::cli_abort("{.arg changes} needs moments to change cards at; there are none.", class = "stagemap_error")
  }
  cards <- tables$cards
  on_stage <- which(as.character(cards$stage) == as.character(moments$stage[[1L]]))
  card <- as.character(cards$id[[if (length(on_stage) > 0L) on_stage[[1L]] else 1L]])
  data.frame(moment = as.character(moments$id[[1L]]), card = card, status = "done")
}

# --- The arguments ------------------------------------------------------------------------------------------------

# What the Inspector shows for each argument of the calls: its kind and one line of help and, for a kept one, why the
# app does not edit it. An argument that a function gains later and this list lacks is "kept" until a line is added.
recipe_arg_notes <- function() {
  kept <- function(help, why) list(kind = "kept", help = help, why = why)
  list(
    title = list(kind = "text", help = "The title drawn above the map; leave it empty for none."),
    subtitle = list(kind = "text", help = "One line drawn under the title; leave it empty for none."),
    alt = list(kind = "text", help = "The map's name for screen readers; leave it empty to use the title."),
    orientation = list(kind = "choice", help = "Which way the stages of a grid run: across the page or down it."),
    variant = list(kind = "choice", help = "The variant the map starts on, once variants are added."),
    statuses = kept(
      "Your own words and looks for the statuses, one row each.",
      "The recipe's own words and looks for the statuses are written as they are, not edited here."
    ),
    column_names = kept(
      "Your own column names for the tables, by table. A required column still missing is taken by its common name.",
      "The recipe names its own columns as it needs, and the app leaves that as written."
    ),
    motion = kept(
      "Whether cards glide and dots travel between moments.",
      "Motion follows the reader's own reduced-motion setting, so the app leaves it as the recipe writes it."
    ),
    legend = list(kind = "flag", help = "Whether the legend is shown."),
    summary = list(kind = "flag", help = "Whether summary tiles above the map count its cards, stages and lanes."),
    cell_columns = list(kind = "count", help = "How many columns of cards a cell holds, from 1 to 6."),
    card_order = list(
      kind = "choice",
      help = "Whether cards move within a cell to cross fewer lines, or keep the table's order."
    ),
    bundle_links = list(kind = "choice", help = "Whether links of one kind that leave a card share a trunk."),
    flow = list(kind = "choice", help = "Whether dots run along the links to show work going on."),
    focus_column = list(kind = "choice", help = "The column of the cards to pick cards by, listed after the legend."),
    density = list(kind = "choice", help = "How much room the grid takes."),
    full_screen = list(kind = "flag", help = "Whether the map has a Full screen button."),
    outside_click = kept(
      "Whether a click outside the map lets go of the selected card or stage.",
      "A click on the app's own buttons must not let go of the selected card, so this stays as written."
    ),
    player = kept(
      "Whether the player is shown.",
      "The player shows when a recipe has moments, so the app does not write this."
    ),
    panels = kept(
      "Whether the card details, stage panel and zone notes are shown.",
      "The app draws the map with its panels, so this stays as the recipe writes it."
    ),
    routing = list(kind = "choice", help = "How a grid routes its links: around the cards, or straight."),
    item_rows = list(kind = "flag", help = "Whether the cards of a relay list the items that stay there."),
    item_rows_max = list(kind = "count", help = "How many items a relay card lists before \"+n more\"."),
    tone_labels = kept(
      "The word each card colour stands for, shown as a key in the legend and on the cards.",
      "The recipe's own words for its colours are written as they are, not edited here."
    ),
    tone_labels_at = list(
      kind = "choice",
      help = "Whether the colour words show on the cards and in the key, or in the key alone."
    ),
    item_bands = list(kind = "flag", help = "Whether a relay draws a band for each group of items."),
    theme = list(
      kind = "theme",
      help = "The map's colours, fonts and corners, from map_theme(): set every part in the Theme panel beside the map."
    ),
    class = kept(
      "CSS class names placed on the map's outer box.",
      "The app does not load custom CSS for a recipe, so class names stay as written."
    ),
    width = kept("The width of the map.", "The app sizes the map to the page, so no width is written."),
    height = kept("The height of the map.", "The app sizes the map to the page, so no height is written."),
    element_id = kept(
      "The HTML id of the map.",
      "The app gives the map its own id, so no fixed id is written."
    ),
    links = list(kind = "table", help = "One row for each link: the card it leaves, the card it reaches and its kind."),
    kinds = list(kind = "table", help = "The kinds of link, named in the legend, with the look of each line."),
    zones = list(kind = "table", help = "One row for each zone; a card joins one through its zone column."),
    moments = list(kind = "table", help = "The moments to play through, one row each, in playing order."),
    changes = list(
      kind = "table",
      help = "What each moment changes on a card: its status, its stage or whether it shows."
    ),
    intro = list(kind = "text", help = "The caption shown before the first moment; leave it empty for none."),
    variants = list(kind = "table", help = "The versions of the map; a card lists the ones it is in."),
    items = list(kind = "table", help = "The things that travel along the links, one row each; a link names its item."),
    stays = list(kind = "table", help = "Where an item stays: its card, and from which moment or date.")
  )
}

# --- Kinds of map ----------------------------------------------------------------------------------------------------
# A recipe is drawn as one kind of map at a time, and the reader switches the kind over the same data. Each kind is a
# function of the package and the layout it draws. A recipe's parts are written as a stage map; a kind that does not
# take some of them (a relay's lanes) has them set aside in `parts$parked$kind`, with the settings
# its layout does not draw, and they come back when the reader switches again.

# The order the parts keep their arguments in: those of stage_map(), then the ones the app keeps beside them.
recipe_args_order <- c(recipe_arg_names(), "intro", "variant", "highlight", "made_by")

# The kinds of map, in the order the app offers them: id, the word on the chip, the function and the layout it draws.
recipe_kinds <- data.frame(
  id = c("stage", "dates", "relay"),
  label = c("Stage map", "Dates", "Relay"),
  fn = c("stage_map", "date_map", "relay_map"),
  layout = c("grid", "dates", "relay"),
  stringsAsFactors = FALSE
)

# What each kind leaves out of the stage map's parts: tables, columns (each `c(table, column)`) and arguments. A relay
# has no lanes, and only a relay lists items on its cards.
recipe_kind_effects <- list(
  stage = list(tables = character(), columns = list(c("cards", "item_rows")), args = character()),
  dates = list(tables = character(), columns = list(c("cards", "item_rows")), args = character()),
  relay = list(tables = "lanes", columns = list(c("cards", "lane"), c("changes", "stage")), args = character())
)

# The kind `parts` are drawn as: the id of recipe_kinds whose function made them.
recipe_kind_of <- function(parts) {
  checkmate::assert_list(parts)
  recipe_kinds$id[[match(parts$args$made_by %||% "stage_map", recipe_kinds$fn)]]
}

# The function that draws `parts`, as its name.
recipe_map_fn <- function(parts) {
  checkmate::assert_list(parts)
  parts$args$made_by %||% "stage_map"
}

# `parts` drawn as the kind `kind`: what the kind before set aside comes back, then what this kind does not take is set
# aside (see recipe_kind_effects), with the settings of the map its layout does not draw.
recipe_set_kind <- function(parts, kind) {
  recipe_assert_parts(parts)
  checkmate::assert_choice(kind, recipe_kinds$id)
  record <- parts$parked$kind
  if (!is.null(record)) {
    parts <- recipe_unparked(recipe_unpark(parts, record), "kind")
  }
  row <- recipe_kinds[recipe_kinds$id == kind, ]
  effect <- recipe_kind_effects[[kind]]
  layout <- row$layout
  ignored <- Filter(
    function(name) identical(sm_support("options", name, layout), "ignores"),
    intersect(names(parts$args), names(map_option_defaults))
  )
  args <- intersect(c(effect$args, ignored), names(parts$args))
  order <- recipe_park_order(parts)
  # The arguments go back in the app's own order (see the end), so a call put back later keeps it too.
  order$args <- recipe_args_order
  record <- list(
    tables = parts$tables[intersect(effect$tables, names(parts$tables))],
    columns = list(),
    args = parts$args[args],
    order = order
  )
  parts$tables[effect$tables] <- NULL
  parts$args[args] <- NULL
  parked_columns <- recipe_park_columns(parts, effect$columns)
  parts <- parked_columns$parts
  record$columns <- parked_columns$columns
  if (length(record$tables) + length(record$columns) + length(record$args) > 0L) {
    parked <- parts$parked %||% list()
    parked$kind <- record
    parts$parked <- parked
  }
  parts$args$layout <- if (!identical(layout, "grid")) layout
  parts$args$made_by <- if (!identical(row$fn, "stage_map")) row$fn
  # In one order whatever the kinds before, so switching there and back gives the same parts.
  parts$args <- recipe_reorder(parts$args, recipe_args_order)
  if (length(parts$args) == 0L) {
    parts$args <- list()
  }
  parts
}

# The names the map reads the columns of the table `name` of `parts` by, in the table's order: those `column_names`
# gives, then the common names the map takes for a required column it lacks (`name` for `label`), by the package's own
# rule. Character(0) for a table that is not there.
recipe_read_names <- function(parts, name) {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_string(name, min.chars = 1L)
  table <- parts$tables[[name]]
  if (!is.data.frame(table)) {
    return(character())
  }
  # A map's own tables need what its layout needs; a layer's tables need the same in every layout.
  layout <- if (name %in% c("cards", "stages", "lanes", "statuses")) parts$args$layout %||% "grid"
  given <- parts$args$column_names[intersect(name, names(parts$args$column_names))]
  read <- suppressMessages(apply_column_names(
    stats::setNames(list(table), name),
    if (length(given) > 0L) given,
    layout = layout,
    focus_column = parts$args$focus_column
  ))
  names(read[[name]])
}

# `parts` with every table's columns under the names the map reads them by (see recipe_read_names()): what the app
# looks values up in. The code and the Data view keep the recipe's own names.
recipe_read <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  for (name in names(parts$tables)) {
    names(parts$tables[[name]]) <- recipe_read_names(parts, name)
  }
  parts
}

# TRUE where the map of `parts` picks a stage: on a grid that shows its panels, with a stage that has a text, an
# overline or a snippet, or with moments. Elsewhere a click on a stage name and sm_select(stage =) do nothing.
recipe_stages_open <- function(parts) {
  recipe_assert_parts(parts)
  stages <- parts$tables$stages
  told <- vapply(
    intersect(c("text", "overline", "snippet"), names(stages)),
    function(column) any(!is.na(stages[[column]])),
    logical(1)
  )
  moments <- parts$tables$moments
  identical(parts$args$layout %||% "grid", "grid") &&
    !isFALSE(parts$args$panels) &&
    (any(told) || (is.data.frame(moments) && nrow(moments) > 0L))
}

# The ids a column of flags marks as TRUE: a stage or lane folded, or a card hidden or disabled, at the start.
recipe_flagged <- function(table, column) {
  checkmate::assert_data_frame(table, null.ok = TRUE)
  checkmate::assert_string(column, min.chars = 1L)
  if (is.null(table[[column]])) character() else as.character(table$id[which(as.logical(table[[column]]))])
}

# The links the map of `parts` draws: the rows of its links table, under the map's names, then the arrows of the `after`
# column of its cards (see map_drawn()). NULL when there are none.
recipe_links <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  map_drawn(recipe_read(parts)$tables)$links
}

# What the map of `parts` draws when it opens: `cards`, `stages` and `lanes` the ids in the picture and not folded away
# or hidden, `links` the rows of the links table that join two such cards. Only the grid folds. The verbs of the app
# act on these, so that what they do can be seen.
recipe_drawn <- function(parts) {
  recipe_assert_parts(parts)
  tables <- recipe_read(parts)$tables
  cards <- tables$cards
  grid <- identical(parts$args$layout %||% "grid", "grid")
  variants <- as.character(tables$variants$id)
  shown <- if (length(variants) > 0L) in_variant(cards, parts$args$variant %||% variants[[1L]]) else TRUE
  stages <- as.character(if (is.data.frame(tables$stages)) tables$stages$id else unique(cards$stage))
  lanes <- as.character(if (is.data.frame(tables$lanes)) tables$lanes$id else unique(cards$lane))
  folded_stages <- if (grid) recipe_flagged(tables$stages, "folded") else character()
  folded_lanes <- if (grid) recipe_flagged(tables$lanes, "folded") else character()
  stages <- setdiff(stages, folded_stages)
  lanes <- setdiff(lanes, folded_lanes)
  ids <- as.character(cards$id[shown])
  away <- recipe_flagged(cards, "hidden")
  in_fold <- as.character(cards$id[as.character(cards$stage) %in% folded_stages])
  if (grid) {
    in_fold <- c(in_fold, as.character(cards$id[as.character(cards$lane) %in% folded_lanes]))
  }
  ids <- setdiff(ids, c(away, in_fold))
  links <- recipe_links(parts)
  drawn_links <- if (is.data.frame(links)) which(links$from %in% ids & links$to %in% ids) else integer()
  list(cards = ids, stages = stages, lanes = lanes, links = drawn_links)
}

# The arguments of the sm_select() call that picks what the pick record `record` picked, written as sm_code() writes a
# picked map.
recipe_pick_args <- function(record) {
  checkmate::assert_list(record, names = "unique", min.len = 1L)
  code_map_start_calls(list(), list(selected = record))[[1L]]$args
}

# The name the map gives the link in row `row` of the table `links`: its own id, else its row number.
recipe_link_id <- function(links, row) {
  checkmate::assert_data_frame(links, min.rows = 1L)
  checkmate::assert_int(row, lower = 1L, upper = nrow(links))
  map_link_ids(list(links = links))[[row]]
}

# What the kind `parts` are drawn as does with each column of the table `name`, from the package's own table of what
# each layout draws: "needed" (the map cannot do without it), "drawn", "details" (shown in a card's details or a panel,
# not in the picture), "ignored" (the layout leaves it out) or "own" (a column the map does not read, kept in R).
recipe_column_marks <- function(parts, name) {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_string(name, min.chars = 1L)
  table <- parts$tables[[name]]
  if (!is.data.frame(table)) {
    return(character())
  }
  layout <- parts$args$layout %||% "grid"
  drawn_as <- support_drawn_as(layout, parts$args$orientation)
  fields <- sm_read("stage-map.json")$data[[name]]$fields
  # What a kind needs beyond the fields every map needs: dates a day for each stage.
  needs <- if (identical(layout, "dates")) "stages$date"
  read <- recipe_read_names(parts, name)
  marks <- vapply(
    read,
    function(column) {
      field <- fields[[column]]
      if (paste0(name, "$", column) %in% needs) {
        return("needed")
      }
      # `after` of the cards is not a field of the map's own: its arrows are drawn as links are (see sm_support()).
      if (is.null(field) && !column %in% names(r_columns[[name]])) {
        # A column of the cards the reader picks by (focus_column) is sent to the map; any other is the recipe's own.
        return(if (identical(name, "cards") && identical(column, parts$args$focus_column)) "drawn" else "own")
      }
      if (isTRUE(field$required)) {
        return("needed")
      }
      word <- sm_support(name, column, drawn_as) %||% "draws"
      switch(word, draws = "drawn", describes = "details", "ignored")
    },
    ""
  )
  stats::setNames(marks, names(table))
}

# What the kind `parts` are drawn as has set aside (see recipe_set_kind()), in words: "lanes", "cards$lane".
recipe_set_aside <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  record <- parts$parked$kind
  c(
    names(record$tables),
    vapply(record$columns, function(column) paste0(column$table, "$", column$name), "")
  )
}

# The looks the app offers, each a map_theme() or none: the word on its button and the theme it writes.
recipe_looks <- list(
  plain = list(label = "Plain", theme = NULL),
  violet = list(label = "Violet", theme = map_theme(accent = "#6d28d9")),
  serif = list(label = "Serif", theme = map_theme(accent = "#9a3412", heading_font = "Georgia, serif")),
  rounded = list(label = "Rounded", theme = map_theme(accent = "#0f766e", radius = 14))
)

# --- The Theme panel -----------------------------------------------------------------------------------------------
# The panel beside the map sets every part of map_theme(): the colours `accent`, `bg` and `fg`, the three fonts, the
# radius, the mode and each colour role. A theme is changed one part at a time (recipe_theme_set()), and map_theme()
# checks each change, so a colour it cannot take changes nothing and says why.

# The parts of map_theme() the panel sets apart from the roles, in the order it shows them.
recipe_theme_colours <- c("accent", "bg", "fg")
recipe_theme_font_parts <- c("font", "heading_font", "mono_font")

# The fonts the panel offers: "" keeps the page's font. A font of the recipe's own is offered beside them.
recipe_theme_fonts <- c(
  "(the page's)" = "",
  Serif = "Georgia, serif",
  Sans = "Helvetica, Arial, sans-serif",
  Humanist = "\"Trebuchet MS\", sans-serif",
  Mono = "ui-monospace, Menlo, monospace"
)

# The modes of map_theme(): "page", the default, follows the page's light or dark mode.
recipe_theme_modes <- c("Follow the page" = "page", Light = "light", Dark = "dark")

# The colour roles of map_theme(roles =), in the groups its help names them in, with `_` between words as code writes
# them. The cards' roles are the map's own, which the package lists apart from the engine's. The tones are named by the
# word a `tone` column takes, with the role beside it; cat_7 and the scale colours are left out, as no map uses them.
recipe_theme_roles <- function() {
  own <- gsub("-", "_", setdiff(theme_role_names(), theme_engine_roles), fixed = TRUE)
  list(
    Statuses = c("good", "warn", "bad", "info", "good_soft", "warn_soft", "bad_soft"),
    Tones = c(
      "accent (cat_1)" = "cat_1",
      "orange (cat_2)" = "cat_2",
      "blue (cat_3)" = "cat_3",
      "violet (cat_4)" = "cat_4",
      "pink (cat_5)" = "cat_5",
      "gold (cat_6)" = "cat_6",
      "grey (cat_8)" = "cat_8"
    ),
    Cards = own,
    Text = c("ink", "muted", "accent_ink", "on_accent"),
    Surfaces = c(
      "page",
      "card",
      "panel",
      "panel_soft",
      "sidebar",
      "drawer",
      "popup",
      "line",
      "line_strong",
      "mark_muted",
      "accent",
      "accent_soft",
      "accent_line",
      "focus"
    )
  )
}

# `theme` (a map_theme() or NULL) with one part set to `value`: `part` is a part of map_theme() ("accent", "radius")
# or "roles.<role>"; a value of "" or NULL takes the part out. A colour may be a hex code or a colour name R knows,
# and map_theme() checks it: a value it cannot take is an error of its own words, which the caller shows.
recipe_theme_set <- function(theme, part, value) {
  checkmate::assert_class(theme, "stagemap_theme", null.ok = TRUE)
  checkmate::assert_string(part, min.chars = 1L)
  checkmate::assert(checkmate::check_atomic(value), checkmate::check_null(value), .var.name = "value")
  spec <- if (is.null(theme)) list() else unclass(theme)
  blank <- is.null(value) || (length(value) == 1L && (is.na(value) || !nzchar(trimws(as.character(value)))))
  if (startsWith(part, "roles.")) {
    role <- substring(part, nchar("roles.") + 1L)
    checkmate::assert_choice(role, unlist(recipe_theme_roles(), use.names = FALSE), .var.name = "part")
    roles <- spec$roles %||% list()
    roles[[role]] <- if (!blank) as.character(value)
    spec$roles <- if (length(roles) > 0L) roles
  } else {
    parts <- c(recipe_theme_colours, recipe_theme_font_parts, "radius", "mode")
    checkmate::assert_choice(part, parts, .var.name = "part")
    spec[[part]] <- if (!blank) {
      if (identical(part, "radius")) as.numeric(value) else as.character(value)
    }
    if (identical(spec$mode, "page")) {
      spec$mode <- NULL
    }
  }
  do.call(map_theme, drop_nulls(spec))
}

# The roles of `theme` whose colour does not stand out enough from the page behind it: a status or tone under
# 3:1, a text colour under 4.5:1, as the map warns in the browser's console. The page is the theme's own `page` role,
# else its `bg`, else white (or near-black in dark mode). A data.frame(role, ratio, floor), no rows when all are fine.
recipe_theme_contrast <- function(theme) {
  checkmate::assert_class(theme, "stagemap_theme", null.ok = TRUE)
  none <- data.frame(role = character(), ratio = numeric(), floor = numeric())
  roles <- theme$roles
  if (length(roles) == 0L) {
    return(none)
  }
  groups <- recipe_theme_roles()
  floors <- c(
    stats::setNames(rep(3, length(groups$Statuses) + length(groups$Tones)), c(groups$Statuses, unname(groups$Tones))),
    stats::setNames(rep(4.5, length(groups$Text)), groups$Text)
  )
  # The soft fills sit behind words, not on the page: they are not marks.
  floors <- floors[!endsWith(names(floors), "_soft")]
  checked <- intersect(names(roles), names(floors))
  if (length(checked) == 0L) {
    return(none)
  }
  page <- roles$page %||% theme$bg %||% (if (identical(theme$mode, "dark")) "#0d1117" else "#ffffff")
  ratio <- vapply(checked, function(role) recipe_contrast(roles[[role]], page), numeric(1))
  out <- data.frame(role = checked, ratio = round(ratio, 1), floor = unname(floors[checked]))
  rownames(out) <- NULL
  out[out$ratio < out$floor, , drop = FALSE]
}

# The contrast ratio of two colours (WCAG 2): 1 when they are the same, 21 for black on white.
recipe_contrast <- function(a, b) {
  checkmate::assert_string(a, min.chars = 1L)
  checkmate::assert_string(b, min.chars = 1L)
  lum <- function(colour) {
    rgb <- grDevices::col2rgb(colour)[, 1L] / 255
    linear <- ifelse(rgb <= 0.03928, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
    sum(c(0.2126, 0.7152, 0.0722) * linear)
  }
  light <- sort(c(lum(a), lum(b)), decreasing = TRUE)
  (light[[1L]] + 0.05) / (light[[2L]] + 0.05)
}

# The look `parts` are drawn in: the id of recipe_looks whose theme they hold, or NA for a theme of the recipe's own.
recipe_look_of <- function(parts) {
  checkmate::assert_list(parts)
  theme <- parts$args$theme
  found <- names(recipe_looks)[vapply(recipe_looks, function(look) identical(look$theme, theme), logical(1))]
  if (length(found) > 0L) found[[1L]] else NA_character_
}

# `parts` drawn in the look `look`: its theme is written as the map's `theme`, or none for "plain".
recipe_set_look <- function(parts, look) {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_choice(look, names(recipe_looks))
  parts$args$theme <- recipe_looks[[look]]$theme
  parts$args <- recipe_reorder(parts$args, recipe_args_order)
  parts
}

# Why `parts` cannot be drawn as `kind`, in the package's own words, or NULL when they can: the map is built, and an
# error or a warning is the reason.
recipe_kind_problem <- function(parts, kind) {
  recipe_assert_parts(parts)
  checkmate::assert_choice(kind, recipe_kinds$id)
  # The first reason found, kept outside the handlers that find it.
  found <- new.env(parent = emptyenv())
  tryCatch(
    withCallingHandlers(
      recipe_build(recipe_set_kind(parts, kind)),
      warning = function(warning) {
        found$why <- found$why %||% conditionMessage(warning)
        invokeRestart("muffleWarning")
      },
      message = function(message) invokeRestart("muffleMessage")
    ),
    # The error that stopped the build, over any warning before it.
    error = function(error) found$why <- conditionMessage(error)
  )
  if (is.null(found$why)) NULL else recipe_reason(found$why)
}

# A condition's message as one plain line: its first line, and what is wrong (the line after a cross), without the
# styling. A line's text runs on over the indented lines under it.
recipe_reason <- function(text) {
  checkmate::assert_string(text)
  lines <- strsplit(cli::ansi_strip(text), "\n")[[1L]]
  if (length(lines) == 0L) {
    return("")
  }
  parts <- split(lines, cumsum(!grepl("^\\s", lines)))
  parts <- vapply(parts, function(part) paste(trimws(part), collapse = " "), "")
  wrong <- grep("^\u2716", parts, value = TRUE)
  paste(c(parts[[1L]], if (length(wrong) > 0L) trimws(sub("^\u2716", "", wrong[[1L]]))), collapse = " ")
}

# The layouts the app draws, one for each kind of map (recipe_kinds).
recipe_layouts <- unique(recipe_kinds$layout)

# TRUE when `name` is a switch of map_options() that, of the layouts the app offers, the grid alone draws, as the
# engine's table says.
recipe_grid_only <- function(name) {
  checkmate::assert_string(name, min.chars = 1L)
  others <- setdiff(recipe_layouts, "grid")
  name %in%
    names(map_option_defaults) &&
    identical(sm_support("options", name, "grid"), "draws") &&
    all(vapply(others, function(layout) identical(sm_support("options", name, layout), "ignores"), logical(1)))
}

# The choices of the "choice" arguments: the layout, orientation, bundle_links and flow values stage_map() draws, the
# densities, routings, card orders and outside_click values it accepts, the recipe's columns for focus_column and its
# variants for the variant.
recipe_arg_choices <- function(name, parts) {
  checkmate::assert_string(name, min.chars = 1L)
  recipe_assert_parts(parts, cards = FALSE)
  options <- sm_spec()$fields$options$fields
  # A setting only the grid draws offers its default alone in another layout.
  if (recipe_grid_only(name) && !identical(parts$args$layout %||% "grid", "grid")) {
    return(as.character(map_option_defaults[[name]]))
  }
  switch(
    name,
    outside_click = options$outside_click$values,
    density = options$density$values,
    routing = options$routing$values,
    card_order = options$card_order$values,
    tone_labels_at = options$tone_labels_at$values,
    bundle_links = ,
    flow = setdiff(stage_map_choices[[name]], stage_map_later[[name]]),
    orientation = stage_map_choices$orientation,
    focus_column = recipe_focus_labels(parts),
    variant = as.character(parts$tables$variants$id),
    character()
  )
}

# The choices of focus_column for `parts`: the names the map reads the cards' columns by (recipe_focus_choices()),
# each renamed one labelled with the recipe's own name beside it.
recipe_focus_labels <- function(parts) {
  recipe_assert_parts(parts)
  choices <- recipe_focus_choices(recipe_read(parts)$tables$cards)
  own <- names(parts$tables$cards)[match(choices, recipe_read_names(parts, "cards"))]
  renamed <- own != choices
  if (any(renamed)) {
    names(choices) <- ifelse(renamed, sprintf("%s (your %s)", choices, own), choices)
  }
  choices
}

# The columns of `cards` a focus_column can pick by: those of text, factors or numbers, but for the id and for a name
# the engine uses for its own drawing.
recipe_focus_choices <- function(cards) {
  checkmate::assert_data_frame(cards, null.ok = TRUE)
  usable <- vapply(cards, function(column) is.character(column) || is.factor(column) || is.numeric(column), logical(1))
  setdiff(as.character(names(cards)[usable]), c("id", stage_map_focus_reserved))
}

# The R text of a value, as the code writes it.
recipe_text <- function(value) {
  checkmate::assert(checkmate::check_atomic(value), checkmate::check_list(value, null.ok = TRUE), .var.name = "value")
  code_flat(code_value(value))
}

# TRUE when `value` is what `name` is without it: the default of stage_map() (a number equal by value), or, for a name
# stage_map() does not take (`intro`, `highlight`), NULL.
recipe_is_default <- function(name, value) {
  checkmate::assert_string(name, min.chars = 1L)
  if (is.null(value)) {
    return(TRUE)
  }
  if (name %in% names(map_option_defaults)) {
    default <- map_option_defaults[[name]]
    return(
      !is.null(default) &&
        if (is.numeric(value) && is.numeric(default)) isTRUE(value == default) else identical(value, default)
    )
  }
  if (!name %in% names(formals(stage_map))) {
    return(FALSE)
  }
  length(code_map_given(stats::setNames(list(value), name), stage_map)) == 0L
}

# The arguments of the call `fn` that the app shows: those of stage_map() but its tables and the dots, and those of a
# layer but the map and the dots.
recipe_fn_args <- function(fn) {
  checkmate::assert_choice(fn, recipe_fns)
  # Read from the function itself, so a new argument appears here until it is described.
  # A layer's `column_names` is left out: the app's tables already use the map's column names.
  if (identical(fn, "stage_map")) {
    return(recipe_arg_names())
  }
  tables <- c("map", "column_names")
  # The variant to start on is sm_variant()'s, written after add_variants(): the app keeps it with that call.
  c(setdiff(names(formals(match.fun(fn))), c(tables, "...")), if (identical(fn, "add_variants")) "variant")
}

# One row of recipe_args(): the argument `name` of the call `fn`, described by `note`.
recipe_arg_row <- function(parts, fn, name, note) {
  checkmate::assert_choice(fn, recipe_fns)
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_list(note)
  is_table <- name %in% recipe_table_args
  if (is_table) {
    table <- parts$tables[[name]]
    short_form <- identical(name, "statuses") && !is.null(parts$args$statuses)
    written <- (is.data.frame(table) && nrow(table) > 0L) || short_form
    # A table is its variable, which the chain names; the short form of statuses is written in place.
    text <- if (short_form && !(is.data.frame(table) && nrow(table) > 0L)) {
      recipe_text(parts$args$statuses)
    } else if (written) {
      name
    } else {
      "NULL"
    }
  } else {
    value <- parts$args[[name]]
    # Written is being in the parts, even at the default: the code writes it (see recipe_chain_calls()).
    written <- !is.null(value)
    default <- if (name %in% names(map_option_defaults)) {
      map_option_defaults[[name]]
    } else {
      eval(formals(match.fun(fn))[[name]])
    }
    text <- recipe_text(if (written) value else default)
  }
  data.frame(
    name = name,
    written = written,
    value = text,
    kind = note$kind,
    help = note$help,
    grid_only = identical(fn, "stage_map") && recipe_grid_only(name),
    why = if (identical(note$kind, "kept")) note$why else NA_character_,
    stringsAsFactors = FALSE
  )
}

# One row for each argument of the call `fn` (see the CONTRACT at the top), written or not.
recipe_args <- function(parts, fn = "stage_map") {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_choice(fn, recipe_fns)
  names <- if (identical(fn, "stage_map")) recipe_map_args(parts) else recipe_fn_args(fn)
  notes <- recipe_arg_notes()
  rows <- lapply(names, function(name) {
    note <- notes[[name]] %||% list(kind = "kept", help = "The app does not edit this yet.", why = "Not described yet.")
    recipe_arg_row(parts, fn, name, note)
  })
  out <- do.call(rbind, rows)
  out$choices <- lapply(seq_along(names), function(i) {
    if (identical(out$kind[[i]], "choice")) recipe_arg_choices(names[[i]], parts) else character()
  })
  out[c("name", "written", "value", "kind", "choices", "help", "grid_only", "why")]
}

# The arguments of the map's call that the app shows for the kind `parts` are drawn as: those of stage_map() but the
# layout, which the kind sets, those the kind's function sets itself and the switches the layout does not draw.
recipe_map_args <- function(parts) {
  checkmate::assert_list(parts)
  fn <- recipe_map_fn(parts)
  layout <- parts$args$layout %||% "grid"
  names <- setdiff(recipe_arg_names(), c("layout", code_map_refused[[fn]]))
  drawn <- vapply(
    names,
    function(name) !name %in% names(map_option_defaults) || !identical(sm_support("options", name, layout), "ignores"),
    logical(1)
  )
  names[drawn]
}

# The names `recipe_set_arg()` takes for the call `fn`: its arguments, and for stage_map() also its tables `stages`
# and `lanes`, `intro` (of add_moments()) and `highlight` (of sm_highlight()), which the parts keep with the other
# arguments.
recipe_settable <- function(fn) {
  checkmate::assert_choice(fn, recipe_fns)
  # The layout is the kind's (recipe_set_kind()), not an argument set on its own.
  c(setdiff(recipe_fn_args(fn), "layout"), if (identical(fn, "stage_map")) c("stages", "lanes", "intro", "highlight"))
}

# `parts` with `args[[name]]` of the call `fn` set to `value`. A value that is what the argument is without it (its
# default, or NULL) removes the argument, so the code stops writing it; with `keep_default` a default stays, so the code
# writes it (NULL still removes: it is the argument without a value). A table argument is set in `parts$tables`: NULL,
# or no rows, takes it out. For the table that makes a layer (`links`, `zones`, `moments`, `variants`) that takes the
# call out, with recipe_drop_call(); taking out `kinds` takes the kind column of the links with it.
recipe_set_arg <- function(parts, name, value, fn = "stage_map", keep_default = FALSE) {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_choice(fn, recipe_fns)
  checkmate::assert_flag(keep_default)
  checkmate::assert_choice(name, recipe_settable(fn))
  if (name %in% recipe_table_args) {
    if (identical(name, "statuses") && is.character(value)) {
      checkmate::assert_character(value, any.missing = FALSE, names = "unique", .var.name = "value")
      parts$tables$statuses <- NULL
      parts$args$statuses <- if (length(value) > 0L) value
      return(parts)
    }
    checkmate::assert_data_frame(value, null.ok = TRUE, .var.name = "value")
    return(recipe_set_table(parts, fn, name, value))
  }
  checkmate::assert(checkmate::check_atomic(value), checkmate::check_list(value, null.ok = TRUE), .var.name = "value")
  if (name %in% c("title", "intro")) {
    # The help says an empty text means none: it is the argument without a value.
    if (checkmate::test_string(value) && !nzchar(value)) {
      value <- NULL
    }
    checkmate::assert_string(value, null.ok = TRUE, .var.name = "value")
  }
  if (identical(name, "intro")) {
    if (!is.null(value) && !recipe_calls(parts)$present[recipe_fns == "add_moments"]) {
      cli::cli_abort("{.arg intro} belongs to {.fn add_moments}, which is not in the chain.", class = "stagemap_error")
    }
  }
  keep <- !is.null(value) && (keep_default || !recipe_is_default(name, value))
  parts$args[[name]] <- if (keep) value
  # A setting the layout does not draw goes, so the code of the map never writes one that warns.
  layout <- parts$args$layout %||% "grid"
  for (setting in intersect(names(parts$args), names(map_option_defaults))) {
    if (
      identical(sm_support("options", setting, layout), "ignores") &&
        !recipe_is_default(setting, parts$args[[setting]])
    ) {
      parts$args[[setting]] <- NULL
    }
  }
  parts
}

# `parts` with the table `name` of the call `fn` set to the data frame `value`, or taken out when it is NULL or has no
# rows (see recipe_set_arg()).
recipe_set_table <- function(parts, fn, name, value) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(fn, recipe_fns)
  checkmate::assert_choice(name, recipe_table_args)
  checkmate::assert_data_frame(value, null.ok = TRUE)
  primary <- identical(name, unname(recipe_primary[fn]))
  if (is.null(value) || nrow(value) == 0L) {
    if (primary) {
      return(recipe_drop_call(parts, fn))
    }
    if (name %in% names(recipe_optional_tables) && is.data.frame(parts$tables[[name]])) {
      # The table is kept aside and comes back when it is added again. The kind of each link goes with the kinds.
      order <- recipe_park_order(parts)
      specs <- if (identical(name, "kinds") && "kind" %in% names(parts$tables$links)) {
        list(c("links", "kind"))
      } else {
        list()
      }
      parked_columns <- recipe_park_columns(parts, specs)
      parts <- parked_columns$parts
      parked <- parts$parked %||% list()
      parked[[name]] <- list(
        tables = parts$tables[name],
        columns = parked_columns$columns,
        args = list(),
        order = order
      )
      parts$parked <- parked
    }
    parts$tables[[name]] <- NULL
    if (identical(name, "statuses")) {
      parts$args$statuses <- NULL
    }
    return(parts)
  }
  if (!primary && !identical(fn, "stage_map") && !recipe_calls(parts)$present[recipe_fns == fn]) {
    cli::cli_abort("{.fn {fn}} is not in the chain, so it takes no {.arg {name}}.", class = "stagemap_error")
  }
  parts$tables[[name]] <- value
  parts$tables <- recipe_sort_tables(parts$tables)
  if (identical(name, "statuses")) {
    parts$args$statuses <- NULL
  }
  if (name %in% names(recipe_optional_tables) && !is.null(parts$parked[[name]])) {
    record <- parts$parked[[name]]
    keep <- if (identical(name, "kinds")) as.character(value$id)
    parts <- recipe_unparked(recipe_unpark_columns(parts, record$columns, record$order, keep = keep), name)
  }
  if (primary) {
    parts <- recipe_unparked(parts, fn)
  }
  parts
}

# --- The Data view ------------------------------------------------------------------------------------------------

# The columns that hold an id of a table, for the Data view: a cell of `table$column` names an id of the table
# `refers`. Every table of the recipes has its own `id`.
recipe_id_columns <- function() {
  columns <- function(table, ...) {
    refers <- c(...)
    data.frame(table = table, column = names(refers), refers = unname(refers), stringsAsFactors = FALSE)
  }
  out <- rbind(
    columns("cards", id = "cards", stage = "stages", lane = "lanes", zone = "zones", after = "cards"),
    columns("stages", id = "stages"),
    columns("lanes", id = "lanes"),
    columns("links", from = "cards", to = "cards", kind = "kinds", moment = "moments", item = "items"),
    columns("kinds", id = "kinds"),
    columns("zones", id = "zones"),
    columns("moments", id = "moments", stage = "stages"),
    columns("changes", moment = "moments", card = "cards", stage = "stages"),
    columns("variants", id = "variants"),
    columns("items", id = "items"),
    columns("stays", item = "items", card = "cards", moment = "moments", until_moment = "moments")
  )
  rownames(out) <- NULL
  out
}
