# A demo app for the stage map in Shiny, to try every function by hand. Run it with stagemap_example("shiny-demo"); from
# a source checkout, load the package first with devtools::load_all().
# The project is made up: a small garden shed, built in four stages. Everything here runs offline.
# An app attaches the packages it uses.
library(shiny) # nolint: undesirable_function_linter.
if (!"package:stagemap" %in% search()) {
  library(stagemap) # nolint: undesirable_function_linter.
}

# --- The made-up project ---------------------------------------------------------------------------------------

cards <- data.frame(
  id = c("plan", "permit", "base", "frame", "roof", "paint", "inspect", "handover"),
  label = c(
    "Draw the plan",
    "Ask for a permit",
    "Lay the base",
    "Build the frame",
    "Fit the roof",
    "Paint it",
    "Inspection",
    "Hand over the keys"
  ),
  stage = c("plan", "plan", "build", "build", "build", "finish", "check", "check"),
  lane = c("design", "paper", "build", "build", "build", "build", "paper", "paper"),
  status = c("done", "done", "done", "active", "waiting", "waiting", "waiting", "waiting"),
  zone = c(NA, NA, NA, NA, NA, NA, "signoff", "signoff"),
  variants = c(NA, NA, NA, NA, NA, "full", NA, NA),
  subtitle = c("Ana", "Ben", "Cho", "Cho", "Dev", "Eli", "Ben", "Ana")
)
stages <- data.frame(
  id = c("plan", "build", "finish", "check"),
  label = c("Plan", "Build", "Finish", "Check"),
  text = c("Where the shed goes, and what it needs.", "The shed takes shape.", "Paint and trim.", "Sign-off."),
  date = c("2026-03-02", "2026-03-03", "2026-03-04", "2026-03-05")
)
lanes <- data.frame(id = c("design", "paper", "build"), label = c("Design", "Paperwork", "Building"))
links <- data.frame(
  from = c("plan", "plan", "permit", "base", "frame", "roof", "paint", "inspect"),
  to = c("permit", "base", "base", "frame", "roof", "paint", "inspect", "handover"),
  kind = c("hand", NA, "hand", NA, NA, NA, "check", "check"),
  # What travels along each link, which the relay layout draws
  item = c("drawings", NA, "drawings", "shed", "shed", "shed", "shed", "shed")
)
items <- data.frame(
  id = c("drawings", "shed"),
  label = c("Shed drawings", "The shed"),
  group = c("Paper", "Building")
)
kinds <- data.frame(
  id = c("hand", "check"),
  label = c("Handed over", "Needs a check"),
  line = c("dashed", "dotted")
)
moments <- data.frame(
  id = c("s1", "s2", "s3"),
  label = c("Start", "Frame goes up", "Finish"),
  stage = c("plan", "build", "check")
)
changes <- data.frame(moment = c("s2", "s3"), card = c("frame", "roof"), status = c("done", "active"))
zones <- data.frame(id = "signoff", label = "Needs sign-off", text = "Two people read it before the keys change hands.")
variants <- data.frame(id = c("full", "basic"), label = c("Full finish", "Basic finish"))

# The map for a layout: the grid draws every kind of data; "levels" flows each lane into one card and has variants;
# "dates" draws a table of lanes by stages, one stage a day; "relay" has no lanes and lists on each card the items that
# stay there.
build_map <- function(layout) {
  base <- if (identical(layout, "relay")) {
    relay_map(
      cards[setdiff(names(cards), "lane")],
      stages[setdiff(names(stages), "date")],
      title = "Garden shed",
      options = map_options(outside_click = "keep", item_rows = TRUE)
    )
  } else if (identical(layout, "levels")) {
    stage_map(
      cards,
      stages,
      lanes,
      title = "Garden shed",
      layout = "levels",
      into = "handover",
      options = map_options(outside_click = "keep")
    )
  } else {
    stage_map(
      cards,
      stages,
      lanes,
      title = "Garden shed",
      layout = layout,
      options = map_options(outside_click = "keep")
    )
  }
  base |>
    add_links(links, kinds = kinds) |>
    add_zones(zones) |>
    add_moments(moments, changes = changes) |>
    add_variants(variants) |>
    add_items(items) |>
    sm_variant("full")
}

# --- Trace questions: sm_trace() and sm_unlinked() ------------------------------------------------------------------
# The buttons below light the answers of sm_trace() and sm_unlinked() with sm_highlight().
stage_choices <- setNames(stages$id, stages$label)

# --- The page -------------------------------------------------------------------------------------------------------

ui <- fluidPage(
  # Put the map above the controls on narrow screens.
  tags$head(tags$style(HTML(
    "@media (max-width: 767.98px) {
      .container-fluid > .row { display: flex; flex-direction: column; }
      .container-fluid > .row > [role='main'] { order: -1; }
    }"
  ))),
  titlePanel("stagemap: the shed demo"),
  sidebarLayout(
    sidebarPanel(
      width = 4,
      h4("Draw"),
      selectInput("layout", "Layout", c("grid", "levels", "dates", "relay")),
      h4("Choose cards"),
      selectInput(
        "ids",
        "Cards for the buttons (empty: the card picked on the map)",
        setNames(cards$id, cards$label),
        multiple = TRUE
      ),
      h4("Verbs"),
      actionButton("select", "Select"),
      actionButton("highlight", "Highlight"),
      actionButton("clear", "Let go of both"),
      br(),
      br(),
      actionButton("show", "Show"),
      actionButton("hide", "Hide"),
      br(),
      br(),
      textInput("reason", "Reason for a disabled card", "Waiting for the permit"),
      actionButton("enable", "Enable"),
      actionButton("disable", "Disable"),
      h4("Trace"),
      selectInput("direction", "Direction", c("downstream", "upstream", "both")),
      actionButton("trace", "Trace from the chosen cards"),
      actionButton("orphans", "Cards with no link"),
      selectInput("missing_stage", "Cards of this stage ...", stage_choices, selected = "check"),
      selectInput("missing_linked", "... with no link to this stage", stage_choices, selected = "build"),
      actionButton("missing", "Find the gaps"),
      # A long answer wraps inside the box instead of running off its right edge.
      textOutput(
        "trace_note",
        container = function(...) tags$pre(style = "white-space: pre-wrap; overflow-wrap: anywhere;", ...)
      )
    ),
    mainPanel(
      width = 8,
      sm_output("shed", "100%", "560px"),
      h4("What the server reads"),
      h5("input$shed_selected"),
      verbatimTextOutput("selected"),
      h5("input$shed_hovered (experimental)"),
      verbatimTextOutput("hovered"),
      h5("input$shed_pick"),
      verbatimTextOutput("pick"),
      h5("input$shed_state"),
      verbatimTextOutput("state")
    )
  )
)

server <- function(input, output, session) {
  output$shed <- sm_render(build_map(input$layout))
  proxy <- sm_proxy("shed", session)
  note <- reactiveVal("")
  choose_note <- "Choose cards first: pick a card on the map or in the list above."

  # Run an action on the cards in the list or, when the list is empty, the cards picked on the map. With neither, the
  # note asks for cards.
  with_chosen_ids <- function(action) {
    ids <- if (length(input$ids) > 0L) input$ids else input$shed_selected
    if (length(ids) == 0L) {
      note(choose_note)
      return(invisible(NULL))
    }
    if (identical(note(), choose_note)) {
      note("")
    }
    action(ids)
  }

  observeEvent(input$select, with_chosen_ids(function(ids) sm_select(proxy, ids)))
  observeEvent(input$highlight, with_chosen_ids(function(ids) sm_highlight(proxy, ids)))
  observeEvent(input$clear, {
    sm_select(proxy, NULL)
    sm_highlight(proxy, NULL)
  })
  observeEvent(input$show, with_chosen_ids(function(ids) sm_show(proxy, ids)))
  observeEvent(input$hide, with_chosen_ids(function(ids) sm_hide(proxy, ids)))
  observeEvent(input$enable, with_chosen_ids(function(ids) sm_enable(proxy, ids)))
  observeEvent(input$disable, {
    with_chosen_ids(function(ids) {
      if (!nzchar(trimws(input$reason))) {
        note("Give a reason first.")
        return(invisible(NULL))
      }
      sm_disable(proxy, ids, input$reason)
    })
  })

  # The trace buttons.
  show_trace <- function(ids, what) {
    sm_highlight(proxy, ids)
    note(sprintf("%s: %s", what, if (length(ids) > 0L) paste(ids, collapse = ", ") else "none"))
  }
  # An error from a trace call is shown in the note; left alone, it would end the session.
  show_errors <- function(code) {
    tryCatch(code, error = function(e) note(paste("Could not answer:", conditionMessage(e))))
  }
  observeEvent(input$trace, {
    with_chosen_ids(function(ids) {
      show_errors({
        reached <- sm_trace(build_map(input$layout), ids, direction = input$direction)
        show_trace(reached$id, "Reached")
      })
    })
  })
  observeEvent(input$orphans, {
    show_errors({
      loose <- sm_unlinked(build_map(input$layout))
      show_trace(loose$id, "No link")
    })
  })
  observeEvent(input$missing, {
    req(input$missing_stage, input$missing_linked)
    show_errors({
      gaps <- sm_unlinked(
        build_map(input$layout),
        stages = input$missing_stage,
        linked_to = input$missing_linked
      )
      show_trace(gaps$id, "Missing a link")
    })
  })
  output$trace_note <- renderText(note())

  output$selected <- renderPrint(input$shed_selected)
  output$hovered <- renderPrint(input$shed_hovered)
  output$pick <- renderPrint(str(input$shed_pick))
  output$state <- renderPrint(str(input$shed_state))
}

shinyApp(ui, server)
