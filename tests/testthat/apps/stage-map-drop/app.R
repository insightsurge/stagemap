# The app the browser tests of the default outside_click ("drop") drive: one map that lets go of a pick on a click
# outside it, and two buttons beside it whose observers send sm_select(). `dump` writes what the server saw as JSON.
library(shiny)
library(stagemap)

cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("Sow", "Water", "Pick"),
  stage = c("s1", "s2", "s3"),
  lane = "bed"
)

ui <- fluidPage(
  sm_output("map", "100%", "360px"),
  actionButton("select_b", "Select b"),
  actionButton("select_seen", "Select what is picked"),
  verbatimTextOutput("dump")
)

server <- function(input, output, session) {
  output$map <- sm_render(stage_map(cards))
  proxy <- sm_proxy("map", session)
  sent <- reactiveVal(0L)
  # What input$map_selected held when each button's observer ran.
  read <- reactiveVal(NULL)
  observeEvent(input$select_b, {
    sm_select(proxy, "b")
    sent(sent() + 1L)
  })
  observeEvent(input$select_seen, {
    read(input$map_selected)
    sm_select(proxy, input$map_selected)
    sent(sent() + 1L)
  })
  output$dump <- renderText(
    as.character(jsonlite::toJSON(
      list(selected = input$map_selected, read = read(), sent = jsonlite::unbox(sent())),
      null = "null"
    ))
  )
}

shinyApp(ui, server)
