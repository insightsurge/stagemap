# add_items(): items that pass from card to card, their stays, and the checks that join them to the map.

# A parcel depot: three depots in a row, two parcels
depots <- data.frame(id = c("north", "hub", "south"), label = c("North", "Hub", "South"), stage = c("a", "b", "c"))
parcels <- data.frame(id = c("p1", "p2"), label = c("Parcel 1", "Parcel 2"), group = c("Large", "Small"))
routes <- data.frame(from = c("north", "hub", "north"), to = c("hub", "south", "hub"), item = c("p1", "p1", "p2"))
relay <- function(...) relay_map(depots, ...)

describe("add_items()", {
  it("adds the items and stays, sends them, and gives them back as they were given", {
    stays <- data.frame(item = "p2", card = c("north", "hub"), moment = c("a", "b"), until_moment = c("b", NA))
    map <- relay() |> add_links(routes) |> add_items(parcels, stays = stays)
    sent <- data_of(map)
    expect_identical(sent$items[[1]], list(id = "p1", label = "Parcel 1", group = "Large"))
    expect_identical(sent$stays[[1]], list(item = "p2", card = "north", moment = "a", until_moment = "b"))
    expect_identical(sm_tables(map)$items, parcels)
    expect_identical(sm_tables(map)$stays, stays)
    expect_identical(names(sm_tables(map)), c("cards", "stages", "links", "items", "stays"))
  })

  it("writes code that builds the same map, after the moments the stays may name", {
    moments <- data.frame(id = c("m1", "m2"), label = c("Morning", "Evening"))
    stays <- data.frame(item = "p1", card = "north", moment = "m1", until_moment = "m2")
    map <- relay() |> add_links(routes) |> add_moments(moments) |> add_items(parcels, stays = stays)
    code <- expect_code_rebuilds(map)
    text <- paste(code, collapse = " ")
    expect_match(text, "add_items(items, stays = stays)", fixed = TRUE)
    expect_lt(regexpr("add_moments", text, fixed = TRUE), regexpr("add_items", text, fixed = TRUE))
  })

  it("adds nothing for NULL or a table with no rows", {
    map <- relay()
    expect_identical(add_items(map, NULL)$x$data, map$x$data)
    expect_identical(add_items(map, data.frame())$x$data, map$x$data)
    expect_identical(add_items(map, parcels[0, ], stays = data.frame())$x$data, map$x$data)
  })

  it("takes dates in start, end and note, sends them as ISO text and keeps them as given", {
    stays <- data.frame(
      item = "p1",
      card = "hub",
      start = as.Date("2026-03-02"),
      end = as.POSIXct("2026-03-02 09:30:00", tz = "UTC"),
      note = as.Date("2026-03-04")
    )
    map <- add_items(relay(), parcels, stays = stays)
    sent <- data_of(map)$stays[[1]]
    expect_identical(
      sent[c("start", "end", "note")],
      list(start = "2026-03-02", end = "2026-03-02T09:30:00", note = "2026-03-04")
    )
    expect_identical(sm_tables(map)$stays, stays)
    expect_code_rebuilds(map)
    # A date-time is written in its own time zone
    local <- stays
    local$end <- as.POSIXct("2026-03-02 09:30:00", tz = "Europe/London")
    expect_identical(data_of(add_items(relay(), parcels, stays = local))$stays[[1]]$end, "2026-03-02T09:30:00")
    # An infinite number is still refused
    bad <- data.frame(item = "p1", card = "hub", note = Inf)
    expect_error(
      add_items(relay(), parcels, stays = bad),
      "text, a finite number or a date",
      class = "stagemap_error_data"
    )
  })

  it("works on a grid too, which shows the items in words and says nothing about them", {
    grid <- stage_map(cbind(depots, lane = "road"))
    expect_no_message(map <- add_items(grid, parcels))
    expect_length(data_of(map)$items, 2L)
  })

  it("takes the item from a link when there is no items table", {
    map <- relay() |> add_links(routes)
    expect_identical(data_of(map)$links[[1]]$item, "p1")
  })

  it("renames the columns column_names gives", {
    own <- data.frame(parcel = "p1", depot = "north")
    map <- relay() |>
      add_items(parcels, stays = own, column_names = list(stays = c(item = "parcel", card = "depot")))
    expect_identical(names(sm_tables(map)$stays), c("item", "card"))
    error <- expect_error(add_items(relay(), parcels, column_names = list(links = c(id = "x"))))
    expect_s3_class(error, "stagemap_error_data")
  })

  it("refuses stays without items, and items given twice", {
    error <- expect_error(add_items(relay(), NULL, stays = data.frame(item = "p1", card = "hub")))
    expect_s3_class(error, "stagemap_error_layer")
    expect_match(conditionMessage(error), "needs `items` in the same call", fixed = TRUE)
    map <- add_items(relay(), parcels)
    expect_error(add_items(map, parcels), "already has", class = "stagemap_error_layer")
  })

  it("checks its arguments", {
    expect_error(add_items(relay(), "p1"), "items")
    expect_error(add_items(relay(), parcels, stays = "x"), "stays")
    expect_error(add_items(relay(), parcels, column_names = "x"), "column_names")
    expect_error(add_items(relay(), parcels, NULL), class = "stagemap_error_dots")
    expect_error(add_items("map", parcels), class = "stagemap_error_widget")
  })
})

describe("the checks that join items to the map", {
  it("refuses an id given twice, and stays with an unknown item or card, naming them", {
    stays <- data.frame(item = c("p1", "p9"), card = c("north", "east"))
    error <- expect_error(
      add_items(relay(), rbind(parcels, parcels[1, ]), stays = stays),
      class = "stagemap_error_data"
    )
    message <- conditionMessage(error)
    expect_match(message, "items$id has ids given more than once: \"p1\"", fixed = TRUE)
    expect_match(message, "stays$item has ids that items$id lacks: \"p9\"", fixed = TRUE)
    expect_match(message, "stays$card has ids that cards$id lacks: \"east\"", fixed = TRUE)
  })

  it("refuses a link's item that is not in items, whichever comes first", {
    unknown <- data.frame(from = "north", to = "hub", item = "p7")
    error <- expect_error(relay() |> add_links(unknown) |> add_items(parcels), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "links$item has ids that items$id lacks: \"p7\"", fixed = TRUE)
    expect_error(relay() |> add_items(parcels) |> add_links(unknown), "p7", class = "stagemap_error_data")
  })

  it("refuses a status of an item or a stay that the map does not know", {
    error <- expect_error(
      add_items(
        relay(),
        cbind(parcels, status = c("done", "lost")),
        stays = data.frame(item = "p1", card = "hub", status = "late")
      ),
      class = "stagemap_error_data"
    )
    expect_match(conditionMessage(error), "items$status has statuses that are not known: \"lost\"", fixed = TRUE)
    expect_match(conditionMessage(error), "stays$status has statuses that are not known: \"late\"", fixed = TRUE)
    own <- relay(statuses = data.frame(id = "lost", label = "Lost"))
    expect_no_error(add_items(own, cbind(parcels, status = "lost")))
  })

  it("checks a stay's moments once the map has moments, in either order", {
    stays <- data.frame(item = "p1", card = "hub", moment = "m1", until_moment = "m9")
    moments <- data.frame(id = c("m1", "m2"), label = c("One", "Two"))
    # Before the moments, the ids could name moments still to come
    map <- add_items(relay(), parcels, stays = stays)
    error <- expect_error(add_moments(map, moments), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "stays$until_moment has ids that moments$id lacks: \"m9\"", fixed = TRUE)
    expect_error(add_items(add_moments(relay(), moments), parcels, stays = stays), "m9", class = "stagemap_error_data")
  })

  it("refuses a stay that ends before it starts, by moments or, with none, by stages", {
    by_stage <- data.frame(item = "p1", card = c("hub", "hub"), moment = c("a", "c"), until_moment = c("b", "a"))
    error <- expect_error(add_items(relay(), parcels, stays = by_stage), class = "stagemap_error_data")
    expect_match(conditionMessage(error), "comes before stays$moment in row 2", fixed = TRUE)
    expect_match(conditionMessage(error), "at or after the stage", fixed = TRUE)
    moments <- data.frame(id = c("m1", "m2"), label = c("One", "Two"))
    by_moment <- data.frame(item = "p1", card = "hub", moment = "m2", until_moment = "m1")
    error <- expect_error(
      add_items(add_moments(relay(), moments), parcels, stays = by_moment),
      class = "stagemap_error_data"
    )
    expect_match(conditionMessage(error), "at or after the moment", fixed = TRUE)
    # A stay with no moment starts before the first, so any end is after it
    open_start <- data.frame(item = "p1", card = "hub", until_moment = "a")
    expect_no_error(add_items(relay(), parcels, stays = open_start))
  })
})

describe("what add_items() says", {
  it("names the items on no link and in no stay, once the map has links, whichever comes first", {
    lonely <- rbind(parcels, data.frame(id = "p3", label = "Parcel 3", group = "Small"))
    message <- expect_message(relay() |> add_links(routes) |> add_items(lonely), class = "stagemap_message_lone_item")
    expect_identical(message$lone, "p3")
    expect_match(conditionMessage(message), "This item is on no link and in no stay: \"p3\"", fixed = TRUE)
    expect_message(relay() |> add_items(lonely) |> add_links(routes), class = "stagemap_message_lone_item")
    # Without links yet there is nothing to say, and an item in a stay is not alone
    expect_no_message(add_items(relay(), lonely))
    stays <- data.frame(item = "p3", card = "hub")
    expect_no_message(relay() |> add_links(routes) |> add_items(lonely, stays = stays))
  })

  it("warns when the map draws item bands but no item has a group", {
    banded <- relay(options = map_options(item_bands = TRUE))
    warning <- expect_warning(add_items(banded, parcels["id"]), class = "stagemap_warning_no_groups")
    expect_match(conditionMessage(warning), "no item has a group", fixed = TRUE)
    expect_no_warning(add_items(banded, parcels))
    expect_no_warning(add_items(relay(), parcels["id"]))
  })
})
