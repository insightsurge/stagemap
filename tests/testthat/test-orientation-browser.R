skip_without_chrome()

# Shiny app wrapper that serves a pre-built map widget and records every pick, selection, state and log count as JSON.
orientation_app_dir <- function(widget, env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  saveRDS(widget, file.path(dir, "widget.rds"))
  writeLines(
    c(
      "library(shiny)",
      "library(stagemap)",
      "widget <- readRDS('widget.rds')",
      "ui <- fluidPage(",
      "  sm_output('map', width = '100%', height = '760px'),",
      "  verbatimTextOutput('dump')",
      ")",
      "server <- function(input, output, session) {",
      "  output$map <- sm_render(widget)",
      "  picks <- reactiveVal(0L)",
      "  observeEvent(input$map_pick, picks(picks() + 1L))",
      "  output$dump <- renderText({",
      "    as.character(jsonlite::toJSON(",
      "      list(",
      "        selected = input$map_selected,",
      "        pick = input$map_pick,",
      "        state = input$map_state,",
      "        picks = jsonlite::unbox(picks())",
      "      ),",
      "      null = 'null',",
      "      dataframe = 'rows'",
      "    ))",
      "  })",
      "}",
      "shinyApp(ui, server)"
    ),
    file.path(dir, "app.R")
  )
  dir
}

# Reads the JSON dump emitted by orientation_app_dir().
orientation_seen <- function(app) {
  jsonlite::fromJSON(app$get_js("document.getElementById('dump').textContent"), simplifyVector = FALSE)
}

# Waits until `condition` holds on the parsed dump `d`.
orientation_wait <- function(app, condition) {
  wait_page(
    app,
    sprintf(
      "(() => { try { const d = JSON.parse(document.getElementById('dump').textContent); return Boolean(%s); } catch (e) { return false; } })()",
      condition
    )
  )
}

# Clicks a target selector inside `#map` using real mouse events at wait_spot() and waits for `picks` to advance.
orientation_click <- function(app, selector) {
  before <- orientation_seen(app)$picks
  spot <- wait_spot(app, selector)
  session <- app$get_chromote_session()
  for (type in c("mousePressed", "mouseReleased")) {
    session$Input$dispatchMouseEvent(
      type = type,
      x = spot[[1L]],
      y = spot[[2L]],
      button = "left",
      clickCount = 1L
    )
  }
  orientation_wait(app, sprintf("d.picks === %d", before + 1L))
  page_settle(app)
  list(
    seen = orientation_seen(app),
    say = app$get_js("document.querySelector('#map .v-sm-say')?.textContent.trim() || ''"),
    detail = app$get_js("document.querySelector('#map .sm-detail')?.textContent.trim() || ''")
  )
}

# Runs one orientation of a map inside a real Shiny app: captures structure, scripted clicks and arrow-key moments.
run_orientation_case <- function(widget, script, arrows, env = parent.frame()) {
  dir <- orientation_app_dir(widget, env = env)
  app <- app_driver(dir, env = env, width = 1200, height = 900)
  wait_page(app, "document.querySelectorAll('#map [data-card]').length > 0")
  orientation_wait(app, "d.state !== null")

  structure <- read_structure(list(session = app$get_chromote_session()), id = "map")
  lanes_boxes <- jsonlite::fromJSON(
    app$get_js(
      "JSON.stringify([...document.querySelectorAll('#map .v-sm-lane')].map((lane) => {
         const b = lane.getBoundingClientRect();
         return { text: lane.textContent.trim(), x: Math.round(b.x), y: Math.round(b.y) };
       }))"
    ),
    simplifyVector = FALSE
  )

  # Run the scripted click sequence (card, card, stage, card while stage stays, card unpick, stage unpick).
  clicks <- lapply(script, function(moment) {
    res <- orientation_click(app, moment$selector)
    list(
      moment = moment$name,
      pick = res$seen$pick,
      selected = res$seen$selected,
      state_selected = res$seen$state$ids,
      state_stage = res$seen$state$stage,
      say = res$say,
      detail = res$detail
    )
  })

  # Clear any remaining selection before checking arrow-key navigation.
  app$run_js(
    sprintf("document.querySelector('#map [data-card=\"%s\"]').focus({ preventScroll: true })", arrows$start)
  )
  wait_page(
    app,
    sprintf("document.activeElement?.dataset?.card === '%s'", arrows$start)
  )

  arrow_trace <- character()
  for (key in arrows$keys) {
    press_key(app, key)
    page_settle(app)
    arrow_trace <- c(
      arrow_trace,
      app$get_js("document.activeElement?.dataset?.card || ''")
    )
  }

  # The pickable marks of lines (a trunk's or a fold's badge) the drawing has, each a Tab stop.
  line_marks <- app$get_js(
    "[...document.querySelectorAll('#map .v-sm-linkpick')].filter((n) => n.tabIndex >= 0 && n.getClientRects().length > 0).length"
  )

  logs <- app$get_logs()
  errors <- logs$message[logs$level %in% c("error", "warning") & logs$location == "chromote"]
  list(
    structure = structure,
    line_marks = line_marks,
    lanes_boxes = lanes_boxes,
    clicks = clicks,
    arrow_trace = arrow_trace,
    errors = errors
  )
}

# Compares the landscape and portrait results on structure, focus order, screen-reader text and Shiny pick values.
expect_same_across_orientations <- function(landscape, portrait, expect_say = TRUE) {
  expect_identical(portrait$errors, character())
  expect_identical(landscape$errors, character())
  expect_identical(grep("(no card)", unlist(portrait$structure$links), fixed = TRUE, value = TRUE), character())

  card_facts <- function(x) lapply(x$structure$cards, function(c) list(id = c$id, name = c$name))
  stage_facts <- function(x) lapply(x$structure$stages, function(st) list(id = st$id, text = st$text, name = st$name))
  fold_facts <- function(x) lapply(x$structure$folds, function(f) list(id = f$id, open = f$open, name = f$name))
  group_facts <- function(x) lapply(x$structure$groups, function(g) list(id = g$id, shows = g$shows))

  expect_identical(card_facts(portrait), card_facts(landscape))
  expect_identical(stage_facts(portrait), stage_facts(landscape))
  expect_identical(portrait$structure$lanes, landscape$structure$lanes)
  expect_identical(portrait$structure$links, landscape$structure$links)
  expect_identical(fold_facts(portrait), fold_facts(landscape))
  expect_identical(group_facts(portrait), group_facts(landscape))
  # Every pickable mark is a Tab stop, and the two orientations draw different trunks: the other stops match, and each
  # orientation has one stop for each line mark it draws.
  line_stop <- function(x) startsWith(as.character(unlist(x$structure$focus)), "g \"Pick ")
  expect_identical(portrait$structure$focus[!line_stop(portrait)], landscape$structure$focus[!line_stop(landscape)])
  for (x in list(landscape, portrait)) {
    expect_identical(sum(line_stop(x)), as.integer(x$line_marks))
  }
  expect_identical(portrait$structure$label, landscape$structure$label)
  expect_identical(portrait$structure$summary, landscape$structure$summary)
  expect_identical(portrait$clicks, landscape$clicks)
  expect_true(any(nzchar(vapply(landscape$clicks, function(cl) cl$detail, ""))))
  if (isTRUE(expect_say)) {
    expect_true(any(nzchar(vapply(landscape$clicks, function(cl) cl$say, ""))))
  }

  # Stages run left-to-right in landscape and top-to-bottom in portrait.
  stage_pos <- function(x, axis) vapply(x$structure$stages, function(st) st$box[[axis]], 0)
  expect_true(all(diff(stage_pos(landscape, 1L)) > 0))
  expect_true(all(diff(stage_pos(portrait, 2L)) > 0))

  # Lanes run top-to-bottom in landscape and left-to-right in portrait.
  lane_x <- function(x) vapply(x$lanes_boxes, function(l) l$x, 0)
  lane_y <- function(x) vapply(x$lanes_boxes, function(l) l$y, 0)
  expect_true(all(diff(lane_y(landscape)) > 0))
  expect_true(all(diff(lane_x(portrait)) > 0))
}

describe("orientation across map functions in a browser", {
  it("covers every exported map function", {
    exported <- grep("_map$", getNamespaceExports("stagemap"), value = TRUE)
    expect_setequal(exported, c("stage_map", "board_map", "level_map", "date_map", "relay_map"))
  })

  it("keeps structure, focus, screen-reader text, Shiny picks and course arrows consistent for stage_map() grid", {
    # Domain 1: parcel depot sorting across 3 stages x 2 lanes with zone and typed links.
    cards <- data.frame(
      id = c("p1", "p2", "p3", "p4", "p5", "p6"),
      label = c("Scan label", "Sort local", "Load van", "Weigh crate", "Sort trunk", "Seal lorry"),
      stage = c("intake", "sort", "dispatch", "intake", "sort", "dispatch"),
      lane = c("local", "local", "local", "trunk", "trunk", "trunk"),
      status = c("done", "active", "waiting", "done", "waiting", "waiting"),
      zone = c(NA, "hold", "hold", NA, NA, NA)
    )
    stages <- data.frame(
      id = c("intake", "sort", "dispatch"),
      label = c("Intake", "Sorting", "Dispatch"),
      text = c("Receiving dock.", "Route allocation.", "Outbound bays.")
    )
    lanes <- data.frame(id = c("local", "trunk"), label = c("Local vans", "Trunk haul"))
    links <- data.frame(
      from = c("p1", "p2", "p4", "p5", "p1"),
      to = c("p2", "p3", "p5", "p6", "p5"),
      kind = c("move", "move", "move", "move", "split")
    )
    kinds <- data.frame(
      id = c("move", "split"),
      label = c("Moved on", "Cross-sorted"),
      line = c("solid", "dashed")
    )
    zones <- data.frame(id = "hold", label = "Customs hold", text = "Inspect paperwork before release.")

    make_depot <- function(ori) {
      stage_map(cards, stages, lanes, title = "Parcel depot", options = map_options(orientation = ori)) |>
        add_links(links, kinds = kinds) |>
        add_zones(zones)
    }

    script <- list(
      list(name = "pick p1", selector = "#map [data-card=\"p1\"] .v-sm-card"),
      list(name = "switch to p5", selector = "#map [data-card=\"p5\"] .v-sm-card"),
      list(name = "pick stage sort", selector = "#map [data-stage=\"sort\"]"),
      list(name = "pick p1 while stage stays", selector = "#map [data-card=\"p1\"] .v-sm-card"),
      list(name = "unpick p1 while stage stays", selector = "#map [data-card=\"p1\"] .v-sm-card"),
      list(name = "clear stage sort", selector = "#map [data-stage=\"sort\"]")
    )

    landscape <- run_orientation_case(
      make_depot("landscape"),
      script,
      list(start = "p1", keys = c("ArrowRight", "ArrowRight", "ArrowLeft", "ArrowDown", "ArrowUp"))
    )
    portrait <- run_orientation_case(
      make_depot("portrait"),
      script,
      list(start = "p1", keys = c("ArrowDown", "ArrowDown", "ArrowUp", "ArrowRight", "ArrowLeft"))
    )

    expect_same_across_orientations(landscape, portrait)
    expect_identical(landscape$arrow_trace, c("p2", "p3", "p2", "p5", "p2"))
    expect_identical(portrait$arrow_trace, c("p2", "p3", "p2", "p5", "p2"))
  })

  it("keeps structure, focus, screen-reader text and Shiny picks consistent with folded stages and bundled links", {
    # Domain 2: library bookbinding pipeline with stacked cell, bundled trunk and a folded stage.
    cards <- data.frame(
      id = c("b1", "b2", "b3", "b4", "b5", "b6"),
      label = c("Receive folio", "Check spine", "Collate pages", "Sew binding", "Press cover", "Shelve volume"),
      stage = c("intake", "intake", "intake", "bind", "bind", "shelve"),
      lane = c("repair", "repair", "archive", "repair", "archive", "archive"),
      status = c("done", "done", "active", "waiting", "waiting", "waiting")
    )
    stages <- data.frame(
      id = c("intake", "bind", "shelve"),
      label = c("Intake", "Binding", "Shelving"),
      text = c("Parcel bench check.", "Sewing and press.", "Archive shelf."),
      folded = c(FALSE, FALSE, TRUE)
    )
    lanes <- data.frame(id = c("repair", "archive"), label = c("Repair bench", "Archive vault"))
    links <- data.frame(
      from = c("b1", "b1", "b1", "b4"),
      to = c("b4", "b5", "b6", "b6"),
      kind = rep("route", 4L)
    )
    kinds <- data.frame(id = "route", label = "Routed")

    make_bindery <- function(ori) {
      stage_map(
        cards,
        stages,
        lanes,
        title = "Bookbinding",
        options = map_options(orientation = ori, bundle_links = "trunk")
      ) |>
        add_links(links, kinds = kinds)
    }

    script <- list(
      list(name = "pick b1", selector = "#map [data-card=\"b1\"] .v-sm-card"),
      list(name = "switch to b4", selector = "#map [data-card=\"b4\"] .v-sm-card"),
      list(name = "unpick b4", selector = "#map [data-card=\"b4\"] .v-sm-card")
    )

    landscape <- run_orientation_case(
      make_bindery("landscape"),
      script,
      list(start = "b1", keys = c("ArrowRight", "ArrowLeft"))
    )
    portrait <- run_orientation_case(
      make_bindery("portrait"),
      script,
      list(start = "b1", keys = c("ArrowDown", "ArrowDown", "ArrowUp", "ArrowUp"))
    )

    expect_same_across_orientations(landscape, portrait)
    expect_identical(landscape$arrow_trace, c("b4", "b1"))
    expect_identical(portrait$arrow_trace, c("b2", "b4", "b2", "b1"))
  })

  it("keeps structure, focus, screen-reader text, Shiny picks and course arrows consistent for board_map()", {
    # Domain 3: bakery kitchen board with custom statuses and links across 3 status stages x 2 lanes.
    cards <- data.frame(
      id = c("k1", "k2", "k3", "k4", "k5", "k6"),
      label = c("Croissant dough", "Brioche proof", "Sourdough bake", "Tart shells", "Eclair glaze", "Rye loaf"),
      lane = c("pastry", "pastry", "pastry", "hearth", "hearth", "hearth"),
      status = c("waiting", "active", "done", "waiting", "active", "done")
    )
    lanes <- data.frame(id = c("pastry", "hearth"), label = c("Pastry bench", "Deck ovens"))
    links <- data.frame(from = c("k1", "k2", "k4", "k5"), to = c("k2", "k3", "k5", "k6"))

    make_bakery <- function(ori) {
      board_map(
        cards,
        lanes = lanes,
        columns = c("waiting", "active", "done"),
        statuses = c(waiting = "Queued", active = "In oven", done = "Cooled"),
        title = "Morning bake",
        options = map_options(orientation = ori)
      ) |>
        add_links(links)
    }

    script <- list(
      list(name = "pick k1", selector = "#map [data-card=\"k1\"] .v-sm-card"),
      list(name = "switch to k5", selector = "#map [data-card=\"k5\"] .v-sm-card"),
      list(name = "pick k3", selector = "#map [data-card=\"k3\"] .v-sm-card"),
      list(name = "unpick k3", selector = "#map [data-card=\"k3\"] .v-sm-card")
    )

    landscape <- run_orientation_case(
      make_bakery("landscape"),
      script,
      list(start = "k1", keys = c("ArrowRight", "ArrowRight", "ArrowLeft", "ArrowDown", "ArrowUp"))
    )
    portrait <- run_orientation_case(
      make_bakery("portrait"),
      script,
      list(start = "k1", keys = c("ArrowDown", "ArrowDown", "ArrowUp", "ArrowRight", "ArrowLeft"))
    )

    expect_same_across_orientations(landscape, portrait, expect_say = FALSE)
    expect_identical(landscape$arrow_trace, c("k2", "k3", "k2", "k5", "k2"))
    expect_identical(portrait$arrow_trace, c("k2", "k3", "k2", "k5", "k2"))
  })

  it("warns of portrait for layouts that do not draw both ways, and draws them in landscape", {
    cards <- data.frame(
      id = c("a", "b"),
      label = c("Mill grain", "Bake loaf"),
      stage = c("prep", "oven"),
      lane = "hearth"
    )
    days <- data.frame(
      id = c("prep", "oven"),
      label = c("Prep", "Oven"),
      date = as.Date(c("2026-05-04", "2026-05-05"))
    )

    for (call in list(
      function() level_map(cards, into = "b", options = map_options(orientation = "portrait")),
      function() date_map(cards, days, options = map_options(orientation = "portrait")),
      function() stage_map(cards, layout = "levels", into = "b", options = map_options(orientation = "portrait")),
      function() stage_map(cards, days, layout = "dates", options = map_options(orientation = "portrait"))
    )) {
      warning <- expect_warning(map <- call(), class = "stagemap_warning_not_drawn")
      expect_identical(warning$not_drawn, "map_options(orientation =)")
      expect_identical(sm_widget_data(map)$options$orientation, "landscape")
    }
  })
})
