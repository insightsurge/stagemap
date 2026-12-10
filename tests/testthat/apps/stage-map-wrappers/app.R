# The app the Shiny browser tests of board_map(), level_map() and date_map() drive
# (test-stage_map-wrappers-browser.R): plain outputs, renderUI(), insertUI()/removeUI(), static nested modules with
# hyphenated ids, and conditionalPanel(), each with map_theme(), the sm_* verbs and every input written as JSON.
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
# Only the level map has variants: a card that names one needs add_variants() on its map.
level_cards <- transform(cards, variants = c("v1,v2", "v1", "v1,v2", "v1"))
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

make_board <- function(title = "Board", theme = theme_a) {
  board_map(
    cards,
    lanes = lanes,
    columns = c("waiting", "active", "done"),
    title = title,
    theme = theme,
    focus_column = "owner",
    options = map_options(full_screen = TRUE, outside_click = "keep")
  ) |>
    add_links(links, kinds = kinds)
}

make_levels <- function(title = "Levels", theme = theme_a) {
  level_map(
    level_cards,
    stages,
    lanes,
    into = "c",
    title = title,
    theme = theme,
    focus_column = "owner",
    options = map_options(full_screen = TRUE, outside_click = "keep")
  ) |>
    add_links(links, kinds = kinds) |>
    add_variants(variants) |>
    sm_variant("v1")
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

inner_mod_ui <- function(id) {
  ns <- NS(id)
  tagList(
    sm_output(ns("map")),
    actionButton(ns("select_b"), "Select b"),
    actionButton(ns("light_ac"), "Light a and c"),
    actionButton(ns("filter_ann"), "Filter Ann"),
    verbatimTextOutput(ns("dump"))
  )
}

inner_mod_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$map <- sm_render(make_dates("Inner dates", theme_b))
    proxy <- sm_proxy("map")
    sent <- reactiveVal(0L)
    picks <- reactiveVal(0L)
    observeEvent(input$map_pick, picks(picks() + 1L))
    observeEvent(input$select_b, {
      sm_select(proxy, "b")
      sent(sent() + 1L)
    })
    observeEvent(input$light_ac, {
      sm_highlight(proxy, c("a", "c"))
      sent(sent() + 1L)
    })
    observeEvent(input$filter_ann, {
      sm_focus(proxy, values = "Ann")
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
  })
}

outer_mod_ui <- function(id) {
  ns <- NS(id)
  tagList(
    sm_output(ns("map")),
    actionButton(ns("select_a"), "Select a"),
    actionButton(ns("fold_wait"), "Fold waiting"),
    actionButton(ns("unfold_wait"), "Unfold waiting"),
    verbatimTextOutput(ns("dump")),
    inner_mod_ui(ns("inner-dates"))
  )
}

outer_mod_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    output$map <- sm_render(make_board("Module board", theme_a))
    proxy <- sm_proxy("map")
    sent <- reactiveVal(0L)
    picks <- reactiveVal(0L)
    observeEvent(input$map_pick, picks(picks() + 1L))
    observeEvent(input$select_a, {
      sm_select(proxy, "a")
      sent(sent() + 1L)
    })
    observeEvent(input$fold_wait, {
      sm_fold(proxy, stages = "waiting")
      sent(sent() + 1L)
    })
    observeEvent(input$unfold_wait, {
      sm_unfold(proxy, stages = "waiting")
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
    inner_mod_server("inner-dates")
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
  sm_output("board", height = "420px"),
  verb_buttons("board", folds = TRUE),
  sm_output("levels", height = "420px"),
  verb_buttons("levels"),
  sm_output("dates", height = "420px"),
  verb_buttons("dates"),
  selectInput("dyn_kind", "Dynamic wrapper", c("board", "levels", "dates")),
  uiOutput("dyn_slot"),
  verb_buttons("dyn_map"),
  actionButton("insert_wrap", "Insert wrapper"),
  actionButton("remove_wrap", "Remove wrapper"),
  actionButton("ins_select_b", "Select b in inserted"),
  tags$div(id = "wrap_host"),
  checkboxInput("show_cond", "Show conditional date map", FALSE),
  actionButton("cond_select_b", "Select b in conditional"),
  conditionalPanel("input.show_cond", sm_output("cond_dates", height = "360px")),
  outer_mod_ui("wrap-mod"),
  verbatimTextOutput("dump")
)

server <- function(input, output, session) {
  output$board <- sm_render(make_board("Board", theme_a))
  output$levels <- sm_render(make_levels("Levels", theme_a))
  output$dates <- sm_render(make_dates("Dates", theme_a))

  # Each change of kind draws the slot again, with a new output element in it.
  output$dyn_slot <- renderUI(tags$div(`data-kind` = input$dyn_kind, sm_output("dyn_map", height = "380px")))
  output$dyn_map <- sm_render({
    switch(
      input$dyn_kind,
      board = make_board("Dynamic board", theme_b),
      levels = make_levels("Dynamic levels", theme_b),
      dates = make_dates("Dynamic dates", theme_b)
    )
  })

  output$ins_map <- sm_render(make_levels("Inserted levels", theme_a))
  observeEvent(input$insert_wrap, insertUI("#wrap_host", ui = tags$div(id = "ins_wrap_box", sm_output("ins_map"))))
  observeEvent(input$remove_wrap, removeUI("#ins_wrap_box", immediate = TRUE))

  output$cond_dates <- sm_render(make_dates("Conditional dates", theme_b))

  sent <- reactiveVal(0L)
  wire_verbs <- function(id, folds = FALSE) {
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
      verb("fold", function() sm_fold(proxy, stages = "waiting", lanes = "code"))
      verb("unfold", function() sm_unfold(proxy, stages = "waiting", lanes = "code"))
    }
  }

  wire_verbs("board", folds = TRUE)
  wire_verbs("levels")
  wire_verbs("dates")
  wire_verbs("dyn_map")

  observeEvent(input$ins_select_b, {
    sm_select(sm_proxy("ins_map"), "b")
    sent(sent() + 1L)
  })
  observeEvent(input$cond_select_b, {
    sm_select(sm_proxy("cond_dates"), "b")
    sent(sent() + 1L)
  })

  outer_mod_server("wrap-mod")

  maps <- c("board", "levels", "dates", "dyn_map", "ins_map", "cond_dates")
  picks <- reactiveValues(board = 0L, levels = 0L, dates = 0L, dyn_map = 0L, ins_map = 0L, cond_dates = 0L)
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
