# The app the browser tests of the filter, the folds, the focus_column, flow, density and full screen drive: one map with a focus_column,
# flow and full screen, a compact one below it, a button for each verb of the filter and the folds, and a text output that writes the state as JSON (a vector is always an array),
# so a test reads what R saw.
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

build_map <- function(title, focus_column = "owner") {
  stage_map(
    cards,
    title = title,
    focus_column = focus_column,
    options = map_options(flow = "on", full_screen = TRUE, outside_click = "keep")
  ) |>
    add_links(
      data.frame(from = c("a", "b", "c"), to = c("b", "c", "d"), kind = c("hand", "hand", "send")),
      kinds = data.frame(id = c("hand", "send"), label = c("Handed over", "Sent"))
    )
}

ui <- fluidPage(
  sm_output("map", "100%", "520px"),
  sm_output("compact", "100%", "400px"),
  actionButton("by_owner", "Keep Ann"),
  actionButton("by_status", "Keep done"),
  actionButton("by_kind", "Keep sent"),
  actionButton("by_stage", "Keep the check stage"),
  actionButton("all", "Show all"),
  actionButton("fold", "Fold"),
  actionButton("unfold", "Unfold"),
  actionButton("fold_all", "Fold everything"),
  actionButton("unfold_all", "Unfold everything"),
  actionButton("redraw", "Draw the map again"),
  actionButton("no_lens", "Draw without the focus_column"),
  actionButton("other_lens", "Draw with another focus_column"),
  verbatimTextOutput("dump")
)

server <- function(input, output, session) {
  focus_column <- reactiveVal("owner")
  observeEvent(input$no_lens, focus_column(NULL))
  observeEvent(input$other_lens, focus_column("label"))
  output$map <- sm_render(build_map(paste("Map", input$redraw), focus_column()))
  output$compact <- sm_render(stage_map(cards, options = map_options(density = "compact", outside_click = "keep")))
  proxy <- sm_proxy("map", session)
  sent <- reactiveVal(0L)
  verb <- function(button, action) {
    observeEvent(input[[button]], {
      action()
      sent(sent() + 1L)
    })
  }
  verb("by_owner", function() sm_focus(proxy, values = "Ann"))
  verb("by_status", function() sm_focus(proxy, statuses = "done"))
  verb("by_kind", function() sm_focus(proxy, kinds = "send"))
  verb("by_stage", function() sm_focus(proxy, values = "check", column = "stage"))
  verb("all", function() sm_focus(proxy))
  verb("fold", function() sm_fold(proxy, stages = "write", lanes = "code"))
  verb("unfold", function() sm_unfold(proxy, stages = "write", lanes = "code"))
  verb("fold_all", function() sm_fold(proxy, stages = TRUE, lanes = TRUE))
  verb("unfold_all", function() sm_unfold(proxy, stages = TRUE, lanes = TRUE))
  # How many times the reader's pick changed: a filter, a fold and full screen are not picks.
  picks <- reactiveVal(0L)
  observeEvent(input$map_pick, picks(picks() + 1L))
  output$dump <- renderText(
    as.character(jsonlite::toJSON(
      list(state = input$map_state, sent = jsonlite::unbox(sent()), picks = jsonlite::unbox(picks())),
      null = "null"
    ))
  )
}

shinyApp(ui, server)
