# The recipes app: pick a recipe, see its map, its pipe chain as clickable code, an Inspector for the argument you
# click, its tables, what the app would receive from the map, and what the map's checks find. Run it with
# stagemap_example("recipes"); from a source checkout, load the package first with devtools::load_all().
#
# PAGE CONTRACT. The server (this file) and the page (www/recipes.js, www/panels.js, www/recipes.css) meet here;
# keep these names.
#
# nolint start: commented_code_linter.
# Element ids
#   #rc-picker     the recipe picker, a selectInput with input id `recipe`, its recipes in groups (optgroups, from
#                  recipe_groups()); the first recipe of the first group is the one the app opens with
#   #rc-map        the map, sm_output("map")
#   #rc-code       uiOutput("code"): <pre class="rc-code">, one <span class="rc-line"> per line (data-indent on an
#                  indented one, which a wrapped line hangs under); each span of
#                  recipe_code() is <span class="tok-<class>">; spans that share a key are wrapped together in
#                  <button type="button" class="rc-key" data-key="<key>">, with aria-pressed="true" on the selected one;
#                  a comma or closing bracket right after them is inside the button too
#   #rc-inspector  uiOutput("inspector"): the panel beside the code; its controls are Shiny inputs named
#                  `arg_<drawing>_<name>` (such as `arg_4_title`), drawn by the server for the selected argument.
#                  <drawing> is the number of the drawing: it rises each time the selection or the recipe changes,
#                  and the server drops an answer from a control of an older drawing
#   #rc-data       uiOutput("data"): read-only tables, each <table class="rc-table" data-table="<name>">; a cell that
#                  holds an id (recipe_id_columns()) is <td data-id="<refers>:<id>">
#   #rc-copy       the "Copy code" button; it copies the text of #rc-copy-text, a hidden <pre> the server fills with the
#                  data frames and the chain as shown
#   #rc-copy-module  the "Copy Shiny module" button, the same way with #rc-module-text, which holds a whole app that
#                  draws the map in a module (recipe_module_text()). Both buttons name their <pre> in data-copy
# nolint end
#
# nolint start: commented_code_linter.
# The areas (static elements of the ui; www/panels.js folds and resizes them, and nothing of that is in the server)
#   .rc-top        the bar: the recipe picker, the two copy buttons and .rc-theme, the
#                  button[data-scheme="system"|"light"|"dark"] that recipes.js turns into [data-bs-theme] on <html>;
#                  nothing of that is in the server
#   #rc-shell      holds the areas; classes rc-side-off (the left panel folded) and rc-sidebar-on; the variables
#                  --rc-left and --rc-bottom are the sizes the handles #rc-vgrip and #rc-hgrip set
#   #rc-rail       what is left of the folded left panel: button[data-open="code"|"inspector"]
#   #rc-side       the left panel: #rc_reset ("Reset this recipe"), #rc-side-fold, while a reset waits to be confirmed
#                  (uiOutput("rc_confirm"), [data-asked]) the buttons #rc_yes and #rc_no, and the sections #rc-sec-code
#                  and #rc-sec-inspector, each with a button.rc-sechead[data-sec] that folds it (class rc-off)
#   #rc-mapblock   top right: the head's buttons (uiOutput("compare"): Compare two, button.rc-compare; #rc-theme-btn,
#                  which opens the Theme panel; #rc-full, Full screen; #rc-clear; #rc-check), #rc-kinds
#                  (uiOutput("kinds"): the kind chips and, while Compare is on, the kinds to draw beside the map; see
#                  rc_kinds_html()), #rc-about (the recipe's lesson) and #rc-maps, which holds #rc-map, #rc-map2
#                  (sm_output("map2"), the second kind, shown while Compare is pressed) and #rc-theme-panel, the
#                  Theme panel, hidden until opened (uiOutput("theme_note") and uiOutput("theme_panel"): the Look
#                  buttons, then a control for each part of map_theme(), each naming it in data-part; see
#                  rc_theme_panel_html())
#   #rc-bottom     under the map: the Data panel, #rc-data, folded by #rc-bottom-fold (class rc-off)
#   #rc-sidebar    closed (class rc-off) to begin with: #rc-sidebar-open, #rc-sidebar-fold, the tabs
#                  button[data-side="events"|"checks"|"verbs"], #rc-events (uiOutput("reports"), uiOutput("events")),
#                  #rc-checks
#                  (uiOutput("checks"); each section is rc_section(), so a new kind of result is one more section)
#                  and #rc-verbs (uiOutput("verbs"): a button.rc-verb[data-verb] for each verb, see rc_verbs_html())
#   Below 700px of width, or 560px of height, the areas stack, and panels.js moves #rc-rail and #rc-side between the
#   map and the Data panel. Stacked, a folded area (the left panel, the Data panel, the sidebar) is its head alone,
#   with the button that folded it now saying Open; the rail and #rc-sidebar-open are for the page beside the map. A
#   narrow page taller than 560px pins #rc-mapblock to the top while #rc-right is read.
#   textOutput("tip") in the map's head says what can be clicked (rc_map_tip()).
# nolint end
#
# Inputs the page sends (Shiny.setInputValue)
#   rc_key    the data-key of the clicked .rc-key button, {priority: "event"}
#   rc_hover  "<refers>:<id>" while the pointer or focus is on a td[data-id], NULL when it leaves; both with
#             {priority: "event"}, so the same id sent again still reaches the server (the server clears the lit
#             cards itself when a table or recipe is drawn again)
#   rc_copy_ping  a number that rises with each click on a copy button, {priority: "event"}, sent after
#             any Inspector input still waiting; the server answers it (see below)
#   rc_check  a number that rises with each click on Check, sent after any Inspector input still waiting; the server
#             stamps the results with it (.rc-results[data-answered])
#   rc_light  the card id of the button.rc-result[data-light] clicked; rc_clear, a click on Clear highlight
#   rc_theme  list(drawing, part, value): one part of map_theme() set in the Theme panel, `part` such as "accent",
#             "radius" or "roles.card_fill", "" to take it out; {priority: "event"}, sent when a colour picker closes, a
#             hex box is left, a choice changes or a part's x is pressed. The server drops a change from an older
#             drawing of the panel (.rc-th[data-drawing]) and draws the panel again only for a look, another recipe or
#             a reset, never for its own change
#   rc_kind   the data-kind of the button.rc-kind clicked; rc_compare ("toggle"), a click on Compare two; rc_beside, the
#             data-beside of the kind chosen beside the map; rc_look, the data-look of the Look button clicked;
#             rc_verb, the data-verb of the verb clicked; each {priority: "event"}, sent after any Inspector input
#             still waiting
#   input$map_selected and input$map_hovered are the map's own: the server shows them as they stand in the Events tab
#   input$map_pick and input$map_state are the map's own: the server writes them into the Events tab, and a card the
#   reader picks opens in the Inspector with the Shiny buttons rc_up_<drawing> and rc_down_<drawing> (Trace)
#
# Custom messages the server sends. The page registers each with window.rcHear(type, handler), from recipes.js
#   rc_side        list(tab = "events"|"checks", auto): opens the sidebar on that tab, sent after the flush; `auto` (the
#                  first event) does nothing to a sidebar that is open or that the reader has opened, closed or chosen a
#                  tab of, and nothing on a stacked page. Not `auto` on a stacked page also brings the tab into view
#   rc_copy_ready  list(n): n is the ping's number, sent once the flush that holds everything sent up to that ping is
#                  out, so both copy texts are drawn by then. The page stamps them with it (data-answered) and reads a
#                  text only after its own number has come back; it gives up after 5 s and does not copy
#   rc_theme_open  list(): opens the Theme panel (after the + theme chip or a click on the theme key), sent after the
#                  flush
#   rc_unsaved     TRUE or FALSE: whether the server holds edits to any recipe, which a reload would drop; the page then
#                  warns before it is left
#
# nolint start: commented_code_linter.
# PAGE CONTRACT, the code and the Data view
#   In #rc-code, besides the .rc-key buttons (which also get a kind class: rc-fn for a call name, rc-val for a value,
#   rc-tbl for a table, so the page can underline values dashed and tables dotted):
#     <button type="button" class="rc-add" data-add="<call>:<arg>">+ <arg></button>   an argument not written yet,
#                    placed after its call; the Inspector opens it with its default. The same chip adds an optional
#                    table the call can take (data-add="1:stages", "1:lanes", "2:kinds", "4:changes", or "<n>:stays"
#                    of add_items(); not a table the kind does not take, such as a relay's lanes): the table is
#                    made from the recipe's own cards and opens in the Data view. The Inspector of such a table has
#                    its own "Take out" button (a Shiny button, id rc_droptable_<drawing>, with data-droptable="<name>")
#     <button type="button" class="rc-add rc-kept" data-add="<call>:kept" aria-pressed>kept as written</button>
#                    one chip after the last + chip of a call that has kept arguments (the ones the app leaves as
#                    the recipe writes them: column_names, statuses, motion, tone_labels, outside_click, player,
#                    panels, theme, class, width, height and element_id on the map's call); the
#                    Inspector lists them with their reasons;
#                    aria-pressed="true" while its key is selected. Each chip has an aria-label: "Add <arg> to <fn>()",
#                    or "Show the arguments of <fn>() kept as written"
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
#     selectable (so a hand selection of the code parses), the copy buttons come before the map in the page, and the
#     Data view is one tab stop per table with the arrow keys moving between its id cells.
#   Inputs the page sends, each {priority: "event"}: rc_add "<call>:<arg>", rc_drop "<fn>", rc_addcall "<fn>",
#     rc_tab "<name>".
# nolint end
#
# What the page does on its own
#   window.rcOpenInspector(), from panels.js, opens the left panel and its Inspector
#   hover or focus on td[data-id] adds class rc-lit to every td with the same data-id; the server lights the card on
#   the map with sm_proxy("map") |> sm_highlight(<card ids>).

library(shiny) # nolint: undesirable_function_linter.

recipes <- new.env(parent = asNamespace("stagemap"))
sys.source("recipes.R", envir = recipes)

# --- Server logic as plain functions ---------------------------------------------------------------------------------
# Nothing in this section needs a session, so a test can evaluate app.R in an environment and call these directly.

# The package namespace has `%||%` (base R 4.1 does not), and the recipes environment sits under it.
`%||%` <- get("%||%", envir = recipes)

# The most columns of cards a cell holds: stage_map() takes cell_columns from 1 to 6.
rc_count_max <- 6L

# Rows of a table the Data view draws; a longer table is cut, and the caption says so. What is copied keeps every row.
rc_max_rows <- 200L

# The choices of the recipe picker: one named vector (title and kinds = id) for each group of recipe_groups(), so the
# picker shows the groups as headings. Every recipe of recipes_all() is in a group.
rc_recipe_choices <- function() {
  all <- recipes$recipes_all()
  kinds <- recipes$recipe_kinds
  # The kinds each recipe draws as follow its title, so typing "relay" in the picker finds the relays.
  label <- function(recipe) {
    words <- tolower(kinds$label[match(recipe$kinds, kinds$id)])
    paste0(recipe$title, " \u2014 ", paste(words, collapse = ", "))
  }
  lapply(recipes$recipe_groups(), function(ids) stats::setNames(ids, vapply(all[ids], label, "")))
}

# What changing an argument does to the map, in one line (the arguments that have one).
rc_effects <- c(
  theme = "Draws the map in these colours, font and corners, in light and in dark.",
  title = "Writes or removes the heading above the map.",
  subtitle = "Writes or removes the line under the heading.",
  alt = "Names the map for screen readers; the picture does not change.",
  orientation = "Draws the stages of a grid across the page or down it; another layout takes portrait out.",
  legend = "Shows or hides the legend above the cards.",
  summary = "Shows or hides the tiles that count the cards, stages and lanes above the map.",
  cell_columns = "Sets how many cards sit side by side in one cell of the grid.",
  card_order = "Lets the grid move cards within a cell to cross fewer lines, or keeps the order of the table's rows.",
  bundle_links = "Draws links that leave one card as one shared line, or each on its own.",
  flow = "Starts or stops the dots that run along the links.",
  focus_column = "Lists a column's values after the legend, to pick cards by.",
  density = "Makes the cards smaller or larger, to fit more or leave more room.",
  full_screen = "Shows or removes the Full screen button.",
  intro = "Sets the caption shown before the first moment."
)

# An R value as the recipe writes it as text (`"grid"`, `1`, `TRUE`, `NULL`), as a value; NULL when it does not parse.
# `text` is untrusted (the code of a recipe argument): anything that is not one string gives NULL, so none is asserted.
rc_parse_value <- function(text) {
  if (!checkmate::test_string(text)) {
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
  if (!checkmate::test_string(key, min.chars = 1L)) {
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
# is not one that only the grid layout uses while the layout is another (`layout` is the map's layout).
rc_chip_ok <- function(row, fn, layout) {
  checkmate::assert_data_frame(row, nrows = 1L)
  checkmate::assert_string(fn)
  checkmate::assert_string(layout)
  if (row$written || !row$kind %in% c("text", "choice", "flag", "count", "theme")) {
    return(FALSE)
  }
  if (identical(row$kind, "choice") && length(row$choices[[1L]]) == 0L) {
    return(FALSE)
  }
  off_grid <- isTRUE(row$grid_only) && !identical(layout, "grid")
  !(identical(fn, "stage_map") && off_grid)
}

# The optional tables that each present call can have added, for the `+ <table>` chips: a list named by the call's key.
# `stages` and `lanes` belong to stage_map(), but for the kinds that do not take them; `kinds` needs links, `changes`
# needs moments and `stays` needs items.
rc_table_chips <- function(parts, calls) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(calls)
  optional <- recipes$recipe_optional_tables
  # A table the kind on show does not take (a relay's lanes) is not offered.
  optional <- optional[!names(optional) %in% recipes$recipe_kind_effects[[recipes$recipe_kind_of(parts)]]$tables]
  needs <- recipes$recipe_needs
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

# The code as the page's HTML (see the PAGE CONTRACT): a <pre> with one .rc-line per line (an indented line says by how
# much in data-indent); a run of spans with the same key is one button.rc-key (a key that runs over several lines is one
# button on each line, all with the same key) with a kind class (rc-fn for a call, rc-tbl for a table of `tables`,
# rc-val for the rest). The text before a run stays outside its button. A comma or closing bracket right after a run
# goes inside the button: a button is one box, so what followed a wrapped one would sit beyond the box. All text is
# escaped. With the call list `calls`, the line that holds a removable call's name ends with its `x take out` button,
# and `adds` (rc_add_chips()) puts the `+ <arg>` chips on a line of their own after each call.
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
        # The commas and closing brackets that follow the run, taken from the spans after it.
        while (j < length(spans) && is.na(keys[[j + 1L]]) && grepl("^[,)]", spans[[j + 1L]]$text)) {
          after <- spans[[j + 1L]]$text
          closing <- regmatches(after, regexpr("^[,)]+", after))
          inner <- c(inner, span_html(closing, spans[[j + 1L]]$class))
          rest <- substring(after, nchar(closing) + 1L)
          if (nzchar(rest)) {
            spans[[j + 1L]]$text <- rest
            break
          }
          j <- j + 1L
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
    text <- paste(vapply(spans, function(span) span$text, character(1)), collapse = "")
    indent <- nchar(text) - nchar(sub("^ +", "", text))
    # The stylesheet hangs a wrapped line under its own indent; it knows the even indents up to 8.
    hang <- if (indent > 0L) sprintf(' data-indent="%d"', min(8L, indent + indent %% 2L)) else ""
    sprintf('<span class="rc-line"%s>%s</span>', hang, paste(c(out, drops), collapse = ""))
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

# The words under a column's name in the Data view: what the kind on show does with it (recipe_column_marks()).
rc_mark_words <- c(
  needed = "needed",
  drawn = "drawn",
  details = "in details",
  ignored = "not drawn",
  own = "yours"
)

# One table of the recipe as the Data view's HTML: read-only, with `td[data-id="<refers>:<id>"]` on the cells that hold
# an id (`id_columns` is recipe_id_columns()). `marks` (recipe_column_marks()), when given, puts under each column's
# name what the map does with it, in a <small class="rc-mark rc-mark-<mark>">. `read` (recipe_read_names()) is the name
# the map reads each column by, which says what an id refers to and is named beside the mark where it differs.
rc_table_html <- function(table, name, id_columns, marks = NULL, read = names(table)) {
  checkmate::assert_data_frame(table)
  checkmate::assert_character(read, len = ncol(table))
  checkmate::assert_string(name)
  checkmate::assert_data_frame(id_columns)
  checkmate::assert_character(marks, null.ok = TRUE)
  esc <- function(x, attribute = FALSE) htmltools::htmlEscape(x, attribute = attribute)
  shown <- utils::head(table, rc_max_rows)
  refers <- id_columns$refers[id_columns$table == name]
  names(refers) <- id_columns$column[id_columns$table == name]
  cells <- lapply(seq_along(shown), function(i) {
    column <- read[[i]]
    values <- as.character(shown[[i]])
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
    paste(
      sprintf(
        '<th scope="col">%s%s</th>',
        esc(names(shown)),
        vapply(
          seq_along(shown),
          function(i) {
            column <- names(shown)[[i]]
            mark <- if (!is.null(marks)) marks[[column]]
            if (is.null(mark) || is.na(mark)) {
              return("")
            }
            word <- rc_mark_words[[mark]]
            if (!identical(read[[i]], column)) {
              word <- paste0(word, ", as ", esc(read[[i]]))
            }
            sprintf(' <small class="rc-mark rc-mark-%s">%s</small>', mark, word)
          },
          ""
        )
      ),
      collapse = ""
    ),
    paste(rows, collapse = "")
  ))
}

# The row of kinds above the map (see the PAGE CONTRACT): a button.rc-kind[data-kind] for each kind of recipe_kinds,
# pressed for `current`. A kind the recipe does not list in `declared` is aria-disabled, with the reason from `why` (a
# named character vector) in a visually hidden span and its title. Then the Compare button, and while `compare` is on,
# a button.rc-beside[data-beside] for each other listed kind, pressed for `beside`, the kind drawn beside the map.
rc_kinds_html <- function(kinds, declared, current, why, compare, beside) {
  checkmate::assert_data_frame(kinds)
  checkmate::assert_character(declared, any.missing = FALSE)
  checkmate::assert_string(current)
  checkmate::assert_character(why, names = "unique")
  checkmate::assert_flag(compare)
  checkmate::assert_string(beside, null.ok = TRUE)
  chip <- function(i) {
    id <- kinds$id[[i]]
    off <- !id %in% declared
    reason <- if (off) {
      if (id %in% names(why)) why[[id]] else "This recipe is not written for it."
    }
    tags$button(
      type = "button",
      class = "rc-tab rc-kind",
      `data-kind` = id,
      `aria-pressed` = if (identical(id, current)) "true" else "false",
      `aria-disabled` = if (off) "true",
      title = reason,
      kinds$label[[i]],
      if (off) tags$span(class = "rc-sr", paste0(": not offered. ", reason))
    )
  }
  others <- setdiff(declared, current)
  tags$div(
    class = "rc-kinds",
    role = "group",
    `aria-label` = "Kind of map",
    tags$span(class = "rc-kinds-label", "Draw it as"),
    lapply(seq_len(nrow(kinds)), chip),
    if (compare && length(others) > 0L) {
      tags$span(
        class = "rc-beside-group",
        role = "group",
        `aria-label` = "Beside it",
        tags$span(class = "rc-kinds-label", "beside it"),
        lapply(others, function(id) {
          tags$button(
            type = "button",
            class = "rc-tab rc-beside",
            `data-beside` = id,
            `aria-pressed` = if (identical(id, beside)) "true" else "false",
            kinds$label[[match(id, kinds$id)]]
          )
        })
      )
    }
  )
}

# The Look buttons at the top of the Theme panel: a button.rc-look[data-look] for each look of recipe_looks, pressed for
# `current` (NA when the recipe has a theme of its own, which no button stands for).
rc_looks_html <- function(looks, current) {
  checkmate::assert_list(looks, names = "unique")
  checkmate::assert_string(current, na.ok = TRUE)
  tags$span(
    class = "rc-looks",
    role = "group",
    `aria-label` = "Look of the map",
    tags$span(class = "rc-kinds-label", "Look"),
    lapply(names(looks), function(id) {
      tags$button(
        type = "button",
        class = "rc-tab rc-look",
        `data-look` = id,
        `aria-pressed` = if (identical(id, current)) "true" else "false",
        looks[[id]]$label
      )
    })
  )
}

# The Compare button of the map's head, pressed while a second kind is drawn beside the map; none for a recipe written
# for one kind alone.
rc_compare_html <- function(declared, compare) {
  checkmate::assert_character(declared, any.missing = FALSE)
  checkmate::assert_flag(compare)
  if (length(declared) < 2L) {
    return(NULL)
  }
  tags$button(
    type = "button",
    class = "rc-btn rc-compare",
    `data-compare` = "toggle",
    `aria-pressed` = if (compare) "true" else "false",
    "Compare two"
  )
}

# One colour of the Theme panel: a colour picker and a box for a hex code or a colour name, both naming the part they
# set (data-part), and a button that takes the part out. `value` is the colour the theme holds, NULL for the page's.
rc_theme_colour <- function(part, label, value) {
  checkmate::assert_string(part, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  checkmate::assert_string(value, null.ok = TRUE)
  id <- paste0("rc-th-", gsub("[^a-z0-9]", "-", part))
  tags$div(
    class = "rc-th-row",
    tags$label(`for` = paste0(id, "-hex"), label),
    tags$input(
      type = "color",
      class = "rc-th-pick",
      `data-part` = part,
      value = value %||% "#888888",
      `aria-label` = paste(label, "colour picker"),
      `data-unset` = if (is.null(value)) "true"
    ),
    tags$input(
      type = "text",
      id = paste0(id, "-hex"),
      class = "rc-th-hex",
      `data-part` = part,
      value = value %||% "",
      placeholder = "the page's",
      spellcheck = "false",
      autocomplete = "off"
    ),
    tags$button(
      type = "button",
      class = "rc-th-clear",
      `data-part` = part,
      `aria-label` = paste("Take out", label),
      disabled = if (is.null(value)) NA,
      "\u00d7"
    )
  )
}

# One choice of the Theme panel (a font or the mode): a <select> that names the part it sets, with the theme's own
# value offered too when the list lacks it.
rc_theme_choice <- function(part, label, choices, value) {
  checkmate::assert_string(part, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  checkmate::assert_character(choices, names = "named")
  checkmate::assert_string(value, null.ok = TRUE)
  if (!is.null(value) && !value %in% choices) {
    choices <- c(choices, stats::setNames(value, value))
  }
  chosen <- value %||% choices[[1L]]
  id <- paste0("rc-th-", gsub("_", "-", part, fixed = TRUE))
  tags$div(
    class = "rc-th-row",
    tags$label(`for` = id, label),
    tags$select(
      id = id,
      class = "rc-th-select",
      `data-part` = part,
      lapply(seq_along(choices), function(i) {
        tags$option(value = choices[[i]], selected = if (identical(choices[[i]], chosen)) NA, names(choices)[[i]])
      })
    )
  )
}

# The Theme panel as HTML, for `theme` (a map_theme() or NULL) and the panel's drawing number `drawing`, which every
# change it sends carries: the looks to start from, the colours, the fonts, the radius, the mode, and the roles in
# folded groups. A change is sent to the server one part at a time (rc_theme); the panel is drawn again only by a look,
# another recipe or a reset, never by its own change.
rc_theme_panel_html <- function(theme, drawing, looks, current) {
  checkmate::assert_class(theme, "stagemap_theme", null.ok = TRUE)
  checkmate::assert_count(drawing, positive = TRUE)
  checkmate::assert_list(looks, names = "unique")
  checkmate::assert_string(current, na.ok = TRUE)
  roles <- theme$roles %||% list()
  groups <- recipes$recipe_theme_roles()
  tags$div(
    class = "rc-th",
    `data-drawing` = drawing,
    rc_looks_html(looks, current),
    tags$h4("Colours"),
    lapply(recipes$recipe_theme_colours, function(part) rc_theme_colour(part, part, theme[[part]])),
    tags$h4("Fonts and corners"),
    lapply(recipes$recipe_theme_font_parts, function(part) {
      rc_theme_choice(part, part, recipes$recipe_theme_fonts, theme[[part]])
    }),
    tags$div(
      class = "rc-th-row",
      tags$label(`for` = "rc-th-radius", "radius"),
      tags$input(
        type = "number",
        id = "rc-th-radius",
        class = "rc-th-number",
        `data-part` = "radius",
        min = 0,
        max = 48,
        step = 1,
        value = theme$radius %||% "",
        placeholder = "the page's"
      )
    ),
    rc_theme_choice("mode", "mode", recipes$recipe_theme_modes, theme$mode),
    tags$h4("Roles"),
    tags$p(class = "rc-th-help", "Single colours by name, drawn as written."),
    lapply(names(groups), function(group) {
      set <- intersect(groups[[group]], names(roles))
      tags$details(
        class = "rc-th-group",
        open = if (length(set) > 0L) NA,
        tags$summary(group, if (length(set) > 0L) tags$span(class = "rc-count", length(set))),
        lapply(seq_along(groups[[group]]), function(i) {
          role <- groups[[group]][[i]]
          label <- if (is.null(names(groups[[group]]))) role else names(groups[[group]])[[i]]
          rc_theme_colour(paste0("roles.", role), label, roles[[role]])
        })
      )
    })
  )
}

# The ids of the cards on the map that a hovered cell stands for. `token` is "<refers>:<id>" (the cell's data-id): a
# card is itself, a stage or a lane is every card in it, and anything else lights nothing.
rc_hover_cards <- function(token, tables) {
  checkmate::assert_list(tables)
  # `token` is what the page sent: anything but one "<table>:<id>" string lights nothing.
  if (!checkmate::test_string(token) || !grepl(":", token, fixed = TRUE)) {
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
    text = textInput(id, row$name, value = if (checkmate::test_string(value, na.ok = TRUE)) value else ""),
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
        selected = if (checkmate::test_string(value, na.ok = TRUE) && value %in% choices) value else "",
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
    text = if (checkmate::test_string(answer)) {
      list(ok = TRUE, value = if (nzchar(trimws(answer))) answer else NULL)
    } else {
      bad
    },
    choice = if (identical(answer, "") && rc_nullable(row$name)) {
      list(ok = TRUE, value = NULL)
    } else if (checkmate::test_string(answer) && answer %in% row$choices[[1L]]) {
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
  if (!checkmate::test_string(token) || !grepl(":", token, fixed = TRUE)) {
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
  # A theme starts as map_theme() with nothing set, which the code writes; its controls then set each part.
  value <- if (identical(row$kind, "theme")) stagemap::map_theme() else rc_parse_value(row$value)
  list(parts = recipes$recipe_set_arg(parts, split$arg, value, fn, keep_default = TRUE), key = token)
}

# The chip `token` ("<call>:<arg>") of the call list `from` as the same chip in `to`, found by the call's function: two
# chains number their calls apart. NULL when `to` has no such call.
rc_token_in <- function(token, from, to) {
  checkmate::assert_data_frame(from)
  checkmate::assert_data_frame(to)
  if (!checkmate::test_string(token) || !grepl(":", token, fixed = TRUE)) {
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
  if (!checkmate::test_string(name) || !name %in% names(optional)) {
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
  if (!checkmate::test_string(fn)) {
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
  # The app knows the map's call as stage_map(); it is written with the function of the kind on show.
  if (identical(view$fn, "stage_map")) {
    view$shown <- recipes$recipe_map_fn(parts)
  }
  shown <- view$shown %||% view$fn
  heading <- function(text) tags$h3(class = "rc-inspector-title", tags$code(text))
  line <- function(text, class = "rc-inspector-line") tags$p(class = class, text)
  if (identical(view$type, "none")) {
    return(line("Click an argument, a table or a call name in the code to open it here."))
  }
  if (identical(view$type, "card")) {
    return(rc_card_ui(view$id, parts, drawing))
  }
  if (identical(view$type, "call")) {
    return(tagList(
      heading(paste0(shown, "()")),
      line(view$about),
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
      line(sprintf("The app leaves these arguments of %s() as the recipe sets them.", shown)),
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
  value <- rc_parse_value(row$value)
  tagList(
    heading(view$name),
    line(sprintf("An argument of %s().", shown)),
    if (nzchar(row$help)) line(row$help),
    if (identical(row$kind, "theme")) {
      tags$button(type = "button", class = "rc-btn", `data-open-theme` = "true", "Open the Theme panel")
    } else if (identical(row$kind, "kept")) {
      line(if (is.na(row$why)) "Kept as written." else row$why)
    } else {
      tagList(
        rc_control(row, value, drawing),
        if (identical(row$kind, "count")) {
          uiOutput("count_note", role = "status", `aria-live` = "polite")
        },
      )
    },
    if (view$name %in% names(rc_effects)) line(paste("On the map:", rc_effects[[view$name]]), "rc-inspector-effect")
  )
}

# --- Events, checks and traces ----------------------------------------------------------------------------------------

# Entries the Events tab keeps, and cards a check or a trace lists before it counts the rest.
rc_max_events <- 50L
rc_max_results <- 100L

# A call on the map's proxy as the app would write it, such as `sm_proxy("map") |> sm_select("a")`.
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
  sprintf('sm_proxy("map") |> %s(%s)', fn, paste(written, collapse = ", "))
}

# One entry of the Events tab: the input an app would receive, its value as text, and the proxy call that drives the
# map to the same state (NULL when no verb does).
rc_event <- function(input, value, drive = NULL) {
  checkmate::assert_string(input, min.chars = 1L)
  checkmate::assert_string(value)
  checkmate::assert_string(drive, null.ok = TRUE)
  list(input = input, value = value, drive = drive)
}

# The entry for a pick (`input$map_pick`); NULL for a value that is no pick.
rc_pick_event <- function(pick) {
  # `pick` is what the page sent.
  if (!is.list(pick) || !checkmate::test_string(pick$kind, na.ok = TRUE)) {
    return(NULL)
  }
  ids <- as.character(unlist(pick$ids))
  stage <- as.character(unlist(pick$stage))
  links <- as.character(unlist(pick$links))
  items <- as.character(unlist(pick$items))
  value <- paste0(
    "kind = ",
    recipes$recipe_text(pick$kind),
    if (length(ids) > 0L) paste0(", ids = ", recipes$recipe_text(ids)),
    if (length(stage) > 0L) paste0(", stage = ", recipes$recipe_text(stage)),
    if (length(links) > 0L) paste0(", links = ", recipes$recipe_text(links)),
    if (length(items) > 0L) paste0(", items = ", recipes$recipe_text(items)),
    if (!is.null(pick$by)) paste0(", by = ", recipes$recipe_text(as.character(pick$by)))
  )
  # The call that picks the same, from the pick's own record; a pick that let go of everything picks nothing.
  let_go <- isTRUE(pick$cleared) ||
    identical(pick$kind, "all") ||
    length(ids) + length(stage) + length(links) + length(items) == 0L
  drive <- if (let_go) {
    rc_proxy_call("sm_select", list(NULL))
  } else if (pick$kind %in% c("card", "stage", "link", "bundle", "item")) {
    # The cards of a link pick are not part of the call: a link is picked alone.
    record <- list(
      kind = pick$kind,
      ids = if (!pick$kind %in% c("link", "stage")) ids,
      stage = stage,
      links = if (identical(pick$kind, "link")) links,
      items = if (identical(pick$kind, "item")) items
    )
    rc_proxy_call("sm_select", recipes$recipe_pick_args(Filter(length, record)))
  }
  rc_event("input$map_pick", value, drive)
}

# The parts of the map's state the Events tab follows: the focus, the folds, full screen, the moment and variant on
# show, and the cards hidden and disabled. The lit and picked cards are left out: the app lights cards itself, and a
# pick has its own input.
rc_followed_state <- function(state) {
  checkmate::assert_list(state, null.ok = TRUE)
  list(
    focus = lapply(as.list(state$focus), function(x) as.character(unlist(x))),
    folded = lapply(as.list(state$folded), function(x) as.character(unlist(x))),
    full_screen = isTRUE(state$full_screen),
    paused = isTRUE(state$paused),
    moment = as.character(unlist(state$moment)),
    variant = as.character(unlist(state$variant)),
    hidden = as.character(unlist(state$hidden)),
    disabled = as.character(unlist(state$disabled))
  )
}

# A followed state with nothing focused on and nothing folded; full screen stays.
rc_cleared_state <- function(state) {
  checkmate::assert_list(state)
  state$focus <- lapply(state$focus, function(x) character())
  state$folded <- lapply(state$folded, function(x) character())
  state
}

# The followed state a map of `parts` is drawn with: its stages and lanes folded and its cards hidden or disabled by
# the data, its own variant, nothing focused on and no moment.
rc_start_state <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  tables <- recipes$recipe_read(parts)$tables
  grid <- identical(parts$args$layout %||% "grid", "grid")
  variants <- as.character(tables$variants$id)
  list(
    focus = list(),
    folded = list(
      stages = if (grid) recipes$recipe_flagged(tables$stages, "folded") else character(),
      lanes = if (grid) recipes$recipe_flagged(tables$lanes, "folded") else character()
    ),
    full_screen = FALSE,
    paused = FALSE,
    moment = character(),
    variant = as.character(parts$args$variant %||% utils::head(variants, 1L)),
    hidden = recipes$recipe_flagged(tables$cards, "hidden"),
    disabled = recipes$recipe_flagged(tables$cards, "disabled")
  )
}

# TRUE when the followed field `name` holds in `state` what it holds in `start`. Ids are compared as sets; of a focus
# only its kinds, statuses and values count.
rc_at_start <- function(name, state, start) {
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_list(state)
  checkmate::assert_list(start)
  parts <- switch(name, focus = c("kinds", "statuses", "values"), folded = c("stages", "lanes"), NULL)
  if (is.null(parts)) {
    return(setequal(state[[name]], start[[name]]))
  }
  all(vapply(parts, function(part) setequal(state[[name]][[part]], start[[name]][[part]]), logical(1)))
}

# Why each card can be disabled, by card id: the data's own `reason`, then the reason the Disable verb of `verbs` gives.
rc_reasons <- function(parts, verbs) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_list(verbs)
  cards <- recipes$recipe_read(parts)$tables$cards
  why <- if (is.null(cards$reason)) {
    character()
  } else {
    stats::setNames(as.character(cards$reason), as.character(cards$id))
  }
  for (verb in Filter(function(verb) identical(verb$fn, "sm_disable"), verbs)) {
    why[[as.character(verb$args[[1L]])]] <- verb$args$reason
  }
  why[!is.na(why)]
}

# The entries for what changed from `old` to `new`, both as rc_followed_state() gives them. `start`, given while a map
# just drawn has not yet been acted on, is what it is drawn with (rc_start_state()): a field that only comes to that is
# no change. `reasons` (rc_reasons()) says why each card is disabled.
rc_state_events <- function(old, new, start = NULL, reasons = character()) {
  checkmate::assert_list(old)
  checkmate::assert_list(new)
  checkmate::assert_list(start, null.ok = TRUE)
  checkmate::assert_character(reasons)
  news <- function(name) {
    !identical(old[[name]], new[[name]]) && (is.null(start) || !rc_at_start(name, new, start))
  }
  out <- list()
  if (news("focus")) {
    set <- Filter(length, new$focus)
    value <- if (length(set) == 0L) "nothing focused on" else sub("^list\\((.*)\\)$", "\\1", recipes$recipe_text(set))
    out <- c(out, list(rc_event("input$map_state$focus", value, rc_proxy_call("sm_focus", set))))
  }
  if (news("folded")) {
    set <- Filter(length, new$folded)
    value <- if (length(set) == 0L) "nothing folded" else sub("^list\\((.*)\\)$", "\\1", recipes$recipe_text(set))
    changed <- function(from, to) {
      Filter(length, list(stages = setdiff(to$stages, from$stages), lanes = setdiff(to$lanes, from$lanes)))
    }
    folded <- changed(old$folded, new$folded)
    opened <- changed(new$folded, old$folded)
    drive <- c(
      if (length(folded) > 0L) rc_proxy_call("sm_fold", folded),
      if (length(opened) > 0L) rc_proxy_call("sm_unfold", opened)
    )
    out <- c(
      out,
      list(rc_event("input$map_state$folded", value, if (length(drive) > 0L) paste(drive, collapse = "\n")))
    )
  }
  # No verb opens full screen or pauses the dots.
  for (name in c("full_screen", "paused")) {
    if (news(name)) {
      out <- c(out, list(rc_event(paste0("input$map_state$", name), recipes$recipe_text(isTRUE(new[[name]])))))
    }
  }
  for (name in c("moment", "variant")) {
    if (news(name)) {
      id <- new[[name]]
      value <- if (length(id) == 0L) "none" else recipes$recipe_text(id)
      # sm_moment(NULL) goes back to the start; a map always shows a variant.
      drive <- if (length(id) == 1L) {
        rc_proxy_call(paste0("sm_", name), list(id))
      } else if (identical(name, "moment")) {
        rc_proxy_call("sm_moment", list(NULL))
      }
      out <- c(out, list(rc_event(paste0("input$map_state$", name), value, drive)))
    }
  }
  # A moment hides and shows cards of its own, so what changes with it is not a verb's doing: its own entry says it.
  moved <- !identical(old$moment, new$moment)
  if (news("hidden") && !moved) {
    added <- setdiff(new$hidden, old$hidden)
    gone <- setdiff(old$hidden, new$hidden)
    drive <- c(
      if (length(added) > 0L) rc_proxy_call("sm_hide", list(added)),
      if (length(gone) > 0L) rc_proxy_call("sm_show", list(gone))
    )
    value <- if (length(new$hidden) == 0L) "none" else recipes$recipe_text(new$hidden)
    out <- c(out, list(rc_event("input$map_state$hidden", value, paste(drive, collapse = "\n"))))
  }
  if (news("disabled")) {
    added <- setdiff(new$disabled, old$disabled)
    gone <- setdiff(old$disabled, new$disabled)
    # One call for each reason; a card whose reason the app does not know gets no call, since sm_disable() needs one.
    known <- added[added %in% names(reasons)]
    drive <- c(
      vapply(
        split(known, unname(reasons[known])),
        function(ids) rc_proxy_call("sm_disable", list(ids, reason = unname(reasons[[ids[[1L]]]]))),
        character(1)
      ),
      if (length(gone) > 0L) rc_proxy_call("sm_enable", list(gone))
    )
    value <- if (length(new$disabled) == 0L) "none" else recipes$recipe_text(new$disabled)
    drive <- if (length(drive) > 0L) paste(drive, collapse = "\n")
    out <- c(out, list(rc_event("input$map_state$disabled", value, drive)))
  }
  out
}

# The tip above the map: stage names are buttons only where the map picks a stage (recipe_stages_open()).
rc_map_tip <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  if (recipes$recipe_stages_open(parts)) "Click a card or a stage name." else "Click a card."
}

# The two inputs that follow the reader without a pick, as the map reports them now: the selected cards and the card
# under the pointer. They are shown as they stand, not listed, since a pointer changes one all the time.
rc_reports_html <- function(selected, hovered) {
  checkmate::assert_character(selected, any.missing = FALSE)
  checkmate::assert_character(hovered, any.missing = FALSE)
  line <- function(input, value) {
    tags$div(tags$code(input), " ", tags$code(class = "rc-value", recipes$recipe_text(value)))
  }
  tags$div(class = "rc-reports", line("input$map_selected", selected), line("input$map_hovered", hovered))
}

# The Events tab as HTML, the newest entry first.
rc_events_html <- function(events) {
  checkmate::assert_list(events)
  if (length(events) == 0L) {
    return(tags$p(
      class = "rc-empty",
      "Click a card or a stage name, focus or fold: what the app receives shows here."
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

# The Shiny verbs the Verbs tab offers for the recipe `parts`, each `list(id, label, fn, args)`: the call
# `sm_proxy("map") |> <fn>(<args>)` it sends to the map, with the recipe's own cards, stages, lanes, links, moments and
# variants. A verb that has nothing to act on (no moments, one variant, a layout that does not fold or draws no links)
# is left out.
rc_verbs <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  tables <- recipes$recipe_read(parts)$tables
  # What a verb acts on is in the picture when the map opens, so that what it does can be seen.
  drawn <- recipes$recipe_drawn(parts)
  ids <- drawn$cards
  first <- ids[[1L]]
  last <- ids[[length(ids)]]
  verb <- function(id, label, fn, args) list(id = id, label = label, fn = fn, args = args)
  status <- as.character(tables$cards$status)
  status <- status[!is.na(status)]
  stages <- drawn$stages
  layout <- parts$args$layout %||% "grid"
  folds <- identical(layout, "grid") && length(stages) > 0L
  lanes <- drawn$lanes
  # The dates layout draws no links. A link is named as the map names it: its own id, else its row number.
  linked <- !identical(layout, "dates") && length(drawn$links) > 0L
  row <- if (linked) drawn$links[[1L]]
  # With the arrows of the cards' `after` column, which the map draws as links.
  links <- recipes$recipe_links(parts)
  link <- if (linked) recipes$recipe_link_id(links, row)
  ends <- if (linked) c(as.character(links$from[[row]]), as.character(links$to[[row]]))
  kind <- if (linked) {
    utils::head(as.character(links$kind[drawn$links][!is.na(links$kind[drawn$links])]), 1L)
  }
  column <- parts$args$focus_column
  held <- if (!is.null(column)) tables$cards[[column]][as.character(tables$cards$id) %in% ids]
  word <- utils::head(as.character(held[!is.na(held)]), 1L)
  moments <- as.character(tables$moments$id)
  variants <- as.character(tables$variants$id)
  Filter(
    Negate(is.null),
    list(
      verb("highlight", "Light two cards", "sm_highlight", list(utils::head(ids, 2L))),
      verb("select", "Select a card", "sm_select", list(first)),
      if (recipes$recipe_stages_open(parts) && length(stages) > 0L) {
        verb("stage", "Select a stage", "sm_select", list(stage = stages[[1L]]))
      },
      if (linked) verb("link", "Select a link", "sm_select", list(link = link)),
      if (linked) verb("light_link", "Light a link", "sm_highlight", list(ends, links = link)),
      verb("hide", "Hide a card", "sm_hide", list(last)),
      verb("show", "Show it again", "sm_show", list(last)),
      verb("disable", "Disable a card", "sm_disable", list(first, reason = "Waits for a signature")),
      verb("enable", "Enable it again", "sm_enable", list(first)),
      if (length(status) > 0L) verb("focus", "Focus on a status", "sm_focus", list(statuses = status[[1L]])),
      if (length(kind) > 0L) verb("kind", "Focus on a kind of link", "sm_focus", list(kinds = kind)),
      if (length(word) > 0L) verb("value", paste("Focus on", word), "sm_focus", list(values = word)),
      if (length(status) > 0L || length(kind) > 0L || length(word) > 0L) {
        verb("unfocus", "Focus on all", "sm_focus", list())
      },
      if (folds) verb("fold", "Fold a stage", "sm_fold", list(stages = stages[[1L]])),
      if (folds && length(lanes) > 0L) verb("fold_lane", "Fold a lane", "sm_fold", list(lanes = lanes[[1L]])),
      if (folds) verb("unfold", "Unfold everything", "sm_unfold", list(stages = TRUE, lanes = TRUE)),
      if (length(moments) > 0L) verb("moment", "Show the last moment", "sm_moment", list(moments[[length(moments)]])),
      if (length(variants) > 1L) {
        # A variant other than the one the map starts on, so the map changes.
        shown <- parts$args$variant %||% variants[[1L]]
        verb("variant", "Show another variant", "sm_variant", list(setdiff(variants, shown)[[1L]]))
      }
    )
  )
}

# The Verbs tab as HTML: a button.rc-verb[data-verb] for each verb of `verbs` (rc_verbs()) with the call it sends,
# then the call last sent, `ran`, if any.
rc_verbs_html <- function(verbs, ran = NULL) {
  checkmate::assert_list(verbs)
  checkmate::assert_string(ran, null.ok = TRUE)
  tagList(
    tags$p(
      class = "rc-empty",
      "Each button sends a verb to the map, as a Shiny server would. The Events tab shows what the map then reports."
    ),
    tags$ul(
      class = "rc-verb-list",
      role = "list",
      lapply(verbs, function(verb) {
        tags$li(
          tags$button(type = "button", class = "rc-tab rc-verb", `data-verb` = verb$id, verb$label),
          tags$code(class = "rc-call", rc_proxy_call(verb$fn, verb$args))
        )
      })
    ),
    if (!is.null(ran)) tags$p(class = "rc-verb-ran", role = "status", "Sent: ", tags$code(ran))
  )
}

# The title of each kind of gap sm_check() finds.
rc_gap_titles <- c(
  unlinked = "Gaps: cards with no link",
  dead_end = "Gaps: links arrive but none leave",
  loop = "Gaps: cards on a loop",
  done_before_input = "Gaps: done while an input is not"
)

# One section of the Checks tab: a title, the R call that gave it and its cards. A later check adds a section.
rc_section <- function(title, call = NULL, cards = NULL, note = NULL, code = NULL) {
  checkmate::assert_string(title, min.chars = 1L)
  checkmate::assert_string(call, null.ok = TRUE)
  checkmate::assert_data_frame(cards, null.ok = TRUE)
  checkmate::assert_string(note, null.ok = TRUE)
  checkmate::assert_character(code, any.missing = FALSE, null.ok = TRUE)
  list(title = title, call = call, cards = cards, note = note, code = code)
}

# The question before the edits of a recipe are dropped, when `asked`; else NULL.
rc_confirm_ui <- function(asked) {
  checkmate::assert_flag(asked)
  if (!asked) {
    return(NULL)
  }
  question <- "Reset this recipe?"
  div(
    class = "rc-confirm rc-note",
    role = "group",
    `aria-label` = question,
    `data-asked` = "reset",
    tags$p(tags$strong(question), " Your changes to this recipe will be lost."),
    div(class = "rc-confirm-buttons", rc_action("rc_yes", "Yes, reset"), rc_action("rc_no", "Keep my changes"))
  )
}

# What the Check button finds in the recipe `parts`: a first section that says what was checked, the map's counts
# (summary()), the gaps sm_check() finds, the cards with no link, and for each stage the cards with no link to the next
# one; then, on a map with variants, the cards the second adds to the first (sm_compare()), and the shortest path from
# the first card to the last (sm_path()) when there is one. A map with one stage has no next one, and a map with no
# links has nothing to check: each says so in one section. A list of sections.
rc_check_sections <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  tryCatch(
    {
      map <- recipes$recipe_build(parts)
      tables <- stagemap::sm_tables(map)
      # The drawn links: the arrows of the cards' `after` column are not rows of sm_tables(map)$links.
      if (is.null(recipes$recipe_links(parts))) {
        return(list(rc_section("Nothing to check", note = "The map has no links, so there is nothing to check.")))
      }
      stages <- as.character(tables$stages$id)
      labels <- as.character(tables$stages$label)
      checked <- paste(
        "The map's counts, the gaps sm_check() looks for, and cards with no link at all",
        if (length(stages) > 1L) {
          "and each stage's cards with no link to the next stage."
        } else {
          "(the map has one stage, so there is no next stage to look for)."
        }
      )
      counts <- rc_section(
        "The map in numbers",
        "summary(map)",
        note = paste(trimws(format(summary(map))[-1L]), collapse = "; ")
      )
      gaps <- suppressMessages(stagemap::sm_check(map))
      found_gaps <- lapply(unique(gaps$check), function(check) {
        rows <- gaps[gaps$check == check, , drop = FALSE]
        rc_section(
          rc_gap_titles[[check]] %||% check,
          sprintf("sm_check(map, checks = %s)", recipes$recipe_text(check)),
          rc_result_cards(tables$cards, as.character(rows$id))
        )
      })
      if (length(found_gaps) == 0L) {
        found_gaps <- list(rc_section("sm_check() finds no gap", "sm_check(map)", note = "No gap of any kind."))
      }
      orphans <- rc_section(
        "Cards with no link",
        "sm_unlinked(map)",
        rc_result_cards(tables$cards, stagemap::sm_unlinked(map)$id)
      )
      missing <- lapply(seq_len(max(length(stages) - 1L, 0L)), function(i) {
        found <- stagemap::sm_unlinked(map, stages = stages[[i]], linked_to = stages[[i + 1L]])
        rc_section(
          sprintf("%s: cards with no link to %s", labels[[i]], labels[[i + 1L]]),
          sprintf(
            "sm_unlinked(map, stages = %s, linked_to = %s)",
            recipes$recipe_text(stages[[i]]),
            recipes$recipe_text(stages[[i + 1L]])
          ),
          rc_result_cards(tables$cards, found$id)
        )
      })
      c(
        list(rc_section("What was checked", note = checked), counts),
        found_gaps,
        list(orphans),
        missing,
        rc_kind_sections(map, tables),
        rc_compare_sections(map, tables, parts$args$variant),
        rc_path_sections(map, tables),
        rc_read_back_sections(map, tables)
      )
    },
    error = function(error) {
      list(rc_section("The map cannot be checked", note = cli::ansi_strip(conditionMessage(error))))
    }
  )
}

# The cards with no link of the first kind the links name, as sm_unlinked() gives them with `kinds`; none when no link
# has a kind the kinds table names. `tables` is sm_tables(map).
rc_kind_sections <- function(map, tables) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(tables, names = "unique")
  kind <- utils::head(as.character(tables$links$kind[!is.na(tables$links$kind)]), 1L)
  if (length(kind) == 0L) {
    return(list())
  }
  label <- as.character(tables$kinds$label)[match(kind, as.character(tables$kinds$id))]
  list(rc_section(
    sprintf('Cards with no link of the kind "%s"', if (length(label) == 1L && !is.na(label)) label else kind),
    sprintf("sm_unlinked(map, kinds = %s)", recipes$recipe_text(kind)),
    rc_result_cards(tables$cards, stagemap::sm_unlinked(map, kinds = kind)$id)
  ))
}

# The map read back: what sm_tables() holds and the call sm_code() writes from the widget alone.
rc_read_back_sections <- function(map, tables) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(tables, names = "unique")
  held <- Filter(is.data.frame, tables)
  rows <- vapply(held, nrow, integer(1))
  list(
    rc_section(
      "The tables, read back from the map",
      "sm_tables(map)",
      note = paste(sprintf("%s: %d row%s", names(held), rows, ifelse(rows == 1L, "", "s")), collapse = "; ")
    ),
    rc_section(
      "The call, written again from the map",
      "sm_code(map)",
      code = as.character(stagemap::sm_code(map))
    )
  )
}

# The cards the second variant of `map` adds to the first and those it takes away, as sm_compare() gives them; none
# for a map with fewer than two variants. `tables` is sm_tables(map).
rc_compare_sections <- function(map, tables, opens = NULL) {
  checkmate::assert_string(opens, null.ok = TRUE)
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(tables, names = "unique")
  variants <- tables$variants
  if (!is.data.frame(variants) || nrow(variants) < 2L) {
    return(list())
  }
  ids <- as.character(variants$id[1:2])
  labels <- as.character(variants$label[1:2])
  compared <- stagemap::sm_compare(map, ids[[1L]], ids[[2L]])
  call <- sprintf("sm_compare(map, %s, %s)", recipes$recipe_text(ids[[1L]]), recipes$recipe_text(ids[[2L]]))
  cards <- compared$cards
  # The checks above look at the variant the map opens on; this one looks at another.
  all_ids <- as.character(variants$id)
  other <- setdiff(all_ids, opens %||% all_ids[[1L]])[[1L]]
  gaps <- suppressMessages(stagemap::sm_check(map, variant = other))
  in_other <- rc_section(
    sprintf("sm_check() in %s", as.character(variants$label)[match(other, all_ids)]),
    sprintf("sm_check(map, variant = %s)", recipes$recipe_text(other)),
    rc_result_cards(tables$cards, unique(as.character(gaps$id)))
  )
  changes <- lapply(c("added", "removed"), function(change) {
    rc_section(
      sprintf("Cards %s %s %s", labels[[2L]], if (change == "added") "adds to" else "takes from", labels[[1L]]),
      call,
      rc_result_cards(tables$cards, as.character(cards$id[cards$change == change]))
    )
  })
  c(changes, list(in_other))
}

# The shortest path, by links, from the first card of `tables$cards` to the last, as sm_path() gives it; none when the
# two are not joined. `tables` is sm_tables(map).
rc_path_sections <- function(map, tables) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(tables, names = "unique")
  ids <- as.character(tables$cards$id)
  if (length(ids) < 2L) {
    return(list())
  }
  from <- ids[[1L]]
  to <- ids[[length(ids)]]
  path <- stagemap::sm_path(map, from, to)
  if (nrow(path) == 0L) {
    return(list())
  }
  list(rc_section(
    sprintf(
      "The shortest path from %s to %s",
      rc_result_cards(tables$cards, from)$label,
      rc_result_cards(tables$cards, to)$label
    ),
    sprintf("sm_path(map, %s, %s)", recipes$recipe_text(from), recipes$recipe_text(to)),
    rc_result_cards(tables$cards, as.character(path$id))
  ))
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
      cards <- stagemap::sm_tables(map)$cards
      traced <- stagemap::sm_trace(map, id, direction = direction)
      found <- rc_result_cards(cards, traced$id[traced$id != id])
      label <- rc_result_cards(cards, id)$label
      section <- rc_section(
        sprintf("%s of %s", if (direction == "upstream") "Upstream" else "Downstream", label),
        sprintf("sm_trace(map, %s, direction = %s)", recipes$recipe_text(id), recipes$recipe_text(direction)),
        found,
        if (nrow(found) == 0L) "No card is linked that way."
      )
      near <- stagemap::sm_trace(map, id, direction = "both", max_distance = 1)
      nearby <- rc_section(
        sprintf("One link from %s, either way", label),
        sprintf('sm_trace(map, %s, direction = "both", max_distance = 1)', recipes$recipe_text(id)),
        rc_result_cards(cards, near$id[near$id != id])
      )
      list(sections = list(section, nearby), ids = as.character(traced$id))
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
        if (!is.null(section$code)) {
          tags$pre(
            class = "rc-result-code",
            role = "region",
            tabindex = "0",
            `aria-label` = paste("What", section$call, "writes"),
            tags$code(paste(section$code, collapse = "\n"), .noWS = "outside"),
            .noWS = "inside"
          )
        } else if (!is.null(section$note)) {
          tags$p(class = "rc-empty", section$note)
        } else if (found == 0L && !is.null(section$cards)) {
          tags$p(class = "rc-empty", "None.")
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
  read <- recipes$recipe_read(parts)$tables
  cards <- read$cards
  card <- cards[match(id, as.character(cards$id)), , drop = FALSE]
  named <- function(column, table) {
    value <- as.character(card[[column]])
    if (length(value) == 0L || is.na(value)) {
      return(NULL)
    }
    rows <- read[[table]]
    label <- as.character(rows$label)[match(value, as.character(rows$id))]
    if (length(label) == 1L && !is.na(label)) label else value
  }
  facts <- list(
    Stage = named("stage", "stages"),
    Lane = named("lane", "lanes"),
    Status = if (!is.null(card$status) && !is.na(card$status)) as.character(card$status),
    Detail = if (!is.null(card$subtitle) && !is.na(card$subtitle)) as.character(card$subtitle)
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

# A small button the server hears, as it hears a Shiny action button, drawn like the panels' other buttons.
rc_action <- function(id, label) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  tags$button(id = id, type = "button", class = "rc-btn action-button", label)
}

# A copy button of the bar; recipes.js copies the text of the element `source` names when it is pressed.
rc_copy_button <- function(id, label, source) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(label, min.chars = 1L)
  checkmate::assert_string(source, min.chars = 1L)
  tags$button(id = id, type = "button", class = "rc-btn rc-copy", `data-copy` = source, label)
}

# The hidden element a copy button reads: the server writes the text into it.
rc_copy_source <- function(id) {
  checkmate::assert_string(id, min.chars = 1L)
  textOutput(id, container = function(...) tags$pre(hidden = NA, class = "rc-copytext", ...))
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
    div(
      class = "rc-actions",
      tags$span(class = "rc-status", role = "status", `aria-live` = "polite"),
      rc_copy_button("rc-copy", "Copy code", "rc-copy-text"),
      rc_copy_button("rc-copy-module", "Copy Shiny module", "rc-module-text")
    ),
    div(
      class = "rc-theme",
      role = "group",
      `aria-label` = "Colour theme",
      tags$button(type = "button", class = "rc-tab", `data-scheme` = "system", `aria-pressed` = "true", "System"),
      tags$button(type = "button", class = "rc-tab", `data-scheme` = "light", `aria-pressed` = "false", "Light"),
      tags$button(type = "button", class = "rc-tab", `data-scheme` = "dark", `aria-pressed` = "false", "Dark")
    )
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
        rc_action("rc_reset", "Reset this recipe"),
        rc_button(
          "rc-side-fold",
          "Collapse",
          `aria-label` = "Collapse the code panel",
          `aria-expanded` = "true",
          `aria-controls` = "rc-side"
        )
      ),
      uiOutput("rc_confirm", role = "status"),
      tags$section(
        id = "rc-sec-code",
        class = "rc-sec",
        rc_section_head("code", "Code", "rc-code"),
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
          uiOutput("compare", inline = TRUE),
          rc_button(
            "rc-theme-btn",
            "Theme",
            `aria-expanded` = "false",
            `aria-controls` = "rc-theme-panel"
          ),
          rc_button("rc-full", "Full screen", `aria-pressed` = "false"),
          rc_button("rc-clear", "Clear highlight"),
          rc_button("rc-check", "Check")
        ),
        div(id = "rc-kinds", uiOutput("kinds")),
        uiOutput("kind_note", role = "status"),
        div(id = "rc-about", uiOutput("about")),
        div(
          id = "rc-maps",
          div(id = "rc-map", stagemap::sm_output("map", height = "100%")),
          div(id = "rc-map2", stagemap::sm_output("map2", height = "100%")),
          tags$aside(
            id = "rc-theme-panel",
            hidden = NA,
            `aria-label` = "Theme",
            div(
              class = "rc-panelhead",
              tags$strong("Theme"),
              tags$code("map_theme()"),
              rc_button("rc-theme-close", "Close", `aria-label` = "Close the Theme panel")
            ),
            uiOutput("theme_note", role = "status"),
            uiOutput("theme_panel")
          )
        )
      ),
      tags$section(
        id = "rc-bottom",
        `aria-label` = "Data",
        rc_grip("rc-hgrip", "horizontal", "rc-data", "Resize the Data panel"),
        div(
          class = "rc-panelhead",
          tags$strong("Data"),
          tags$span(class = "rc-tip", "Point at an id to light its card on the map."),
          rc_button(
            "rc-bottom-fold",
            "Collapse",
            `aria-label` = "Collapse the Data panel",
            `aria-expanded` = "true",
            `aria-controls` = "rc-data"
          )
        ),
        div(id = "rc-data", uiOutput("data"))
      )
    ),
    tags$aside(
      id = "rc-sidebar",
      class = "rc-off",
      `aria-label` = "Events, checks and verbs",
      tags$button(
        id = "rc-sidebar-open",
        type = "button",
        `aria-expanded` = "false",
        `aria-controls` = "rc-sidebar-body",
        "Events, Checks and Verbs"
      ),
      div(
        id = "rc-sidebar-body",
        div(
          class = "rc-panelhead",
          tags$strong(class = "rc-sidetitle", "Events, Checks and Verbs"),
          div(
            class = "rc-sidetabs",
            role = "group",
            `aria-label` = "Events, Checks or Verbs",
            tags$button(type = "button", class = "rc-tab", `data-side` = "events", `aria-pressed` = "true", "Events"),
            tags$button(type = "button", class = "rc-tab", `data-side` = "checks", `aria-pressed` = "false", "Checks"),
            tags$button(type = "button", class = "rc-tab", `data-side` = "verbs", `aria-pressed` = "false", "Verbs")
          ),
          rc_button(
            "rc-sidebar-fold",
            "Open",
            `aria-label` = "Open the sidebar",
            `aria-expanded` = "false",
            `aria-controls` = "rc-sidebar-body"
          )
        ),
        div(
          id = "rc-events",
          role = "region",
          tabindex = "0",
          `aria-label` = "Events",
          uiOutput("reports"),
          uiOutput("events")
        ),
        div(
          id = "rc-checks",
          role = "region",
          tabindex = "0",
          `aria-label` = "Checks",
          hidden = NA,
          uiOutput("checks")
        ),
        div(id = "rc-verbs", role = "region", tabindex = "0", `aria-label` = "Verbs", hidden = NA, uiOutput("verbs"))
      )
    )
  ),
  rc_copy_source("rc-copy-text"),
  rc_copy_source("rc-module-text")
)

# --- The server -------------------------------------------------------------------------------------------------------
# The server holds the truth: the recipe's parts (`parts_rv`), the selected key (`sel`) and the table the Data view
# shows (`open`). Every output is drawn from them, and the copy buttons copy texts made from them. The Inspector is
# drawn when the selection changes and never because of an edit, so a control is not redrawn under the hand that used
# it. A control's answer counts only while its argument is the selected one and when it changes what the parts hold: an
# answer that arrives after the selection moved on (a text still waiting to be sent, say), or that only repeats what
# was drawn, is dropped, so a late answer cannot undo a newer choice. Text and number controls wait 250 ms after the
# last keystroke before they send, and send at once when they lose focus. The `Take out` button of the Inspector is a
# Shiny button whose id carries the drawing number too, so the page needs no script for it.

server <- function(input, output, session) {
  all <- recipes$recipes_all()
  parts_rv <- reactiveVal(all[[1L]]$parts)
  # The tables of the parts, held apart from them so that the Data view and the hover are drawn again only when the
  # tables change, never by an edit of an argument: a reactive passes an invalidation on even when its value is the
  # same, a reactiveVal set to the value it has does not. Only set_parts() writes it, with the parts.
  tables_rv <- reactiveVal(all[[1L]]$parts$tables)
  # The kind the parts are drawn as, held apart for the Data view in the same way: it marks the columns by kind.
  kind_rv <- reactiveVal(recipes$recipe_kind_of(all[[1L]]$parts))
  # The look, held apart too, so the kind row is drawn again only when the kind or the look changes.
  look_rv <- reactiveVal(recipes$recipe_look_of(all[[1L]]$parts))
  # Why a kind the reader chose cannot be drawn; whether a second kind is drawn beside the map, and which.
  kind_note <- reactiveVal(NULL)
  # The number of the Theme panel's drawing: a look, another recipe or a reset draws the panel again, and a change sent
  # from an older drawing is dropped. What the panel says about the last change: a colour map_theme() would not take,
  # or a role whose colour stands out too little.
  theme_drawing <- reactiveVal(1L)
  theme_note <- reactiveVal(NULL)
  open_theme <- function() {
    session$onFlushed(function() session$sendCustomMessage("rc_theme_open", list()), once = TRUE)
  }
  compare <- reactiveVal(FALSE)
  beside_choice <- reactiveVal(NULL)
  # Why each recipe cannot be drawn as the kinds it does not list, worked out once for each recipe.
  kind_reasons <- new.env(parent = emptyenv())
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
  # The input of the Inspector's current drawing whose id is `prefix`, the drawing number and `suffix`.
  drawn_input <- function(prefix, suffix = "") {
    checkmate::assert_string(prefix, min.chars = 1L)
    checkmate::assert_string(suffix)
    input[[paste0(prefix, "_", drawing(), suffix)]]
  }
  # Runs `act(click)` at each click on the button `prefix` of the current drawing; a button that is drawn counts from 0.
  on_drawn_click <- function(prefix, act, priority = 0) {
    checkmate::assert_string(prefix, min.chars = 1L)
    checkmate::assert_function(act)
    checkmate::assert_int(priority)
    observeEvent(
      drawn_input(prefix),
      {
        click <- drawn_input(prefix)
        if (isTRUE(click > 0)) {
          act(click)
        }
      },
      priority = priority
    )
  }
  # The cards a check or a trace result keeps lit; a pointer on the Data view lights others for as long as it stays.
  lit <- reactiveVal(character())
  # What the Checks tab shows (see rc_checks_html()), and the entries of the Events tab, the newest first.
  checked <- reactiveVal(NULL)
  events <- reactiveVal(list())
  seen_state <- reactiveVal(NULL)
  # TRUE from the drawing of a map until the reader or a verb changes it: until then, a state that comes to what the map
  # is drawn with is no change.
  redrawn <- reactiveVal(FALSE)
  highlight <- function(ids) {
    stagemap::sm_highlight(stagemap::sm_proxy("map"), ids)
  }
  light <- function(ids) {
    lit(ids)
    highlight(ids)
  }
  # Opens the sidebar on a tab. `auto` marks an opening the reader did not ask for: the page leaves a sidebar the
  # reader has opened or closed as it is.
  open_sidebar <- function(tab, auto = FALSE) {
    # After the flush, so what the tab shows is on the page when the page looks at it.
    message <- list(tab = tab, auto = auto)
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

  # Why an edit of the code panel was not made, and whether a reset waits to be confirmed.
  code_note <- reactiveVal(NULL)
  asked <- reactiveVal(FALSE)
  # The edited parts of the recipes left, so that choosing another recipe never drops an edit; and the recipe shown.
  changed <- new.env(parent = emptyenv())
  current <- reactiveVal(names(all)[[1L]])

  # Sets the parts, and with them the tables the Data view shows.
  set_parts <- function(parts) {
    tables_rv(parts$tables)
    kind_rv(recipes$recipe_kind_of(parts))
    look_rv(recipes$recipe_look_of(parts))
    parts_rv(parts)
  }
  # An edit of the chain, such as an argument or a call taken out. `change` gives the new parts, or NULL for no change.
  # An edit that fails changes nothing and says why.
  edit_parts <- function(change) {
    code_note(NULL)
    kind_note(NULL)
    asked(FALSE)
    made <- tryCatch(
      list(parts = change(parts_rv())),
      error = function(error) list(why = cli::ansi_strip(conditionMessage(error)))
    )
    if (!is.null(made$why)) {
      code_note(paste("Not changed.", made$why))
      return(NULL)
    }
    if (!is.null(made$parts)) {
      set_parts(made$parts)
    }
    made$parts
  }
  # Nothing selected, nothing lit and nothing asked: after the parts are not what they were.
  start_afresh <- function() {
    sel(NULL)
    next_drawing()
    code_note(NULL)
    asked(FALSE)
    light(character())
    checked(NULL)
  }
  # Whether the recipe shown has been edited.
  edited <- function() !identical(parts_rv(), all[[current()]]$parts)

  # Switching recipes starts again: the recipe's parts, nothing selected, the cards table open, no card lit.
  observeEvent(
    input$recipe,
    {
      req(input$recipe)
      req(all[[input$recipe]])
      if (edited()) {
        changed[[current()]] <- parts_rv()
      } else if (exists(current(), envir = changed, inherits = FALSE)) {
        # Edited back to the recipe as written: nothing is left to keep.
        rm(list = current(), envir = changed)
      }
      # The recipe as it was left when it was edited, else as written.
      current(input$recipe)
      set_parts(changed[[input$recipe]] %||% all[[input$recipe]]$parts)
      kind_note(NULL)
      beside_choice(NULL)
      theme_note(NULL)
      theme_drawing(theme_drawing() + 1L)
      open("cards")
      start_afresh()
      events(list())
      # The map keeps the reader's focus and folds when it is drawn again. They are let go on the map being left, at
      # once, and that is taken as seen: the page says nothing of a state that stays as it was, so the next change must
      # be compared with it.
      before <- seen_state()
      if (!is.null(before)) {
        leaving <- stagemap::sm_proxy("map", defer_until_flush = FALSE)
        do.call(stagemap::sm_unfold, c(list(leaving), before$folded))
        stagemap::sm_focus(leaving)
        seen_state(rc_cleared_state(before))
      }
    },
    ignoreInit = TRUE
  )

  output$about <- renderUI({
    req(input$recipe)
    recipe <- all[[input$recipe]]
    req(recipe)
    tags$p(class = "rc-about", recipe$about)
  })

  # Why the recipe shown cannot be drawn as each kind it does not list, in the package's own words.
  reasons <- function() {
    id <- current()
    if (!exists(id, envir = kind_reasons, inherits = FALSE)) {
      recipe <- all[[id]]
      others <- setdiff(recipes$recipe_kinds$id, recipe$kinds)
      found <- vapply(
        others,
        function(kind) recipes$recipe_kind_problem(recipe$parts, kind) %||% "This recipe is not written for it.",
        ""
      )
      assign(id, stats::setNames(found, others), envir = kind_reasons)
    }
    get(id, envir = kind_reasons, inherits = FALSE)
  }
  # The kind drawn beside the map while Compare is on: the one the reader chose, else the next the recipe lists.
  beside <- reactive({
    others <- setdiff(all[[current()]]$kinds, kind_rv())
    choice <- beside_choice()
    if (!is.null(choice) && choice %in% others) {
      choice
    } else if (length(others) > 0L) {
      others[[1L]]
    }
  })

  output$kinds <- renderUI({
    tagList(
      rc_kinds_html(recipes$recipe_kinds, all[[current()]]$kinds, kind_rv(), reasons(), compare(), beside())
    )
  })
  output$compare <- renderUI(rc_compare_html(all[[current()]]$kinds, compare()))
  output$kind_note <- renderUI({
    if (!is.null(kind_note())) tags$p(class = "rc-kind-note", kind_note())
  })

  # A kind chip: a kind the recipe lists redraws the recipe as that kind; another says why it is not offered.
  observeEvent(input$rc_kind, {
    kind <- input$rc_kind
    req(checkmate::test_choice(kind, recipes$recipe_kinds$id))
    label <- recipes$recipe_kinds$label[[match(kind, recipes$recipe_kinds$id)]]
    if (!kind %in% all[[current()]]$kinds) {
      kind_note(paste0(label, " is not offered for this recipe. ", reasons()[[kind]]))
      return()
    }
    kind_note(NULL)
    if (!identical(kind, kind_rv())) {
      replace_parts(function(parts) recipes$recipe_set_kind(parts, kind))
    }
  })
  observeEvent(input$rc_compare, compare(!compare()))
  observeEvent(input$rc_look, {
    if (checkmate::test_choice(input$rc_look, names(recipes$recipe_looks))) {
      edit_parts(function(parts) recipes$recipe_set_look(parts, input$rc_look))
      theme_note(NULL)
      theme_drawing(theme_drawing() + 1L)
    }
  })

  # The Theme panel, drawn from the parts when its drawing number rises, never by a change it sent itself.
  output$theme_panel <- renderUI({
    number <- theme_drawing()
    parts <- isolate(parts_rv())
    rc_theme_panel_html(parts$args$theme, number, recipes$recipe_looks, recipes$recipe_look_of(parts))
  })
  output$theme_note <- renderUI({
    note <- theme_note()
    if (!is.null(note)) tags$p(class = "rc-th-note", note)
  })
  # One part of the theme from the panel: list(drawing, part, value). A change from an older drawing, or one that
  # map_theme() refuses, changes nothing; the panel says why.
  observeEvent(
    input$rc_theme,
    {
      change <- input$rc_theme
      req(is.list(change), identical(as.integer(change$drawing), theme_drawing()), checkmate::test_string(change$part))
      value <- change$value
      made <- tryCatch(
        list(theme = recipes$recipe_theme_set(parts_rv()$args$theme, change$part, value)),
        error = function(error) list(why = recipes$recipe_reason(conditionMessage(error)))
      )
      if (!is.null(made$why)) {
        theme_note(paste("Not changed.", made$why))
        return()
      }
      edit_parts(function(parts) recipes$recipe_set_arg(parts, "theme", made$theme, keep_default = TRUE))
      weak <- recipes$recipe_theme_contrast(made$theme)
      theme_note(
        if (nrow(weak) > 0L) {
          paste0(
            "Stands out too little from the page: ",
            paste(sprintf("%s %.1f:1 (needs %s:1)", weak$role, weak$ratio, weak$floor), collapse = ", "),
            "."
          )
        }
      )
    },
    priority = 10
  )
  observeEvent(input$rc_beside, {
    if (checkmate::test_choice(input$rc_beside, recipes$recipe_kinds$id)) {
      beside_choice(input$rc_beside)
    }
  })

  output$map2 <- stagemap::sm_render({
    req(compare())
    kind <- beside()
    req(kind)
    parts <- recipes$recipe_in_app(recipes$recipe_set_kind(parts_rv(), kind))
    tryCatch(
      recipes$recipe_build(parts),
      error = function(error) validate(need(FALSE, cli::ansi_strip(conditionMessage(error))))
    )
  })
  # Drawn while the page hides it too, so turning Compare on shows it at once.
  outputOptions(output, "map2", suspendWhenHidden = FALSE)

  output$map <- stagemap::sm_render({
    # The app's own panels sit beside the map (see recipe_in_app()); the code panel writes the recipe as it is.
    parts <- recipes$recipe_in_app(parts_rv())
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
    if (identical(view$type, "arg") && identical(view$name, "theme")) {
      open_theme()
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
    # The chip's key in the parts is the chip's own; it opens when the edit was made.
    key <- input$rc_add
    new <- edit_parts(function(parts) add(parts)$parts)
    if (!is.null(new)) {
      select_key(key, rc_resolve_key(key, new, calls(), rc_args_of(new)))
      if (identical(rc_split_key(key)$arg, "theme")) {
        theme_drawing(theme_drawing() + 1L)
        open_theme()
      }
    }
  })

  # Taking a call or a table out, or putting a call back, changes the numbers of the calls and the tables, so the
  # selection starts again.
  replace_parts <- function(change) {
    new <- edit_parts(change)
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
    if (is.na(arg)) {
      return(NULL)
    }
    drawn_input("arg", paste0("_", arg))
  }
  observeEvent(
    control_value(),
    {
      view <- view_now()
      if (!identical(view$type, "arg")) {
        return()
      }
      answer <- control_value()
      edit_parts(function(parts) rc_edit(parts, view$name, answer, view$fn))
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

  # The Inspector's `Take out` buttons, of a call and of an optional table.
  on_drawn_click("rc_dropbtn", function(click) {
    view <- view_now()
    if (identical(view$type, "call") && isTRUE(view$removable)) {
      change_call(view$fn, "drop")
    }
  })
  on_drawn_click("rc_droptable", function(click) {
    view <- view_now()
    if (identical(view$type, "table")) {
      replace_parts(function(parts) rc_remove_table(parts, view$name))
    }
  })

  observeEvent(input$rc_tab, {
    if (checkmate::test_string(input$rc_tab) && input$rc_tab %in% names(tables_rv())) {
      open(input$rc_tab)
    }
  })

  output$data <- renderUI({
    tables <- tables_rv()
    kind <- kind_rv()
    name <- open()
    parts <- isolate(parts_rv())
    tabs <- rc_tabs_html(names(tables), name)
    aside <- recipes$recipe_set_aside(parts)
    fn <- recipes$recipe_map_fn(parts)
    note <- if (length(aside) > 0L) {
      tags$p(
        class = "rc-data-aside",
        sprintf("Set aside, as %s() does not take them: %s.", fn, paste(aside, collapse = ", "))
      )
    }
    if (!name %in% names(tables)) {
      return(tagList(tabs, note, tags$p(class = "rc-data-empty", "Click a table in the code to see it here.")))
    }
    marks <- recipes$recipe_column_marks(parts, name)
    read <- recipes$recipe_read_names(parts, name)
    tagList(tabs, note, rc_table_html(tables[[name]], name, id_columns, marks, read))
  })

  observeEvent(
    input$rc_hover,
    {
      ids <- rc_hover_cards(input$rc_hover, recipes$recipe_read(isolate(parts_rv()))$tables)
      highlight(if (length(ids) > 0L) ids else lit())
    },
    ignoreNULL = FALSE,
    ignoreInit = TRUE
  )

  # Another table open takes its pointer with it, so only what a result lit stays lit.
  observeEvent(open(), highlight(lit()), ignoreInit = TRUE)
  # Other tables take what a result lit with them too.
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
    if (checkmate::test_string(id) && id %in% as.character(parts_rv()$tables$cards$id)) {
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
  on_drawn_click("rc_up", function(click) trace("upstream", click), priority = -5)
  on_drawn_click("rc_down", function(click) trace("downstream", click), priority = -5)

  # Opens the card `id` in the Inspector.
  select_card <- function(id) {
    key <- paste0("card:", id)
    view <- rc_resolve_key(key, parts_rv(), calls(), rc_args_of(parts_rv()))
    if (identical(view$type, "card")) {
      sel(key)
      next_drawing()
    }
  }
  # What an app would receive from the map. A card the reader picks also opens in the Inspector.
  observeEvent(input$map_pick, {
    pick <- input$map_pick
    entry <- rc_pick_event(pick)
    # A map drawn again reports, by "data", the pick it keeps or has let go of: nothing the reader did, and the app sets
    # no pick on the map of its own.
    if (is.null(entry) || identical(pick$by, "data")) {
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
  observeEvent(parts_rv(), redrawn(TRUE), ignoreInit = TRUE, priority = 5)
  observeEvent(input$map_state, {
    now <- rc_followed_state(input$map_state)
    before <- seen_state()
    seen_state(now)
    if (!is.null(before)) {
      first <- length(events()) == 0L
      start <- if (redrawn()) rc_start_state(parts_rv())
      entries <- rc_state_events(before, now, start, rc_reasons(parts_rv(), verbs()))
      drawn <- function() all(vapply(names(start), rc_at_start, logical(1), state = now, start = start))
      if (!is.null(start) && (length(entries) > 0L || drawn())) {
        redrawn(FALSE)
      }
      add_events(entries)
      if (first && length(entries) > 0L) {
        open_sidebar("events", auto = TRUE)
      }
    }
  })

  output$tip <- renderText(rc_map_tip(parts_rv()))

  # Reset this recipe asks first when there are edits to lose.
  reset <- function() {
    if (exists(current(), envir = changed, inherits = FALSE)) {
      rm(list = current(), envir = changed)
    }
    set_parts(all[[current()]]$parts)
    start_afresh()
    kind_note(NULL)
    theme_note(NULL)
    theme_drawing(theme_drawing() + 1L)
    open("cards")
  }
  observeEvent(input$rc_reset, if (edited()) asked(TRUE) else reset())
  observeEvent(input$rc_yes, {
    req(asked())
    reset()
  })
  observeEvent(input$rc_no, asked(FALSE))
  # Edits that only the running page holds: the page warns before it is left.
  observe({
    session$sendCustomMessage("rc_unsaved", edited() || length(setdiff(ls(changed), current())) > 0L)
  })

  output$rc_confirm <- renderUI(rc_confirm_ui(asked()))
  output$code_note <- renderUI({
    if (!is.null(code_note())) {
      tags$p(class = "rc-code-note rc-note", code_note())
    }
  })
  output$reports <- renderUI({
    rc_reports_html(as.character(unlist(input$map_selected)), as.character(unlist(input$map_hovered)))
  })
  output$events <- renderUI(rc_events_html(events()))
  output$checks <- renderUI(rc_checks_html(checked()))
  # The verbs for the recipe shown, and the call the last one sent.
  verbs <- reactive(rc_verbs(parts_rv()))
  ran <- reactiveVal(NULL)
  output$verbs <- renderUI(rc_verbs_html(verbs(), ran()))
  # After an edit sent with the click (which redraws the map and clears the last call), as Check is.
  observeEvent(
    input$rc_verb,
    {
      found <- Filter(function(verb) identical(verb$id, input$rc_verb), verbs())
      req(length(found) == 1L)
      verb <- found[[1L]]
      redrawn(FALSE)
      do.call(getExportedValue("stagemap", verb$fn), c(list(stagemap::sm_proxy("map")), verb$args))
      ran(rc_proxy_call(verb$fn, verb$args))
    },
    priority = -5
  )
  observeEvent(parts_rv(), ran(NULL), ignoreInit = TRUE, priority = 5)

  # The answer to a click on a copy button: sent after the flush that carries the copy texts for every input before the
  # ping.
  observeEvent(
    input$rc_copy_ping,
    {
      answer <- list(n = input$rc_copy_ping)
      session$onFlushed(function() session$sendCustomMessage("rc_copy_ready", answer), once = TRUE)
    },
    priority = -10
  )

  output[["rc-copy-text"]] <- renderText(paste0(paste(recipes$recipe_copy_text(parts_rv()), collapse = "\n"), "\n"))
  output[["rc-module-text"]] <- renderText(
    paste0(paste(recipes$recipe_module_text(parts_rv()), collapse = "\n"), "\n")
  )
  # A folded panel is hidden, and its output must be up to date when it opens again.
  hidden <- c(
    "rc-copy-text",
    "rc-module-text",
    "code",
    "inspector",
    "data",
    "reports",
    "events",
    "checks",
    "verbs",
    "kinds",
    "kind_note",
    "compare",
    "theme_panel",
    "theme_note",
    "about",
    "tip"
  )
  for (name in c(hidden, "rc_confirm", "code_note")) {
    outputOptions(output, name, suspendWhenHidden = FALSE)
  }
}

shinyApp(ui, server)
