describe("sm_widget()", {
  it("makes an htmlwidget whose first class is the binding's name", {
    widget <- sm_widget(map_data())
    expect_identical(class(widget), c("stage_map", "stagemap_widget", "htmlwidget"))
  })

  it("sends a versioned shape: the version, the engine's names, the data as JSON, no look and no class", {
    widget <- sm_widget(map_data())
    expect_identical(names(widget$x), c("v", "engine", "data", "look", "class"))
    expect_identical(widget$x$v, 1L)
    expect_s3_class(widget$x$data, "json")
    expect_null(widget$x$look)
    expect_null(widget$x$class)
  })

  it("names the engine as the contract does, so the page reads no name from the package's own code", {
    contract <- kit_contract()
    expect_identical(
      sm_widget(map_data())$x$engine,
      list(global = contract$global, prefix = contract$prefix, visual = contract$visual)
    )
  })

  it("writes the data as the engine reads it", {
    parsed <- as_list(sm_widget(map_data())$x$data)
    expect_identical(parsed$options, list(title = "T"))
    expect_identical(parsed$cards, list(list(id = "a", label = "A", stage = "s", lane = "l")))
  })

  it("asks for no lanes, and no lane on a card, where the contract makes them optional for the layout", {
    data <- map_data()
    data$lanes <- NULL
    data$cards$lane <- NULL
    error <- expect_error(sm_widget(data), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "`lanes` is required.", fixed = TRUE)
    expect_match(conditionMessage(error), "`cards` needs a column `lane`.", fixed = TRUE)
    data$options$layout <- "relay"
    parsed <- as_list(sm_widget(data)$x$data)
    expect_null(parsed$lanes)
    expect_identical(parsed$cards, list(list(id = "a", label = "A", stage = "s")))
  })

  it("leaves a blank lane out under relay, where a card's lane is optional, and refuses it elsewhere", {
    data <- map_data()
    data$lanes <- NULL
    data$cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = c("", "\u00a0"))
    expect_error(sm_widget(data), "cards$lane", fixed = TRUE, class = "stagemap_error_data")
    data$options$layout <- "relay"
    parsed <- as_list(sm_widget(data)$x$data)
    expect_identical(parsed$cards[[1]], list(id = "a", label = "A", stage = "s", lane = NULL))
    expect_identical(names(parsed$cards[[2]]), c("id", "label", "stage", "lane"))
    expect_null(parsed$cards[[2]]$lane)
  })

  it("sends the item a link carries, and the items", {
    data <- map_data()
    data$cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l")
    data$links <- data.frame(from = "a", to = "b", item = "p1")
    data$items <- data.frame(id = "p1", label = "Parcel")
    parsed <- expect_no_message(as_list(sm_widget(data)$x$data))
    expect_identical(parsed$links, list(list(from = "a", to = "b", item = "p1")))
    expect_identical(parsed$items, list(list(id = "p1", label = "Parcel")))
  })

  it("sizes by content: full width, and a height of auto", {
    widget <- sm_widget(map_data())
    expect_identical(widget$sizingPolicy$defaultWidth, "100%")
    expect_identical(widget$sizingPolicy$defaultHeight, "auto")
    expect_false(widget$sizingPolicy$viewer$fill)
    expect_false(widget$sizingPolicy$browser$fill)
    expect_false(widget$sizingPolicy$fill)
  })

  it("takes the user's width, height and element id", {
    widget <- sm_widget(map_data(), width = 400, height = "300px", element_id = "map")
    expect_identical(widget$width, 400)
    expect_identical(widget$height, "300px")
    expect_identical(widget$elementId, "map")
  })

  it("keeps the R data and the caller's choices on the widget, out of what the page receives", {
    widget <- sm_widget(map_data(), keep = list(choice = TRUE))
    expect_identical(widget$stagemap$data, map_data())
    expect_identical(widget$stagemap$keep, list(choice = TRUE))
    expect_false(grepl("choice", as.character(htmltools::renderTags(widget)$html), fixed = TRUE))
  })

  it("turns every problem into one classed error that holds them all", {
    bad <- map_data()
    bad$cards$tone <- "bogus"
    bad$stages$id <- NA
    error <- expect_error(sm_widget(bad), class = "stagemap_error_data")
    expect_length(error$problems, 2L)
  })

  it("lists up to ten problems and counts the rest", {
    bad <- map_data()
    bad$cards <- data.frame(id = NA_character_, label = NA_character_, stage = NA_character_, lane = NA_character_)
    bad$stages <- data.frame(id = NA_character_, label = NA_character_)
    bad$lanes <- data.frame(id = NA_character_, label = NA_character_)
    bad$options <- list(layout = "bogus", legend = "x", motion = "x", summary = "x")
    bad$links <- data.frame(x = 1)
    bad$kinds <- data.frame(x = 1)
    error <- expect_error(sm_widget(bad), class = "stagemap_error_data")
    expect_gt(length(error$problems), 10L)
    expect_match(conditionMessage(error), sprintf("and %d more", length(error$problems) - 10L))
  })

  it("checks its own arguments", {
    expect_error(sm_widget(1), "data")
    expect_error(sm_widget(map_data(), width = TRUE), "width")
    expect_error(sm_widget(map_data(), keep = 1), "keep")
    expect_error(sm_widget(map_data(), keep = list(class = 1)), "class")
  })
})

describe("sm_checked_widget()", {
  it("passes NULL through, so an output can show nothing", {
    skip_if_not_installed("shiny")
    expect_null(sm_checked_widget(NULL))
  })

  it("refuses anything that is not this package's widget", {
    skip_if_not_installed("shiny")
    expect_error(sm_checked_widget(list()), class = "stagemap_error_widget")
    expect_error(sm_checked_widget(htmlwidgets::createWidget("stage_map", list())), "stagemap function")
  })

  it("leaves the widget as it is outside a Shiny session", {
    skip_if_not_installed("shiny")
    widget <- sm_widget(map_data())
    expect_identical(sm_checked_widget(widget), widget)
  })
})

describe("sm_focus_fields()", {
  it("adds the column to the cards and the links, as text or numbers", {
    fields <- sm_focus_fields(sm_spec()$fields, "owner")
    expect_identical(fields$cards$fields$owner, list(type = "scalar", required = FALSE))
    expect_identical(fields$links$fields$owner, list(type = "scalar", required = FALSE))
  })

  it("leaves the fields alone without a focus_column, and a field the engine has", {
    fields <- sm_spec()$fields
    expect_identical(sm_focus_fields(fields, NULL), fields)
    expect_identical(sm_focus_fields(fields, "status")$cards, fields$cards)
  })

  it("checks its arguments", {
    expect_error(sm_focus_fields("fields", NULL), "fields")
    expect_error(sm_focus_fields(sm_spec()$fields, ""), "focus_column")
  })
})
