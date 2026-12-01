# The recipes app: pick a recipe, see its map, its pipe chain as clickable code, an Inspector for the argument you
# click, and its tables. Run it with shiny::runApp(system.file("examples", "recipes", package = "stagemap")); from a
# source checkout, load the package first with devtools::load_all().
#
# PAGE CONTRACT (step one of #151). The server (this file) and the page (www/recipes.js, www/recipes.css) meet here;
# keep these names.
#
# Element ids
#   #rc-picker     the recipe picker, a selectInput with input id `recipe`
#   #rc-map        the map, stage_map_output("map")
#   #rc-code       uiOutput("code"): <pre class="rc-code">, one <span class="rc-line"> per line; each span of
#                  recipe_code() is <span class="tok-<class>">; spans that share a key are wrapped together in
#                  <button type="button" class="rc-key" data-key="<key>">, with aria-pressed="true" on the selected one
#   #rc-inspector  uiOutput("inspector"): the panel beside the code; its controls are Shiny inputs named
#                  `arg_<name>` (such as `arg_layout`), drawn by the server for the selected argument
#   #rc-data       uiOutput("data"): read-only tables, each <table class="rc-table" data-table="<name>">; a cell that
#                  holds an id (recipe_id_columns()) is <td data-id="<refers>:<id>">
#   #rc-copy       the Copy button; it copies the text of #rc-copy-text, a hidden <pre> the server fills with the data
#                  frames and the chain as shown
#
# Inputs the page sends (Shiny.setInputValue)
#   rc_key    the data-key of the clicked .rc-key button, {priority: "event"}
#   rc_hover  "<refers>:<id>" while the pointer or focus is on a td[data-id], NULL when it leaves
#
# What the page does on its own
#   hover or focus on td[data-id] adds class rc-lit to every td with the same data-id; the server lights the card on
#   the map with stage_map_proxy("map") |> stage_map_highlight(<card ids>).

library(shiny) # nolint: undesirable_function_linter.

recipes <- new.env(parent = asNamespace("stagemap"))
sys.source("recipes.R", envir = recipes)

ui <- fluidPage(
  tags$head(
    tags$link(rel = "stylesheet", href = "recipes.css"),
    tags$script(src = "recipes.js")
  ),
  div(id = "rc-picker", selectInput("recipe", "Recipe", names(recipes$recipes_all()))),
  div(id = "rc-map", stagemap::stage_map_output("map")),
  div(id = "rc-code", uiOutput("code")),
  div(id = "rc-inspector", uiOutput("inspector")),
  div(id = "rc-data", uiOutput("data")),
  tags$button(id = "rc-copy", type = "button", class = "btn btn-default", "Copy"),
  tags$pre(id = "rc-copy-text", hidden = NA)
)

server <- function(input, output, session) {
  parts <- reactive(recipes$recipes_all()[[input$recipe]]$parts)
  output$map <- stagemap::render_stage_map(recipes$recipe_build(parts()))
}

shinyApp(ui, server)
