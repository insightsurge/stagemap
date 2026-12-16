# The app the browser tests of common server-side Shiny practices drive (test-shiny-browser.R). Every map is built on the
# server: the page that is sent first has none, so the widget's files arrive with the first renderUI(). Each button does
# one thing to the page, and the text output "dump" writes what the server saw as JSON (a vector is always an array).
# The query "?csp=" adds a Content-Security-Policy to the page, "&fixed=1" one map output that is in the page from the
# start, "?static=1" two nested modules that are in the page from the start, "?kind=relay" or "?kind=dates" makes the
# slot's map and the maps of modules added while the app runs of that kind, "?empty=1" a page that starts with no
# map at all, and "?tabs=1" three maps in tabs not shown when the page loads (one of 150 cards, and one drawn although
# hidden). The app can be bookmarked in its URL.
library(shiny)
library(stagemap)

cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("A", "B", "C"),
  stage = c("s1", "s1", "s2"),
  lane = "l",
  status = c("done", "active", "waiting"),
  owner = c("Ann", "Bo", "Ann")
)

days <- data.frame(id = c("s1", "s2"), label = c("One", "Two"), date = c("2026-03-02", "2026-03-03"))

theme_a <- map_theme(accent = "#8a3b6b", bg = "#fbf6ee", fg = "#2e2335", font = "Inter")
theme_b <- map_theme(accent = "#1b6b5a", bg = "#f4f8f7", fg = "#1a2a28", font = "Georgia")

build_map <- function(title = "Map", theme = NULL, rich = FALSE, kind = "grid") {
  # The dates layout draws no links, so nothing flows there.
  flow <- if (rich && kind != "dates") "on" else "off"
  given <- list(
    title = title,
    focus_column = if (rich) "owner",
    theme = theme,
    options = map_options(flow = flow, full_screen = TRUE, outside_click = "keep")
  )
  map <- switch(
    kind,
    grid = do.call(stage_map, c(list(cards), given)),
    relay = do.call(relay_map, c(list(cards[names(cards) != "lane"]), given)),
    dates = do.call(date_map, c(list(cards, days), given))
  ) |>
    add_links(data.frame(from = c("a", "b"), to = c("c", "c")))
  if (rich) {
    map <- add_moments(map, data.frame(id = "step1", label = "Moment 1", stage = "s1"))
  }
  map
}

# A map with 150 cards, to send it more commands than the page keeps for a map that is not drawn yet ("?tabs=1").
many_ids <- sprintf("c%03d", 1:150)
many_map <- stage_map(
  data.frame(id = many_ids, label = many_ids, stage = "s1", lane = "l"),
  data.frame(id = "s1", label = "One"),
  data.frame(id = "l", label = "L"),
  options = map_options(outside_click = "keep")
)

# The policies "?csp=" can name.
policies <- c(script = "script-src 'self'", style = "style-src 'self'")

# Records what the page refuses under its policy, from before the first map arrives.
record_violations <- "window.__violations = [];
  document.addEventListener('securitypolicyviolation', (e) => window.__violations.push(
    { directive: e.effectiveDirective, source: e.sourceFile || '' }));"

nested_ui <- function(id) {
  ns <- NS(id)
  tagList(
    sm_output(ns("map")),
    actionButton(ns("pick"), "Select c"),
    actionButton(ns("light"), "Highlight a and c"),
    actionButton(ns("filter_ann"), "Filter Ann"),
    verbatimTextOutput(ns("dump"))
  )
}

nested_server <- function(id, theme = NULL, kind = "grid") {
  moduleServer(id, function(input, output, session) {
    output$map <- sm_render(build_map("Nested", theme = theme, rich = !is.null(theme), kind = kind))
    proxy <- sm_proxy("map")
    observeEvent(input$pick, sm_select(proxy, "c"))
    observeEvent(input$light, sm_highlight(proxy, c("a", "c")))
    observeEvent(input$filter_ann, sm_focus(proxy, values = "Ann"))
    output$dump <- renderText(
      as.character(jsonlite::toJSON(
        list(
          selected = input$map_selected,
          pick = input$map_pick,
          state = input$map_state,
          hovered = input$map_hovered
        ),
        null = "null"
      ))
    )
  })
}

module_ui <- function(id) {
  ns <- NS(id)
  div(
    id = ns("box"),
    sm_output(ns("map")),
    actionButton(ns("pick"), "Select a"),
    actionButton(ns("hide_b"), "Hide b"),
    actionButton(ns("disable_c"), "Disable c"),
    verbatimTextOutput(ns("dump")),
    nested_ui(ns("inner"))
  )
}

module_server <- function(id, outer_theme = NULL, inner_theme = NULL, kind = "grid") {
  moduleServer(id, function(input, output, session) {
    output$map <- sm_render(build_map("Module", theme = outer_theme, rich = !is.null(outer_theme), kind = kind))
    proxy <- sm_proxy("map")
    observeEvent(input$pick, sm_select(proxy, "a"))
    observeEvent(input$hide_b, sm_hide(proxy, "b"))
    observeEvent(input$disable_c, sm_disable(proxy, "c", "Wait"))
    output$dump <- renderText(
      as.character(jsonlite::toJSON(
        list(
          selected = input$map_selected,
          pick = input$map_pick,
          state = input$map_state,
          hovered = input$map_hovered
        ),
        null = "null"
      ))
    )
    nested_server("inner", theme = inner_theme, kind = kind)
  })
}

ui <- function(request) {
  query <- parseQueryString(request$QUERY_STRING)
  policy <- policies[query$csp %||% character()]
  empty <- !is.null(query$empty)
  static <- !is.null(query$static)
  hidden_tabs <- if (!is.null(query$tabs)) {
    list(
      tabPanel("Hidden", sm_output("hidden_map", height = "300px")),
      tabPanel("Many", sm_output("many_map", height = "300px")),
      tabPanel("Eager", sm_output("eager_map", height = "300px"))
    )
  }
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
    if (!is.null(query$fixed)) sm_output("fixed"),
    if (static) tagList(module_ui("static-a"), module_ui("static-b")),
    actionButton("redraw", "Draw the slot again"),
    actionButton("clear", "Empty the slot"),
    actionButton("leak", "Draw the slot with a planted leak"),
    actionButton("toggle_rich", "Toggle theme and flow"),
    actionButton("inplace", "Draw fixed again in place"),
    actionButton("insert", "Insert a map"),
    actionButton("remove", "Remove the inserted map"),
    actionButton("add_module", "Add a module"),
    actionButton("remove_module", "Remove the last module"),
    actionButton("append_tab", "Append a tab"),
    actionButton("insert_tab", "Insert a tab"),
    actionButton("remove_tab", "Remove the added tabs"),
    actionButton("containers", "Build the hidden containers"),
    checkboxInput("show", "Show the conditional panel", FALSE),
    actionButton("select_cond", "Select b in conditional"),
    actionButton("retitle", "Draw the contained maps again"),
    actionButton("open_modal", "Open modal"),
    actionButton("close_modal", "Close modal"),
    actionButton("insert_late", "Insert the late map"),
    actionButton("remove_late", "Remove the late map"),
    actionButton("start", "Start the task"),
    actionButton("finish", "Finish the task"),
    actionButton("direct_promise", "Render direct promise"),
    actionButton("own", "Send the app's own message"),
    actionButton("select_main", "Select b"),
    actionButton("many", "Draw many maps"),
    actionButton("bookmark", "Bookmark"),
    actionButton("select_hidden", "Select b in the hidden map"),
    actionButton("hide_many", "Hide every card of the many map"),
    tags$div(
      class = "dropdown",
      tags$button(
        id = "bs_drop",
        class = "btn btn-default dropdown-toggle",
        type = "button",
        `data-toggle` = "dropdown",
        "Menu"
      ),
      tags$ul(class = "dropdown-menu", tags$li(tags$a(id = "bs_drop_item", href = "#", "Action")))
    ),
    tags$button(id = "bs_tip", type = "button", `data-toggle` = "tooltip", title = "Tip text", "Hover me"),
    tags$div(id = "placeholder"),
    tags$div(id = "modules"),
    tags$div(id = "by_js"),
    do.call(
      tabsetPanel,
      c(
        list(
          id = "tabs",
          tabPanel("One", if (!empty) uiOutput("slot") else tags$p(id = "empty_start", "Empty")),
          tabPanel("Two", "Nothing here.")
        ),
        hidden_tabs
      )
    ),
    uiOutput("contained"),
    uiOutput("direct_p_slot"),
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
      if (now$map) sm_output("main"),
      # A listener on the document, added again by every draw and never removed: what a leak looks like to the counter.
      if (now$leak) tags$script(HTML("document.addEventListener('planted', () => {});"))
    )
  })
  kind <- parseQueryString(isolate(session$clientData$url_search))$kind %||% "grid"
  rich <- reactiveVal(FALSE)
  observeEvent(input$toggle_rich, rich(!rich()))
  output$main <- sm_render({
    use_rich <- rich()
    build_map("Map", theme = if (use_rich) theme_a, rich = use_rich, kind = kind)
  })
  output$fixed <- sm_render({
    n <- input$inplace
    th <- if (n > 0L) (if (n %% 2L == 0L) theme_a else theme_b)
    build_map(paste("Fixed", n), theme = th, rich = n > 0L)
  })
  observeEvent(input$select_main, sm_select(sm_proxy("main"), "b"))

  # The maps in tabs not shown when the page loads ("?tabs=1"). The eager one is drawn although its tab is hidden.
  tabs_page <- !is.null(parseQueryString(isolate(session$clientData$url_search))$tabs)
  output$hidden_map <- sm_render(build_map("Hidden"))
  output$many_map <- sm_render(many_map)
  output$eager_map <- sm_render({
    req(tabs_page)
    build_map("Eager")
  })
  outputOptions(output, "eager_map", suspendWhenHidden = FALSE)
  observeEvent(input$select_hidden, sm_select(sm_proxy("hidden_map"), "b"))
  observeEvent(input$hide_many, sm_hide(sm_proxy("many_map"), many_ids))
  observeEvent(input$own, session$sendCustomMessage("command", list(n = as.integer(input$own))))

  output$extra <- sm_render(build_map("Extra"))
  observeEvent(input$insert, insertUI("#placeholder", ui = tags$div(id = "inserted", sm_output("extra"))))
  observeEvent(input$remove, removeUI("#inserted", immediate = TRUE))
  output$js_map <- sm_render(
    build_map("By script") |>
      htmlwidgets::onRender("function(el, x) { window.__onRender = (window.__onRender || 0) + 1; }")
  )

  observeEvent(input$add_module, {
    id <- paste0("run-time-", input$add_module)
    use_rich <- rich()
    insertUI("#modules", ui = tags$div(id = paste0(id, "-wrap"), module_ui(id)))
    module_server(id, outer_theme = if (use_rich) theme_a, inner_theme = if (use_rich) theme_b, kind = kind)
  })
  observeEvent(input$remove_module, {
    id <- paste0("run-time-", input$add_module)
    removeUI(paste0("#", id, "-wrap"), immediate = TRUE)
  })
  module_server("static-a", outer_theme = theme_a, inner_theme = theme_b)
  module_server("static-b", outer_theme = theme_b, inner_theme = theme_a)

  output$appended <- sm_render(build_map("Appended"))
  output$inserted_tab <- sm_render(build_map("Inserted"))
  added <- reactiveVal(NULL)
  observeEvent(input$append_tab, {
    appendTab("tabs", tabPanel("Appended", sm_output("appended")), select = TRUE)
    added("Appended")
  })
  observeEvent(input$insert_tab, {
    insertTab("tabs", tabPanel("Inserted", sm_output("inserted_tab")), target = "Two", select = TRUE)
    added("Inserted")
  })
  observeEvent(input$remove_tab, {
    removeTab("tabs", added())
    updateTabsetPanel(session, "tabs", selected = "One")
  })

  output$contained <- renderUI({
    req(input$containers)
    tagList(
      conditionalPanel("input.show", tags$div(id = "cond_box", sm_output("cond"))),
      tags$button(
        id = "unfold_box",
        type = "button",
        `data-toggle` = "collapse",
        `data-target` = "#fold_box",
        "Open the collapsed box"
      ),
      tags$div(id = "fold_box", class = "collapse", sm_output("folded")),
      # An accordion: opening one panel shuts the other.
      tags$div(
        id = "accordion",
        class = "panel-group",
        tags$div(
          class = "panel panel-default",
          tags$button(
            type = "button",
            `data-toggle` = "collapse",
            `data-parent` = "#accordion",
            `data-target` = "#first_panel",
            "First panel"
          ),
          tags$div(id = "first_panel", class = "panel-collapse collapse in", "Open at the start.")
        ),
        tags$div(
          class = "panel panel-default",
          tags$button(
            id = "unfold_panel",
            type = "button",
            `data-toggle` = "collapse",
            `data-parent` = "#accordion",
            `data-target` = "#map_panel",
            "Second panel"
          ),
          tags$div(id = "map_panel", class = "panel-collapse collapse", sm_output("panelled"))
        )
      )
    )
  })
  output$cond <- sm_render(build_map(paste("Conditional", input$retitle), theme = theme_a))
  output$folded <- sm_render(build_map(paste("Collapsed", input$retitle)))
  output$panelled <- sm_render(build_map(paste("Accordion", input$retitle)))
  observeEvent(input$select_cond, sm_select(sm_proxy("cond"), "b"))

  output$modal_map <- sm_render(build_map(paste("Modal", input$open_modal), theme = theme_a))
  observeEvent(input$open_modal, showModal(modalDialog(sm_output("modal_map"), easyClose = TRUE)))
  observeEvent(input$close_modal, removeModal())

  output$direct_p_slot <- renderUI({
    req(input$direct_promise)
    sm_output("direct_p")
  })
  output$direct_p <- sm_render({
    req(input$direct_promise)
    promises::promise_resolve(build_map(paste("Promise", input$direct_promise), theme = theme_a))
  })

  # A map that arrives from a task which ends only when the test says so.
  held <- new.env()
  task <- ExtendedTask$new(function(title) {
    promises::promise(function(resolve, reject) held$finish <- function() resolve(build_map(title)))
  })
  observeEvent(input$start, task$invoke(paste("Late", input$start)))
  observeEvent(input$finish, held$finish())
  output$late <- sm_render(task$result())
  observeEvent(input$insert_late, {
    insertUI("#placeholder", ui = tags$div(id = "late_box", sm_output("late")))
  })
  observeEvent(input$remove_late, removeUI("#late_box", immediate = TRUE))

  many <- sprintf("many%02d", 1:20)
  output$crowd <- renderUI({
    req(input$many)
    lapply(many, sm_output)
  })
  lapply(many, function(id) output[[id]] <- sm_render(build_map(id)))

  # Bookmarking does not save a map's selection by itself: the app saves it and gives it back, as the help page says.
  url <- reactiveVal("")
  onBookmark(function(state) state$values$picked <- input$main_selected)
  onBookmarked(function(link) url(link))
  onRestored(function(state) sm_select(sm_proxy("main"), unlist(state$values$picked)))
  observeEvent(input$bookmark, session$doBookmark())

  output$dump <- renderText({
    all <- reactiveValuesToList(input)
    as.character(jsonlite::toJSON(
      list(
        selected = all[grepl("_selected$", names(all))],
        cond = list(pick = input$cond_pick, state = input$cond_state),
        modal = list(selected = input$modal_map_selected, pick = input$modal_map_pick),
        many_hidden = if (!is.null(input$many_map_state)) jsonlite::unbox(length(input$many_map_state$hidden)),
        eager_state = input$eager_map_state$ids,
        counts = lapply(
          all[c(
            "redraw",
            "clear",
            "leak",
            "toggle_rich",
            "inplace",
            "insert",
            "remove",
            "add_module",
            "remove_module",
            "select_cond",
            "open_modal",
            "close_modal",
            "remove_late",
            "start",
            "finish",
            "direct_promise",
            "retitle",
            "own"
          )],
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
