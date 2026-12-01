# The recipes of the recipes app (inst/examples/recipes/app.R) and the functions that turn one into a map, its code
# and its argument list. The app and tests/testthat/test-recipes.R run this file with sys.source() in an environment
# under the package's namespace, so internal helpers (code_map(), code_tokens(), studio_build()-style code) are in
# reach without `:::`.
#
# A recipe is `list(id, title, about, parts)`, where `parts` is `list(tables, args)`: the shape map_parts() returns and
# code_map() takes. The app keeps the chain as these parts; the map is built from them and the code is printed from
# them, never parsed back.
#
# CONTRACT (step one of #151). Builders keep these names and return shapes; anything else here is theirs to change.
#
# recipes_all()                      named list of recipes (at least five), names are the recipe ids.
# recipe_build(parts)                the htmlwidget map; never errors for a recipe from recipes_all().
# recipe_code(parts)                 list(lines = character(), spans = list()): one entry of `spans` per line, each a
#                                    list of `list(text, class, key)`. `class` as code_tokens() gives it. `key` says
#                                    which part of the chain the span belongs to:
#                                      "<call>"        the function name of call number <call> (1 = stage_map());
#                                      "<call>:<arg>"  an argument of that call, name and value (`1:layout`,
#                                                      `1:cards`, `2:links`); a table lifted into a variable line
#                                                      (`cards <- data.frame(`) keys to the argument that takes it;
#                                      NA              anything else (`library(stagemap)`, `|>`, blank lines).
#                                    Keys come from the call list (code_map_calls()), never from parsing the text.
#                                    paste0() of a line's span texts gives the line back.
# recipe_args(parts)                 data.frame, one row per stage_map() argument except cards, stages, lanes and
#                                    `...`: name, written (logical), value (the R text as written, or the default's
#                                    text when not written), kind ("text", "choice", "flag", "count", "table",
#                                    "kept"), choices (list column; character() when none), help (one line),
#                                    levels_only (logical: only the levels layout uses it), why (the reason a "kept"
#                                    argument is not edited here; NA otherwise).
# recipe_set_arg(parts, name, value) parts with `args[[name]]` set; a value equal to the default is removed, so the
#                                    code stops writing it. `name` is a stage_map() argument, `intro` or `highlight`;
#                                    `statuses` is a table: set `parts$tables$statuses`.
# recipe_id_columns()                data.frame(table, column, refers): the columns that hold a card, stage, lane or
#                                    link id, for the Data view's cross-table highlight (`refers` is the table whose
#                                    `id` the cell names, such as cards$stage -> "stages").
#
# CONTRACT, round 2 (hints, buttons and every call; #151 step two pulled forward).
#
# recipe_code(parts)                 now the chain only: every table is a variable declared apart (the Data view and
#                                    Copy hold the data frames), so the code panel shows `stage_map(cards, stages,
#                                    lanes) |> add_links(links, kinds = kinds) |> ...`. Keys as before.
# recipe_copy_text(parts)            character: `library(stagemap)`, every data frame, then the chain (what Copy
#                                    copies).
# recipe_calls(parts)                data.frame, one row per call the app knows, in chain order: fn ("stage_map",
#                                    "add_links", "add_zones", "add_steps", "add_variants"), present (logical), key
#                                    (its "<call>" key when present, NA otherwise), tables (list column: the tables it
#                                    takes), about (one plain line: what the call does), removable (FALSE for
#                                    stage_map).
# recipe_args(parts, fn), fn defaulting to "stage_map"
#                                    as before, for any call in recipe_calls(); every argument of that call (except
#                                    `...` and the map itself), written or not, so the page can show `+ <name>` chips.
# recipe_set_arg(parts, name, value, fn, keep_default), fn defaulting to "stage_map", keep_default to FALSE
#                                    as before, for any call's argument; a table argument is set in parts$tables.
#                                    With keep_default = TRUE a value equal to the default stays in the parts, so the
#                                    code writes it (the `+ <name>` chip) and recipe_args() reports it as written.
# recipe_drop_call(parts, fn)        parts without that call: its tables move to parts$parked, and the cards columns
#                                    that point at them (zone for add_zones, variants for add_variants) go too, so
#                                    the map never turns into an error card.
# recipe_add_call(parts, fn)         parts with that call back: parked tables and columns return if there are any,
#                                    otherwise a small starter table made from the recipe's own cards.
# recipe_add_table(parts, name)      parts with the optional table `name` (stages, lanes, kinds or changes) added:
#                                    what was parked when it was taken out returns, otherwise a starter table made
#                                    from the recipe's own tables (stages and lanes from the cards' own values, with a
#                                    line of text so the code writes them; kinds from the kinds the links name, or one
#                                    kind that every link gets; one change for the first step). `kinds` needs
#                                    `links` and `changes` needs `steps`. Taking one out is recipe_set_arg(parts, name,
#                                    NULL, fn) (fn "stage_map" for stages and lanes), which parks it the way kinds is.
#
# How the keys are laid out (the contract leaves it open):
#   - A key marks a run of characters, and a line is cut into one span at each change of key, so a span never holds
#     two keys. The space after a comma, the indentation of a line and a trailing comma have no key: they are spans of
#     class "op" or part of the neighbouring text with key NA, so a button made of one key never starts with a space.
#   - A call's arguments are numbered by the call list, so taking out `add_links()` makes `add_zones()` call 2. An
#     argument that is written without its name (the first table of a call, `stages` and `lanes` of stage_map()) is
#     keyed by the table it takes (`1:cards`, `1:stages`, `2:links`, `4:steps`); `stage_map_highlight()`'s ids are
#     `<call>:ids`.
#   - A call that runs over several lines has its name on the first line (key "<call>"), each argument on its own
#     lines (key "<call>:<arg>", the same key on every line of that argument), and the closing bracket with no key.
#   - A table written as a variable (`cards <- data.frame(...)`) keys every line of it to the argument that takes it.

# Notes on round 2:
#   - recipe_code() keys the chain only; the tables it names are written by recipe_copy_text(), which is what runs.
#   - recipe_calls()$tables lists the tables a call can take (not only those the recipe has); parked tables sit in
#     `parts$parked[[<fn>]]` with the columns and arguments that went with them, and are removed once put back.
#   - recipe_args(parts, fn) for "stage_map" leaves out cards, stages and lanes as before; a layer's rows include its
#     tables (`links`, `kinds`, ...) as kind "table", so a chip can add `kinds`.
#   - An argument is "written" when it is in `parts$args` (not NULL): the code writes it even when it equals the
#     default, which is how a `+ <name>` chip works. The kept arguments (statuses, motion, dismiss, player, panels,
#     width, height, element_id) are kind "kept" with a reason in recipe_args(parts, "stage_map"); no layer takes them.
#   - recipe_set_arg() with a table argument sets `parts$tables[[name]]`; NULL (or no rows) takes it out, and for the
#     table that makes a layer that is recipe_drop_call(). Setting `intro` needs add_steps() in the chain.

# --- The recipes --------------------------------------------------------------------------------------------------
# Each recipe's data is made up for this app: the bread recipe is the smallest, and each of the others shows what a
# piece of work in a clinical trial looks like on a map, with one more part of the chain in use.

recipes_all <- function() {
  recipes <- list(
    recipe_bread(),
    recipe_lineage(),
    recipe_qc(),
    recipe_submission(),
    recipe_startup(),
    recipe_overnight(),
    recipe_validation(),
    recipe_release()
  )
  names(recipes) <- vapply(recipes, function(recipe) recipe$id, "")
  recipes
}

# One recipe: its id, title, one-line lesson and parts. The tables keep the order of map_table_names, so a recipe
# that has a call taken out and put back is the same recipe.
recipe_make <- function(id, title, about, tables, args) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(title, min.chars = 1L)
  checkmate::assert_string(about, min.chars = 1L)
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  checkmate::assert_list(args, names = "unique")
  checkmate::assert_subset(names(tables), map_table_names)
  list(id = id, title = title, about = about, parts = list(tables = recipe_sort_tables(tables), args = args))
}

# `tables` in the order of map_table_names.
recipe_sort_tables <- function(tables) {
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  tables[c(intersect(map_table_names, names(tables)), setdiff(names(tables), map_table_names))]
}

# The smallest recipe: one table, a plain grid.
recipe_bread <- function() {
  recipe_make(
    id = "bread",
    title = "Baking a loaf",
    about = "A plain grid: cards placed by stage and lane, each with a status.",
    tables = list(
      cards = data.frame(
        id = c("weigh", "knead", "rise", "shape", "heat", "bake", "cool"),
        label = c(
          "Weigh the flour",
          "Knead the dough",
          "First rise",
          "Shape the loaf",
          "Heat the oven",
          "Bake the loaf",
          "Cool on a rack"
        ),
        stage = c("Mix", "Mix", "Prove", "Prove", "Bake", "Bake", "Cool"),
        lane = c("Dough", "Dough", "Dough", "Dough", "Oven", "Dough", "Dough"),
        status = c("done", "done", "done", "running", "waiting", "waiting", "waiting")
      )
    ),
    args = list(title = "Baking a loaf")
  )
}

# From the source data of a trial to its outputs: links of two kinds.
recipe_lineage <- function() {
  recipe_make(
    id = "lineage",
    title = "Trial analysis lineage",
    about = "Links of two kinds trace each output back through its analysis dataset to the source data.",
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
          c("done", "done", "running", "running"),
          c("done", "running", "running", "waiting", "waiting", "waiting")
        )
      ),
      stages = data.frame(
        id = c("source", "study", "analysis", "output"),
        label = c("Source data", "Study datasets", "Analysis datasets", "Outputs")
      ),
      lanes = data.frame(id = c("pop", "safety", "efficacy"), label = c("Population", "Safety", "Efficacy")),
      links = data.frame(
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
        line = c("solid", "dashed")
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
          c("done", "done", "done", "done", "running"),
          c("done", "done", "mismatch", "mismatch", "waiting")
        )
      ),
      stages = data.frame(
        id = c("spec", "prog", "compare", "signoff"),
        label = c("Specification", "Programming", "Comparison", "Sign-off")
      ),
      lanes = data.frame(
        id = c("lead", "prod", "qc"),
        label = c("Lead statistician", "Production programmer", "QC programmer")
      ),
      statuses = data.frame(id = "mismatch", label = "Results differ", tone = "bad"),
      links = data.frame(
        from = c("sp14", "sp14", "pr14", "qc14", "cm14", "sp15", "sp15", "pr15", "qc15", "cm15"),
        to = c("pr14", "qc14", "cm14", "cm14", "sg14", "pr15", "qc15", "cm15", "cm15", "sg15"),
        kind = c("spec", "spec", "result", "result", NA, "spec", "spec", "result", "result", NA)
      ),
      kinds = data.frame(
        id = c("spec", "result"),
        label = c("Written spec", "Result to compare"),
        line = c("solid", "dashed")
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
          "running",
          "running",
          "done",
          "running",
          "waiting",
          "running",
          "waiting",
          "waiting",
          "running",
          "waiting"
        ),
        zone = c(NA, "medical", "medical", NA, "stats", "stats", "medical", NA, NA, NA, NA)
      ),
      stages = data.frame(
        id = c("draft", "review", "final", "pack"),
        label = c("Draft", "Review", "Final", "Packaged")
      ),
      lanes = data.frame(
        id = c("clin", "stats", "safe", "reg"),
        label = c("Clinical", "Statistics", "Safety", "Regulatory")
      ),
      zones = data.frame(
        id = c("medical", "stats"),
        label = c("Medical review", "Statistical review"),
        note = c(
          "A physician reads each of these before it goes on.",
          "A second statistician checks the numbers against the plan."
        ),
        tone = c("teal", "orange")
      )
    ),
    args = list(title = "Submission readiness")
  )
}

# Study start-up as a calendar: the dates layout, one stage a day.
recipe_startup <- function() {
  recipe_make(
    id = "startup",
    title = "Study start-up",
    about = "The dates layout draws one stage a day, so the plan reads as a calendar.",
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
          "running",
          "waiting",
          "done",
          "running",
          "waiting",
          "done",
          "done",
          "waiting",
          "waiting"
        )
      ),
      stages = data.frame(
        id = c("d1", "d2", "d3", "d4", "d5", "d6"),
        label = c("Mon 2 Mar", "Tue 3 Mar", "Wed 4 Mar", "Thu 5 Mar", "Fri 6 Mar", "Mon 9 Mar"),
        date = c("2026-03-02", "2026-03-03", "2026-03-04", "2026-03-05", "2026-03-06", "2026-03-09"),
        flag = c(NA, NA, NA, NA, NA, "Go"),
        tone = c(NA, NA, NA, NA, NA, "good")
      ),
      lanes = data.frame(
        id = c("reg", "sites", "supply", "data"),
        label = c("Regulatory", "Sites", "Supplies", "Data systems")
      )
    ),
    args = list(title = "Study start-up", layout = "dates")
  )
}

# A run through the night replayed in steps.
recipe_overnight <- function() {
  recipe_make(
    id = "overnight",
    title = "Overnight multi-agent run",
    about = "Steps replay a run through the night, and each step changes the status of some cards.",
    tables = list(
      cards = data.frame(
        id = c("plan", "split", "code_a", "code_b", "test_a", "test_b", "fix", "draft", "send"),
        label = c(
          "Plan the analysis",
          "Split the work in two",
          "Write the model code",
          "Write the report code",
          "Test the model code",
          "Test the report code",
          "Fix a failed test",
          "Draft the report",
          "Check and send the report"
        ),
        stage = c("t22", "t22", "t00", "t00", "t02", "t02", "t04", "t04", "t06"),
        lane = c("planner", "planner", "coder", "coder", "tester", "tester", "coder", "reporter", "reporter"),
        status = c("running", rep("waiting", 8))
      ),
      stages = data.frame(
        id = c("t22", "t00", "t02", "t04", "t06"),
        label = c("22:00", "00:00", "02:00", "04:00", "06:00")
      ),
      lanes = data.frame(
        id = c("planner", "coder", "tester", "reporter"),
        label = c("Planner agent", "Coder agents", "Tester agent", "Reporter agent")
      ),
      steps = data.frame(
        id = c("s1", "s2", "s3", "s4", "s5"),
        label = c("The plan is made", "The code is written", "A test fails", "The fix lands", "The report is sent"),
        text = c(
          "The planner reads the brief and writes a plan.",
          "Two coders work side by side.",
          "One test fails and goes back to a coder.",
          "The failed test passes and the draft starts.",
          "The reporter checks the draft and sends it."
        ),
        stage = c("t22", "t00", "t02", "t04", "t06")
      ),
      changes = data.frame(
        step = c("s1", "s1", "s2", "s2", "s3", "s3", "s3", "s4", "s4", "s4", "s5", "s5"),
        card = c(
          "plan",
          "split",
          "code_a",
          "code_b",
          "code_a",
          "test_a",
          "test_b",
          "test_b",
          "fix",
          "draft",
          "draft",
          "send"
        ),
        status = c(
          "done",
          "done",
          "running",
          "running",
          "done",
          "running",
          "failed",
          "running",
          "done",
          "running",
          "done",
          "done"
        )
      )
    ),
    args = list(title = "Overnight multi-agent run", intro = "One night, hour by hour")
  )
}

# The validation of one function: the levels layout, and every call of the chain.
recipe_validation <- function() {
  recipe_make(
    id = "validation",
    title = "Validating a function",
    about = "The levels layout flows every lane into one target card, and variants show a lighter or a fuller route.",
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
          "running",
          "running",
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
        label = "Independent review",
        note = "Someone other than the author reads these.",
        tone = "orange"
      ),
      steps = data.frame(
        id = c("v1", "v2", "v3", "v4", "v5"),
        label = c("Requirements agreed", "Function written", "Tests pass", "Review done", "Released"),
        stage = c("spec", "build", "test", "review", "ship")
      ),
      changes = data.frame(
        step = c("v2", "v3", "v3", "v4", "v4", "v4", "v5"),
        card = c("code_err", "test_unit", "test_edge", "rev_code", "rev_tests", "report", "release"),
        status = rep("done", 7)
      ),
      variants = data.frame(id = c("low", "high"), label = c("Low risk", "High risk"))
    ),
    args = list(
      title = "Validating a function",
      layout = "levels",
      target = "release",
      variant = "high",
      intro = "From requirements to release"
    )
  )
}

# A busy release: 60 cards, two to a cell, with links of one kind drawn as a trunk.
recipe_release <- function() {
  stages <- data.frame(
    id = c("plan", "build", "test", "stage", "ship"),
    label = c("Plan", "Build", "Test", "Stage", "Ship")
  )
  lanes <- data.frame(
    id = c("api", "web", "mobile", "data", "docs", "ops"),
    label = c("API", "Web app", "Mobile app", "Data pipeline", "Docs", "Operations")
  )
  grid <- expand.grid(k = 1:2, lane = seq_len(6), stage = seq_len(5))
  card_id <- function(lane, stage, k) paste(lanes$id[lane], stages$id[stage], k, sep = "_")
  status <- ifelse(
    grid$stage <= 2L,
    "done",
    ifelse(grid$stage == 3L, ifelse(grid$k == 1L, "done", "running"), "waiting")
  )
  status[grid$lane == 3L & grid$stage == 3L & grid$k == 2L] <- "failed"
  status[grid$lane == 5L & grid$stage == 2L & grid$k == 2L] <- "skipped"
  cards <- data.frame(
    id = card_id(grid$lane, grid$stage, grid$k),
    label = paste(lanes$label[grid$lane], tolower(stages$label[grid$stage]), grid$k),
    stage = stages$id[grid$stage],
    lane = lanes$id[grid$lane],
    status = status,
    zone = ifelse(grid$stage == 4L, "freeze", NA_character_)
  )
  forward <- expand.grid(k = 1:2, lane = seq_len(6), stage = 1:4)
  links <- data.frame(
    from = c(card_id(forward$lane, forward$stage, forward$k), "api_plan_1", "api_plan_1", "api_plan_1"),
    to = c(
      card_id(forward$lane, forward$stage + 1L, forward$k),
      "web_build_1",
      "mobile_build_1",
      "data_build_1"
    ),
    kind = rep(c("next", "needs"), times = c(nrow(forward), 3L))
  )
  recipe_make(
    id = "release",
    title = "A busy release",
    about = "Sixty cards in a grid, two to a cell, with links of one kind drawn together as a trunk.",
    tables = list(
      cards = cards,
      stages = stages,
      lanes = lanes,
      links = links,
      kinds = data.frame(
        id = c("next", "needs"),
        label = c("Next step", "Needs this first"),
        line = c("solid", "dashed")
      ),
      zones = data.frame(
        id = "freeze",
        label = "Change freeze",
        note = "Only fixes go in once a card is here."
      )
    ),
    args = list(title = "A busy release", cell_columns = 2, bundle_links = TRUE)
  )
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
  setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "..."))
}

# --- The map ------------------------------------------------------------------------------------------------------

# The map of `parts`: stage_map() and the layers the tables call for, in the order studio_build() uses. An error in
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
  map <- do.call(
    stage_map,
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
  if (has("steps")) {
    steps_args <- list(map, steps = tables$steps, changes = if (has("changes")) tables$changes, intro = args$intro)
    map <- do.call(add_steps, drop_nulls(steps_args))
  }
  if (has("variants")) {
    map <- add_variants(map, variants = tables$variants)
  }
  if (!is.null(args$highlight) && length(args$highlight$ids) > 0L) {
    map <- do.call(stage_map_highlight, drop_nulls(list(map, ids = args$highlight$ids, links = args$highlight$links)))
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

# What Copy copies: `library(stagemap)`, every table as a `data.frame()` written in a variable, and the chain.
recipe_copy_text <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  laid <- recipe_layout(parts)
  c("library(stagemap)", "", laid$defined$lines, if (length(laid$defined$lines) > 0L) "", laid$chain$lines)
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
# its table (or "ids", for the ids of stage_map_highlight()).
recipe_arg_key <- function(call, i, j) {
  checkmate::assert_list(call)
  checkmate::assert_count(i, positive = TRUE)
  checkmate::assert_count(j, positive = TRUE)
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
  first <- calls[[1L]]$args
  option <- names(first) %in% recipe_arg_names()
  given <- first[option]
  extra <- drop_nulls(args[setdiff(intersect(recipe_arg_names(), names(args)), names(given))])
  options <- c(given, extra)
  options <- options[order(match(names(options), recipe_arg_names()))]
  calls[[1L]]$args <- c(first[!option], options)
  calls
}

# The code of `parts` with a key for every character: `list(defined, chain)`, each `list(lines, keys)`. `defined` is
# every table the chain takes, written as a variable; `chain` is the calls, laid out as code_map() lays them out, with
# code_lines() for each argument, and keeps the key of each piece as it goes. A table of `parts` that no call takes
# (`stages` taken from the cards, a table of a call that is out) is not written.
recipe_layout <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  tables <- parts$tables
  tables$cards <- tables$cards %||% data.frame()
  calls <- recipe_chain_calls(tables, parts$args)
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
  list(defined = defined, chain = chain)
}

# One call of the pipeline laid out as code_lines() does: on one line when it fits, else its name, one argument on
# each line (every line of an argument as code_lines() writes it), and the closing bracket.
recipe_layout_call <- function(call, i, tables, variables) {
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
recipe_fns <- c("stage_map", "add_links", "add_zones", "add_steps", "add_variants")

# The tables that are arguments (of stage_map() or of a layer), as they are named in `parts$tables`.
recipe_table_args <- c("statuses", "stages", "lanes", "links", "kinds", "zones", "steps", "changes", "variants")

# The optional tables that a chip adds and a button takes out: the call that takes each.
recipe_optional_tables <- c(stages = "stage_map", lanes = "stage_map", kinds = "add_links", changes = "add_steps")

# The table that makes a layer's call: without it the call is not in the chain.
recipe_primary <- c(add_links = "links", add_zones = "zones", add_steps = "steps", add_variants = "variants")

# One row for each call of recipe_fns: what it does, the tables it takes and whether it can be taken out.
recipe_calls <- function(parts) {
  recipe_assert_parts(parts, cards = FALSE)
  tables <- parts$tables
  tables$cards <- tables$cards %||% data.frame()
  chain <- vapply(recipe_chain_calls(tables, parts$args), function(call) call$fn, "")
  present <- recipe_fns %in% chain
  out <- data.frame(
    fn = recipe_fns,
    present = present,
    key = ifelse(present, as.character(match(recipe_fns, chain)), NA_character_),
    about = c(
      "Draws the map: cards placed in stages (columns) and lanes (rows), each with a status.",
      "Adds links between cards, each of a kind that the legend names.",
      "Outlines groups of cards under a label and a note, such as those that wait on one review.",
      "Adds steps to play through, with a caption for each and the changes it makes to cards.",
      "Adds versions of the map that the reader switches between."
    ),
    removable = recipe_fns != "stage_map",
    stringsAsFactors = FALSE
  )
  out$tables <- list(
    c("cards", "stages", "lanes", "statuses"),
    c("links", "kinds"),
    "zones",
    c("steps", "changes"),
    "variants"
  )
  out[c("fn", "present", "key", "tables", "about", "removable")]
}

# What taking a layer out takes with it besides its tables: the card and link columns that name its tables, and the
# arguments that only it uses. Putting the call back returns them.
recipe_effects <- list(
  add_links = list(tables = c("links", "kinds"), columns = list(), args = character()),
  add_zones = list(tables = "zones", columns = list(c("cards", "zone")), args = character()),
  add_steps = list(
    tables = c("steps", "changes"),
    columns = list(c("links", "step")),
    args = "intro"
  ),
  add_variants = list(
    tables = "variants",
    columns = list(c("cards", "variants"), c("links", "variants")),
    args = "variant"
  )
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
# two ends (the n-th link between the same two cards is "from, to, n"). NULL when the table lacks the columns that tell.
recipe_row_keys <- function(name, table) {
  checkmate::assert_string(name)
  checkmate::assert_data_frame(table)
  columns <- if (identical(name, "links")) c("from", "to") else "id"
  if (!all(columns %in% names(table)) || nrow(table) == 0L) {
    return(if (all(columns %in% names(table))) character() else NULL)
  }
  key <- do.call(paste, c(lapply(table[columns], as.character), sep = "\r"))
  paste0(key, "#", stats::ave(seq_along(key), key, FUN = seq_along))
}

# The order that parked things go back in: the one the parts had when the first of them was parked, kept in every
# record while any is parked (the order of the columns of the cards and links, and of the arguments), so any order of
# taking out and putting back returns the same parts.
recipe_park_order <- function(parts) {
  checkmate::assert_list(parts)
  if (length(parts$parked) > 0L) {
    return(parts$parked[[1L]]$order)
  }
  list(
    columns = lapply(parts$tables[intersect(c("cards", "links"), names(parts$tables))], names),
    args = names(parts$args) %||% character()
  )
}

# Where the table `name` is: "tables" for a table of the chain, the name of a call for a table that call holds while it
# is out (its links, say), NA for none. A column of such a table is parked and put back there, so taking out the steps
# while the links are out still takes the step column of the links.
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
    if (is.data.frame(table) && spec[[2L]] %in% names(table)) {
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
# them (zone, step, variants) and the arguments only it uses, so the map never turns into an error card.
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
  parts$parked[[fn]] <- NULL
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
# round the first two cards, a step for each of the first stages, two variants with the last card in one.
recipe_starter <- function(parts, fn) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(fn, names(recipe_primary))
  cards <- parts$tables$cards
  ids <- as.character(cards$id)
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
      parts$tables$zones <- data.frame(id = "group", label = "A group of cards", note = "Cards in a zone share a note.")
    }
  } else if (identical(fn, "add_steps")) {
    stages <- parts$tables$stages
    stage_ids <- if (is.data.frame(stages)) as.character(stages$id) else unique(as.character(cards$stage))
    stage_labels <- if (is.data.frame(stages)) as.character(stages$label) else stage_ids
    k <- min(length(stage_ids), 6L)
    parts$tables$steps <- data.frame(
      id = paste0("step", seq_len(k)),
      label = stage_labels[seq_len(k)],
      stage = stage_ids[seq_len(k)]
    )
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

# The starter of an optional table, made from the tables of `parts`. A stage or a lane table has a line of text for
# each, so that the code writes it (a table of only the ids and labels the cards give is what stage_map() makes itself,
# and is left out of the code). Kinds are the ones the links name; changes is one change, at the first step.
recipe_starter_table <- function(parts, name) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(name, names(recipe_optional_tables))
  tables <- parts$tables
  if (name %in% c("stages", "lanes")) {
    word <- if (identical(name, "stages")) "stage" else "lane"
    ids <- ids_from_cards(tables$cards, word)$id
    return(data.frame(id = ids, label = ids, text = sprintf("What happens in the %s %s.", ids, word)))
  }
  if (identical(name, "kinds")) {
    named <- unique(as.character(tables$links$kind[!is.na(tables$links$kind)]))
    return(data.frame(id = named, label = ifelse(named == "next", "Next step", named), line = "solid"))
  }
  steps <- tables$steps
  if (!is.data.frame(steps) || nrow(steps) == 0L) {
    cli::cli_abort("{.arg changes} needs steps to change cards at; there are none.", class = "stagemap_error")
  }
  cards <- tables$cards
  on_stage <- which(as.character(cards$stage) == as.character(steps$stage[[1L]]))
  card <- as.character(cards$id[[if (length(on_stage) > 0L) on_stage[[1L]] else 1L]])
  data.frame(step = as.character(steps$id[[1L]]), card = card, status = "done")
}

# --- The arguments ------------------------------------------------------------------------------------------------

# What the Inspector shows for each argument of the calls: its kind and one line of help and, for a kept one, why the
# app does not edit it. An argument that a function gains later and this list lacks is "kept" until a line is added.
recipe_arg_notes <- function() {
  kept <- function(help, why) list(kind = "kept", help = help, why = why)
  list(
    title = list(kind = "text", help = "The title drawn above the map; leave it empty for none."),
    layout = list(kind = "choice", help = "A grid of stages and lanes, levels flowing into a target, or dates."),
    target = list(kind = "choice", help = "The card the levels layout flows into."),
    variant = list(kind = "choice", help = "The variant the map starts on, once variants are added."),
    statuses = kept(
      "Your own words and looks for the statuses, one row each.",
      "The recipe's own words and looks for the statuses are written as they are, not edited here."
    ),
    motion = kept(
      "Whether cards glide and dots travel between steps.",
      "Motion follows the reader's own reduced-motion setting, so the app leaves it as the recipe writes it."
    ),
    legend = list(kind = "flag", help = "Whether the legend is shown."),
    cell_columns = list(kind = "count", help = "How many columns of cards a cell holds, from 1 to 6."),
    bundle_links = list(kind = "flag", help = "Whether links of one kind that leave a card share a trunk."),
    dismiss = kept(
      "Whether a click outside the map lets go of the chosen card.",
      "A click on the app's own buttons must not let go of the chosen card, so this stays as written."
    ),
    player = kept(
      "Whether the step player is shown.",
      "The step player shows when a recipe has steps, so the app does not write this."
    ),
    panels = kept(
      "Whether the card details, stage panel and zone notes are shown.",
      "The app draws the map with its panels, so this stays as the recipe writes it."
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
    steps = list(kind = "table", help = "The steps to play through, one row each, in playing order."),
    changes = list(
      kind = "table",
      help = "What each step changes on a card: its status, its stage or whether it shows."
    ),
    intro = list(kind = "text", help = "The caption shown before the first step; leave it empty for none."),
    variants = list(kind = "table", help = "The versions of the map; a card lists the ones it is in.")
  )
}

# The choices of the "choice" arguments: the layouts and dismiss values the function accepts, the recipe's cards for
# the target and its variants for the variant.
recipe_arg_choices <- function(name, parts) {
  checkmate::assert_string(name, min.chars = 1L)
  recipe_assert_parts(parts, cards = FALSE)
  options <- sm_spec()$fields$options$fields
  switch(
    name,
    layout = options$layout$values,
    dismiss = options$dismiss$values,
    target = as.character(parts$tables$cards$id),
    variant = as.character(parts$tables$variants$id),
    character()
  )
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
  if (!name %in% names(formals(stage_map))) {
    return(FALSE)
  }
  length(code_map_given(stats::setNames(list(value), name), stage_map)) == 0L
}

# The arguments of the call `fn` that the app shows: those of stage_map() but its tables and the dots, and those of a
# layer but the map and the dots.
recipe_fn_args <- function(fn) {
  checkmate::assert_choice(fn, recipe_fns)
  if (identical(fn, "stage_map")) {
    # studio_args_table() says which arguments exist, so a new one appears here until it is described.
    all <- studio_args_table()
    return(all$name[all$what == "arg"])
  }
  setdiff(names(formals(match.fun(fn))), c("map", "..."))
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
    default <- eval(formals(match.fun(fn))[[name]])
    text <- recipe_text(if (written) value else default)
  }
  data.frame(
    name = name,
    written = written,
    value = text,
    kind = note$kind,
    help = note$help,
    levels_only = identical(fn, "stage_map") && name %in% c("target", "variant"),
    why = if (identical(note$kind, "kept")) note$why else NA_character_,
    stringsAsFactors = FALSE
  )
}

# One row for each argument of the call `fn` (see the CONTRACT at the top), written or not.
recipe_args <- function(parts, fn = "stage_map") {
  recipe_assert_parts(parts, cards = FALSE)
  checkmate::assert_choice(fn, recipe_fns)
  names <- recipe_fn_args(fn)
  notes <- recipe_arg_notes()
  rows <- lapply(names, function(name) {
    note <- notes[[name]] %||% list(kind = "kept", help = "The app does not edit this yet.", why = "Not described yet.")
    recipe_arg_row(parts, fn, name, note)
  })
  out <- do.call(rbind, rows)
  out$choices <- lapply(seq_along(names), function(i) {
    if (identical(out$kind[[i]], "choice")) recipe_arg_choices(names[[i]], parts) else character()
  })
  out[c("name", "written", "value", "kind", "choices", "help", "levels_only", "why")]
}

# The names `recipe_set_arg()` takes for the call `fn`: its arguments, and for stage_map() also its tables `stages`
# and `lanes`, `intro` (of add_steps()) and `highlight` (of stage_map_highlight()), which the parts keep with the other
# arguments.
recipe_settable <- function(fn) {
  checkmate::assert_choice(fn, recipe_fns)
  c(recipe_fn_args(fn), if (identical(fn, "stage_map")) c("stages", "lanes", "intro", "highlight"))
}

# `parts` with `args[[name]]` of the call `fn` set to `value`. A value that is what the argument is without it (its
# default, or NULL) removes the argument, so the code stops writing it; with `keep_default` a default stays, so the code
# writes it (NULL still removes: it is the argument without a value). A table argument is set in `parts$tables`: NULL,
# or no rows, takes it out. For the table that makes a layer (`links`, `zones`, `steps`, `variants`) that takes the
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
    if (is.character(value) && length(value) == 1L && !is.na(value) && !nzchar(value)) {
      value <- NULL
    }
    checkmate::assert_string(value, null.ok = TRUE, .var.name = "value")
  }
  if (identical(name, "intro")) {
    if (!is.null(value) && !recipe_calls(parts)$present[recipe_fns == "add_steps"]) {
      cli::cli_abort("{.arg intro} belongs to {.fn add_steps}, which is not in the chain.", class = "stagemap_error")
    }
  }
  keep <- !is.null(value) && (keep_default || !recipe_is_default(name, value))
  parts$args[[name]] <- if (keep) value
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
    parts <- recipe_unpark_columns(parts, record$columns, record$order, keep = keep)
    parts$parked[[name]] <- NULL
    if (length(parts$parked) == 0L) {
      parts$parked <- NULL
    }
  }
  if (primary) {
    parts$parked[[fn]] <- NULL
    if (length(parts$parked) == 0L) {
      parts$parked <- NULL
    }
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
    columns("cards", id = "cards", stage = "stages", lane = "lanes", zone = "zones"),
    columns("stages", id = "stages"),
    columns("lanes", id = "lanes"),
    columns("links", from = "cards", to = "cards", kind = "kinds", step = "steps"),
    columns("kinds", id = "kinds"),
    columns("zones", id = "zones"),
    columns("steps", id = "steps", stage = "stages"),
    columns("changes", step = "steps", card = "cards", stage = "stages"),
    columns("variants", id = "variants")
  )
  rownames(out) <- NULL
  out
}
