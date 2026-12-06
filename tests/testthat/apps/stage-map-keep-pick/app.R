# The app for the browser tests of a kept pick: a map with numeric ids, a card with no status and steps that hide, move
# and restyle cards. It has a button for the verbs that fold it and select in it, and a text output that writes what the
# server saw as JSON (a vector is always an array, and NULL is null).
library(shiny)
library(stagemap)

# A repair bench: items come in, are worked on and leave. `folded` draws the map with the "in" stage folded.
build_map <- function(folded = FALSE) {
  cards <- data.frame(
    id = 1:5,
    label = c("Radio", "Lamp", "Kettle", "Clock", "Fan"),
    stage = c("in", "bench", "bench", "out", "in"),
    lane = c("desk", "desk", "floor", "desk", "floor"),
    status = c("done", "running", "waiting", "done", NA)
  )
  stages <- data.frame(id = c("in", "bench", "out"), label = c("In", "Bench", "Out"), folded = c(folded, FALSE, FALSE))
  stage_map(cards, stages, data.frame(id = c("desk", "floor"), label = c("Desk", "Floor"))) |>
    add_links(data.frame(from = c(1, 2, 3), to = c(2, 4, 4))) |>
    add_steps(
      data.frame(id = c("start", "gone", "moved"), label = c("Start", "Gone", "Moved")),
      changes = data.frame(
        step = c("gone", "moved", "moved"),
        card = c(2, 2, 3),
        status = c(NA, "failed", NA),
        stage = c(NA, NA, "out"),
        hidden = c(TRUE, FALSE, NA)
      )
    )
}

ui <- fluidPage(
  sm_output("map", "100%", "520px"),
  actionButton("select_2", "Select 2"),
  actionButton("fold_bench", "Fold the bench"),
  actionButton("unfold_all", "Unfold all"),
  actionButton("select_state", "Select what the state holds"),
  actionButton("hide_1", "Hide 1"),
  actionButton("hide_2", "Hide 2"),
  actionButton("fold_by_data", "Draw the map again with a stage folded"),
  verbatimTextOutput("dump")
)

server <- function(input, output, session) {
  folded <- reactiveVal(FALSE)
  output$map <- sm_render(build_map(folded()))
  proxy <- sm_proxy("map", session)
  # Every pick the server gets, counted, and every change of the selection.
  picks <- reactiveVal(0L)
  observeEvent(input$map_pick, picks(picks() + 1L))
  selected_runs <- reactiveVal(0L)
  observeEvent(input$map_selected, selected_runs(selected_runs() + 1L), ignoreNULL = FALSE)
  sent <- reactiveVal(0L)
  verb <- function(button, action) {
    observeEvent(input[[button]], {
      action()
      sent(sent() + 1L)
    })
  }
  verb("select_2", function() sm_select(proxy, 2))
  verb("fold_bench", function() sm_fold(proxy, stages = "bench"))
  verb("unfold_all", function() sm_unfold(proxy, stages = TRUE))
  verb("select_state", function() sm_select(proxy, input$map_state$selected))
  verb("hide_1", function() sm_hide(proxy, 1))
  verb("hide_2", function() sm_hide(proxy, 2))
  observeEvent(input$fold_by_data, folded(TRUE))
  output$dump <- renderText(
    as.character(jsonlite::toJSON(
      list(
        selected = input$map_selected,
        pick = input$map_pick,
        state = input$map_state,
        picks = jsonlite::unbox(picks()),
        sent = jsonlite::unbox(sent()),
        selected_runs = jsonlite::unbox(selected_runs()),
        folded_by_data = jsonlite::unbox(folded())
      ),
      null = "null",
      dataframe = "rows"
    ))
  )
}

shinyApp(ui, server)
