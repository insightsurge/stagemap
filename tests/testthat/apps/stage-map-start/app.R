# A map whose first draw the state verbs set (a pick, a fold, a focus and a moment) before Shiny draws it, with every
# input the package gives the server written as JSON, so a test reads what R saw at the first draw.
library(shiny)
library(stagemap)

map <- stage_map(
  data.frame(id = c("a", "b", "c"), label = c("A", "B", "C"), stage = c("s", "t", "t"), lane = c("l", "l", "m")),
  stages = data.frame(id = c("s", "t"), label = c("S", "T")),
  lanes = data.frame(id = c("l", "m"), label = c("L", "M")),
  options = map_options(outside_click = "keep")
) |>
  add_links(data.frame(from = "a", to = "b")) |>
  add_moments(data.frame(id = c("one", "two"), label = c("One", "Two"))) |>
  sm_select("b") |>
  sm_fold(lanes = "m") |>
  sm_focus(statuses = "done") |>
  sm_moment("two")

ui <- fluidPage(sm_output("map", "100%", "480px"), verbatimTextOutput("dump"))

server <- function(input, output, session) {
  output$map <- sm_render(map)
  picks <- reactiveVal(0L)
  observeEvent(input$map_pick, picks(picks() + 1L))
  output$dump <- renderText(
    as.character(jsonlite::toJSON(
      list(
        selected = input$map_selected,
        pick = input$map_pick,
        state = input$map_state,
        picks = jsonlite::unbox(picks())
      ),
      null = "null",
      dataframe = "rows"
    ))
  )
}

shinyApp(ui, server)
