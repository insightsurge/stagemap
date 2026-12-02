# The app the browser tests of the filter, the folds, the lens, flow, density and full screen drive: one map with a lens,
# flow and full screen, a compact one below it, a button for each verb of the filter and the folds, and a text output that writes the state as JSON (a vector is always an array),
# so a test reads what R saw.
library(shiny)
library(stagemap)

cards <- data.frame(
  id = c("a", "b", "c", "d"),
  label = c("Draft", "Review", "Publish", "Archive"),
  stage = c("write", "check", "check", "ship"),
  lane = c("docs", "docs", "code", "code"),
  status = c("done", "running", "waiting", "waiting"),
  owner = c("Ann", "Ann", "Bo", "Bo")
)

build_map <- function(title) {
  stage_map(cards, title = title, flow = TRUE, lens = "owner", full_screen = TRUE) |>
    add_links(
      data.frame(from = c("a", "b", "c"), to = c("b", "c", "d"), kind = c("hand", "hand", "send")),
      kinds = data.frame(id = c("hand", "send"), label = c("Handed over", "Sent"))
    )
}

ui <- fluidPage(
  stage_map_output("map", "100%", "520px"),
  stage_map_output("compact", "100%", "400px"),
  actionButton("by_owner", "Keep Ann"),
  actionButton("by_status", "Keep done"),
  actionButton("by_kind", "Keep sent"),
  actionButton("by_stage", "Keep the check stage"),
  actionButton("all", "Show all"),
  actionButton("fold", "Fold"),
  actionButton("unfold", "Unfold"),
  actionButton("redraw", "Draw the map again"),
  verbatimTextOutput("dump")
)

server <- function(input, output, session) {
  output$map <- render_stage_map(build_map(paste("Map", input$redraw)))
  output$compact <- render_stage_map(stage_map(cards, density = "compact"))
  proxy <- stage_map_proxy("map", session)
  sent <- reactiveVal(0L)
  verb <- function(button, action) {
    observeEvent(input[[button]], {
      action()
      sent(sent() + 1L)
    })
  }
  verb("by_owner", function() stage_map_filter(proxy, values = "Ann"))
  verb("by_status", function() stage_map_filter(proxy, statuses = "done"))
  verb("by_kind", function() stage_map_filter(proxy, kinds = "send"))
  verb("by_stage", function() stage_map_filter(proxy, values = "check", by = "stage"))
  verb("all", function() stage_map_filter(proxy))
  verb("fold", function() stage_map_fold(proxy, stages = "write", lanes = "code"))
  verb("unfold", function() stage_map_unfold(proxy, stages = "write", lanes = "code"))
  output$dump <- renderText(
    as.character(jsonlite::toJSON(list(state = input$map_state, sent = jsonlite::unbox(sent())), null = "null"))
  )
}

shinyApp(ui, server)
