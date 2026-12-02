# The recipes app: pick a recipe, see its map, its pipe chain as clickable code, an Inspector for the argument you
# click, and its tables. Run it with stagemap_example("recipes"); from a source checkout, load the package first with
# devtools::load_all().
#
# PAGE CONTRACT (step one of #151). The server (this file) and the page (www/recipes.js, www/recipes.css) meet here;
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
# Inputs the page sends (Shiny.setInputValue)
#   rc_key    the data-key of the clicked .rc-key button, {priority: "event"}
#   rc_hover  "<refers>:<id>" while the pointer or focus is on a td[data-id], NULL when it leaves; both with
#             {priority: "event"}, so the same id sent again still reaches the server (the server clears the lit
#             cards itself when a table or recipe is drawn again)
#   rc_copy_ping  a number that rises with each click on Copy, {priority: "event"}, sent after any Inspector input
#             still waiting; the server answers it (see below)
#
# Custom message the server sends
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

# --- Server logic as plain functions ---------------------------------------------------------------------------------
# Nothing in this section needs a session, so a test can evaluate app.R in an environment and call these directly.

# The package namespace has `%||%` (base R 4.1 does not), and the recipes environment sits under it.
`%||%` <- get("%||%", envir = recipes)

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
  legend = "Shows or hides the legend under the map.",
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
rc_addcalls_html <- function(calls) {
  checkmate::assert_data_frame(calls)
  absent <- calls$fn[!calls$present]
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

# --- The page ---------------------------------------------------------------------------------------------------------

ui <- fluidPage(
  tags$head(
    tags$link(rel = "stylesheet", href = "recipes.css"),
    tags$script(src = "recipes.js")
  ),
  div(
    id = "rc-picker",
    selectInput("recipe", "Recipe", rc_recipe_choices()),
    uiOutput("about")
  ),
  tags$button(id = "rc-copy", type = "button", class = "btn btn-default", "Copy"),
  div(id = "rc-map", stagemap::stage_map_output("map")),
  div(id = "rc-code", uiOutput("code")),
  div(id = "rc-inspector", role = "region", `aria-label` = "Inspector", uiOutput("inspector")),
  div(id = "rc-data", uiOutput("data")),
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
  id_columns <- recipes$recipe_id_columns()
  code <- reactive(recipes$recipe_code(parts_rv()))
  calls <- reactive(recipes$recipe_calls(parts_rv()))
  view_now <- function() {
    parts <- parts_rv()
    rc_resolve_key(sel(), parts, calls(), rc_args_of(parts))
  }

  # Switching recipes starts again: the recipe's own parts, nothing selected, the cards table open, no card lit.
  observeEvent(
    input$recipe,
    {
      req(input$recipe)
      recipe <- all[[input$recipe]]
      req(recipe)
      parts_rv(recipe$parts)
      tables_rv(recipe$parts$tables)
      sel(NULL)
      next_drawing()
      open("cards")
      stagemap::stage_map_highlight(stagemap::stage_map_proxy("map"), NULL)
    },
    ignoreInit = TRUE
  )

  output$about <- renderUI({
    req(input$recipe)
    recipe <- all[[input$recipe]]
    req(recipe)
    tagList(tags$p(class = "rc-about-title", tags$strong(recipe$title)), tags$p(class = "rc-about", recipe$about))
  })

  output$map <- stagemap::render_stage_map({
    parts <- parts_rv()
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
      rc_addcalls_html(calls),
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
    parts <- parts_rv()
    added <- rc_add_arg(parts, calls(), input$rc_add, rc_args_of(parts))
    if (is.null(added)) {
      return()
    }
    parts_rv(added$parts)
    tables_rv(added$parts$tables)
    select_key(added$key, rc_resolve_key(added$key, added$parts, calls(), rc_args_of(added$parts)))
  })

  # Taking a call or a table out, or putting a call back, changes the numbers of the calls and the tables, so the
  # selection starts again.
  replace_parts <- function(new) {
    parts_rv(new)
    tables_rv(new$tables)
    sel(NULL)
    next_drawing()
    if (!open() %in% names(new$tables)) {
      open("cards")
    }
  }
  change_call <- function(fn, action) {
    new <- rc_change_call(parts_rv(), calls(), fn, action)
    if (!is.null(new)) {
      replace_parts(new)
    }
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
      new <- rc_edit(parts_rv(), view$name, answer, view$fn)
      if (!is.null(new)) {
        parts_rv(new)
      }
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
      new <- rc_remove_table(parts_rv(), view$name)
      if (!is.null(new)) {
        replace_parts(new)
      }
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
      return(tagList(tabs, tags$p(class = "rc-data-empty", "Click a table in the code to see it here.")))
    }
    tagList(tabs, rc_table_html(tables[[name]], name, id_columns))
  })

  observeEvent(
    input$rc_hover,
    {
      ids <- rc_hover_cards(input$rc_hover, tables_rv())
      stagemap::stage_map_highlight(stagemap::stage_map_proxy("map"), ids)
    },
    ignoreNULL = FALSE,
    ignoreInit = TRUE
  )

  # A table that is drawn again takes its pointer with it, so no card stays lit.
  observeEvent(
    list(open(), tables_rv()),
    stagemap::stage_map_highlight(stagemap::stage_map_proxy("map"), NULL),
    ignoreInit = TRUE
  )

  # The answer to a click on Copy: sent after the flush that carries the copy text for every input before the ping.
  observeEvent(
    input$rc_copy_ping,
    {
      n <- input$rc_copy_ping
      session$onFlushed(function() session$sendCustomMessage("rc_copy_ready", list(n = n)), once = TRUE)
    },
    priority = -10
  )

  output[["rc-copy-text"]] <- renderText(paste0(paste(recipes$recipe_copy_text(parts_rv()), collapse = "\n"), "\n"))
  outputOptions(output, "rc-copy-text", suspendWhenHidden = FALSE)
}

shinyApp(ui, server)
