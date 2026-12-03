# The recipes app: pick a recipe, see its map, its pipe chain as clickable code, an Inspector for the argument you
# click, its tables, what the app would receive from the map, and what the map's checks find; add your own rows to any
# table, from a paste, a CSV file or a form, or start from empty tables (builder.R). Run it with
# stagemap_example("recipes"); from a source checkout, load the package first with devtools::load_all().
#
# PAGE CONTRACT. The server (this file) and the page (www/recipes.js, www/panels.js, www/recipes.css) meet here;
# keep these names.
#
# nolint start: commented_code_linter.
# Element ids
#   #rc-picker     the recipe picker, a selectInput with input id `recipe`, its recipes in groups (optgroups, from
#                  recipe_groups()); the first recipe of the first group is the one the app opens with
#   #rc-map        the map, stage_map_output("map")
#   #rc-code       uiOutput("code"): <pre class="rc-code">, one <span class="rc-line"> per line; each span of
#                  recipe_code() is <span class="tok-<class>">; spans that share a key are wrapped together in
#                  <button type="button" class="rc-key" data-key="<key>">, with aria-pressed="true" on the selected one
#   #rc-inspector  uiOutput("inspector"): the panel beside the code; its controls are Shiny inputs named
#                  `arg_<drawing>_<name>` (such as `arg_4_layout`), drawn by the server for the selected argument.
#                  <drawing> is the number of the drawing: it rises each time the selection or the recipe changes,
#                  and the server drops an answer from a control of an older drawing
#   #rc-data       uiOutput("data"): read-only tables, each <table class="rc-table" data-table="<name>">; a cell that
#                  holds an id (recipe_id_columns()) is <td data-id="<refers>:<id>">
#   #rc-copy       the Copy button; it copies the text of #rc-copy-text, a hidden <pre> the server fills with the data
#                  frames and the chain as shown
# nolint end
#
# nolint start: commented_code_linter.
# The areas (static elements of the ui; www/panels.js folds and resizes them, and nothing of that is in the server)
#   .rc-top        the bar: the recipe picker and Copy
#   #rc-shell      holds the areas; classes rc-side-off (the left panel folded) and rc-sidebar-on; the variables
#                  --rc-left and --rc-bottom are the sizes the handles #rc-vgrip and #rc-hgrip set
#   #rc-rail       what is left of the folded left panel: button[data-open="code"|"inspector"]
#   #rc-side       the left panel: #rc-side-fold, and the sections #rc-sec-code and #rc-sec-inspector, each with a
#                  button.rc-sechead[data-sec] that folds it (class rc-off)
#   #rc-mapblock   top right: the buttons #rc-clear and #rc-check, #rc-about (the recipe's lesson) and #rc-map
#   #rc-bottom     under the map: the Data panel, folded by #rc-bottom-fold (class rc-off); in its head,
#                  #rc-data-actions holds #rc-entry-open, which shows the data entry #rc-entry beside the tables
#                  (#rc-databody holds both)
#   #rc-entry      the recipe builder: inputs rc_table, rc_way, rc_paste, rc_file, rc_add_rows, rc_replace,
#                  rc_cell_<drawing>_<i> and rc_add_row (the one-row form; Enter in a box adds too), rc_row_pick
#                  (its values are "<drawing>:<row>"), or for a long table rc_row_find_<drawing>, and rc_remove_row,
#                  rc_empty, rc_reset and, while one of those two waits to be
#                  confirmed (uiOutput("rc_confirm"), [data-asked="empty"|"reset"]), rc_yes and rc_no.
#                  Why a press did nothing is said beside it (uiOutput("rc_refused_rows"|"rc_refused_row"|
#                  "rc_refused_remove"), .rc-refused); #rc-show-checks in the notice on top opens the Checks tab
#   #rc-sidebar    closed (class rc-off) to begin with: #rc-sidebar-open, #rc-sidebar-fold, the tabs
#                  button[data-side="events"|"checks"], #rc-events (uiOutput("events")) and #rc-checks
#                  (uiOutput("checks"); each section is rc_section(), so a new kind of result is one more section)
#   Below 700px of width, or 560px of height, the areas stack, and panels.js moves #rc-rail and #rc-side between the
#   map and the Data panel. A narrow page taller than 560px pins #rc-mapblock to the top while #rc-right is read.
#   textOutput("tip") in the map's head says what can be clicked (rc_map_tip()).
# nolint end
#
# The data as typed and the map's data: the server keeps the typed tables (`draft`) apart from the parts the map,
# the code and Copy use (`parts_rv`), which move on only when the typed ones build. The Data view shows the typed ones.
#
# Inputs the page sends (Shiny.setInputValue)
#   rc_key    the data-key of the clicked .rc-key button, {priority: "event"}
#   rc_hover  "<refers>:<id>" while the pointer or focus is on a td[data-id], NULL when it leaves; both with
#             {priority: "event"}, so the same id sent again still reaches the server (the server clears the lit
#             cards itself when a table or recipe is drawn again)
#   rc_copy_ping  a number that rises with each click on Copy, {priority: "event"}, sent after any Inspector input
#             still waiting; the server answers it (see below)
#   rc_check  a number that rises with each click on Check, sent after any Inspector input still waiting; the server
#             stamps the results with it (.rc-results[data-answered])
#   rc_light  the card id of the button.rc-result[data-light] clicked; rc_clear, a click on Clear highlight
#   rc_file_chosen  {n, size} sent when a file is chosen in rc_file, {priority: "event"}: until rc_file brings it, the
#             server adds nothing from a file. Message rc_file_clear empties the box once its file is used or the table
#             or recipe changes
#   The paste box belongs to the recipe: the page keeps each one's text. Message rc_unsaved (TRUE or FALSE) says
#             whether the server holds changed data, which a reload would drop; the page then warns before leaving
#   rc_table_revision  a number that rises with each table the reader chooses in rc_table; the server's own choice of
#             table (message rc_table, {value, revision}) carries it, and the page ignores an older one
#   input$map_pick and input$map_state are the map's own: the server writes them into the Events tab, and a card the
#   reader picks opens in the Inspector with the Shiny buttons rc_up_<drawing> and rc_down_<drawing> (Trace)
#
# Custom messages the server sends
#   rc_side        list(tab = "events"|"checks", auto, quiet): opens the sidebar on that tab, sent after the flush;
#                  `quiet` (the first mistake in added rows) leaves focus where it is; `auto` (the
#                  first event) does nothing to a sidebar that is open or that the reader has opened, closed or chosen a
#                  tab of, and nothing on a stacked page. Not `auto` on a stacked page also brings the tab into view
#   rc_copy_ready  (its `earlier` is TRUE while the data has a mistake, so the copy is of the last that built, and its
#                  `waiting` while typed cards have built no map yet)
#   rc_copy_ready  list(n = <the ping's number>), written once the flush that holds everything sent up to that ping
#             is out, so the copy text is drawn by then. The page stamps #rc-copy-text with it (data-answered) and
#             reads the text only after its own number has come back; it gives up after 5 s and does not copy.
#
# nolint start: commented_code_linter.
# PAGE CONTRACT, round 2 (builder H draws it, builder I styles and wires it)
#   In #rc-code, besides the .rc-key buttons (which also get a kind class: rc-fn for a call name, rc-val for a value,
#   rc-tbl for a table, so the page can underline values dashed and tables dotted):
#     <button type="button" class="rc-add" data-add="<call>:<arg>">+ <arg></button>   an argument not written yet,
#                    placed after its call; the Inspector opens it with its default. The same chip adds an optional
#                    table the call can take (data-add="1:stages", "1:lanes", "2:kinds", "4:changes"): the table is
#                    made from the recipe's own cards and opens in the Data view. The Inspector of such a table has
#                    its own "Take out" button (a Shiny button, id rc_droptable_<drawing>, with data-droptable="<name>")
#     <button type="button" class="rc-add rc-kept" data-add="<call>:kept" aria-pressed>kept as written</button>
#                    one chip after the last + chip of a call that has kept arguments (the ones the app leaves as
#                    the recipe writes them: statuses, motion, dismiss, player, panels, width, height, element_id on
#                    stage_map()); the Inspector lists them with their reasons; aria-pressed="true" while its key is
#                    selected. Each chip has an aria-label: "Add <arg> to <fn>()", or "Show the arguments of <fn>() kept
#                    as written"
#     <button type="button" class="rc-drop" data-drop="<fn>" aria-label="Take out <fn>()">&times; take out</button>
#                    at the end of the line that holds each removable call's name; the page shows it while the line is
#                    pointed at or has focus (always, where there is no hover), and it stays in the tab order
#     <button type="button" class="rc-addcall" data-addcall="<fn>">+ <fn>()</button>   a call not in the chain,
#                    in a row under the chain
#     <p class="rc-hint">   one line under the code saying what can be clicked
#   #rc-data: <div class="rc-tabs"> as its first child, holding a row of
#     <button type="button" class="rc-tab" data-table="<name>" aria-pressed> above the open table, one per table of
#     the recipe; a table key in the code opens the same tab.
#   Where they sit in #rc-code, in this order: the <pre class="rc-code">, then <div class="rc-addcalls"> holding the
#     rc-addcall buttons (left out when every call is in the chain), then the <p class="rc-hint"> last.
#   The rc-add chips of a call sit on a line of their own inside the <pre>, <span class="rc-line rc-adds">, after the
#     last line of that call. The Inspector's own "Take out <fn>()" is a Shiny button (id rc_dropbtn_<drawing>, with
#     data-drop="<fn>"); Shiny sends its click, and the page only sends focus to the call's `+ <fn>()` button once
#     the code is drawn again. The Inspector's "Take out <name>" for a table (data-droptable="<name>") does the same
#     for the table's `+ <name>` chip.
#   The page keeps hand selection and tab order tidy: chips, take-out buttons, the add-call row and the hint are not
#     selectable (so a hand selection of the code parses), Copy comes before the map in the page, and the Data view
#     is one tab stop per table with the arrow keys moving between its id cells.
#   Inputs the page sends, each {priority: "event"}: rc_add "<call>:<arg>", rc_drop "<fn>", rc_addcall "<fn>",
#     rc_tab "<name>".
# nolint end
#
# What the page does on its own
#   hover or focus on td[data-id] adds class rc-lit to every td with the same data-id; the server lights the card on
#   the map with stage_map_proxy("map") |> stage_map_highlight(<card ids>).

library(shiny) # nolint: undesirable_function_linter.

recipes <- new.env(parent = asNamespace("stagemap"))
sys.source("recipes.R", envir = recipes)
sys.source("builder.R", envir = recipes)

# --- Server logic as plain functions ---------------------------------------------------------------------------------
# Nothing in this section needs a session, so a test can evaluate app.R in an environment and call these directly.

# The package namespace has `%||%` (base R 4.1 does not), and the recipes environment sits under it.
`%||%` <- get("%||%", envir = recipes)

# The tables a map can hold, in their order.
rc_tables <- get("map_table_names", envir = recipes)

# The most columns of cards a cell holds: stage_map() takes cell_columns from 1 to 6.
rc_count_max <- 6L

# Rows of a table the Data view draws; a longer table is cut, and the caption says so. Copy keeps every row.
rc_max_rows <- 200L

# The choices of the recipe picker: one named vector (title = id) for each group of recipe_groups(), so the picker shows
# the groups as headings. Every recipe of recipes_all() is in a group.
rc_recipe_choices <- function() {
  all <- recipes$recipes_all()
  lapply(recipes$recipe_groups(), function(ids) {
    stats::setNames(ids, vapply(all[ids], function(recipe) recipe$title, ""))
  })
}

# What changing an argument does to the map, in one line (the arguments that have one).
rc_effects <- c(
  title = "Writes or removes the heading above the map.",
  layout = "Redraws the map in another layout; the cards and links stay as they are.",
  target = "Chooses the card the levels layout flows towards.",
  legend = "Shows or hides the legend above the cards.",
  cell_columns = "Sets how many cards sit side by side in one cell of the grid.",
  bundle_links = "Draws links that leave one card as one shared line, or each on its own.",
  flow = "Starts or stops the dots that run along the links.",
  lens = "Lists a column's values after the legend, to pick cards by.",
  density = "Makes the cards smaller or larger, to fit more or leave more room.",
  full_screen = "Shows or removes the Full screen button.",
  intro = "Sets the caption shown before the first step."
)

# What each call of the pipe chain does, by function name.
rc_call_about <- c(
  stage_map = "Starts the chain: it builds the map from the cards table, and takes the options that shape it.",
  add_links = "Joins cards: each row of the links table is a line from one card to another.",
  add_zones = "Marks groups of cards that need the same attention, with a note for each.",
  add_steps = "Adds a step player: a story told in order, each step changing the status of some cards.",
  add_variants = "Adds variants: other ways the same map can be read, which the levels layout can switch between.",
  stage_map_highlight = "Lights some cards and the links between them when the map first draws."
)

# An R value as the recipe writes it as text (`"grid"`, `1`, `TRUE`, `NULL`), as a value; NULL when it does not parse.
# `text` is untrusted (the code of a recipe argument): anything that is not one string gives NULL, so none is asserted.
rc_parse_value <- function(text) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    return(NULL)
  }
  tryCatch(eval(parse(text = text, keep.source = FALSE)[[1L]], baseenv()), error = function(error) NULL)
}

# `key` ("<call>" or "<call>:<arg>") as list(call, arg); `arg` is NA for a call's own name. Only the first colon splits.
rc_split_key <- function(key) {
  checkmate::assert_string(key)
  has_arg <- grepl(":", key, fixed = TRUE)
  list(call = sub(":.*$", "", key), arg = if (has_arg) sub("^[^:]*:", "", key) else NA_character_)
}

# The argument table (recipe_args()) of each call of `parts`, as a function of the call's name.
rc_args_of <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  function(fn) recipes$recipe_args(parts, fn)
}

# What a selected key means, from the recipe's current parts, its call list `calls` (recipe_calls()) and `args_of`, a
# function that gives the argument table of a call by name (rc_args_of()):
# type "none", "call" (`call`, `fn`, `about`, `removable`), "kept" (`call`, `fn`: the list of the call's kept arguments,
# key "<call>:kept"), "arg" (`call`, `fn`, `name`; `table` is the table of the
# same name, if any), "table" (`name`, `call`) or "other" (a key that names nothing here).
rc_resolve_key <- function(key, parts, calls, args_of) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(calls)
  checkmate::assert_function(args_of)
  # `key` is what the page sent: anything that is not one non-empty string means no selection.
  if (!is.character(key) || length(key) != 1L || is.na(key) || !nzchar(key)) {
    return(list(type = "none"))
  }
  if (startsWith(key, "card:")) {
    id <- substring(key, nchar("card:") + 1L)
    known <- nzchar(id) && id %in% as.character(parts$tables$cards$id)
    return(if (known) list(type = "card", id = id) else list(type = "none"))
  }
  split <- rc_split_key(key)
  i <- match(split$call, calls$key)
  if (is.na(i)) {
    return(list(type = "other", name = key))
  }
  fn <- calls$fn[[i]]
  if (is.na(split$arg)) {
    return(list(type = "call", call = split$call, fn = fn, about = calls$about[[i]], removable = calls$removable[[i]]))
  }
  in_tables <- split$arg %in% names(parts$tables)
  args <- args_of(fn)
  if (identical(split$arg, "kept") && !"kept" %in% args$name && any(args$kind == "kept")) {
    return(list(type = "kept", call = split$call, fn = fn))
  }
  row <- args[args$name == split$arg & args$kind != "table", , drop = FALSE]
  if (nrow(row) == 1L) {
    return(list(type = "arg", call = split$call, fn = fn, name = split$arg, table = if (in_tables) split$arg))
  }
  if (in_tables) {
    return(list(type = "table", name = split$arg, call = split$call))
  }
  list(type = "other", name = split$arg)
}

# TRUE when the row `row` of a call's argument table can have a `+ <arg>` chip: it is not written, has a control, and
# can take a value (a choice with nothing to choose from cannot, such as `variant` without variants), and the argument
# is not one that only the levels layout uses while the layout is another (`layout` is the map's layout).
rc_chip_ok <- function(row, fn, layout) {
  checkmate::assert_data_frame(row, nrows = 1L)
  checkmate::assert_string(fn)
  checkmate::assert_string(layout)
  if (row$written || !row$kind %in% c("text", "choice", "flag", "count")) {
    return(FALSE)
  }
  if (identical(row$kind, "choice") && length(row$choices[[1L]]) == 0L) {
    return(FALSE)
  }
  !(identical(fn, "stage_map") && isTRUE(row$levels_only) && !identical(layout, "levels"))
}

# The optional tables that each present call can have added, for the `+ <table>` chips: a list named by the call's key.
# `stages` and `lanes` belong to stage_map(); `kinds` needs links and `changes` needs steps.
rc_table_chips <- function(parts, calls) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(calls)
  optional <- recipes$recipe_optional_tables
  needs <- c(kinds = "links", changes = "steps")
  has <- function(name) is.data.frame(parts$tables[[name]]) && nrow(parts$tables[[name]]) > 0L
  chips <- lapply(seq_len(nrow(calls)), function(i) {
    names <- names(optional)[optional == calls$fn[[i]]]
    names[
      !vapply(names, has, logical(1)) &
        vapply(names, function(name) is.na(needs[name]) || has(needs[[name]]), logical(1))
    ]
  })
  names(chips) <- calls$key
  chips[!is.na(calls$key) & lengths(chips) > 0L]
}

# The chips of each present call, for `rc_code_html()`: a list named by the call's key, of the names of its unwritten
# arguments that have a control and can take a value (see rc_chip_ok()), then the optional tables it can have added
# (rc_table_chips()), then, for a call that has kept arguments (the ones the app leaves as the recipe writes them), one
# more name last, "kept", for the one `kept as written` chip. A call with none is left out.
rc_add_chips <- function(calls, args_of, parts) {
  checkmate::assert_data_frame(calls)
  checkmate::assert_function(args_of)
  checkmate::assert_list(parts, names = "unique")
  layout <- parts$args$layout %||% "grid"
  tables <- rc_table_chips(parts, calls)
  present <- calls[!is.na(calls$key), , drop = FALSE]
  chips <- lapply(seq_len(nrow(present)), function(i) {
    args <- args_of(present$fn[[i]])
    ok <- vapply(
      seq_len(nrow(args)),
      function(k) rc_chip_ok(args[k, , drop = FALSE], present$fn[[i]], layout),
      logical(1)
    )
    c(args$name[ok], tables[[present$key[[i]]]], if (any(args$kind == "kept")) "kept")
  })
  names(chips) <- present$key
  chips[lengths(chips) > 0L]
}

# The code as the page's HTML (see the PAGE CONTRACT): a <pre> with one .rc-line per line; a run of spans with the same
# key is one button.rc-key (a key that runs over several lines is one button on each line, all with the same key) with
# a kind class (rc-fn for a call, rc-tbl for a table of `tables`, rc-val for the rest). The text before a run stays
# outside its button, and all text is escaped. With the call list `calls`, the line that holds a removable call's name
# ends with its `x take out` button, and `adds` (rc_add_chips()) puts the `+ <arg>` chips on a line of their own after
# each call.
rc_code_html <- function(code, selected = NULL, calls = NULL, adds = list(), tables = character()) {
  checkmate::assert_list(code, names = "unique")
  checkmate::assert_list(code$spans)
  checkmate::assert_string(selected, null.ok = TRUE)
  checkmate::assert_data_frame(calls, null.ok = TRUE)
  checkmate::assert_list(adds)
  checkmate::assert_character(tables, any.missing = FALSE)
  esc <- function(x, attribute = FALSE) htmltools::htmlEscape(x, attribute = attribute)
  span_html <- function(text, class) sprintf('<span class="tok-%s">%s</span>', esc(class, TRUE), esc(text))
  fn_of <- if (is.null(calls)) {
    character()
  } else {
    stats::setNames(calls$fn[!is.na(calls$key)], calls$key[!is.na(calls$key)])
  }
  removable <- if (is.null(calls)) character() else calls$key[!is.na(calls$key) & calls$removable]
  kind_of <- function(key) {
    arg <- rc_split_key(key)$arg
    if (is.na(arg)) {
      "rc-fn"
    } else if (arg %in% tables) {
      "rc-tbl"
    } else {
      "rc-val"
    }
  }
  drop_html <- function(key) {
    fn <- esc(fn_of[[key]], TRUE)
    sprintf(
      '<button type="button" class="rc-drop" data-drop="%s" aria-label="Take out %s()">&times; take out</button>',
      fn,
      fn
    )
  }
  line_html <- function(spans) {
    keys <- vapply(spans, function(span) span$key %||% NA_character_, character(1))
    out <- character()
    drops <- character()
    i <- 1L
    while (i <= length(spans)) {
      j <- i
      while (!is.na(keys[[i]]) && j < length(spans) && identical(keys[[j + 1L]], keys[[i]])) {
        j <- j + 1L
      }
      inner <- vapply(spans[i:j], function(span) span_html(span$text, span$class), character(1))
      if (is.na(keys[[i]])) {
        out <- c(out, inner)
      } else {
        first <- spans[[i]]
        lead <- regmatches(first$text, regexpr("^ +", first$text))
        if (length(lead) == 1L) {
          out <- c(out, span_html(lead, first$class))
          inner[[1L]] <- span_html(substring(first$text, nchar(lead) + 1L), first$class)
        }
        pressed <- if (identical(keys[[i]], selected)) "true" else "false"
        out <- c(
          out,
          sprintf(
            '<button type="button" class="rc-key %s" data-key="%s" aria-pressed="%s">%s</button>',
            kind_of(keys[[i]]),
            esc(keys[[i]], TRUE),
            pressed,
            paste(inner, collapse = "")
          )
        )
        if (keys[[i]] %in% removable) {
          drops <- c(drops, drop_html(keys[[i]]))
        }
      }
      i <- j + 1L
    }
    sprintf('<span class="rc-line">%s</span>', paste(c(out, drops), collapse = ""))
  }
  lines <- vapply(code$spans, line_html, character(1))
  # The line after which each call's chips go: the line before the next call starts, or the last line with text.
  starts <- list()
  for (i in seq_along(code$spans)) {
    for (span in code$spans[[i]]) {
      key <- span$key %||% NA_character_
      if (!is.na(key) && grepl("^[0-9]+$", key) && is.null(starts[[key]])) {
        starts[[key]] <- i
      }
    }
  }
  starts <- unlist(starts) %||% integer()
  starts <- starts[order(starts)]
  last_text <- max(c(0L, which(nzchar(code$lines))))
  ends <- stats::setNames(c(utils::tail(starts, -1L) - 1L, last_text)[seq_along(starts)], names(starts))
  chip_lines <- vapply(
    seq_along(lines),
    function(i) {
      keys <- names(ends)[ends == i & names(ends) %in% names(adds)]
      if (length(keys) == 0L) {
        return("")
      }
      chips <- unlist(lapply(keys, function(key) {
        kept <- adds[[key]] == "kept"
        fn <- unname(fn_of[key])
        fn <- esc(if (is.na(fn)) "the call" else paste0(fn, "()"), TRUE)
        token <- paste0(key, ":", adds[[key]])
        # The name holds the words on the chip; the `kept as written` chip also says whether its list is open.
        sprintf(
          '<button type="button" class="rc-add%s" data-add="%s" aria-label="%s"%s>%s</button>',
          ifelse(kept, " rc-kept", ""),
          esc(token, TRUE),
          ifelse(
            kept,
            paste("Show the arguments of", fn, "kept as written"),
            paste0("Add ", esc(adds[[key]], TRUE), " to ", fn)
          ),
          ifelse(kept, ifelse(token %in% selected, ' aria-pressed="true"', ' aria-pressed="false"'), ""),
          ifelse(kept, "kept as written", paste("+", esc(adds[[key]])))
        )
      }))
      sprintf('<span class="rc-line rc-adds">  %s</span>', paste(chips, collapse = " "))
    },
    character(1)
  )
  shown <- as.vector(rbind(lines, chip_lines))
  shown <- shown[nzchar(shown)]
  HTML(sprintf('<pre class="rc-code">%s</pre>', paste(shown, collapse = "\n")))
}

# The row under the chain with a `+ <fn>()` button for each call that is not in it; empty when every call is.
rc_addcalls_html <- function(calls, parts = NULL) {
  checkmate::assert_data_frame(calls)
  checkmate::assert_list(parts, names = "unique", null.ok = TRUE)
  absent <- calls$fn[!calls$present]
  # A call that was never there starts from the cards: links need two of them, steps one.
  if (!is.null(parts)) {
    few <- c(add_links = 2L, add_steps = 1L)
    short <- names(few)[NROW(parts$tables$cards) < few]
    absent <- setdiff(absent, setdiff(short, names(parts$parked)))
  }
  if (length(absent) == 0L) {
    return(HTML(""))
  }
  buttons <- sprintf(
    '<button type="button" class="rc-addcall" data-addcall="%s">+ %s()</button>',
    htmltools::htmlEscape(absent, attribute = TRUE),
    htmltools::htmlEscape(absent)
  )
  HTML(sprintf(
    '<div class="rc-addcalls" role="group" aria-label="Calls to add">%s</div>',
    paste(buttons, collapse = " ")
  ))
}

# The one line under the code that says what can be clicked.
rc_hint_html <- function() {
  tags$p(
    class = "rc-hint",
    HTML(
      paste(
        "Click a call, a value or a table to open it.",
        "A + adds an argument, a table or a call, and &times; take out removes a call."
      )
    )
  )
}

# A button for each table of the recipe, above the open table.
rc_tabs_html <- function(tables, open) {
  checkmate::assert_character(tables, any.missing = FALSE)
  checkmate::assert_string(open, null.ok = TRUE)
  esc <- function(x) htmltools::htmlEscape(x, attribute = TRUE)
  buttons <- sprintf(
    '<button type="button" class="rc-tab" data-table="%s" aria-pressed="%s">%s</button>',
    esc(tables),
    ifelse(tables %in% open, "true", "false"),
    htmltools::htmlEscape(tables)
  )
  HTML(sprintf('<div class="rc-tabs" role="group" aria-label="Tables">%s</div>', paste(buttons, collapse = " ")))
}

# One table of the recipe as the Data view's HTML: read-only, with `td[data-id="<refers>:<id>"]` on the cells that hold
# an id (`id_columns` is recipe_id_columns()).
rc_table_html <- function(table, name, id_columns) {
  checkmate::assert_data_frame(table)
  checkmate::assert_string(name)
  checkmate::assert_data_frame(id_columns)
  esc <- function(x, attribute = FALSE) htmltools::htmlEscape(x, attribute = attribute)
  shown <- utils::head(table, rc_max_rows)
  refers <- id_columns$refers[id_columns$table == name]
  names(refers) <- id_columns$column[id_columns$table == name]
  cells <- lapply(names(shown), function(column) {
    values <- as.character(shown[[column]])
    text <- ifelse(is.na(values), "NA", esc(values))
    id <- if (column %in% names(refers)) {
      ifelse(is.na(values), "", sprintf(' data-id="%s"', esc(paste0(refers[[column]], ":", values), TRUE)))
    } else {
      rep("", length(values))
    }
    sprintf("<td%s%s>%s</td>", id, ifelse(is.na(values), ' class="rc-na"', ""), text)
  })
  rows <- vapply(
    seq_len(nrow(shown)),
    function(i) sprintf("<tr>%s</tr>", paste(vapply(cells, `[[`, "", i), collapse = "")),
    character(1)
  )
  caption <- sprintf(
    "%s: %d row%s, %d column%s%s",
    name,
    nrow(table),
    if (nrow(table) == 1L) "" else "s",
    ncol(table),
    if (ncol(table) == 1L) "" else "s",
    if (nrow(table) > nrow(shown)) sprintf(" (the first %d are shown)", nrow(shown)) else ""
  )
  HTML(sprintf(
    paste0(
      '<div class="rc-table-wrap" role="region" tabindex="0" aria-label="%s">',
      '<table class="rc-table" data-table="%s"><caption>%s</caption>',
      "<thead><tr>%s</tr></thead><tbody>%s</tbody></table></div>"
    ),
    esc(paste("Table", name), TRUE),
    esc(name, TRUE),
    esc(caption),
    paste(sprintf('<th scope="col">%s</th>', esc(names(shown))), collapse = ""),
    paste(rows, collapse = "")
  ))
}

# The ids of the cards on the map that a hovered cell stands for. `token` is "<refers>:<id>" (the cell's data-id): a
# card is itself, a stage or a lane is every card in it, and anything else lights nothing.
rc_hover_cards <- function(token, tables) {
  checkmate::assert_list(tables)
  # `token` is what the page sent: anything but one "<table>:<id>" string lights nothing.
  if (!is.character(token) || length(token) != 1L || is.na(token) || !grepl(":", token, fixed = TRUE)) {
    return(character())
  }
  cards <- tables$cards
  if (!is.data.frame(cards) || !"id" %in% names(cards)) {
    return(character())
  }
  split <- rc_split_key(token)
  id <- split$arg
  column <- c(cards = "id", stages = "stage", lanes = "lane")[split$call]
  if (is.na(column) || !column %in% names(cards)) {
    return(character())
  }
  as.character(cards$id[which(as.character(cards[[column]]) == id)])
}

# TRUE for a stage_map() argument whose default is NULL: it can be left out, so its control offers "none".
rc_nullable <- function(name) {
  checkmate::assert_string(name)
  defaults <- formals(stagemap::stage_map)
  name %in% names(defaults) && is.null(defaults[[name]])
}

# The control of the argument in row `row` of recipe_args(), set to `value`; NULL for an argument with no control. Its
# id carries the number of the drawing, so an answer from an older drawing is told apart from a newer one.
rc_control <- function(row, value, drawing) {
  checkmate::assert_data_frame(row, nrows = 1L)
  checkmate::assert_count(drawing, positive = TRUE)
  id <- paste0("arg_", drawing, "_", row$name)
  switch(
    row$kind,
    text = textInput(id, row$name, value = if (is.character(value) && length(value) == 1L) value else ""),
    choice = {
      # An argument that can be left out gets a "none" entry, so the control draws what the code says: nothing.
      choices <- row$choices[[1L]]
      if (rc_nullable(row$name) && !"" %in% choices) {
        choices <- c(stats::setNames("", "(none)"), choices)
      }
      selectInput(
        id,
        row$name,
        choices = choices,
        selected = if (is.character(value) && length(value) == 1L && value %in% choices) value else "",
        selectize = FALSE
      )
    },
    flag = checkboxInput(id, row$name, value = isTRUE(value)),
    count = numericInput(
      id,
      row$name,
      value = if (is.numeric(value) && length(value) == 1L) value else NA_real_,
      min = 1,
      max = rc_count_max,
      step = 1
    ),
    NULL
  )
}

# A control's answer as a value for recipe_set_arg(): list(ok, value). A text that is blank is NULL (the argument is
# left out); an answer the argument cannot take is not ok, and the map keeps what it had.
rc_value_from_input <- function(row, answer) {
  checkmate::assert_data_frame(row, nrows = 1L)
  # `answer` is what a control sent: each kind checks its own type, and a wrong one is not ok.
  bad <- list(ok = FALSE, value = NULL)
  switch(
    row$kind,
    text = if (is.character(answer) && length(answer) == 1L && !is.na(answer)) {
      list(ok = TRUE, value = if (nzchar(trimws(answer))) answer else NULL)
    } else {
      bad
    },
    choice = if (identical(answer, "") && rc_nullable(row$name)) {
      list(ok = TRUE, value = NULL)
    } else if (is.character(answer) && length(answer) == 1L && answer %in% row$choices[[1L]]) {
      list(ok = TRUE, value = answer)
    } else {
      bad
    },
    flag = if (is.logical(answer) && length(answer) == 1L && !is.na(answer)) list(ok = TRUE, value = answer) else bad,
    count = if (
      is.numeric(answer) &&
        length(answer) == 1L &&
        is.finite(answer) &&
        answer >= 1 &&
        answer <= rc_count_max &&
        answer == round(answer)
    ) {
      list(ok = TRUE, value = as.numeric(answer))
    } else {
      bad
    },
    bad
  )
}

# The parts with argument `name` of call `fn` set from a control's `answer`, or NULL when nothing changes: the answer is
# not one the argument takes, or it is what the parts already hold (the control just drew it).
rc_edit <- function(parts, name, answer, fn = "stage_map") {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_string(name)
  checkmate::assert_string(fn)
  args <- recipes$recipe_args(parts, fn)
  row <- args[args$name == name, , drop = FALSE]
  if (nrow(row) != 1L || !row$kind %in% c("text", "choice", "flag", "count")) {
    return(NULL)
  }
  new <- rc_value_from_input(row, answer)
  if (!new$ok) {
    return(NULL)
  }
  current <- rc_parse_value(row$value)
  if (row$kind == "count" && is.numeric(current)) {
    current <- as.numeric(current)
  }
  if (identical(new$value, current)) {
    return(NULL)
  }
  recipes$recipe_set_arg(parts, name, new$value, fn)
}

# What to say under a count control (cell_columns) whose answer the map cannot take: NULL when the answer is fine or the
# argument is not a count; otherwise the rule and the value the map keeps. `row` is the argument's row of recipe_args().
rc_count_note <- function(row, answer) {
  checkmate::assert_data_frame(row, nrows = 1L)
  if (!identical(row$kind, "count") || rc_value_from_input(row, answer)$ok) {
    return(NULL)
  }
  # A box drawn blank (the argument holds no number, such as "auto") reports a blank when it is drawn: that is not an
  # answer to correct.
  if (all(is.na(answer)) && !is.numeric(rc_parse_value(row$value))) {
    return(NULL)
  }
  sprintf("Use a whole number from 1 to %d; the map keeps %s.", rc_count_max, row$value)
}

# A click on a `+ <arg>` chip (`token`, "<call>:<arg>") as list(parts, key): the argument written with its default (or
# the table added, for `stages`, `lanes`, `kinds` and `changes`), and the key to open. The `kept as written` chip
# ("<call>:kept") changes nothing and opens the list of kept arguments. NULL when the token names nothing that a chip
# of a present call offers (see rc_chip_ok() and rc_table_chips()).
rc_add_arg <- function(parts, calls, token, args_of) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(calls)
  checkmate::assert_function(args_of)
  if (!is.character(token) || length(token) != 1L || is.na(token) || !grepl(":", token, fixed = TRUE)) {
    return(NULL)
  }
  split <- rc_split_key(token)
  i <- match(split$call, calls$key)
  if (is.na(i)) {
    return(NULL)
  }
  fn <- calls$fn[[i]]
  args <- args_of(fn)
  if (identical(split$arg, "kept") && !"kept" %in% args$name && any(args$kind == "kept")) {
    return(list(parts = parts, key = token))
  }
  if (split$arg %in% rc_table_chips(parts, calls)[[split$call]]) {
    return(list(parts = recipes$recipe_add_table(parts, split$arg), key = token))
  }
  row <- args[args$name == split$arg, , drop = FALSE]
  if (nrow(row) != 1L || !rc_chip_ok(row, fn, parts$args$layout %||% "grid")) {
    return(NULL)
  }
  value <- rc_parse_value(row$value)
  list(parts = recipes$recipe_set_arg(parts, split$arg, value, fn, keep_default = TRUE), key = token)
}

# The chip `token` ("<call>:<arg>") of the call list `from` as the same chip in `to`, found by the call's function: two
# chains number their calls apart. NULL when `to` has no such call.
rc_token_in <- function(token, from, to) {
  checkmate::assert_data_frame(from)
  checkmate::assert_data_frame(to)
  if (!is.character(token) || length(token) != 1L || is.na(token) || !grepl(":", token, fixed = TRUE)) {
    return(NULL)
  }
  split <- rc_split_key(token)
  fn <- from$fn[match(split$call, from$key)]
  key <- to$key[match(fn, to$fn)]
  if (!is.na(key)) paste0(key, ":", split$arg)
}

# The parts without the optional table `name` (`stages`, `lanes`, `kinds` or `changes`), kept aside so that a chip can
# bring it back; NULL when `name` is not one of those or the parts have no such table.
rc_remove_table <- function(parts, name) {
  checkmate::assert_list(parts, names = "unique")
  optional <- recipes$recipe_optional_tables
  if (!is.character(name) || length(name) != 1L || is.na(name) || !name %in% names(optional)) {
    return(NULL)
  }
  if (!is.data.frame(parts$tables[[name]])) {
    return(NULL)
  }
  recipes$recipe_set_arg(parts, name, NULL, optional[[name]])
}

# The parts with call `fn` taken out ("drop") or put back ("add"), or NULL when that cannot be done: the call is not
# one the app knows, is already in the chain (add), is not in it (drop) or is stage_map(), which stays.
rc_change_call <- function(parts, calls, fn, action = c("drop", "add")) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(calls)
  action <- match.arg(action)
  if (!is.character(fn) || length(fn) != 1L || is.na(fn)) {
    return(NULL)
  }
  i <- match(fn, calls$fn)
  if (is.na(i)) {
    return(NULL)
  }
  if (identical(action, "drop")) {
    if (!calls$present[[i]] || !isTRUE(calls$removable[[i]])) {
      return(NULL)
    }
    return(recipes$recipe_drop_call(parts, fn))
  }
  if (calls$present[[i]]) {
    return(NULL)
  }
  recipes$recipe_add_call(parts, fn)
}

# The Inspector's content for what the selection means (rc_resolve_key()) in the current parts. `drawing` is the number
# of this drawing: the ids of its controls carry it.
rc_inspector_ui <- function(view, parts, args_of, drawing) {
  checkmate::assert_list(view, names = "unique")
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_function(args_of)
  checkmate::assert_count(drawing, positive = TRUE)
  heading <- function(text) tags$h3(class = "rc-inspector-title", tags$code(text))
  line <- function(text, class = "rc-inspector-line") tags$p(class = class, text)
  if (identical(view$type, "none")) {
    return(line("Click an argument, a table or a call name in the code to open it here."))
  }
  if (identical(view$type, "card")) {
    return(rc_card_ui(view$id, parts, drawing))
  }
  if (identical(view$type, "call")) {
    about <- if (!is.na(view$about) && nzchar(view$about)) view$about else unname(rc_call_about[view$fn])
    return(tagList(
      heading(paste0(view$fn, "()")),
      line(if (is.na(about)) "A call of the chain." else about),
      line("Click one of its arguments to change it, or a + chip to add one."),
      if (isTRUE(view$removable)) {
        tagList(
          line("Taking it out keeps its tables aside; adding it back brings them again."),
          actionButton(paste0("rc_dropbtn_", drawing), paste0("Take out ", view$fn, "()"), `data-drop` = view$fn)
        )
      }
    ))
  }
  if (identical(view$type, "kept")) {
    rows <- args_of(view$fn)
    rows <- rows[rows$kind == "kept", , drop = FALSE]
    items <- lapply(seq_len(nrow(rows)), function(i) {
      tags$li(tags$code(rows$name[[i]]), " ", if (is.na(rows$why[[i]])) "Kept as written." else rows$why[[i]])
    })
    return(tagList(
      heading("kept as written"),
      line(sprintf("The app leaves these arguments of %s() as the recipe sets them.", view$fn)),
      tags$ul(class = "rc-kept-list", items)
    ))
  }
  if (identical(view$type, "table")) {
    table <- parts$tables[[view$name]]
    return(tagList(
      heading(view$name),
      line("A table of the map. Read-only."),
      line(sprintf("%d row%s.", nrow(table), if (nrow(table) == 1L) "" else "s")),
      if (view$name %in% names(recipes$recipe_optional_tables)) {
        tagList(
          line("The map can do without it. Taking it out keeps it aside, and its + chip brings it back."),
          actionButton(paste0("rc_droptable_", drawing), paste0("Take out ", view$name), `data-droptable` = view$name)
        )
      }
    ))
  }
  if (identical(view$type, "other")) {
    return(tagList(heading(view$name), line("Nothing to edit here.")))
  }
  args <- args_of(view$fn)
  row <- args[args$name == view$name, , drop = FALSE]
  layout <- parts$args$layout %||% "grid"
  value <- rc_parse_value(row$value)
  tagList(
    heading(view$name),
    line(sprintf("An argument of %s().", view$fn)),
    if (nzchar(row$help)) line(row$help),
    if (identical(row$kind, "kept")) {
      line(if (is.na(row$why)) "Kept as written." else row$why)
    } else {
      tagList(
        rc_control(row, value, drawing),
        if (identical(row$kind, "count")) {
          uiOutput("count_note", role = "status", `aria-live` = "polite")
        },
        if (identical(view$fn, "stage_map") && isTRUE(row$levels_only) && !identical(layout, "levels")) {
          line(sprintf("Only the levels layout uses this, and the layout is %s, so the map does not change.", layout))
        }
      )
    },
    if (view$name %in% names(rc_effects)) line(paste("On the map:", rc_effects[[view$name]]), "rc-inspector-effect")
  )
}

# --- Events, checks and traces ----------------------------------------------------------------------------------------

# Entries the Events tab keeps, and cards a check or a trace lists before it counts the rest.
rc_max_events <- 50L
rc_max_results <- 100L

# A call on the map's proxy as the app would write it, such as `stage_map_proxy("map") |> stage_map_select("a")`.
# `args` is a named list ("" for a positional argument) of values.
rc_proxy_call <- function(fn, args = list()) {
  checkmate::assert_string(fn, min.chars = 1L)
  checkmate::assert_list(args)
  named <- names(args) %||% rep("", length(args))
  written <- vapply(
    seq_along(args),
    function(i) {
      text <- recipes$recipe_text(args[[i]])
      if (nzchar(named[[i]])) paste(named[[i]], "=", text) else text
    },
    character(1)
  )
  sprintf('stage_map_proxy("map") |> %s(%s)', fn, paste(written, collapse = ", "))
}

# One entry of the Events tab: the input an app would receive, its value as text, and the proxy call that drives the
# map to the same state (NULL when no verb does).
rc_event <- function(input, value, drive = NULL) {
  checkmate::assert_string(input, min.chars = 1L)
  checkmate::assert_string(value)
  checkmate::assert_string(drive, null.ok = TRUE)
  list(input = input, value = value, drive = drive)
}

# The entry for a pick (`input$map_pick`); NULL for a value that is no pick. `cards` is the recipe's cards table.
rc_pick_event <- function(pick, cards) {
  checkmate::assert_data_frame(cards)
  # `pick` is what the page sent.
  if (!is.list(pick) || !is.character(pick$kind) || length(pick$kind) != 1L) {
    return(NULL)
  }
  ids <- as.character(unlist(pick$ids))
  value <- paste0(
    "kind = ",
    recipes$recipe_text(pick$kind),
    if (length(ids) > 0L) paste0(", ids = ", recipes$recipe_text(ids)),
    if (!is.null(pick$by)) paste0(", by = ", recipes$recipe_text(as.character(pick$by)))
  )
  drive <- if (identical(pick$kind, "card") && length(ids) > 0L) {
    rc_proxy_call("stage_map_select", list(ids))
  } else if (identical(pick$kind, "stage") && length(ids) > 0L) {
    inside <- as.character(cards$id[as.character(cards$stage) %in% ids])
    if (length(inside) > 0L) {
      paste0("# No verb picks a stage; this lights its cards.\n", rc_proxy_call("stage_map_highlight", list(inside)))
    }
  } else if (pick$kind %in% c("card", "all")) {
    rc_proxy_call("stage_map_select", list(NULL))
  }
  rc_event("input$map_pick", value, drive)
}

# The parts of the map's state the Events tab follows: the filter, the folds and full screen. The lit and picked cards
# are left out: the app lights cards itself, and a pick has its own input.
rc_followed_state <- function(state) {
  checkmate::assert_list(state, null.ok = TRUE)
  list(
    filter = lapply(as.list(state$filter), function(x) as.character(unlist(x))),
    folded = lapply(as.list(state$folded), function(x) as.character(unlist(x))),
    full_screen = isTRUE(state$full_screen)
  )
}

# A followed state with nothing filtered and nothing folded; full screen stays.
rc_cleared_state <- function(state) {
  checkmate::assert_list(state)
  state$filter <- lapply(state$filter, function(x) character())
  state$folded <- lapply(state$folded, function(x) character())
  state
}

# The entries for what changed from `old` to `new`, both as rc_followed_state() gives them.
rc_state_events <- function(old, new) {
  checkmate::assert_list(old)
  checkmate::assert_list(new)
  out <- list()
  if (!identical(old$filter, new$filter)) {
    set <- Filter(length, new$filter)
    value <- if (length(set) == 0L) "nothing filtered" else sub("^list\\((.*)\\)$", "\\1", recipes$recipe_text(set))
    out <- c(out, list(rc_event("input$map_state$filter", value, rc_proxy_call("stage_map_filter", set))))
  }
  if (!identical(old$folded, new$folded)) {
    set <- Filter(length, new$folded)
    value <- if (length(set) == 0L) "nothing folded" else sub("^list\\((.*)\\)$", "\\1", recipes$recipe_text(set))
    changed <- function(from, to) {
      Filter(length, list(stages = setdiff(to$stages, from$stages), lanes = setdiff(to$lanes, from$lanes)))
    }
    folded <- changed(old$folded, new$folded)
    opened <- changed(new$folded, old$folded)
    drive <- c(
      if (length(folded) > 0L) rc_proxy_call("stage_map_fold", folded),
      if (length(opened) > 0L) rc_proxy_call("stage_map_unfold", opened)
    )
    out <- c(
      out,
      list(rc_event("input$map_state$folded", value, if (length(drive) > 0L) paste(drive, collapse = "\n")))
    )
  }
  if (!identical(old$full_screen, new$full_screen)) {
    out <- c(out, list(rc_event("input$map_state$full_screen", recipes$recipe_text(new$full_screen))))
  }
  out
}

# The tip above the map: the map makes stage names buttons only in the grid layout, and only when a stage has a text, a
# kicker or code, or the map has steps.
rc_map_tip <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  stages <- parts$tables$stages
  told <- vapply(
    intersect(c("text", "kicker", "code"), names(stages)),
    function(column) any(!is.na(stages[[column]])),
    logical(1)
  )
  steps <- parts$tables$steps
  buttons <- identical(parts$args$layout %||% "grid", "grid") &&
    (any(told) || (is.data.frame(steps) && nrow(steps) > 0L))
  if (buttons) "Click a card or a stage name." else "Click a card."
}

# The Events tab as HTML, the newest entry first.
rc_events_html <- function(events) {
  checkmate::assert_list(events)
  if (length(events) == 0L) {
    return(tags$p(
      class = "rc-empty",
      "Click a card or a stage name, filter or fold: what the app receives shows here."
    ))
  }
  tags$ol(
    class = "rc-log",
    lapply(events, function(event) {
      tags$li(
        tags$div(tags$time(event$time), " ", tags$code(event$input), " ", tags$code(class = "rc-value", event$value)),
        if (is.null(event$drive)) {
          tags$div(class = "rc-drives", "No proxy call does this.")
        } else {
          tags$div(class = "rc-drives", "Drives the map back:", tags$code(class = "rc-call", event$drive))
        }
      )
    })
  )
}

# The cards `ids` with their labels, in the order given, for a list of results.
rc_result_cards <- function(cards, ids) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_character(ids, any.missing = FALSE)
  at <- match(ids, as.character(cards$id))
  data.frame(id = ids, label = as.character(cards$label)[at])
}

# One section of the Checks tab: a title, the R call that gave it and its cards. A later check adds a section.
rc_section <- function(title, call = NULL, cards = NULL, note = NULL, mistakes = NULL) {
  checkmate::assert_string(title, min.chars = 1L)
  checkmate::assert_string(call, null.ok = TRUE)
  checkmate::assert_data_frame(cards, null.ok = TRUE)
  checkmate::assert_string(note, null.ok = TRUE)
  checkmate::assert_list(mistakes, null.ok = TRUE)
  list(title = title, call = call, cards = cards, note = note, mistakes = mistakes)
}

# What the Checks tab shows: the mistakes in the data first, when there are any, then the results asked for. `result` is
# what the last check or trace gave (see rc_checks_html()), or NULL.
rc_with_mistakes <- function(result, mistakes) {
  checkmate::assert_list(result, null.ok = TRUE)
  checkmate::assert_list(mistakes)
  if (length(mistakes) == 0L) {
    return(result)
  }
  section <- rc_section(
    "Mistakes in your data",
    note = "The map and the code show the last data that built.",
    mistakes = mistakes
  )
  list(sections = c(list(section), result$sections), stamp = result$stamp %||% "data")
}

# What the top of the data entry says: that the data has mistakes (`mistakes`), and that changed data is kept (`kept`).
rc_notice_ui <- function(mistakes, kept) {
  checkmate::assert_list(mistakes)
  checkmate::assert_flag(kept)
  count <- length(mistakes)
  tagList(
    if (count > 0L) {
      tags$p(
        class = "rc-notice rc-note",
        tags$strong(sprintf("Your data has %d mistake%s. ", count, if (count == 1L) "" else "s")),
        "The map and the code show the last data that built. ",
        tags$button(type = "button", id = "rc-show-checks", class = "rc-btn", "Show in Checks")
      )
    },
    if (kept) {
      tags$p(
        class = "rc-notice",
        "Your changes are kept while you look at other recipes. Reloading or closing the page drops them."
      )
    }
  )
}

# Why the press at `place` of the data entry did nothing, said beside it: `refused` is a problem with `at`, the place of
# the press ("rows", "row" or "remove"), or NULL. NULL for another place.
rc_refused_ui <- function(refused, place) {
  checkmate::assert_list(refused, null.ok = TRUE)
  checkmate::assert_choice(place, c("rows", "row", "remove"))
  if (is.null(refused) || !identical(refused$at, place)) {
    return(NULL)
  }
  tags$p(
    class = "rc-notice rc-note rc-refused",
    tags$strong(if (place == "remove") "Nothing was removed. " else "Nothing was added. "),
    refused$problem,
    " ",
    refused$fix
  )
}

# The question before typed data is dropped, for the button pressed (`asked`: "empty" or "reset"); NULL for none.
rc_confirm_ui <- function(asked) {
  checkmate::assert_choice(asked, c("empty", "reset"), null.ok = TRUE)
  if (is.null(asked)) {
    return(NULL)
  }
  question <- if (asked == "empty") "Start from empty tables?" else "Reset this recipe?"
  div(
    class = "rc-confirm rc-note",
    role = "group",
    `aria-label` = question,
    `data-asked` = asked,
    tags$p(tags$strong(question), " Your changes to this recipe will be lost."),
    div(
      class = "rc-entry-buttons",
      actionButton("rc_yes", if (asked == "empty") "Yes, start empty" else "Yes, reset"),
      actionButton("rc_no", "Keep my changes")
    )
  )
}

# What the Check button finds in the recipe `parts`: a first section that says what was checked, then the cards with no
# link, and for each stage the cards with no link to the next one. A map with one stage has no next one, and a map with
# no links has nothing to check: each says so in one section. A list of sections.
rc_check_sections <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  tryCatch(
    {
      map <- recipes$recipe_build(parts)
      tables <- stagemap::stage_map_tables(map)
      if (is.null(tables$links) || nrow(tables$links) == 0L) {
        return(list(rc_section("Nothing to check", note = "The map has no links, so there is nothing to check.")))
      }
      stages <- as.character(tables$stages$id)
      labels <- as.character(tables$stages$label)
      checked <- if (length(stages) > 1L) {
        "Two checks: cards with no link at all, and each stage's cards with no link to the next stage."
      } else {
        "One check: cards with no link at all. The map has one stage, so there is no next stage to look for."
      }
      orphans <- rc_section(
        "Cards with no link",
        "sm_orphans(map)",
        rc_result_cards(tables$cards, stagemap::sm_orphans(map)$id)
      )
      missing <- lapply(seq_len(max(length(stages) - 1L, 0L)), function(i) {
        found <- stagemap::sm_missing(map, stages[[i]], linked_to = stages[[i + 1L]])
        rc_section(
          sprintf("%s: cards with no link to %s", labels[[i]], labels[[i + 1L]]),
          sprintf(
            "sm_missing(map, %s, linked_to = %s)",
            recipes$recipe_text(stages[[i]]),
            recipes$recipe_text(stages[[i + 1L]])
          ),
          rc_result_cards(tables$cards, found$id)
        )
      })
      c(list(rc_section("What was checked", note = checked), orphans), missing)
    },
    error = function(error) {
      list(rc_section("The map cannot be checked", note = cli::ansi_strip(conditionMessage(error))))
    }
  )
}

# The trace of card `id` of the recipe `parts`, `direction` "upstream" or "downstream": `sections` for the Checks tab
# and `ids`, the cards to light (the start among them).
rc_trace_result <- function(parts, id, direction) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_choice(direction, c("upstream", "downstream"))
  tryCatch(
    {
      map <- recipes$recipe_build(parts)
      cards <- stagemap::stage_map_tables(map)$cards
      traced <- stagemap::sm_trace(map, id, direction = direction)
      found <- rc_result_cards(cards, traced$id[traced$id != id])
      label <- rc_result_cards(cards, id)$label
      section <- rc_section(
        sprintf("%s of %s", if (direction == "upstream") "Upstream" else "Downstream", label),
        sprintf("sm_trace(map, %s, direction = %s)", recipes$recipe_text(id), recipes$recipe_text(direction)),
        found,
        if (nrow(found) == 0L) "No card is linked that way."
      )
      list(sections = list(section), ids = as.character(traced$id))
    },
    error = function(error) {
      note <- cli::ansi_strip(conditionMessage(error))
      list(sections = list(rc_section("The card cannot be traced", note = note)), ids = character())
    }
  )
}

# The Checks tab as HTML. `result` is NULL before the first check, else list(sections, stamp): the stamp is the number
# of the request the sections answer.
rc_checks_html <- function(result) {
  checkmate::assert_list(result, null.ok = TRUE)
  if (is.null(result)) {
    return(tags$p(class = "rc-empty", "Press Check above the map, or pick a card and trace it."))
  }
  tags$div(
    class = "rc-results",
    `data-answered` = result$stamp,
    lapply(result$sections, function(section) {
      found <- if (is.null(section$cards)) 0L else nrow(section$cards)
      shown <- utils::head(section$cards, rc_max_results)
      tags$section(
        class = "rc-result-section",
        tags$h4(section$title, if (!is.null(section$cards)) tags$span(class = "rc-count", found)),
        if (!is.null(section$call)) tags$code(class = "rc-call", section$call),
        if (!is.null(section$note)) {
          tags$p(class = "rc-empty", section$note)
        } else if (found == 0L && !is.null(section$cards)) {
          tags$p(class = "rc-empty", "None.")
        },
        if (length(section$mistakes) > 0L) {
          tags$ul(
            class = "rc-mistakes",
            lapply(section$mistakes, function(mistake) {
              tags$li(tags$p(mistake$problem), tags$p(class = "rc-fix", tags$strong("Fix: "), mistake$fix))
            })
          )
        },
        if (found > 0L) {
          tags$ul(lapply(seq_len(nrow(shown)), function(i) {
            tags$li(tags$button(
              type = "button",
              class = "rc-result",
              `data-light` = shown$id[[i]],
              `aria-pressed` = "false",
              shown$label[[i]],
              tags$span(class = "rc-result-id", shown$id[[i]])
            ))
          }))
        },
        if (found > rc_max_results) {
          tags$p(class = "rc-empty", sprintf("%d more are not listed.", found - rc_max_results))
        }
      )
    })
  )
}

# What the Inspector shows for the card `id` the reader picked on the map; `drawing` numbers its two trace buttons.
rc_card_ui <- function(id, parts, drawing) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_count(drawing, positive = TRUE)
  cards <- parts$tables$cards
  card <- cards[match(id, as.character(cards$id)), , drop = FALSE]
  named <- function(column, table) {
    value <- as.character(card[[column]])
    if (length(value) == 0L || is.na(value)) {
      return(NULL)
    }
    rows <- parts$tables[[table]]
    label <- as.character(rows$label)[match(value, as.character(rows$id))]
    if (length(label) == 1L && !is.na(label)) label else value
  }
  facts <- list(
    Stage = named("stage", "stages"),
    Lane = named("lane", "lanes"),
    Status = if (!is.null(card$status) && !is.na(card$status)) as.character(card$status),
    Detail = if (!is.null(card$sub) && !is.na(card$sub)) as.character(card$sub)
  )
  facts <- Filter(Negate(is.null), facts)
  tagList(
    tags$h3(class = "rc-inspector-title", tags$code(id)),
    tags$p(class = "rc-inspector-line", sprintf("A card of the map: %s.", as.character(card$label))),
    tags$dl(class = "rc-facts", lapply(names(facts), function(name) tagList(tags$dt(name), tags$dd(facts[[name]])))),
    tags$p(class = "rc-inspector-line", "Follow the links back to where this card starts, or on from it."),
    actionButton(paste0("rc_up_", drawing), "Trace upstream", `data-of` = id),
    actionButton(paste0("rc_down_", drawing), "Trace downstream", `data-of` = id),
    tags$p(class = "rc-inspector-line", "On the map, T on a card comes here; Escape goes back to the card.")
  )
}

# --- The page ---------------------------------------------------------------------------------------------------------

# The head of a section of the left panel: a button that folds it.
rc_section_head <- function(name, label, controls) {
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  checkmate::assert_string(controls, min.chars = 1L)
  tags$button(
    type = "button",
    class = "rc-sechead",
    `data-sec` = name,
    `aria-expanded` = "true",
    `aria-controls` = controls,
    tags$span(class = "rc-chevron", `aria-hidden` = "true"),
    label
  )
}

# A small button of a panel's head.
rc_button <- function(id, label, ...) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  tags$button(id = id, type = "button", class = "rc-btn", ..., label)
}

# A handle between two areas that resizes one of them, by dragging or with the arrow keys, Home and End.
rc_grip <- function(id, orientation, controls, label) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_choice(orientation, c("vertical", "horizontal"))
  checkmate::assert_string(controls, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  div(
    id = id,
    class = "rc-grip",
    role = "separator",
    tabindex = "0",
    `aria-orientation` = orientation,
    `aria-controls` = controls,
    `aria-label` = label
  )
}

# The data entry beside the tables: where rows come in, from a paste, a file or a form, and where a row or the changes
# are taken out. Its controls are plain Shiny ones; the form of one row is drawn by the server for the chosen table.
rc_entry_ui <- function(tables) {
  checkmate::assert_character(tables, min.len = 1L, any.missing = FALSE)
  div(
    id = "rc-entry",
    role = "region",
    `aria-label` = "Add data",
    hidden = NA,
    uiOutput("rc_notice", role = "status", `aria-live` = "polite"),
    selectInput("rc_table", "Table", tables, selected = "cards", selectize = FALSE),
    radioButtons(
      "rc_way",
      "How to add rows",
      c("Paste" = "paste", "Upload a CSV" = "upload", "One row" = "row"),
      inline = TRUE
    ),
    conditionalPanel(
      "input.rc_way === 'paste'",
      textAreaInput(
        "rc_paste",
        "Rows from a spreadsheet, the column names on the first line",
        rows = 5,
        placeholder = "id,label,stage,lane\ndraft,Draft,write,docs"
      )
    ),
    conditionalPanel(
      "input.rc_way === 'upload'",
      fileInput("rc_file", "A CSV file, up to 1 MB and 1000 rows", accept = c(".csv", ".tsv", ".txt"))
    ),
    conditionalPanel(
      "input.rc_way !== 'row'",
      div(
        class = "rc-entry-buttons",
        actionButton("rc_add_rows", "Add rows"),
        actionButton("rc_replace", "Replace table")
      ),
      uiOutput("rc_refused_rows", role = "status")
    ),
    conditionalPanel(
      "input.rc_way === 'row'",
      uiOutput("rc_row_form"),
      actionButton("rc_add_row", "Add row"),
      uiOutput("rc_refused_row", role = "status")
    ),
    tags$hr(),
    uiOutput("rc_remove_ui"),
    uiOutput("rc_refused_remove", role = "status"),
    tags$hr(),
    div(
      class = "rc-entry-buttons",
      actionButton("rc_empty", "Start from empty tables"),
      actionButton("rc_reset", "Reset this recipe")
    ),
    uiOutput("rc_confirm", role = "status")
  )
}

# What the map's place says while there is no map: what to add first, or, when cards are typed (`typed`) and have a
# mistake, that.
rc_no_map <- function(typed) {
  checkmate::assert_flag(typed)
  if (typed) {
    "Your cards have a mistake, so there is no map yet: see Checks."
  } else {
    "Add a card to see the map: paste rows, upload a CSV or add one row, with Add data under the map."
  }
}

# The line beside the map and the code while the typed data has a mistake: they show the data that last built. NULL
# while the data is right, and while there is no map to show (`built` is FALSE).
rc_stale_ui <- function(mistakes, built, what) {
  checkmate::assert_list(mistakes)
  checkmate::assert_flag(built)
  checkmate::assert_choice(what, c("map", "code"))
  if (length(mistakes) == 0L || !built) {
    return(NULL)
  }
  tags$p(class = "rc-stale rc-note", sprintf("The %s shows the last data that built, not your latest edit.", what))
}

# The most rows a list to choose from holds: a longer table is asked for a row's id or number instead.
rc_remove_listed <- 100L

# The row of `table` that `text` names, by its id or else by its number; or a problem.
rc_find_row <- function(table, text) {
  checkmate::assert_data_frame(table, min.rows = 1L)
  checkmate::assert_string(text)
  text <- trimws(text)
  if (!nzchar(text)) {
    return(recipes$builder_problem("No row is chosen.", "Type the id or the number of the row first."))
  }
  found <- if ("id" %in% names(table)) which(as.character(table$id) == text) else integer()
  if (length(found) > 1L) {
    return(recipes$builder_problem("More than one row has that id.", "Type the number of the row instead."))
  }
  if (length(found) == 1L) {
    return(found)
  }
  number <- if (grepl("^[0-9]+$", text)) as.numeric(text) else NA_real_
  if (is.na(number) || number < 1 || number > nrow(table)) {
    return(recipes$builder_problem("No row has that id or number.", "Type one the table shows."))
  }
  as.integer(number)
}

# The controls that choose a row of the table `name` to remove; `rows` names its rows (builder_row_names()), `drawing`
# numbers this list.
rc_remove_controls <- function(name, rows, drawing) {
  checkmate::assert_choice(name, rc_tables)
  checkmate::assert_character(rows, any.missing = FALSE)
  checkmate::assert_count(drawing, positive = TRUE)
  if (length(rows) == 0L) {
    return(tags$p(class = "rc-notice", sprintf("The %s table has no rows to remove.", name)))
  }
  choose <- if (length(rows) > rc_remove_listed) {
    textInput(
      paste0("rc_row_find_", drawing),
      sprintf("A row of %s to remove: its id, or its number from 1 to %d", name, length(rows))
    )
  } else {
    values <- sprintf("%d:%d", drawing, seq_along(rows))
    selectInput(
      "rc_row_pick",
      sprintf("A row of %s", name),
      c("Choose a row" = "", stats::setNames(values, rows)),
      selectize = FALSE
    )
  }
  tagList(choose, actionButton("rc_remove_row", "Remove row"))
}

# The form of one row of the table `name`: a box for each of `columns`, a list for a column with set values, the needed
# ones marked. `drawing` numbers the inputs, one number to a drawing; `typed` fills the boxes again, by column.
rc_row_form_ui <- function(name, columns, drawing, typed = NULL) {
  checkmate::assert_choice(name, rc_tables)
  checkmate::assert_character(columns, any.missing = FALSE)
  checkmate::assert_count(drawing, positive = TRUE)
  checkmate::assert_list(typed, names = "unique", null.ok = TRUE)
  fields <- recipes$builder_fields(name)
  boxes <- lapply(seq_along(columns), function(i) {
    field <- fields[[columns[[i]]]]
    id <- sprintf("rc_cell_%d_%d", drawing, i)
    label <- paste0(columns[[i]], if (isTRUE(field$required)) " (needed)" else "")
    values <- if (identical(field$type, "boolean")) c("TRUE", "FALSE") else field$values
    if (length(values) > 0L) {
      selectInput(id, label, c("(none)" = "", values), selected = typed[[columns[[i]]]], selectize = FALSE)
    } else {
      textInput(id, label, value = typed[[columns[[i]]]] %||% "")
    }
  })
  tagList(boxes)
}

ui <- fluidPage(
  tags$head(
    tags$link(rel = "stylesheet", href = "recipes.css"),
    tags$script(src = "recipes.js"),
    tags$script(src = "panels.js")
  ),
  tags$header(
    class = "rc-top",
    tags$strong(class = "rc-brand", "Recipes"),
    div(id = "rc-picker", selectInput("recipe", "Recipe", rc_recipe_choices())),
    tags$button(id = "rc-copy", type = "button", class = "btn btn-default", "Copy")
  ),
  div(
    id = "rc-shell",
    tags$nav(
      id = "rc-rail",
      `aria-label` = "Open the code panel",
      tags$button(type = "button", `data-open` = "code", `aria-controls` = "rc-side", "Code"),
      tags$button(type = "button", `data-open` = "inspector", `aria-controls` = "rc-side", "Inspector")
    ),
    div(
      id = "rc-side",
      div(
        class = "rc-panelhead",
        tags$strong("Edit"),
        rc_button("rc-side-fold", "Hide panel", `aria-expanded` = "true", `aria-controls` = "rc-side")
      ),
      tags$section(
        id = "rc-sec-code",
        class = "rc-sec",
        rc_section_head("code", "Code", "rc-code"),
        uiOutput("stale_code"),
        uiOutput("code_note", role = "status"),
        div(id = "rc-code", uiOutput("code"))
      ),
      tags$section(
        id = "rc-sec-inspector",
        class = "rc-sec",
        rc_section_head("inspector", "Inspector", "rc-inspector"),
        div(id = "rc-inspector", role = "region", `aria-label` = "Inspector", uiOutput("inspector"))
      )
    ),
    rc_grip("rc-vgrip", "vertical", "rc-side", "Resize the code panel"),
    div(
      id = "rc-right",
      tags$section(
        id = "rc-mapblock",
        tabindex = "-1",
        `aria-label` = "Map",
        div(
          class = "rc-panelhead",
          tags$strong("Map"),
          tags$span(class = "rc-tip", textOutput("tip", inline = TRUE)),
          rc_button("rc-clear", "Clear highlight"),
          rc_button("rc-check", "Check")
        ),
        div(id = "rc-about", uiOutput("about")),
        uiOutput("stale_map", role = "status"),
        div(id = "rc-map", stagemap::stage_map_output("map", height = "100%"))
      ),
      tags$section(
        id = "rc-bottom",
        `aria-label` = "Data",
        rc_grip("rc-hgrip", "horizontal", "rc-data", "Resize the Data panel"),
        div(
          class = "rc-panelhead",
          tags$strong("Data"),
          tags$span(class = "rc-tip", "Point at an id to light its card on the map."),
          div(
            id = "rc-data-actions",
            rc_button("rc-entry-open", "Add data", `aria-expanded` = "false", `aria-controls` = "rc-entry")
          ),
          rc_button(
            "rc-bottom-fold",
            "Collapse",
            `aria-label` = "Collapse the Data panel",
            `aria-expanded` = "true",
            `aria-controls` = "rc-data"
          )
        ),
        div(id = "rc-databody", rc_entry_ui(rc_tables), div(id = "rc-data", uiOutput("data")))
      )
    ),
    tags$aside(
      id = "rc-sidebar",
      class = "rc-off",
      `aria-label` = "Events and checks",
      tags$button(
        id = "rc-sidebar-open",
        type = "button",
        `aria-expanded` = "false",
        `aria-controls` = "rc-sidebar-body",
        "Events and Checks"
      ),
      div(
        id = "rc-sidebar-body",
        div(
          class = "rc-panelhead",
          div(
            class = "rc-sidetabs",
            role = "group",
            `aria-label` = "Events or Checks",
            tags$button(type = "button", class = "rc-tab", `data-side` = "events", `aria-pressed` = "true", "Events"),
            tags$button(type = "button", class = "rc-tab", `data-side` = "checks", `aria-pressed` = "false", "Checks")
          ),
          rc_button(
            "rc-sidebar-fold",
            "Collapse",
            `aria-label` = "Collapse the sidebar",
            `aria-expanded` = "true",
            `aria-controls` = "rc-sidebar-body"
          )
        ),
        div(id = "rc-events", role = "region", tabindex = "0", `aria-label` = "Events", uiOutput("events")),
        div(id = "rc-checks", role = "region", tabindex = "0", `aria-label` = "Checks", hidden = NA, uiOutput("checks"))
      )
    )
  ),
  textOutput("rc-copy-text", container = function(...) tags$pre(hidden = NA, ...))
)

# --- The server -------------------------------------------------------------------------------------------------------
# The server holds the truth: the recipe's parts (`parts_rv`), the selected key (`sel`) and the table the Data view
# shows (`open`). Every output is drawn from them, and Copy copies the text made from them. The Inspector is drawn when
# the selection changes and never because of an edit, so a control is not redrawn under the hand that used it. A
# control's answer counts only while its argument is the selected one and when it changes what the parts hold: an
# answer that arrives after the selection moved on (a text still waiting to be sent, say), or that only repeats what
# was drawn, is dropped, so a late answer cannot undo a newer choice. Text and number controls wait 250 ms after the
# last keystroke before they send, and send at once when they lose focus. The `Take out` button of the Inspector is a
# Shiny button whose id carries the drawing number too, so the page needs no script for it.

server <- function(input, output, session) {
  all <- recipes$recipes_all()
  parts_rv <- reactiveVal(all[[1L]]$parts)
  # The tables are held apart from the parts so that the Data view and the hover are drawn again only when a recipe is
  # chosen or a call is taken out or put back, never by an edit of an argument: a reactive passes an invalidation on
  # even when its value is the same. Whatever replaces `parts_rv` with other tables must replace this too.
  tables_rv <- reactiveVal(all[[1L]]$parts$tables)
  sel <- reactiveVal(NULL)
  open <- reactiveVal("cards")
  # The number of the Inspector's drawing. It rises with each new selection and each recipe, and the controls it draws
  # carry it in their ids, so a control that is drawn again cannot be mistaken for the old one: an answer that arrives
  # late from a control of an older drawing (a text still waiting to be sent, say) has an id nobody reads.
  drawing <- reactiveVal(1L)
  # What the Inspector says under a count control when its answer is not one the map can take.
  count_note <- reactiveVal(NULL)
  next_drawing <- function() {
    drawing(drawing() + 1L)
    count_note(NULL)
  }
  # The cards a check or a trace result keeps lit; a pointer on the Data view lights others for as long as it stays.
  lit <- reactiveVal(character())
  # What the Checks tab shows (see rc_checks_html()), and the entries of the Events tab, the newest first.
  checked <- reactiveVal(NULL)
  events <- reactiveVal(list())
  seen_state <- reactiveVal(NULL)
  # Only cards of the map on the page can light: the Data view may show typed rows that are not on it yet.
  highlight <- function(ids) {
    drawn_ids <- isolate(as.character(parts_rv()$tables$cards$id))
    if (length(drawn_ids) == 0L) {
      return(invisible())
    }
    stagemap::stage_map_highlight(stagemap::stage_map_proxy("map"), intersect(ids, drawn_ids))
  }
  light <- function(ids) {
    lit(ids)
    highlight(ids)
  }
  # Opens the sidebar on a tab. `auto` marks an opening the reader did not ask for: the page leaves a sidebar the
  # reader has opened or closed as it is.
  open_sidebar <- function(tab, auto = FALSE, quiet = FALSE) {
    # After the flush, so what the tab shows is on the page when the page looks at it.
    message <- list(tab = tab, auto = auto, quiet = quiet)
    session$onFlushed(function() session$sendCustomMessage("rc_side", message), once = TRUE)
  }
  add_events <- function(entries) {
    if (length(entries) == 0L) {
      return()
    }
    now <- format(Sys.time(), "%H:%M:%S")
    entries <- lapply(entries, function(entry) c(entry, list(time = now)))
    events(utils::head(c(rev(entries), isolate(events())), rc_max_events))
  }
  id_columns <- recipes$recipe_id_columns()
  code <- reactive(recipes$recipe_code(parts_rv()))
  calls <- reactive(recipes$recipe_calls(parts_rv()))
  view_now <- function() {
    parts <- parts_rv()
    rc_resolve_key(sel(), parts, calls(), rc_args_of(parts))
  }

  # The data as typed. It is `parts_rv` while the map builds from it; with a mistake in it, `parts_rv` stays the last
  # that built, so the map, the code and Copy keep to that, and the Data view shows the tables as typed.
  draft <- reactiveVal(all[[1L]]$parts)
  mistakes <- reactiveVal(list())
  refused <- reactiveVal(NULL)
  # Why an edit of the code panel was not made; the button waiting to be confirmed; whether a chosen file is still on
  # its way; and the list of rows to remove as it was drawn.
  code_note <- reactiveVal(NULL)
  asked <- reactiveVal(NULL)
  uploading <- reactiveVal(FALSE)
  # The size of the file chosen last, whether the box still holds a file to add, and a count that moves when what is
  # kept of the row forms does.
  chosen_size <- reactiveVal(NA_real_)
  file_ready <- reactiveVal(FALSE)
  forms_kept <- reactiveVal(0L)
  removal <- new.env(parent = emptyenv())
  removal$number <- 0L
  # Whether the data of this recipe was changed here (what the lesson and the entry's notice go by), and the recipes
  # left with changes of any kind, to their data or their code, so that choosing another recipe never drops one.
  dirty <- reactiveVal(FALSE)
  changed <- new.env(parent = emptyenv())
  # Whether the parts `typed` hold changes of their own against the recipe `own`.
  changes <- function(typed, own) {
    !identical(typed, own) && !identical(typed, recipes$builder_empty())
  }
  current <- reactiveVal(names(all)[[1L]])
  # The one-row form: `form_redraw` asks for a new drawing; `drawn` is the one on the page (its recipe and table, its
  # columns and the number in its inputs' ids); `typed_cells` holds what was typed in each form, so that a redraw, such
  # as for another table or recipe, never drops it.
  form_redraw <- reactiveVal(1L)
  drawn <- new.env(parent = emptyenv())
  drawn$number <- 0L
  typed_cells <- new.env(parent = emptyenv())
  keep_form <- function() {
    if (is.null(drawn$key)) {
      return(invisible())
    }
    cells <- typed_cells[[drawn$key]] %||% list()
    for (i in seq_along(drawn$columns)) {
      value <- input[[sprintf("rc_cell_%d_%d", drawn$number, i)]]
      if (!is.null(value)) {
        cells[[drawn$columns[[i]]]] <- value
      }
    }
    typed_cells[[drawn$key]] <- cells
    forms_kept(isolate(forms_kept()) + 1L)
  }

  # Takes `new` parts in: the draft and its tables, and the map's parts only when it builds.
  commit <- function(new) {
    draft(new)
    tables_rv(new$tables)
    found <- recipes$builder_problems(new)
    mistakes(found)
    if (length(found) == 0L) {
      parts_rv(new)
    }
  }
  # An edit of the chain, such as an argument or a call taken out: made to the map's parts, and to the draft beside
  # them while the two differ. `change` gives the new parts, or NULL for no change. An edit that fails, or that cannot
  # be made to the draft too, changes neither and says why, so nothing typed is lost.
  edit_both <- function(change) {
    code_note(NULL)
    asked(NULL)
    attempt <- function(parts) {
      tryCatch(
        list(parts = change(parts)),
        error = function(error) list(why = cli::ansi_strip(conditionMessage(error)))
      )
    }
    made <- attempt(parts_rv())
    if (!is.null(made$why)) {
      code_note(paste("Not changed.", made$why))
      return(NULL)
    }
    new <- made$parts
    if (is.null(new)) {
      return(NULL)
    }
    waiting <- !identical(draft(), parts_rv())
    typed <- if (waiting) attempt(draft())$parts else new
    if (is.null(typed)) {
      code_note("Not changed: this cannot be done while your data has a mistake. Fix it first, see Checks.")
      return(NULL)
    }
    draft(typed)
    parts_rv(new)
    tables_rv(typed$tables)
    if (waiting) {
      commit(typed)
    }
    new
  }
  # Nothing selected, nothing lit, nothing refused and the row form redrawn: after the tables are not what they were.
  start_afresh <- function() {
    sel(NULL)
    next_drawing()
    refused(NULL)
    code_note(NULL)
    asked(NULL)
    form_redraw(form_redraw() + 1L)
    light(character())
    checked(NULL)
  }
  # Shows the recipe `id`: as it was left when it was changed, else as written.
  show_recipe <- function(id) {
    saved <- changed[[id]]
    own <- all[[id]]$parts
    dirty(isTRUE(saved$dirty))
    current(id)
    draft(saved$draft %||% own)
    parts_rv(saved$parts %||% own)
    tables_rv(draft()$tables)
    mistakes(recipes$builder_problems(draft()))
  }

  # Switching recipes starts again: the recipe's parts, nothing selected, the cards table open, no card lit.
  observeEvent(
    input$recipe,
    {
      req(input$recipe)
      req(all[[input$recipe]])
      if (dirty() || changes(draft(), all[[current()]]$parts)) {
        changed[[current()]] <- list(draft = draft(), parts = parts_rv(), dirty = dirty())
      } else if (exists(current(), envir = changed, inherits = FALSE)) {
        # Edited back to the recipe as written: nothing is left to keep.
        rm(list = current(), envir = changed)
      }
      show_recipe(input$recipe)
      open("cards")
      start_afresh()
      clear_file()
      events(list())
      # The map keeps the reader's filter and folds when it is drawn again. They are let go on the map being left, at
      # once, and that is taken as seen: the page says nothing of a state that stays as it was, so the next change must
      # be compared with it.
      before <- seen_state()
      if (!is.null(before)) {
        leaving <- stagemap::stage_map_proxy("map", defer_until_flush = FALSE)
        do.call(stagemap::stage_map_unfold, c(list(leaving), before$folded))
        stagemap::stage_map_filter(leaving)
        seen_state(rc_cleared_state(before))
      }
    },
    ignoreInit = TRUE
  )

  output$about <- renderUI({
    req(input$recipe)
    recipe <- all[[input$recipe]]
    req(recipe)
    # Changed data is no longer what the recipe's lesson describes.
    if (dirty()) {
      return(tags$p(
        class = "rc-about",
        sprintf("Your own data, started from \"%s\"; Reset this recipe brings it back.", recipe$title)
      ))
    }
    tagList(tags$p(class = "rc-about-title", tags$strong(recipe$title)), tags$p(class = "rc-about", recipe$about))
  })

  output$map <- stagemap::render_stage_map({
    parts <- parts_rv()
    if (NROW(parts$tables$cards) == 0L) {
      # The typed cards are read only here, so a map that is drawn is not drawn again for each edit of the draft.
      validate(need(FALSE, rc_no_map(NROW(draft()$tables$cards) > 0L)))
    }
    tryCatch(
      recipes$recipe_build(parts),
      error = function(error) validate(need(FALSE, cli::ansi_strip(conditionMessage(error))))
    )
  })

  output$code <- renderUI({
    parts <- parts_rv()
    calls <- calls()
    tagList(
      rc_code_html(code(), sel(), calls, rc_add_chips(calls, rc_args_of(parts), parts), names(parts$tables)),
      rc_addcalls_html(calls, parts),
      rc_hint_html()
    )
  })

  # Opens a selection: the key, a new drawing of the Inspector, and the table the key stands for in the Data view.
  select_key <- function(key, view) {
    sel(key)
    next_drawing()
    table <- if (identical(view$type, "table")) view$name else view$table
    if (!is.null(table)) {
      open(table)
    }
  }

  observeEvent(input$rc_key, {
    view <- rc_resolve_key(input$rc_key, parts_rv(), calls(), rc_args_of(parts_rv()))
    if (!identical(view$type, "none")) {
      select_key(input$rc_key, view)
    }
  })

  # A `+ <arg>` chip: the argument is written with its default and its control opens.
  observeEvent(input$rc_add, {
    shown <- calls()
    add <- function(parts) {
      here <- recipes$recipe_calls(parts)
      token <- rc_token_in(input$rc_add, shown, here)
      rc_add_arg(parts, here, token, rc_args_of(parts))
    }
    # The chip's key in the map's parts is the chip's own; it opens when the edit was made.
    key <- input$rc_add
    new <- edit_both(function(parts) add(parts)$parts)
    if (!is.null(new)) {
      select_key(key, rc_resolve_key(key, new, calls(), rc_args_of(new)))
    }
  })

  # Taking a call or a table out, or putting a call back, changes the numbers of the calls and the tables, so the
  # selection starts again.
  replace_parts <- function(change) {
    new <- edit_both(change)
    if (is.null(new)) {
      return()
    }
    sel(NULL)
    next_drawing()
    if (!open() %in% names(new$tables)) {
      open("cards")
    }
  }
  change_call <- function(fn, action) {
    replace_parts(function(parts) rc_change_call(parts, recipes$recipe_calls(parts), fn, action))
  }
  observeEvent(input$rc_drop, change_call(input$rc_drop, "drop"))
  observeEvent(input$rc_addcall, change_call(input$rc_addcall, "add"))

  output$inspector <- renderUI({
    key <- sel()
    number <- drawing()
    parts <- isolate(parts_rv())
    view <- rc_resolve_key(key, parts, isolate(calls()), rc_args_of(parts))
    rc_inspector_ui(view, parts, rc_args_of(parts), number)
  })

  # The control of the selected argument in the current drawing; NULL when no argument is selected or it has not
  # answered yet. The observer runs before the selection observers, so an answer that arrives in the same flush as a
  # click is applied to the selection the reader saw.
  control_value <- function() {
    key <- sel()
    arg <- if (is.null(key)) NA_character_ else rc_split_key(key)$arg
    if (is.na(arg)) NULL else input[[paste0("arg_", drawing(), "_", arg)]]
  }
  observeEvent(
    control_value(),
    {
      view <- view_now()
      if (!identical(view$type, "arg")) {
        return()
      }
      answer <- control_value()
      edit_both(function(parts) rc_edit(parts, view$name, answer, view$fn))
      # A count the map cannot take leaves the code and the map as they were: say so under the control, until a valid
      # value comes.
      args <- rc_args_of(parts_rv())(view$fn)
      count_note(rc_count_note(args[args$name == view$name, , drop = FALSE], answer))
    },
    priority = 10
  )

  output$count_note <- renderUI({
    note <- count_note()
    if (!is.null(note)) {
      tags$p(class = "rc-inspector-line rc-note", note)
    }
  })

  # The Inspector's `Take out` button: its id carries the drawing number, and it counts clicks from 0.
  observeEvent(input[[paste0("rc_dropbtn_", drawing())]], {
    view <- view_now()
    if (
      identical(view$type, "call") && isTRUE(view$removable) && isTRUE(input[[paste0("rc_dropbtn_", drawing())]] > 0)
    ) {
      change_call(view$fn, "drop")
    }
  })

  # The Inspector's `Take out` button of an optional table, the same way.
  observeEvent(input[[paste0("rc_droptable_", drawing())]], {
    view <- view_now()
    if (identical(view$type, "table") && isTRUE(input[[paste0("rc_droptable_", drawing())]] > 0)) {
      replace_parts(function(parts) rc_remove_table(parts, view$name))
    }
  })

  observeEvent(input$rc_tab, {
    if (is.character(input$rc_tab) && length(input$rc_tab) == 1L && input$rc_tab %in% names(tables_rv())) {
      open(input$rc_tab)
    }
  })

  output$data <- renderUI({
    tables <- tables_rv()
    name <- open()
    tabs <- rc_tabs_html(names(tables), name)
    if (!name %in% names(tables)) {
      return(tagList(tabs, tags$p(class = "rc-data-empty", sprintf("The %s table has no rows yet.", name))))
    }
    tagList(tabs, rc_table_html(tables[[name]], name, id_columns))
  })

  observeEvent(
    input$rc_hover,
    {
      ids <- rc_hover_cards(input$rc_hover, tables_rv())
      highlight(if (length(ids) > 0L) ids else lit())
    },
    ignoreNULL = FALSE,
    ignoreInit = TRUE
  )

  # A table that is drawn again takes its pointer with it, so only what a result lit stays lit; other tables take that
  # with them too.
  observeEvent(open(), highlight(lit()), ignoreInit = TRUE)
  observeEvent(tables_rv(), light(character()), ignoreInit = TRUE)

  # A map that changed makes the results old ones. Above the check's priority, so a check sent with an edit answers for
  # the edited map.
  observeEvent(
    parts_rv(),
    {
      if (!is.null(checked())) {
        note <- rc_section("The map changed", note = "Press Check again for the map as it is now.")
        checked(list(sections = list(note), stamp = checked()$stamp))
        light(character())
      }
    },
    ignoreInit = TRUE,
    priority = 5
  )

  # Below the control's priority and the one that marks results old, so a check sent with an edit runs after both.
  observeEvent(
    input$rc_check,
    {
      light(character())
      checked(list(sections = rc_check_sections(parts_rv()), stamp = input$rc_check))
      open_sidebar("checks")
    },
    priority = -5
  )

  observeEvent(input$rc_light, {
    id <- input$rc_light
    if (is.character(id) && length(id) == 1L && id %in% as.character(parts_rv()$tables$cards$id)) {
      light(id)
    }
  })

  observeEvent(input$rc_clear, light(character()))

  # The card's trace buttons: their ids carry the drawing number, like the Take out buttons.
  trace <- function(direction, click) {
    view <- view_now()
    if (!identical(view$type, "card")) {
      return()
    }
    result <- rc_trace_result(parts_rv(), view$id, direction)
    light(result$ids)
    checked(list(sections = result$sections, stamp = paste0("trace-", drawing(), "-", direction, "-", click)))
    open_sidebar("checks")
  }
  observeEvent(
    input[[paste0("rc_up_", drawing())]],
    if (isTRUE(input[[paste0("rc_up_", drawing())]] > 0)) trace("upstream", input[[paste0("rc_up_", drawing())]]),
    priority = -5
  )
  observeEvent(
    input[[paste0("rc_down_", drawing())]],
    if (isTRUE(input[[paste0("rc_down_", drawing())]] > 0)) trace("downstream", input[[paste0("rc_down_", drawing())]]),
    priority = -5
  )

  # What an app would receive from the map. A card the reader picks also opens in the Inspector.
  observeEvent(input$map_pick, {
    pick <- input$map_pick
    entry <- rc_pick_event(pick, tables_rv()$cards)
    # A map drawn with other cards says it let go of a pick it no longer has: nothing the reader did, and nothing in it.
    if (is.null(entry) || (identical(pick$by, "data") && length(unlist(pick$ids)) == 0L)) {
      return()
    }
    first <- length(events()) == 0L
    add_events(list(entry))
    if (!identical(pick$by, "reader")) {
      return()
    }
    if (first) {
      open_sidebar("events", auto = TRUE)
    }
    if (identical(pick$kind, "card") && length(pick$id) == 1L) {
      select_card(pick$id)
    } else if (pick$kind %in% c("card", "all") && identical(view_now()$type, "card")) {
      # The reader let go of the card.
      sel(NULL)
      next_drawing()
    }
  })
  select_card <- function(id) {
    key <- paste0("card:", id)
    view <- rc_resolve_key(key, parts_rv(), calls(), rc_args_of(parts_rv()))
    if (identical(view$type, "card")) {
      sel(key)
      next_drawing()
    }
  }
  observeEvent(input$map_state, {
    now <- rc_followed_state(input$map_state)
    before <- seen_state()
    seen_state(now)
    if (!is.null(before)) {
      first <- length(events()) == 0L
      entries <- rc_state_events(before, now)
      add_events(entries)
      if (first && length(entries) > 0L) {
        open_sidebar("events", auto = TRUE)
      }
    }
  })

  output$tip <- renderText(rc_map_tip(parts_rv()))
  # --- The recipe builder -------------------------------------------------------------------------------------------

  # The table the entry works on is the one the Data view shows, whichever of the two was chosen.
  observeEvent(input$rc_table, {
    if (isTRUE(input$rc_table %in% rc_tables) && !identical(input$rc_table, open())) {
      open(input$rc_table)
    }
  })
  observeEvent(open(), {
    if (!identical(isolate(input$rc_table), open())) {
      # Carries the revision of the reader's own choice, so it never undoes a later one.
      revision <- isolate(input$rc_table_revision) %||% 0
      session$sendCustomMessage("rc_table", list(value = open(), revision = revision))
    }
  })
  entry_table <- function() {
    name <- input$rc_table
    if (isTRUE(name %in% rc_tables)) name else open()
  }
  # Takes in what an edit of the tables gave: new parts, or why not.
  take <- function(result, name, at) {
    if (recipes$builder_failed(result)) {
      refused(c(result, list(at = at)))
      return(FALSE)
    }
    dirty(TRUE)
    commit(result)
    start_afresh()
    open(name)
    TRUE
  }
  # Rows added: the first mistake they bring opens the Checks tab, without taking focus from the entry.
  take_rows <- function(result, name, at) {
    right <- length(mistakes()) == 0L
    taken <- take(result, name, at)
    if (taken && right && length(mistakes()) > 0L) {
      open_sidebar("checks", quiet = TRUE)
    }
    taken
  }
  add_rows <- function(replace) {
    name <- entry_table()
    rows <- if (identical(input$rc_way, "upload")) {
      file <- input$rc_file
      if (isTRUE(chosen_size() > recipes$builder_max_bytes)) {
        # A file over Shiny's own limit never arrives, so its size is judged as it was chosen.
        recipes$builder_problem("The file is larger than 1 MB.", "Upload a smaller file, or paste the rows in parts.")
      } else if (uploading()) {
        recipes$builder_problem(
          "The chosen file has not finished uploading.",
          "Wait for it and press again, or choose the file again."
        )
      } else if (!file_ready() || is.null(file)) {
        recipes$builder_problem("No file is chosen.", "Choose a CSV file first.")
      } else {
        recipes$builder_read_file(file$datapath[[1L]], file$size[[1L]])
      }
    } else {
      text <- input$rc_paste
      recipes$builder_read(if (is.character(text) && length(text) == 1L) text else "")
    }
    result <- if (recipes$builder_failed(rows)) rows else recipes$builder_add(draft(), name, rows, replace)
    # What was typed stays in its box until it is in a table.
    if (take_rows(result, name, "rows")) {
      if (identical(input$rc_way, "upload")) {
        clear_file()
      } else {
        updateTextAreaInput(session, "rc_paste", value = "")
      }
    }
  }
  # Above the buttons, so a press in the same flush as a chosen or an uploaded file sees it.
  observeEvent(
    input$rc_file_chosen,
    {
      uploading(TRUE)
      chosen <- input$rc_file_chosen
      size <- if (is.list(chosen)) suppressWarnings(as.numeric(chosen$size)) else NA_real_
      chosen_size(if (length(size) == 1L) size else NA_real_)
    },
    priority = 20
  )
  observeEvent(
    input$rc_file,
    {
      uploading(FALSE)
      file_ready(TRUE)
    },
    priority = 15
  )
  # A file that was added, or chosen for another table or recipe, is let go.
  clear_file <- function() {
    uploading(FALSE)
    file_ready(FALSE)
    chosen_size(NA_real_)
    session$sendCustomMessage("rc_file_clear", TRUE)
  }
  observeEvent(open(), clear_file(), ignoreInit = TRUE)
  observeEvent(input$rc_add_rows, add_rows(FALSE))
  observeEvent(input$rc_replace, add_rows(TRUE))

  output$rc_row_form <- renderUI({
    name <- entry_table()
    form_redraw()
    isolate({
      keep_form()
      drawn$number <- drawn$number + 1L
      drawn$key <- paste(current(), name)
      drawn$columns <- recipes$builder_columns(name, draft()$tables[[name]])
    })
    rc_row_form_ui(name, drawn$columns, drawn$number, typed_cells[[drawn$key]])
  })
  observeEvent(input$rc_add_row, {
    name <- entry_table()
    columns <- drawn$columns
    values <- lapply(seq_along(columns), function(i) input[[sprintf("rc_cell_%d_%d", drawn$number, i)]])
    row <- recipes$builder_row(stats::setNames(values, columns), recipes$builder_needed(name))
    result <- if (recipes$builder_failed(row)) row else recipes$builder_add(draft(), name, row)
    # A row that went into a table leaves an empty form.
    if (take_rows(result, name, "row")) {
      rm(list = intersect(drawn$key, ls(typed_cells)), envir = typed_cells)
      drawn$key <- NULL
    }
  })

  output$rc_remove_ui <- renderUI({
    name <- entry_table()
    rows <- recipes$builder_row_names(tables_rv()[[name]])
    removal$number <- removal$number + 1L
    removal$table <- name
    removal$rows <- rows
    rc_remove_controls(name, rows, removal$number)
  })
  observeEvent(input$rc_remove_row, {
    name <- entry_table()
    refuse <- function(problem) refused(c(problem, list(at = "remove")))
    changed_list <- recipes$builder_problem("The list of rows changed as you pressed.", "Choose the row again.")
    # The press counts for the list the reader saw: one drawn since, or for another table, removes nothing.
    seen <- identical(name, removal$table) &&
      identical(recipes$builder_row_names(draft()$tables[[name]]), removal$rows)
    long <- length(removal$rows) > rc_remove_listed
    pick <- if (long) input[[paste0("rc_row_find_", removal$number)]] else input$rc_row_pick
    if (!is.character(pick) || length(pick) != 1L || !nzchar(pick)) {
      refuse(recipes$builder_problem("No row is chosen.", "Choose a row first."))
      return()
    }
    if (!seen || (!long && !identical(sub(":.*$", "", pick), as.character(removal$number)))) {
      refuse(changed_list)
      return()
    }
    row <- if (long) {
      rc_find_row(draft()$tables[[name]], pick)
    } else {
      suppressWarnings(as.numeric(sub("^[^:]*:", "", pick)))
    }
    if (recipes$builder_failed(row)) {
      refuse(row)
      return()
    }
    take(recipes$builder_remove(draft(), name, row), name, "remove")
  })

  # Start from empty tables and Reset this recipe ask first when the typed data has changes that would be lost.
  discard <- function(what) {
    if (identical(what, "empty")) {
      dirty(TRUE)
      commit(recipes$builder_empty())
    } else {
      if (exists(current(), envir = changed, inherits = FALSE)) {
        rm(list = current(), envir = changed)
      }
      show_recipe(current())
      # What is typed and not yet added belongs to the recipe too.
      updateTextAreaInput(session, "rc_paste", value = "")
      rm(list = form_keys(), envir = typed_cells)
      drawn$key <- NULL
    }
    start_afresh()
    clear_file()
    open("cards")
  }
  # The kept row forms of the recipe shown.
  form_keys <- function() {
    keys <- ls(typed_cells)
    keys[startsWith(keys, paste0(current(), " "))]
  }
  # Whether the row forms named by `keys` hold anything typed.
  forms_typed <- function(keys) {
    any(vapply(keys, function(key) any(nzchar(trimws(unlist(typed_cells[[key]])))), logical(1)))
  }
  ask_or_discard <- function(what) {
    lost <- changes(draft(), all[[current()]]$parts)
    if (identical(what, "reset") && !lost) {
      keep_form()
      text <- input$rc_paste
      lost <- (is.character(text) && any(nzchar(trimws(text)))) || forms_typed(form_keys())
    }
    if (lost) {
      asked(what)
    } else {
      discard(what)
    }
  }
  # Changed data that only the running page holds: the page warns before it is left.
  observe({
    here <- changes(draft(), all[[current()]]$parts)
    others <- setdiff(ls(changed), current())
    away <- any(vapply(others, function(id) changes(changed[[id]]$draft, all[[id]]$parts), logical(1)))
    forms_kept()
    session$sendCustomMessage("rc_unsaved", here || away || forms_typed(ls(typed_cells)))
  })
  observeEvent(input$rc_empty, ask_or_discard("empty"))
  observeEvent(input$rc_reset, ask_or_discard("reset"))
  observeEvent(input$rc_yes, {
    what <- asked()
    req(what)
    discard(what)
  })
  observeEvent(input$rc_no, asked(NULL))

  built <- reactive(NROW(parts_rv()$tables$cards) > 0L)
  output$stale_map <- renderUI(rc_stale_ui(mistakes(), built(), "map"))
  output$stale_code <- renderUI(rc_stale_ui(mistakes(), built(), "code"))
  output$rc_notice <- renderUI(rc_notice_ui(mistakes(), dirty()))
  output$rc_refused_rows <- renderUI(rc_refused_ui(refused(), "rows"))
  output$rc_refused_row <- renderUI(rc_refused_ui(refused(), "row"))
  output$rc_refused_remove <- renderUI(rc_refused_ui(refused(), "remove"))
  output$rc_confirm <- renderUI(rc_confirm_ui(asked()))
  output$code_note <- renderUI({
    if (!is.null(code_note())) {
      tags$p(class = "rc-stale rc-note", code_note())
    }
  })
  output$events <- renderUI(rc_events_html(events()))
  output$checks <- renderUI(rc_checks_html(rc_with_mistakes(checked(), mistakes())))

  # The answer to a click on Copy: sent after the flush that carries the copy text for every input before the ping.
  observeEvent(
    input$rc_copy_ping,
    {
      n <- input$rc_copy_ping
      # `earlier`: the copy text is of the data that last built, not of the latest edit.
      earlier <- length(mistakes()) > 0L
      # `waiting`: cards are typed, but no map has built from them yet.
      waiting <- NROW(parts_rv()$tables$cards) == 0L && NROW(draft()$tables$cards) > 0L
      answer <- list(n = n, earlier = earlier, waiting = waiting)
      session$onFlushed(function() session$sendCustomMessage("rc_copy_ready", answer), once = TRUE)
    },
    priority = -10
  )

  # Empty tables give no map yet, so there is nothing to copy.
  output[["rc-copy-text"]] <- renderText({
    parts <- parts_rv()
    if (NROW(parts$tables$cards) == 0L) {
      return("")
    }
    paste0(paste(recipes$recipe_copy_text(parts), collapse = "\n"), "\n")
  })
  # A folded panel is hidden, and its output must be up to date when it opens again.
  hidden <- c("rc-copy-text", "code", "inspector", "data", "events", "checks", "about", "tip")
  said <- c("rc_notice", "rc_refused_rows", "rc_refused_row", "rc_refused_remove", "rc_confirm", "code_note")
  for (name in c(hidden, said, "rc_row_form", "rc_remove_ui", "stale_map", "stale_code")) {
    outputOptions(output, name, suspendWhenHidden = FALSE)
  }
}

shinyApp(ui, server)
