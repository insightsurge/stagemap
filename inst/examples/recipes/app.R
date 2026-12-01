# The recipes app: pick a recipe, see its map, its pipe chain as clickable code, an Inspector for the argument you
# click, and its tables. Run it with shiny::runApp(system.file("examples", "recipes", package = "stagemap")); from a
# source checkout, load the package first with devtools::load_all().
#
# PAGE CONTRACT (step one of #151). The server (this file) and the page (www/recipes.js, www/recipes.css) meet here;
# keep these names.
#
# nolint start: commented_code_linter.
# Element ids
#   #rc-picker     the recipe picker, a selectInput with input id `recipe`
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
#                    placed after its call; the Inspector opens it with its default
#     <button type="button" class="rc-drop" data-drop="<fn>" aria-label="Take out <fn>()">&times; take out</button>
#                    after each removable call's name
#     <button type="button" class="rc-addcall" data-addcall="<fn>">+ <fn>()</button>   a call not in the chain,
#                    in a row under the chain
#     <p class="rc-hint">   one line under the code saying what can be clicked
#   #rc-data: a row of <button type="button" class="rc-tab" data-table="<name>" aria-pressed> above the open table,
#     one per table of the recipe; a table key in the code opens the same tab.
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

# What changing each stage_map() argument does to the map, in one line.
rc_effects <- c(
  title = "Writes or removes the heading above the map.",
  layout = "Redraws the map in another layout; the cards and links stay as they are.",
  target = "Chooses the card the levels layout flows towards.",
  legend = "Shows or hides the legend under the map.",
  cell_columns = "Sets how many cards sit side by side in one cell of the grid.",
  bundle_links = "Draws links that leave one card as one shared line, or each on its own."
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

# What a selected key means, from the recipe's current parts and its argument table `args` (recipe_args()):
# type "none", "call" (`call`), "arg" (`name`, a stage_map() argument; `table` is the table of the same name, if any),
# "table" (`name`), "call_arg" (an argument of another call) or "other" (a key that names nothing here).
rc_resolve_key <- function(key, parts, args) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(args)
  # `key` is what the page sent: anything that is not one non-empty string means no selection.
  if (!is.character(key) || length(key) != 1L || is.na(key) || !nzchar(key)) {
    return(list(type = "none"))
  }
  split <- rc_split_key(key)
  if (is.na(split$arg)) {
    return(list(type = "call", call = split$call))
  }
  in_tables <- split$arg %in% names(parts$tables)
  row <- args[args$name == split$arg & args$kind != "table", , drop = FALSE]
  if (identical(split$call, "1") && nrow(row) == 1L) {
    return(list(type = "arg", name = split$arg, table = if (in_tables) split$arg))
  }
  if (in_tables) {
    return(list(type = "table", name = split$arg, call = split$call))
  }
  if (!identical(split$call, "1")) {
    return(list(type = "call_arg", call = split$call, name = split$arg))
  }
  list(type = "other", name = split$arg)
}

# The function name of each call of the chain, named by the call's number, read from the keys of the code's spans.
rc_call_names <- function(code) {
  checkmate::assert_list(code, names = "unique")
  checkmate::assert_list(code$spans)
  names <- character()
  for (line in code$spans) {
    for (span in line) {
      key <- span$key %||% NA_character_
      if (!is.na(key) && grepl("^[0-9]+$", key)) {
        names[[key]] <- trimws(span$text)
      }
    }
  }
  names
}

# The code as the page's HTML (see the PAGE CONTRACT): a <pre> with one .rc-line per line; a run of spans with the same
# key is one button.rc-key (a key that runs over several lines is one button on each line, all with the same key).
# The text before a run stays outside its button, and all text is escaped.
rc_code_html <- function(code, selected = NULL) {
  checkmate::assert_list(code, names = "unique")
  checkmate::assert_list(code$spans)
  checkmate::assert_string(selected, null.ok = TRUE)
  esc <- function(x, attribute = FALSE) htmltools::htmlEscape(x, attribute = attribute)
  span_html <- function(text, class) sprintf('<span class="tok-%s">%s</span>', esc(class, TRUE), esc(text))
  lines <- vapply(
    code$spans,
    function(spans) {
      keys <- vapply(spans, function(span) span$key %||% NA_character_, character(1))
      out <- character()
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
              '<button type="button" class="rc-key" data-key="%s" aria-pressed="%s">%s</button>',
              esc(keys[[i]], TRUE),
              pressed,
              paste(inner, collapse = "")
            )
          )
        }
        i <- j + 1L
      }
      sprintf('<span class="rc-line">%s</span>', paste(out, collapse = ""))
    },
    character(1)
  )
  HTML(sprintf('<pre class="rc-code">%s</pre>', paste(lines, collapse = "\n")))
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

# The parts with argument `name` set from a control's `answer`, or NULL when nothing changes: the answer is not one the
# argument takes, or it is what the parts already hold (the control just drew it).
rc_edit <- function(parts, name, answer) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_string(name)
  args <- recipes$recipe_args(parts)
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
  recipes$recipe_set_arg(parts, name, new$value)
}

# The Inspector's content for what the selection means (rc_resolve_key()) in the current parts.
rc_inspector_ui <- function(view, parts, args, call_names, drawing) {
  checkmate::assert_list(view, names = "unique")
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_data_frame(args)
  checkmate::assert_character(call_names, any.missing = FALSE)
  checkmate::assert_count(drawing, positive = TRUE)
  heading <- function(text) tags$h3(class = "rc-inspector-title", tags$code(text))
  line <- function(text, class = "rc-inspector-line") tags$p(class = class, text)
  if (identical(view$type, "none")) {
    return(line("Click an argument, a table or a call name in the code to open it here."))
  }
  if (identical(view$type, "call")) {
    fn <- call_names[view$call]
    about <- if (!is.na(fn) && fn %in% names(rc_call_about)) rc_call_about[[fn]] else "A call of the chain."
    return(tagList(
      heading(if (is.na(fn)) "call" else paste0(fn, "()")),
      line(about),
      if (identical(view$call, "1")) {
        line("Click one of its arguments to change it.")
      } else {
        line("Its arguments are not editable here.")
      }
    ))
  }
  if (identical(view$type, "table")) {
    table <- parts$tables[[view$name]]
    return(tagList(
      heading(view$name),
      line("A table of the map. Read-only."),
      line(sprintf("%d row%s.", nrow(table), if (nrow(table) == 1L) "" else "s"))
    ))
  }
  if (identical(view$type, "call_arg")) {
    return(tagList(heading(view$name), line("An argument of another call. Not editable here.")))
  }
  if (identical(view$type, "other")) {
    return(tagList(heading(view$name), line("Nothing to edit here.")))
  }
  row <- args[args$name == view$name, , drop = FALSE]
  layout <- parts$args$layout %||% "grid"
  value <- rc_parse_value(row$value)
  tagList(
    heading(view$name),
    if (nzchar(row$help)) line(row$help),
    if (identical(row$kind, "kept")) {
      line(if (is.na(row$why)) "Kept as written." else row$why)
    } else {
      tagList(
        rc_control(row, value, drawing),
        if (isTRUE(row$levels_only) && !identical(layout, "levels")) {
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
    selectInput(
      "recipe",
      "Recipe",
      stats::setNames(names(recipes$recipes_all()), vapply(recipes$recipes_all(), function(recipe) recipe$title, ""))
    ),
    uiOutput("about")
  ),
  div(id = "rc-map", stagemap::stage_map_output("map")),
  div(id = "rc-code", uiOutput("code")),
  div(id = "rc-inspector", role = "region", `aria-label` = "Inspector", uiOutput("inspector")),
  div(id = "rc-data", uiOutput("data")),
  tags$button(id = "rc-copy", type = "button", class = "btn btn-default", "Copy"),
  textOutput("rc-copy-text", container = function(...) tags$pre(hidden = NA, ...))
)

# --- The server -------------------------------------------------------------------------------------------------------
# The server holds the truth: the recipe's parts (`parts_rv`), the selected key (`sel`) and the table the Data view
# shows (`open`). Every output is drawn from them, and Copy copies the text made from them. The Inspector is drawn when
# the selection changes and never because of an edit, so a control is not redrawn under the hand that used it. A
# control's answer counts only while its argument is the selected one and when it changes what the parts hold: an
# answer that arrives after the selection moved on (a text still waiting to be sent, say), or that only repeats what
# was drawn, is dropped, so a late answer cannot undo a newer choice. Text and number controls wait 250 ms after the
# last keystroke before they send, and send at once when they lose focus.

server <- function(input, output, session) {
  all <- recipes$recipes_all()
  parts_rv <- reactiveVal(all[[1L]]$parts)
  # The tables never change by an edit (only arguments are edited), so the Data view and the hover read them from
  # here and are not drawn again by an edit; reactive values pass an invalidation on even when the value is the same.
  # Whatever replaces `parts_rv` must replace this too (the recipe observer does).
  tables_rv <- reactiveVal(all[[1L]]$parts$tables)
  sel <- reactiveVal(NULL)
  open <- reactiveVal("cards")
  # The number of the Inspector's drawing. It rises with each new selection and each recipe, and the controls it draws
  # carry it in their ids, so a control that is drawn again cannot be mistaken for the old one: an answer that arrives
  # late from a control of an older drawing (a text still waiting to be sent, say) has an id nobody reads.
  drawing <- reactiveVal(1L)
  next_drawing <- function() drawing(drawing() + 1L)
  id_columns <- recipes$recipe_id_columns()
  code <- reactive(recipes$recipe_code(parts_rv()))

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

  output$code <- renderUI(rc_code_html(code(), sel()))

  observeEvent(input$rc_key, {
    key <- input$rc_key
    parts <- parts_rv()
    view <- rc_resolve_key(key, parts, recipes$recipe_args(parts))
    if (identical(view$type, "none")) {
      return()
    }
    sel(key)
    next_drawing()
    table <- if (identical(view$type, "table")) view$name else view$table
    if (!is.null(table)) {
      open(table)
    }
  })

  output$inspector <- renderUI({
    key <- sel()
    number <- drawing()
    parts <- isolate(parts_rv())
    view <- rc_resolve_key(key, parts, recipes$recipe_args(parts))
    rc_inspector_ui(view, parts, recipes$recipe_args(parts), rc_call_names(isolate(code())), number)
  })

  # One observer for each stage_map() argument that has a control. It reads the control of the current drawing only, and
  # it runs before the selection observers, so an answer that arrives in the same flush as a click is applied to the
  # selection the reader saw.
  for (name in unique(recipes$recipe_args(all[[1L]]$parts)$name)) {
    local({
      name <- name
      id <- function() paste0("arg_", drawing(), "_", name)
      observeEvent(
        input[[id()]],
        {
          parts <- parts_rv()
          view <- rc_resolve_key(sel(), parts, recipes$recipe_args(parts))
          if (!identical(view$type, "arg") || !identical(view$name, name)) {
            return()
          }
          new <- rc_edit(parts, name, input[[id()]])
          if (!is.null(new)) {
            parts_rv(new)
          }
        },
        priority = 10
      )
    })
  }

  output$data <- renderUI({
    tables <- tables_rv()
    name <- open()
    if (!name %in% names(tables)) {
      return(tags$p(class = "rc-data-empty", "Click a table in the code to see it here."))
    }
    rc_table_html(tables[[name]], name, id_columns)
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

  output[["rc-copy-text"]] <- renderText(paste0(paste(code()$lines, collapse = "\n"), "\n"))
  outputOptions(output, "rc-copy-text", suspendWhenHidden = FALSE)
}

shinyApp(ui, server)
