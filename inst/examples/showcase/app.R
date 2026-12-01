# A showcase app for stagemap: every input a map takes, and one large map. Give the folder that holds this file to
# runApp(): with the package installed, system.file("examples", "showcase", package = "stagemap") is its path; from a
# source checkout, load the package first with devtools::load_all().
# The "Gallery" tab shows small maps, each adding one input or option to the one before, with the R code and the data
# tables beside the map. The "Large map" tab shows one map of 60 cards, 8 stages and 5 lanes, with controls for the
# Shiny verbs and the answers of sm_trace(), sm_orphans() and sm_missing(). The data is made up (a bake sale, and the
# release of a small scheduling app) and lives in maps.R. Everything here runs offline.
# stage_map_studio() opens a Shiny app of its own, so it cannot run inside this one: each map shows the line that opens
# it there instead. The look, the theme switch, the code sheet, the Copy button and the table of inputs are the
# studio's own (see "What this app borrows from the studio").
# An app attaches the packages it uses.
library(shiny) # nolint: undesirable_function_linter.
if (!"package:stagemap" %in% search()) {
  library(stagemap) # nolint: undesirable_function_linter.
}
# The data and the map builders are in maps.R, which the test of the maps reads too.
maps <- new.env()
sys.source("maps.R", envir = maps)

# --- What this app borrows from the studio ------------------------------------------------------------------------
# The studio is internal to stagemap, and stage_map_studio() opens an app of its own, so this app cannot nest it. Its
# parts can be used, though, and they are reached in this one place so they do not have to be written again:
# - `studio_dir` holds its styles (css/tokens.css: the colours in light and dark, and the hooks that make a map follow
#   them; css/parts.css: buttons and fields; css/room-code.css: the code sheet) and its scripts (js/theme.js: the theme
#   switch; js/copy.js: the Copy button). The page loads them from the resource path "sms-studio", and showcase.js
#   starts them.
# - `studio$code_tokens()` cuts R code into the spans the studio's R code room colours, and `studio$args()` is the
#   table of which argument or column the studio sets where, or why it keeps it as given.
studio_dir <- system.file("studio", package = "stagemap")
studio <- list(
  code_tokens = stagemap:::code_tokens, # nolint: undesirable_operator_linter.
  args = stagemap:::studio_args # nolint: undesirable_operator_linter.
)
addResourcePath("sms-studio", studio_dir)

# --- Small helpers for the page ----------------------------------------------------------------------------------

# A data frame as an HTML table inside a box that scrolls, with an empty cell for NA.
table_html <- function(data) {
  checkmate::assert_data_frame(data)
  cell <- function(x) if (is.na(x)) "" else as.character(x)
  head <- tags$tr(lapply(names(data), tags$th))
  rows <- lapply(seq_len(nrow(data)), function(i) {
    tags$tr(lapply(data[i, , drop = TRUE], function(x) tags$td(cell(x))))
  })
  tags$div(
    class = "showcase-scroll",
    tags$table(class = "table table-condensed table-striped", tags$thead(head), tags$tbody(rows))
  )
}

# Code on the studio's code sheet, in the spans its R code room colours, with the studio's Copy button unless `copy`
# is FALSE. Copy takes the text of the sheet as the server drew it (see showcase.js).
code_block <- function(lines, copy = TRUE) {
  checkmate::assert_character(lines, min.len = 1L, any.missing = FALSE)
  checkmate::assert_flag(copy)
  # The spans are written as one piece of HTML: a line is `white-space: pre`, so a space between two tags would show.
  span_html <- function(span) {
    text <- htmltools::htmlEscape(span$text)
    if (nzchar(span$class)) sprintf("<span class=\"sms-tok-%s\">%s</span>", span$class, text) else text
  }
  rows <- lapply(studio$code_tokens(lines), function(spans) {
    tags$span(class = "sms-l", HTML(paste0(vapply(spans, span_html, character(1)), collapse = "")))
  })
  tags$div(
    class = "showcase-code-card",
    if (copy) tags$button(class = "sms-btn sms-pri", type = "button", `data-showcase-copy` = NA, "Copy"),
    tags$div(class = "sms-code", tabindex = "0", role = "region", `aria-label` = "R code", rows)
  )
}

# Where the studio sets the inputs a step adds (`uses`, by table or `arg`), from its own table; inputs the table does
# not list are named below it.
studio_inputs <- function(uses) {
  checkmate::assert_list(uses, names = "unique")
  known <- studio$args()
  wanted <- data.frame(
    what = rep(names(uses), lengths(uses)),
    name = unlist(uses, use.names = FALSE),
    stringsAsFactors = FALSE
  )
  at <- match(paste(wanted$what, wanted$name), paste(known$what, known$name))
  words <- c(
    inspector = "the inspector form",
    map = "the Map room",
    header = "the header",
    kept = "kept as given, and written to the code"
  )
  shown <- wanted[!is.na(at), , drop = FALSE]
  found <- known[at[!is.na(at)], , drop = FALSE]
  not_listed <- wanted[is.na(at), , drop = FALSE]
  table <- data.frame(
    Input = ifelse(shown$what == "arg", shown$name, paste0(shown$what, "$", shown$name)),
    `Set in the studio` = unname(words[found$where]),
    Why = found$why,
    check.names = FALSE,
    stringsAsFactors = FALSE
  )
  # A column of reasons only when some input has one.
  if (all(is.na(table$Why))) {
    table <- table[-3L]
  }
  tagList(
    if (nrow(shown) > 0L) table_html(table),
    if (nrow(not_listed) > 0L) {
      tags$p(
        class = "showcase-hint",
        "The studio's table does not list: ",
        paste(
          ifelse(not_listed$what == "arg", not_listed$name, paste0(not_listed$what, "$", not_listed$name)),
          collapse = ", "
        ),
        "."
      )
    }
  )
}

# What a table is called in the code (stage_map_tables() names them as the code does), then the table.
tables_html <- function(map) {
  checkmate::assert_class(map, "stagemap_widget")
  tables <- stage_map_tables(map)
  lapply(names(tables), function(name) {
    tagList(tags$h5(sprintf("%s (%d rows)", name, nrow(tables[[name]]))), table_html(tables[[name]]))
  })
}

# Text with `code` between backticks, as HTML.
inline_code <- function(text) {
  checkmate::assert_string(text)
  parts <- strsplit(text, "`", fixed = TRUE)[[1]]
  lapply(seq_along(parts), function(i) if (i %% 2L == 0L) tags$code(parts[[i]]) else parts[[i]])
}

# The one line that opens a map in the studio.
studio_line <- function() {
  tagList(
    tags$p(class = "showcase-hint", "Open this map in the studio, which edits it through forms, from R:"),
    code_block("stage_map_studio(map)")
  )
}

gallery <- maps$showcase_gallery()
step_choices <- setNames(
  seq_along(gallery),
  vapply(
    seq_along(gallery),
    function(i) {
      sprintf("%d. %s", i, gallery[[i]]$title)
    },
    character(1)
  )
)

large_card_choices <- setNames(maps$large_cards$id, sprintf("%s (%s)", maps$large_cards$label, maps$large_cards$stage))
large_stage_choices <- setNames(maps$large_stages$id, maps$large_stages$label)

# A Shiny button in the studio's look.
sm_button <- function(id, label, ...) actionButton(id, label, class = "sms-btn", ...)

# --- The page -------------------------------------------------------------------------------------------------------

gallery_tab <- tabPanel(
  "Gallery",
  tags$p(
    class = "showcase-about",
    "Small maps, each adding one input or option to the one before. Pick a step: the map comes first, and the R",
    "code that builds it and the data tables it was built from are beside it (below it on a narrow screen). Every",
    "map is drawn by stagemap's own functions."
  ),
  fluidRow(
    column(
      6,
      selectInput("step", "Step", step_choices, selected = 1, width = "100%")
    ),
    column(
      6,
      tags$div(
        class = "showcase-step-buttons",
        sm_button("previous", "Previous"),
        sm_button("next_step", "Next")
      )
    )
  ),
  uiOutput("step_about"),
  fluidRow(
    column(8, tags$div(class = "sms-paper", stage_map_output("gallery_map"))),
    column(
      4,
      tabsetPanel(
        tabPanel("R code", uiOutput("gallery_code")),
        tabPanel("Data tables", uiOutput("gallery_tables")),
        tabPanel("In the studio", uiOutput("gallery_studio"))
      )
    )
  )
)

large_tab <- tabPanel(
  "Large map",
  tags$p(
    class = "showcase-about",
    "One made-up map: releasing version 2 of a small scheduling app. It has 60 cards in 8 stages and 5 lanes, every",
    "line and end of a link, quiet links, labelled links, zones, steps to play, two variants and a status of its own.",
    "Pick cards on the map or in the list, then use the verbs and the trace questions.",
    "The first look puts up to three cards side by side in a cell and bundles links; set the two controls back to 1",
    "and off to see the plain draw."
  ),
  fluidRow(
    tags$div(
      class = "col-sm-9 col-sm-push-3",
      uiOutput("answer"),
      tags$div(class = "sms-paper", stage_map_output("large_map", "100%", "75vh")),
      tags$details(
        class = "showcase-more",
        tags$summary("R code of this map"),
        uiOutput("large_code")
      ),
      tags$details(
        class = "showcase-more",
        tags$summary("Data tables of this map"),
        uiOutput("large_tables")
      ),
      tags$h4("What the server reads"),
      tags$h5("input$large_map_selected"),
      verbatimTextOutput("selected")
    ),
    tags$div(
      class = "col-sm-3 col-sm-pull-9",
      wellPanel(
        tags$h4("Draw"),
        selectInput("layout", "Layout", c("grid", "levels", "dates")),
        selectInput("cell_columns", "Cards side by side in a cell", c("1", "2", "3", "auto"), selected = "3"),
        checkboxInput("bundle_links", "Bundle links (grid layout)", TRUE),
        tags$h4("Choose cards"),
        selectInput(
          "ids",
          "Cards for the buttons (empty: the cards picked on the map)",
          large_card_choices,
          multiple = TRUE
        ),
        tags$h4("Verbs"),
        sm_button("select", "Select"),
        sm_button("highlight", "Highlight"),
        sm_button("clear", "Let go of both"),
        tags$br(),
        tags$br(),
        sm_button("show", "Show"),
        sm_button("hide", "Hide"),
        textInput("reason", "Reason for a disabled card", "Waiting for the review"),
        sm_button("enable", "Enable"),
        sm_button("disable", "Disable"),
        tags$h4("Trace"),
        selectInput("direction", "Direction", c("downstream", "upstream", "both")),
        sm_button("trace", "Trace from the chosen cards"),
        tags$br(),
        tags$br(),
        sm_button("orphans", "Cards with no link"),
        selectInput(
          "missing_stage",
          "Cards of this stage ...",
          large_stage_choices,
          selected = maps$large_check[["stage"]]
        ),
        selectInput(
          "missing_linked",
          "... with no link to this stage",
          large_stage_choices,
          selected = maps$large_check[["linked_to"]]
        ),
        sm_button("missing", "Find the gaps")
      )
    )
  )
)

# The theme switch, as the studio draws it: showcase.js starts it, and the studio's theme.js keeps the choice.
theme_switch <- tags$button(
  class = "sms-btn showcase-theme",
  type = "button",
  role = "switch",
  `aria-checked` = "false",
  `aria-label` = "Theme, dark mode",
  `data-sms-theme` = "toggle",
  "Theme: ",
  tags$span(`data-sms-mode` = "light", "Light"),
  tags$span(`data-sms-mode` = "dark", "Dark")
)

ui <- fluidPage(
  tags$head(
    tags$link(rel = "stylesheet", href = "sms-studio/css/tokens.css"),
    tags$link(rel = "stylesheet", href = "sms-studio/css/parts.css"),
    tags$link(rel = "stylesheet", href = "sms-studio/css/room-code.css"),
    tags$link(rel = "stylesheet", href = "showcase.css"),
    tags$script(type = "module", src = "showcase.js")
  ),
  # The studio's styles are scoped to `.sms`: the page is that root, from the first paint.
  tags$script("document.body.classList.add('sms'); document.body.dataset.theme = 'auto';"),
  tags$div(
    class = "showcase-title",
    tags$h1("stagemap: every input, and a large map"),
    theme_switch
  ),
  tags$p(class = "showcase-status", role = "status"),
  tabsetPanel(gallery_tab, large_tab)
)

# --- The server -----------------------------------------------------------------------------------------------------

server <- function(input, output, session) {
  # The gallery: one map at a time, built again when the step changes.
  step <- reactive(gallery[[as.integer(input$step)]])
  gallery_map <- reactive(step()$build())
  observeEvent(input$previous, {
    updateSelectInput(session, "step", selected = max(1L, as.integer(input$step) - 1L))
  })
  observeEvent(input$next_step, {
    updateSelectInput(session, "step", selected = min(length(gallery), as.integer(input$step) + 1L))
  })
  output$step_about <- renderUI({
    tags$p(class = "showcase-about", tags$strong(step()$title, ": "), inline_code(step()$new))
  })
  output$gallery_map <- render_stage_map(gallery_map())
  output$gallery_code <- renderUI(tagList(code_block(maps$showcase_code(gallery_map())), studio_line()))
  output$gallery_tables <- renderUI(tables_html(gallery_map()))
  output$gallery_studio <- renderUI({
    tagList(
      tags$p(
        class = "showcase-hint",
        "Where the studio sets what this step adds, from the studio's own table of inputs:"
      ),
      studio_inputs(step()$uses)
    )
  })

  # The large map: drawn again when the layout, the cards per cell or the bundling changes.
  large_map <- reactive({
    cell_columns <- if (identical(input$cell_columns, "auto")) "auto" else as.numeric(input$cell_columns)
    maps$showcase_large_map(input$layout, cell_columns, isTRUE(input$bundle_links))
  })
  output$large_map <- render_stage_map(large_map())
  output$large_code <- renderUI(tagList(code_block(maps$showcase_code(large_map())), studio_line()))
  output$large_tables <- renderUI(tables_html(large_map()))
  output$selected <- renderPrint(input$large_map_selected)
  proxy <- stage_map_proxy("large_map", session)
  answer <- reactiveVal(NULL)
  note <- reactiveVal("")
  choose_note <- "Choose cards first: pick a card on the map or in the list."

  # Run an action on the cards in the list or, when the list is empty, the cards picked on the map. With neither, the
  # note asks for cards.
  with_chosen_ids <- function(action) {
    ids <- if (length(input$ids) > 0L) input$ids else input$large_map_selected
    if (length(ids) == 0L) {
      note(choose_note)
      return(invisible(NULL))
    }
    note("")
    action(ids)
  }

  observeEvent(input$select, with_chosen_ids(function(ids) stage_map_select(proxy, ids)))
  observeEvent(input$highlight, with_chosen_ids(function(ids) stage_map_highlight(proxy, ids)))
  observeEvent(input$clear, {
    stage_map_select(proxy, NULL)
    stage_map_highlight(proxy, NULL)
  })
  observeEvent(input$show, with_chosen_ids(function(ids) stage_map_show(proxy, ids)))
  observeEvent(input$hide, with_chosen_ids(function(ids) stage_map_hide(proxy, ids)))
  observeEvent(input$enable, with_chosen_ids(function(ids) stage_map_enable(proxy, ids)))
  observeEvent(input$disable, {
    with_chosen_ids(function(ids) {
      if (!nzchar(trimws(input$reason))) {
        note("Give a reason first.")
        return(invisible(NULL))
      }
      stage_map_disable(proxy, ids, input$reason)
    })
  })

  # The trace questions light their answer on the map, and show it as a table with the call that gave it.
  show_answer <- function(call, found) {
    stage_map_highlight(proxy, found$id)
    note("")
    answer(list(call = call, found = found))
  }
  # An error from a trace call is shown in the note; left alone, it would end the session.
  show_errors <- function(code) {
    tryCatch(code, error = function(e) note(paste("Could not answer:", conditionMessage(e))))
  }
  quoted <- function(x) paste0("c(", paste0("\"", x, "\"", collapse = ", "), ")")
  observeEvent(input$trace, {
    with_chosen_ids(function(ids) {
      show_errors({
        found <- sm_trace(large_map(), ids, direction = input$direction)
        show_answer(sprintf("sm_trace(map, %s, direction = \"%s\")", quoted(ids), input$direction), found)
      })
    })
  })
  observeEvent(input$orphans, {
    show_errors(show_answer("sm_orphans(map)", sm_orphans(large_map())))
  })
  observeEvent(input$missing, {
    req(input$missing_stage, input$missing_linked)
    show_errors({
      found <- sm_missing(large_map(), input$missing_stage, linked_to = input$missing_linked)
      show_answer(
        sprintf("sm_missing(map, \"%s\", linked_to = \"%s\")", input$missing_stage, input$missing_linked),
        found
      )
    })
  })
  output$answer <- renderUI({
    now <- answer()
    if (nzchar(note())) {
      return(tags$p(class = "showcase-answer", note()))
    }
    if (is.null(now)) {
      return(tags$p(class = "showcase-answer", "Ask a trace question: the answer is lit on the map and listed here."))
    }
    tags$div(
      class = "showcase-answer-box",
      code_block(now$call, copy = FALSE),
      tags$p(sprintf("%d %s.", nrow(now$found), if (nrow(now$found) == 1L) "card" else "cards")),
      if (nrow(now$found) > 0L) table_html(now$found)
    )
  })
}

shinyApp(ui, server)
