# The app the Shiny browser tests of a grid stage_map(), relay_map() and date_map() drive
# (test-stage_map-wrappers-browser.R): plain outputs, renderUI(), insertUI()/removeUI(), static nested modules with
# hyphenated ids, modules added while the app runs, conditionalPanel(), a tab hidden when the page loads, a tab added
# while the app runs and a modal, each with map_theme(), the sm_* verbs and every input written as JSON.
library(shiny)
library(stagemap)

cards <- data.frame(
  id = c("a", "b", "c", "d"),
  label = c("Draft", "Review", "Publish", "Archive"),
  stage = c("write", "check", "check", "ship"),
  lane = c("docs", "docs", "code", "code"),
  status = c("done", "active", "waiting", "waiting"),
  owner = c("Ann", "Ann", "Bo", "Bo")
)
# Only the grid has variants: a card that names one needs add_variants() on its map.
grid_cards <- transform(cards, variants = c("v1,v2", "v1", "v1,v2", "v1"))
stages <- data.frame(
  id = c("write", "check", "ship"),
  label = c("Write", "Check", "Ship"),
  date = as.Date(c("2026-03-02", "2026-03-03", "2026-03-04"))
)
lanes <- data.frame(id = c("docs", "code"), label = c("Docs", "Code"))
links <- data.frame(from = c("a", "b", "c"), to = c("b", "c", "d"), kind = c("hand", "hand", "send"))
kinds <- data.frame(id = c("hand", "send"), label = c("Handed over", "Sent"))
variants <- data.frame(id = c("v1", "v2"), label = c("V1", "V2"))

theme_a <- map_theme(accent = "#8a3b6b", bg = "#fbf6ee", fg = "#2e2335", font = "Inter")
theme_b <- map_theme(accent = "#1b6b5a", bg = "#f4f8f7", fg = "#1a2a28", font = "Georgia")

make_grid <- function(title = "Grid", theme = theme_a) {
  stage_map(
    grid_cards,
    stages,
    lanes,
    title = title,
    theme = theme,
    focus_column = "owner",
    options = map_options(full_screen = TRUE, outside_click = "keep")
  ) |>
    add_links(links, kinds = kinds) |>
    add_variants(variants) |>
    sm_variant("v1")
}

make_relay <- function(title = "Relay", theme = theme_a) {
  relay_map(
    cards[setdiff(names(cards), "lane")],
    stages[c("id", "label")],
    title = title,
    theme = theme,
    focus_column = "owner",
    options = map_options(full_screen = TRUE, outside_click = "keep")
  ) |>
    add_links(links, kinds = kinds)
}

make_dates <- function(title = "Dates", theme = theme_a) {
  date_map(
    cards,
    stages,
    lanes,
    title = title,
    theme = theme,
    focus_column = "owner",
    options = map_options(full_screen = TRUE, outside_click = "keep")
  )
}

# A map with every verb button beside it.
map_box <- function(id, kind) {
  tagList(sm_output(id, height = "360px"), verb_buttons(id, folds = kind == "grid"))
}

# Wires the buttons of verb_buttons() to the sm_* verbs on the map `id`, in the app or in a module; `sent` counts them.
wire_verbs <- function(input, session, id, sent, folds = FALSE) {
  proxy <- sm_proxy(id, session)
  verb <- function(suffix, action) {
    observeEvent(input[[paste0(id, "_", suffix)]], {
      action()
      sent(sent() + 1L)
    })
  }
  verb("select_c", function() sm_select(proxy, "c"))
  verb("light_ab", function() sm_highlight(proxy, c("a", "b")))
  verb("hide_b", function() sm_hide(proxy, "b"))
  verb("show_b", function() sm_show(proxy, "b"))
  verb("disable_d", function() sm_disable(proxy, "d", "Blocked"))
  verb("enable_d", function() sm_enable(proxy, "d"))
  verb("filter_ann", function() sm_focus(proxy, values = "Ann"))
  verb("filter_clear", function() sm_focus(proxy))
  if (folds) {
    verb("fold", function() sm_fold(proxy, stages = "check", lanes = "code"))
    verb("unfold", function() sm_unfold(proxy, stages = "check", lanes = "code"))
  }
}

# The kinds of map the maps the server builds come in.
makers <- list(grid = make_grid, relay = make_relay, dates = make_dates)

# A module with a map of the kind `kind` in it: one added while the app runs, or one nested in a static module.
added_mod_ui <- function(id, kind) {
  ns <- NS(id)
  div(id = ns("box"), map_box(ns("map"), kind), verbatimTextOutput(ns("dump")))
}

added_mod_server <- function(id, kind) {
  moduleServer(id, function(input, output, session) {
    output$map <- sm_render(makers[[kind]](paste("Added", kind), theme_b))
    sent <- reactiveVal(0L)
    picks <- reactiveVal(0L)
    observeEvent(input$map_pick, picks(picks() + 1L))
    wire_verbs(input, session, "map", sent, folds = kind == "grid")
    output$dump <- renderText(
      as.character(jsonlite::toJSON(
        list(
          selected = input$map_selected,
          hovered = input$map_hovered,
          pick = input$map_pick,
          state = input$map_state,
          picks = jsonlite::unbox(picks()),
          sent = jsonlite::unbox(sent())
        ),
        null = "null",
        dataframe = "rows"
      ))
    )
  })
}

outer_mod_ui <- function(id) {
  ns <- NS(id)
  tagList(
    sm_output(ns("map")),
    actionButton(ns("select_a"), "Select a"),
    actionButton(ns("fold_check"), "Fold check"),
    actionButton(ns("unfold_check"), "Unfold check"),
    verbatimTextOutput(ns("dump")),
    lapply(names(makers), function(kind) added_mod_ui(ns(paste0("inner-", kind)), kind))
  )
}

outer_mod_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$map <- sm_render(make_grid("Module grid", theme_a))
    proxy <- sm_proxy("map")
    sent <- reactiveVal(0L)
    picks <- reactiveVal(0L)
    observeEvent(input$map_pick, picks(picks() + 1L))
    observeEvent(input$select_a, {
      sm_select(proxy, "a")
      sent(sent() + 1L)
    })
    observeEvent(input$fold_check, {
      sm_fold(proxy, stages = "check")
      sent(sent() + 1L)
    })
    observeEvent(input$unfold_check, {
      sm_unfold(proxy, stages = "check")
      sent(sent() + 1L)
    })
    output$dump <- renderText(
      as.character(jsonlite::toJSON(
        list(
          selected = input$map_selected,
          hovered = input$map_hovered,
          pick = input$map_pick,
          state = input$map_state,
          picks = jsonlite::unbox(picks()),
          sent = jsonlite::unbox(sent())
        ),
        null = "null",
        dataframe = "rows"
      ))
    )
    lapply(names(makers), function(kind) added_mod_server(paste0("inner-", kind), kind))
  })
}

verb_buttons <- function(prefix, folds = FALSE) {
  tagList(
    actionButton(paste0(prefix, "_select_c"), paste(prefix, "select c")),
    actionButton(paste0(prefix, "_light_ab"), paste(prefix, "light a,b")),
    actionButton(paste0(prefix, "_hide_b"), paste(prefix, "hide b")),
    actionButton(paste0(prefix, "_show_b"), paste(prefix, "show b")),
    actionButton(paste0(prefix, "_disable_d"), paste(prefix, "disable d")),
    actionButton(paste0(prefix, "_enable_d"), paste(prefix, "enable d")),
    actionButton(paste0(prefix, "_filter_ann"), paste(prefix, "filter Ann")),
    actionButton(paste0(prefix, "_filter_clear"), paste(prefix, "filter clear")),
    if (folds) actionButton(paste0(prefix, "_fold"), paste(prefix, "fold")),
    if (folds) actionButton(paste0(prefix, "_unfold"), paste(prefix, "unfold"))
  )
}

ui <- fluidPage(
  sm_output("grid", height = "420px"),
  verb_buttons("grid", folds = TRUE),
  sm_output("relay", height = "420px"),
  verb_buttons("relay"),
  sm_output("dates", height = "420px"),
  verb_buttons("dates"),
  selectInput("dyn_kind", "Dynamic wrapper", c("grid", "relay", "dates")),
  uiOutput("dyn_slot"),
  verb_buttons("dyn_map"),
  lapply(names(makers), function(kind) {
    tagList(
      actionButton(paste0("insert_", kind), paste("Insert a", kind, "map")),
      actionButton(paste0("remove_", kind), paste("Remove the inserted", kind, "map")),
      actionButton(paste0("open_modal_", kind), paste("Open the", kind, "modal")),
      actionButton(paste0("append_", kind), paste("Add the", kind, "tab")),
      actionButton(paste0("add_mod_", kind), paste("Add a", kind, "module"))
    )
  }),
  actionButton("remove_tab", "Remove the added tab"),
  actionButton("remove_mod", "Remove the last module"),
  tags$div(id = "ins_host"),
  tags$div(id = "mod_host"),
  # The tabs after the first are not shown when the page loads.
  do.call(
    tabsetPanel,
    c(
      list(id = "tabs", tabPanel("Start", "Nothing here.")),
      lapply(names(makers), function(kind) tabPanel(paste("Tab", kind), map_box(paste0("tab_", kind), kind)))
    )
  ),
  checkboxInput("show_cond", "Show the conditional maps", FALSE),
  conditionalPanel("input.show_cond", lapply(names(makers), function(kind) map_box(paste0("cond_", kind), kind))),
  outer_mod_ui("wrap-mod"),
  verbatimTextOutput("dump")
)

server <- function(input, output, session) {
  output$grid <- sm_render(make_grid("Grid", theme_a))
  output$relay <- sm_render(make_relay("Relay", theme_a))
  output$dates <- sm_render(make_dates("Dates", theme_a))

  # Each change of kind draws the slot again, with a new output element in it.
  output$dyn_slot <- renderUI(tags$div(`data-kind` = input$dyn_kind, sm_output("dyn_map", height = "380px")))
  output$dyn_map <- sm_render({
    switch(
      input$dyn_kind,
      grid = make_grid("Dynamic grid", theme_b),
      relay = make_relay("Dynamic relay", theme_b),
      dates = make_dates("Dynamic dates", theme_b)
    )
  })

  sent <- reactiveVal(0L)
  wire_verbs(input, session, "grid", sent, folds = TRUE)
  for (id in c("relay", "dates", "dyn_map")) {
    wire_verbs(input, session, id, sent)
  }

  outer_mod_server("wrap-mod")

  # The maps inserted, in conditionalPanel(), in the hidden tabs, the added tab, the modals and the added modules.
  last_mod <- reactiveVal(NULL)
  lapply(names(makers), function(kind) {
    lapply(c("ins", "cond", "tab", "added", "modal"), function(place) {
      id <- paste0(place, "_", kind)
      output[[id]] <- sm_render(makers[[kind]](paste(place, kind), theme_b))
      wire_verbs(input, session, id, sent, folds = kind == "grid")
    })
    observeEvent(input[[paste0("insert_", kind)]], {
      box <- tags$div(id = paste0("ins_box_", kind), map_box(paste0("ins_", kind), kind))
      insertUI("#ins_host", ui = box)
    })
    observeEvent(input[[paste0("remove_", kind)]], removeUI(paste0("#ins_box_", kind), immediate = TRUE))
    observeEvent(input[[paste0("open_modal_", kind)]], {
      close <- actionButton("close_modal", "Close modal")
      showModal(modalDialog(map_box(paste0("modal_", kind), kind), footer = close, size = "l"))
    })
    observeEvent(input[[paste0("append_", kind)]], {
      appendTab("tabs", tabPanel("Added", map_box(paste0("added_", kind), kind)), select = TRUE)
    })
    observeEvent(input[[paste0("add_mod_", kind)]], {
      id <- paste("run", kind, input[[paste0("add_mod_", kind)]], sep = "-")
      insertUI("#mod_host", ui = added_mod_ui(id, kind))
      added_mod_server(id, kind)
      last_mod(id)
    })
  })
  observeEvent(input$close_modal, removeModal())
  observeEvent(input$remove_tab, {
    removeTab("tabs", "Added")
    updateTabsetPanel(session, "tabs", selected = "Start")
  })
  observeEvent(input$remove_mod, removeUI(paste0("#", last_mod(), "-box"), immediate = TRUE))

  places <- as.vector(outer(c("ins_", "cond_", "tab_", "added_", "modal_"), names(makers), paste0))
  maps <- c("grid", "relay", "dates", "dyn_map", places)
  picks <- do.call(reactiveValues, stats::setNames(rep(list(0L), length(maps)), maps))
  lapply(maps, function(id) {
    observeEvent(input[[paste0(id, "_pick")]], picks[[id]] <- picks[[id]] + 1L)
  })

  output$dump <- renderText({
    entries <- lapply(maps, function(id) {
      list(
        selected = input[[paste0(id, "_selected")]],
        hovered = input[[paste0(id, "_hovered")]],
        pick = input[[paste0(id, "_pick")]],
        state = input[[paste0(id, "_state")]],
        picks = jsonlite::unbox(picks[[id]])
      )
    })
    names(entries) <- maps
    entries$sent <- jsonlite::unbox(sent())
    as.character(jsonlite::toJSON(entries, null = "null", dataframe = "rows"))
  })
}

shinyApp(ui, server)
