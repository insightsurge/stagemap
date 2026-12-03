# The app the browser tests of common server-side Shiny practices drive (test-shiny-browser.R). Every map is built on the
# server: the page that is sent first has none, so the widget's files arrive with the first renderUI(). Each button does
# one thing to the page, and the text output "dump" writes what the server saw as JSON (a vector is always an array).
# The query "?csp=" adds a Content-Security-Policy to the page. The app can be bookmarked in its URL.
library(shiny)
library(stagemap)

cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("A", "B", "C"),
  stage = c("s1", "s1", "s2"),
  lane = "l"
)

build_map <- function(title = "Map") {
  stage_map(cards, title = title, full_screen = TRUE) |>
    add_links(data.frame(from = c("a", "b"), to = c("c", "c")))
}

# The policies "?csp=" can name.
policies <- c(script = "script-src 'self'", style = "style-src 'self'")

# Records what the page refuses under its policy, from before the first map arrives.
record_violations <- "window.__violations = [];
  document.addEventListener('securitypolicyviolation', (e) => window.__violations.push(
    { directive: e.effectiveDirective, source: e.sourceFile || '' }));"

nested_ui <- function(id) {
  ns <- NS(id)
  tagList(stage_map_output(ns("map")), actionButton(ns("pick"), "Select c"))
}

nested_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$map <- render_stage_map(build_map("Nested"))
    observeEvent(input$pick, stage_map_select(stage_map_proxy("map"), "c"))
  })
}

module_ui <- function(id) {
  ns <- NS(id)
  div(
    id = ns("box"),
    stage_map_output(ns("map")),
    actionButton(ns("pick"), "Select a"),
    nested_ui(ns("inner"))
  )
}

module_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$map <- render_stage_map(build_map("Module"))
    observeEvent(input$pick, stage_map_select(stage_map_proxy("map"), "a"))
    nested_server("inner")
  })
}

ui <- function(request) {
  policy <- policies[parseQueryString(request$QUERY_STRING)$csp %||% character()]
  fluidPage(
    if (length(policy) == 1L && !is.na(policy)) {
      tags$head(
        tags$script(HTML(record_violations)),
        tags$meta(`http-equiv` = "Content-Security-Policy", content = unname(policy))
      )
    },
    # The app's own message handler, with a name close to the package's.
    tags$script(HTML(
      "$(document).one('shiny:connected', () => Shiny.addCustomMessageHandler('command', (m) => { window.__own = m; }));"
    )),
    # Under a policy one map is in the page from the start: jQuery runs the scripts of a dependency that arrives later
    # as inline script, which a policy for the app's own site refuses.
    if (length(policy) == 1L && !is.na(policy)) stage_map_output("fixed", height = "480px"),
    actionButton("redraw", "Draw the slot again"),
    actionButton("clear", "Empty the slot"),
    actionButton("leak", "Draw the slot with a planted leak"),
    actionButton("insert", "Insert a map"),
    actionButton("remove", "Remove the inserted map"),
    actionButton("add_module", "Add a module"),
    actionButton("append_tab", "Append a tab"),
    actionButton("insert_tab", "Insert a tab"),
    actionButton("remove_tab", "Remove the added tabs"),
    actionButton("containers", "Build the hidden containers"),
    checkboxInput("show", "Show the conditional panel", FALSE),
    actionButton("retitle", "Draw the contained maps again"),
    actionButton("insert_late", "Insert the late map"),
    actionButton("remove_late", "Remove the late map"),
    actionButton("start", "Start the task"),
    actionButton("finish", "Finish the task"),
    actionButton("own", "Send the app's own message"),
    actionButton("select_main", "Select b"),
    actionButton("many", "Draw many maps"),
    actionButton("bookmark", "Bookmark"),
    tags$div(id = "placeholder"),
    tags$div(id = "modules"),
    tags$div(id = "by_js"),
    tabsetPanel(id = "tabs", tabPanel("One", uiOutput("slot")), tabPanel("Two", "Nothing here.")),
    uiOutput("contained"),
    uiOutput("crowd"),
    verbatimTextOutput("dump")
  )
}

server <- function(input, output, session) {
  slot <- reactiveVal(list(draw = 1L, map = TRUE, leak = FALSE))
  redraw <- function(map = TRUE, leak = FALSE) slot(list(draw = isolate(slot())$draw + 1L, map = map, leak = leak))
  observeEvent(input$redraw, redraw())
  observeEvent(input$clear, redraw(map = FALSE))
  observeEvent(input$leak, redraw(leak = TRUE))
  output$slot <- renderUI({
    now <- slot()
    tagList(
      tags$p(id = "slot_draw", now$draw),
      if (now$map) stage_map_output("main"),
      # A listener on the document, added again by every draw and never removed: what a leak looks like to the counter.
      if (now$leak) tags$script(HTML("document.addEventListener('planted', () => {});"))
    )
  })
  output$main <- render_stage_map(build_map())
  output$fixed <- render_stage_map(build_map("Fixed"))
  observeEvent(input$select_main, stage_map_select(stage_map_proxy("main"), "b"))
  observeEvent(input$own, session$sendCustomMessage("command", list(n = as.integer(input$own))))

  output$extra <- render_stage_map(build_map("Extra"))
  observeEvent(input$insert, insertUI("#placeholder", ui = tags$div(id = "inserted", stage_map_output("extra"))))
  observeEvent(input$remove, removeUI("#inserted", immediate = TRUE))
  output$js_map <- render_stage_map(build_map("By script"))

  observeEvent(input$add_module, {
    id <- paste0("run-time-", input$add_module)
    insertUI("#modules", ui = module_ui(id))
    module_server(id)
  })

  output$appended <- render_stage_map(build_map("Appended"))
  output$inserted_tab <- render_stage_map(build_map("Inserted"))
  added <- reactiveVal(NULL)
  observeEvent(input$append_tab, {
    appendTab("tabs", tabPanel("Appended", stage_map_output("appended")), select = TRUE)
    added("Appended")
  })
  observeEvent(input$insert_tab, {
    insertTab("tabs", tabPanel("Inserted", stage_map_output("inserted_tab")), target = "Two", select = TRUE)
    added("Inserted")
  })
  observeEvent(input$remove_tab, {
    removeTab("tabs", added())
    updateTabsetPanel(session, "tabs", selected = "One")
  })

  output$contained <- renderUI({
    req(input$containers)
    tagList(
      conditionalPanel("input.show", tags$div(id = "cond_box", stage_map_output("cond"))),
      tags$button(
        id = "unfold_box",
        type = "button",
        `data-toggle` = "collapse",
        `data-target` = "#fold_box",
        "Open the collapsed box"
      ),
      tags$div(id = "fold_box", class = "collapse", stage_map_output("folded"))
    )
  })
  output$cond <- render_stage_map(build_map(paste("Conditional", input$retitle)))
  output$folded <- render_stage_map(build_map(paste("Collapsed", input$retitle)))

  # A map that arrives from a task which ends only when the test says so.
  held <- new.env()
  task <- ExtendedTask$new(function(title) {
    promises::promise(function(resolve, reject) held$finish <- function() resolve(build_map(title)))
  })
  observeEvent(input$start, task$invoke(paste("Late", input$start)))
  observeEvent(input$finish, held$finish())
  output$late <- render_stage_map(task$result())
  observeEvent(input$insert_late, {
    insertUI("#placeholder", ui = tags$div(id = "late_box", stage_map_output("late")))
  })
  observeEvent(input$remove_late, removeUI("#late_box", immediate = TRUE))

  many <- sprintf("many%02d", 1:20)
  output$crowd <- renderUI({
    req(input$many)
    lapply(many, stage_map_output)
  })
  lapply(many, function(id) output[[id]] <- render_stage_map(build_map(id)))

  # Bookmarking does not save a map's selection by itself: the app saves it and gives it back, as the help page says.
  url <- reactiveVal("")
  onBookmark(function(state) state$values$picked <- input$main_selected)
  onBookmarked(function(link) url(link))
  onRestored(function(state) stage_map_select(stage_map_proxy("main"), unlist(state$values$picked)))
  observeEvent(input$bookmark, session$doBookmark())

  output$dump <- renderText({
    all <- reactiveValuesToList(input)
    as.character(jsonlite::toJSON(
      list(
        selected = all[grepl("_selected$", names(all))],
        counts = lapply(
          all[c("redraw", "clear", "leak", "insert", "remove", "remove_late", "start", "finish", "retitle", "own")],
          as.integer
        ),
        task = task$status(),
        url = url()
      ),
      null = "null"
    ))
  })
}

shinyApp(ui, server, enableBookmarking = "url")
