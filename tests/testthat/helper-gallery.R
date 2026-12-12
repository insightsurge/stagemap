# Gallery cases built from R/registry.R and a single-page runner shared by test-gallery-browser.R and tools/gallery.R.
# Callers include tools/gallery.R outside testthat, so nothing here may call testthat.

gallery_depot_tables <- function() {
  cards <- data.frame(
    id = c("p1", "p2", "p3", "p4", "p5", "p6"),
    label = c("Scan label", "Weigh parcel", "Customs check", "Sort bay", "Load van", "Sign route"),
    stage = c("intake", "intake", "sort", "sort", "dispatch", "dispatch"),
    lane = c("local", "local", "local", "trunk", "local", "trunk"),
    status = c("done", "active", "waiting", "failed", "skipped", "done")
  )
  stages <- data.frame(
    id = c("intake", "sort", "dispatch"),
    label = c("Intake", "Sorting", "Dispatch"),
    date = as.Date(c("2026-04-06", "2026-04-07", "2026-04-08"))
  )
  lanes <- data.frame(id = c("local", "trunk"), label = c("Local vans", "Trunk haul"))
  links <- data.frame(
    from = c("p1", "p1", "p1", "p2", "p3", "p4"),
    to = c("p3", "p4", "p5", "p4", "p5", "p6"),
    kind = c("move", "move", "move", "move", "move", "check")
  )
  kinds <- data.frame(id = c("move", "check"), label = c("Moved", "Checked"), line = c("solid", "dashed"))
  list(cards = cards, stages = stages, lanes = lanes, links = links, kinds = kinds)
}

# Contrasting colours for every role listed in `map_theme(roles)`, so any newly added role is exercised too.
gallery_role_palette <- function(roles) {
  checkmate::assert_character(roles, min.chars = 1L, any.missing = FALSE)
  light_roles <- c(
    "page",
    "panel",
    "panel-soft",
    "card",
    "sidebar",
    "drawer",
    "popup",
    "accent-soft",
    "good-soft",
    "warn-soft",
    "bad-soft",
    "stage-map-card-fill",
    "stage-map-band",
    "stage-map-into"
  )
  stats::setNames(
    lapply(roles, function(role) {
      if (identical(role, "on-accent")) {
        "#ffffff"
      } else if (role %in% light_roles || grepl("soft|fill|bg|page|panel|card$|sidebar|drawer|popup|band", role)) {
        "#f6f4ee"
      } else {
        "#145343"
      }
    }),
    roles
  )
}

gallery_css_rgb <- function(hex) {
  checkmate::assert_string(hex, min.chars = 1L)
  rgb <- grDevices::col2rgb(hex)
  sprintf("rgb(%d, %d, %d)", rgb[1L, 1L], rgb[2L, 1L], rgb[3L, 1L])
}

# The word the kit's class names use for a map's tone or status: the map says "accent" and "active", which the engine
# hands to the kit as its own "teal" and "running" (in classes such as sm-t-teal and sm-s-running).
kit_word <- function(x) {
  x <- as.character(x)
  ifelse(x == "accent", "teal", ifelse(x == "active", "running", x))
}

# The gallery's depot drawn as a relay: its cards without lanes, its stages without dates, its links with a parcel on
# each, and the parcels as items. `cards` replaces the depot's cards; `...` are switches of map_options().
gallery_relay <- function(depot, ..., cards = depot$cards[names(depot$cards) != "lane"]) {
  checkmate::assert_list(depot, names = "named")
  checkmate::assert_data_frame(cards)
  links <- depot$links
  # Each parcel's links run on from where it is: x1 p1, p3, p5; x2 p2, p4, p6; x3 p1, p5; x4 p1, p4.
  links$item <- c("x1", "x4", "x3", "x2", "x1", "x2")
  items <- data.frame(
    id = c("x1", "x2", "x3", "x4"),
    label = c("Parcel 1", "Parcel 2", "Parcel 3", "Parcel 4"),
    group = c("A", "B", "B", "A")
  )
  stagemap::relay_map(
    cards,
    depot$stages[names(depot$stages) != "date"],
    element_id = "map",
    options = stagemap::map_options(...)
  ) |>
    stagemap::add_links(links, kinds = depot$kinds) |>
    stagemap::add_items(items)
}

# Expected sorted "from -> to" link descriptions from a built widget's JSON payload.
gallery_widget_links <- function(widget, into = NULL) {
  checkmate::assert_class(widget, "stagemap_widget")
  checkmate::assert_string(into, min.chars = 1L, null.ok = TRUE)
  raw <- jsonlite::fromJSON(unclass(widget$x$data), simplifyVector = FALSE)
  links <- raw$links %||% list()
  if (!is.null(into)) {
    links <- Filter(function(l) identical(l$to, into), links)
  }
  if (length(links) == 0L) {
    return(character())
  }
  sort(vapply(links, function(l) sprintf("%s -> %s", l$from, l$to), ""))
}

gallery_entry <- function(
  id,
  fn,
  argument,
  value,
  widget,
  expected_cards = NULL,
  expected_stages = NULL,
  expect_links = TRUE,
  override_fonts = TRUE,
  check = NULL,
  expected_links = NULL,
  registry_key = sprintf("%s(%s)", fn, argument),
  covered = value
) {
  checkmate::assert_string(id, min.chars = 1L)
  checkmate::assert_string(fn, min.chars = 1L)
  checkmate::assert_string(argument, min.chars = 1L)
  checkmate::assert_string(value, min.chars = 1L)
  checkmate::assert_class(widget, "stagemap_widget")
  checkmate::assert_character(expected_cards, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_character(expected_stages, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_flag(expect_links)
  checkmate::assert_flag(override_fonts)
  checkmate::assert_function(check, null.ok = TRUE)
  checkmate::assert_character(expected_links, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_string(registry_key, min.chars = 1L)
  checkmate::assert_character(covered, any.missing = FALSE, null.ok = TRUE)
  if (is.null(expected_links)) {
    expected_links <- if (isTRUE(expect_links)) gallery_widget_links(widget) else character()
  }
  list(
    id = id,
    fn = fn,
    argument = argument,
    value = value,
    widget = widget,
    expected_cards = expected_cards,
    expected_stages = expected_stages,
    expect_links = expect_links,
    expected_links = expected_links,
    override_fonts = override_fonts,
    registry_key = registry_key,
    covered = covered,
    check = check
  )
}

# Builds the gallery entries from R/registry.R, reusing full_map() from helper-stage_map.R where possible.
gallery_cases <- function() {
  ns <- asNamespace("stagemap")
  value_lists <- ns$sm_value_lists()
  depot <- gallery_depot_tables()
  full_cards <- c("a", "b", "c", "d")
  full_stages <- c("write", "check", "ship")
  cases <- list()
  add <- function(...) cases[[length(cases) + 1L]] <<- gallery_entry(...)
  add_full <- function(id, fn, arg, val, widget = NULL, override_fonts = TRUE, check = NULL, covered = val, ...) {
    if (is.null(widget)) {
      widget <- full_map(..., element_id = "map")
    }
    add(id, fn, arg, val, widget, full_cards, full_stages, TRUE, override_fonts, check, covered = covered)
  }

  # Dynamic registry lists for stage_map()
  for (val in value_lists[["stage_map(layout)"]]$values) {
    local({
      v <- val
      w <- switch(
        v,
        grid = full_map(layout = "grid", element_id = "map"),
        levels = stagemap::stage_map(
          depot$cards,
          depot$stages,
          depot$lanes,
          layout = "levels",
          into = "p6",
          element_id = "map"
        ) |>
          stagemap::add_links(depot$links, kinds = depot$kinds),
        dates = stagemap::stage_map(
          depot$cards,
          depot$stages,
          depot$lanes,
          layout = "dates",
          element_id = "map"
        ),
        relay = gallery_relay(depot),
        stagemap::stage_map(depot$cards, depot$stages, depot$lanes, layout = v, element_id = "map")
      )
      want_cards <- if (identical(v, "grid")) full_cards else depot$cards$id
      want_stages <- if (identical(v, "levels")) {
        NULL
      } else if (identical(v, "grid")) {
        full_stages
      } else {
        depot$stages$id
      }
      add(
        paste0("stage_map-layout-", v),
        "stage_map",
        "layout",
        v,
        w,
        want_cards,
        want_stages,
        !identical(v, "dates"),
        TRUE,
        function(s, m) {
          if (identical(v, "grid")) {
            if (!identical(m$drawing_tag, "svg") || !is.null(m$target_card)) {
              sprintf(
                "expected <svg> grid without target, got <%s> target=%s",
                m$drawing_tag,
                m$target_card %||% "NULL"
              )
            }
          } else if (identical(v, "levels")) {
            if (!identical(m$drawing_tag, "svg") || !identical(m$target_card, "p6")) {
              sprintf(
                "expected <svg> levels with target 'p6', got <%s> target=%s",
                m$drawing_tag,
                m$target_card %||% "NULL"
              )
            }
          } else if (identical(v, "dates")) {
            if (!identical(m$drawing_tag, "table") || !is.null(m$target_card)) {
              sprintf("expected <table> dates without target, got <%s>", m$drawing_tag)
            }
          } else if (identical(v, "relay")) {
            if (!identical(m$drawing_tag, "svg") || !is.null(m$target_card) || m$item_rows != 0L) {
              sprintf("expected <svg> relay without target or item rows, got <%s>", m$drawing_tag)
            }
          } else {
            sprintf("no expectation for layout = '%s'", v)
          }
        },
        expected_links = if (identical(v, "levels")) gallery_widget_links(w, into = "p6") else NULL
      )
    })
  }

  for (val in value_lists[["map_options(orientation)"]]$values) {
    local({
      v <- val
      add_full(
        paste0("stage_map-orientation-", v),
        "map_options",
        "orientation",
        v,
        orientation = v,
        check = function(s, m) {
          xs <- vapply(s$stages, function(st) st$box[[1L]], 0)
          ys <- vapply(s$stages, function(st) st$box[[2L]], 0)
          if (identical(v, "landscape")) {
            if (!all(diff(xs) > 0)) "expected stages left-to-right in landscape"
          } else if (identical(v, "portrait")) {
            if (!all(diff(ys) > 0)) "expected stages top-to-bottom in portrait"
          } else {
            sprintf("no expectation for orientation = '%s'", v)
          }
        }
      )
    })
  }

  moments <- data.frame(id = c("s1", "s2"), label = c("Start", "Finish"), stage = c("write", "ship"))
  changes <- data.frame(moment = "s2", card = "b", stage = "ship", status = "done")
  for (val in value_lists[["map_options(motion)"]]$values) {
    local({
      v <- val
      add_full(
        paste0("stage_map-motion-", v),
        "map_options",
        "motion",
        v,
        widget = full_map(motion = v, flow = "on", element_id = "map") |>
          stagemap::add_moments(moments, changes = changes),
        check = function(s, m) {
          if (!isTRUE(m$steps_shown)) {
            return("expected player shown")
          }
          if (identical(v, "on")) {
            if (!isTRUE(m$pause_shown) || m$flow_dots == 0L) {
              sprintf("expected animated flow for motion = 'on', pause=%s dots=%s", m$pause_shown, m$flow_dots)
            }
          } else if (identical(v, "off")) {
            if (isTRUE(m$pause_shown) || m$flow_dots > 0L) {
              sprintf("expected no flow motion for motion = 'off', pause=%s dots=%s", m$pause_shown, m$flow_dots)
            }
          } else {
            sprintf("no expectation for motion = '%s'", v)
          }
        }
      )
    })
  }

  bundle_cards <- data.frame(
    id = c("hub", "b1", "b2", "b3", "b4"),
    label = c("Hub", "Route A", "Route B", "Route C", "Route D"),
    stage = c("in", "out", "out", "out", "out"),
    lane = c("l1", "l1", "l2", "l1", "l2"),
    status = c("done", "active", "waiting", "done", "waiting")
  )
  bundle_links <- data.frame(from = rep("hub", 4L), to = c("b1", "b2", "b3", "b4"), kind = rep("send", 4L))
  for (val in value_lists[["map_options(bundle_links)"]]$values) {
    local({
      v <- val
      add(
        paste0("stage_map-bundle_links-", v),
        "map_options",
        "bundle_links",
        v,
        stagemap::stage_map(bundle_cards, element_id = "map", options = stagemap::map_options(bundle_links = v)) |>
          stagemap::add_links(bundle_links, kinds = data.frame(id = "send", label = "Sent")),
        bundle_cards$id,
        c("in", "out"),
        TRUE,
        TRUE,
        function(s, m) {
          if (identical(v, "trunk")) {
            if (m$trunk_count == 0L) "expected trunk paths for bundle_links = 'trunk'"
          } else if (identical(v, "none")) {
            if (m$trunk_count > 0L) "expected no trunk paths for bundle_links = 'none'"
          } else {
            sprintf("no expectation for bundle_links = '%s'", v)
          }
        }
      )
    })
  }

  for (val in value_lists[["map_options(flow)"]]$values) {
    local({
      v <- val
      add_full(paste0("stage_map-flow-", v), "map_options", "flow", v, flow = v, check = function(s, m) {
        if (identical(v, "on")) {
          if (!isTRUE(m$pause_shown) || m$flow_dots == 0L) {
            sprintf("expected pause button and flow dots for flow = 'on', pause=%s dots=%s", m$pause_shown, m$flow_dots)
          }
        } else if (identical(v, "off")) {
          if (isTRUE(m$pause_shown) || m$flow_dots > 0L) {
            sprintf(
              "expected no pause button or flow dots for flow = 'off', pause=%s dots=%s",
              m$pause_shown,
              m$flow_dots
            )
          }
        } else {
          sprintf("no expectation for flow = '%s'", v)
        }
      })
    })
  }

  for (val in value_lists[["map_options(density)"]]$values) {
    local({
      v <- val
      add_full(paste0("stage_map-density-", v), "map_options", "density", v, density = v, check = function(s, m) {
        ws <- vapply(s$cards, function(c) c$box[[3L]], 0)
        hs <- vapply(s$cards, function(c) c$box[[4L]], 0)
        if (identical(v, "compact")) {
          if (!all(hs <= 55)) sprintf("expected compact height <= 55 px, got %s", paste(hs, collapse = ","))
        } else if (identical(v, "comfortable")) {
          if (!all(hs >= 70)) sprintf("expected comfortable height >= 70 px, got %s", paste(hs, collapse = ","))
        } else if (identical(v, "auto")) {
          if (!all(hs > 55 & hs < 70) || !all(ws >= 165)) {
            sprintf(
              "expected auto card size (~190x64), got w=%s h=%s",
              paste(ws, collapse = ","),
              paste(hs, collapse = ",")
            )
          }
        } else if (identical(v, "fit")) {
          if (!all(hs > 55 & hs < 70) || !all(ws <= 145)) {
            sprintf(
              "expected fit card width <= 145 px and height ~64, got w=%s h=%s",
              paste(ws, collapse = ","),
              paste(hs, collapse = ",")
            )
          }
        } else {
          sprintf("no expectation for density = '%s'", v)
        }
      })
    })
  }

  for (val in value_lists[["map_options(routing)"]]$values) {
    add_full(paste0("map_options-routing-", val), "map_options", "routing", val, routing = val)
  }

  for (val in value_lists[["map_options(card_order)"]]$values) {
    add_full(paste0("map_options-card_order-", val), "map_options", "card_order", val, card_order = val)
  }

  # The relay's own switches and columns, on the depot drawn as a relay. Each parcel stays at the cards its links reach.
  relay_case <- function(
    id,
    argument,
    value,
    widget,
    check,
    registry_key = sprintf("map_options(%s)", argument),
    fn = "map_options",
    covered = value
  ) {
    add(
      id,
      fn,
      argument,
      value,
      widget,
      depot$cards$id,
      depot$stages$id,
      TRUE,
      TRUE,
      check,
      registry_key = registry_key,
      covered = covered
    )
  }
  relay_case(
    "map_options-item_rows-TRUE",
    "item_rows",
    "TRUE",
    gallery_relay(depot, item_rows = TRUE),
    function(s, m) if (m$item_rows == 0L) "expected item rows on the relay's cards"
  )
  relay_case(
    "map_options-item_rows_max-1",
    "item_rows_max",
    "1",
    gallery_relay(depot, item_rows = TRUE, item_rows_max = 1L),
    function(s, m) if (m$row_more == 0L) "expected a \"+n more\" line under one item row"
  )
  relay_case(
    "map_options-item_bands-TRUE",
    "item_bands",
    "TRUE",
    gallery_relay(depot, item_rows = TRUE, item_bands = TRUE),
    function(s, m) if (m$item_bands == 0L) "expected an item band"
  )
  for (val in value_lists[["cards$item_rows"]]$values) {
    local({
      v <- val
      cards <- depot$cards[names(depot$cards) != "lane"]
      cards$item_rows <- v
      relay_case(
        paste0("col-cards_item_rows-", v),
        "cards$item_rows",
        v,
        gallery_relay(depot, cards = cards),
        function(s, m) {
          listed <- m$item_rows > 0L
          if (!identical(listed, v != "FALSE")) sprintf("cards$item_rows = %s drew item rows: %s", v, listed)
        },
        registry_key = "cards$item_rows",
        fn = "stage_map"
      )
    })
  }
  # The words for the card colours: in the key and on the cards, or in the key alone.
  tl_cards <- data.frame(
    id = c("n1", "s1"),
    label = c("Depot one", "Depot two"),
    stage = c("a", "b"),
    lane = "road",
    tone = c("blue", "orange")
  )
  tl_words <- c(blue = "Northward", orange = "Southward")
  tl_map <- function(...) {
    stagemap::stage_map(tl_cards, element_id = "map", options = stagemap::map_options(tone_labels = tl_words, ...)) |>
      stagemap::add_links(data.frame(from = "n1", to = "s1"))
  }
  add(
    "map_options-tone_labels",
    "map_options",
    "tone_labels",
    "two words",
    tl_map(),
    tl_cards$id,
    c("a", "b"),
    TRUE,
    TRUE,
    function(s, m) {
      if (!all(vapply(tl_words, grepl, NA, x = m$legend_text, fixed = TRUE))) "expected the words in the legend's key"
    }
  )
  for (val in value_lists[["map_options(tone_labels_at)"]]$values) {
    local({
      v <- val
      add(
        paste0("map_options-tone_labels_at-", v),
        "map_options",
        "tone_labels_at",
        v,
        tl_map(tone_labels_at = v),
        tl_cards$id,
        c("a", "b"),
        TRUE,
        TRUE,
        function(s, m) {
          on_cards <- grepl("Northward", m$card_text, fixed = TRUE)
          if (!identical(on_cards, identical(v, "cards"))) {
            sprintf("tone_labels_at = '%s': words on the cards: %s", v, on_cards)
          }
        }
      )
    })
  }

  # stays$tone: one stay a tone, each with a note, on cards that list their items. Stays alone list the items: the map
  # has no links.
  sy_vals <- value_lists[["stays$tone"]]$values
  sy_ids <- paste0("sy_", seq_along(sy_vals))
  sy_cards <- data.frame(id = sy_ids, label = sy_vals, stage = "s1", item_rows = TRUE)
  sy_items <- data.frame(id = paste0("it_", seq_along(sy_vals)), label = sy_vals)
  sy_stays <- data.frame(item = sy_items$id, card = sy_ids, note = sy_vals, tone = sy_vals)
  add(
    "col-stays_tone",
    "add_items",
    "stays$tone",
    paste(length(sy_vals), "tones"),
    stagemap::relay_map(sy_cards, element_id = "map", options = stagemap::map_options(panels = FALSE)) |>
      stagemap::add_items(sy_items, stays = sy_stays),
    sy_cards$id,
    "s1",
    FALSE,
    TRUE,
    registry_key = "stays$tone",
    covered = sy_vals,
    check = function(s, m) {
      check_known(sy_vals, known_tones, "stays$tone") %||%
        {
          drawn <- unlist(m$row_note_classes)
          bad <- sy_vals[!paste0("sm-t-", kit_word(sy_vals)) %in% drawn]
          if (length(bad) > 0L) sprintf("stay note tone missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # Remaining stage_map() draw-changing arguments
  add_full("stage_map-title-null", "stage_map", "title", "NULL", title = NULL, check = function(s, m) {
    if (!identical(s$label, "Stage map")) sprintf("expected label 'Stage map', got '%s'", s$label)
  })
  add_full(
    "stage_map-title-set",
    "stage_map",
    "title",
    "Release notes",
    title = "Release notes",
    check = function(s, m) if (!identical(m$title_text, "Release notes")) "expected title text 'Release notes'"
  )
  add_full(
    "stage_map-subtitle-set",
    "stage_map",
    "subtitle",
    "A line under the title",
    title = "Release notes",
    subtitle = "A line *under* the title",
    check = function(s, m) {
      if (!identical(m$subtitle_text, "A line under the title")) {
        sprintf("expected subtitle text 'A line under the title', got '%s'", m$subtitle_text)
      }
    }
  )
  add_full("stage_map-into-null", "stage_map", "into", "NULL", into = NULL, check = function(s, m) {
    if (!is.null(m$target_card)) sprintf("expected no target box, got '%s'", m$target_card)
  })
  for (tgt in c("p6", "p4")) {
    local({
      t <- tgt
      check_target <- function(s, m) {
        if (!identical(m$target_card, t)) sprintf("expected target '%s', got '%s'", t, m$target_card %||% "")
      }
      w_stage <- stagemap::stage_map(
        depot$cards,
        depot$stages,
        depot$lanes,
        layout = "levels",
        into = t,
        element_id = "map"
      ) |>
        stagemap::add_links(depot$links, kinds = depot$kinds)
      add(
        paste0("stage_map-into-", t),
        "stage_map",
        "into",
        t,
        w_stage,
        depot$cards$id,
        NULL,
        TRUE,
        TRUE,
        check_target,
        expected_links = gallery_widget_links(w_stage, into = t)
      )
      w_level <- stagemap::level_map(
        depot$cards,
        depot$stages,
        depot$lanes,
        into = t,
        element_id = "map"
      ) |>
        stagemap::add_links(depot$links, kinds = depot$kinds)
      add(
        paste0("level_map-into-", t),
        "level_map",
        "into",
        t,
        w_level,
        depot$cards$id,
        NULL,
        TRUE,
        TRUE,
        check_target,
        expected_links = gallery_widget_links(w_level, into = t)
      )
    })
  }

  var_cards <- transform(
    depot$cards,
    variants = c("express,standard", "standard", "express,standard", "standard", "express,standard", "standard")
  )
  var_map <- function(variant) {
    map <- stagemap::stage_map(
      var_cards,
      depot$stages,
      depot$lanes,
      element_id = "map"
    ) |>
      stagemap::add_variants(data.frame(id = c("express", "standard"), label = c("Express", "Standard")))
    if (is.null(variant)) map else stagemap::sm_variant(map, variant)
  }
  add(
    "stage_map-variant-null",
    "stage_map",
    "variant",
    "NULL",
    var_map(NULL),
    c("p1", "p3", "p5"),
    depot$stages$id,
    FALSE
  )
  add(
    "stage_map-variant-standard",
    "stage_map",
    "variant",
    "standard",
    var_map("standard"),
    depot$cards$id,
    depot$stages$id,
    FALSE
  )

  add_full("map_options-summary-null", "map_options", "summary", "NULL", check = function(s, m) {
    if (m$summary_tiles != 0L) sprintf("expected no summary tiles, got %d", m$summary_tiles)
  })
  add_full("map_options-summary-true", "map_options", "summary", "TRUE", summary = TRUE, check = function(s, m) {
    if (m$summary_tiles < 3L) sprintf("expected the summary tiles, got %d", m$summary_tiles)
  })
  add_full("stage_map-options-null", "stage_map", "options", "NULL", options = NULL)
  add_full(
    "stage_map-options-quiet",
    "stage_map",
    "options",
    "map_options(legend = FALSE)",
    options = map_options(legend = FALSE),
    check = function(s, m) if (m$legend_items != 0L) sprintf("expected no legend, got %d items", m$legend_items)
  )
  add_full("stage_map-statuses-null", "stage_map", "statuses", "NULL", statuses = NULL)
  add_full(
    "stage_map-statuses-named",
    "stage_map",
    "statuses",
    "named character",
    statuses = c(done = "Cleared", active = "Active"),
    check = function(s, m) if (!grepl("Cleared", m$legend_text, fixed = TRUE)) "expected 'Cleared' in legend"
  )
  st_cards <- data.frame(
    id = c("a", "b"),
    label = c("A", "B"),
    stage = c("s1", "s2"),
    lane = "l",
    status = c("done", "hold")
  )
  st_tbl <- data.frame(
    id = c("done", "hold"),
    label = c("Cleared", "Hold"),
    tone = c("good", "warn"),
    icon = c(NA, "lock")
  )
  add(
    "stage_map-statuses-table",
    "stage_map",
    "statuses",
    "data frame",
    stagemap::stage_map(st_cards, statuses = st_tbl, element_id = "map"),
    c("a", "b"),
    c("s1", "s2"),
    FALSE,
    TRUE,
    function(s, m) if (!grepl("Hold", m$legend_text, fixed = TRUE)) "expected 'Hold' in legend"
  )

  for (val in c(TRUE, FALSE)) {
    local({
      v <- val
      add_full(
        paste0("stage_map-legend-", tolower(as.character(v))),
        "map_options",
        "legend",
        as.character(v),
        legend = v,
        check = function(s, m) {
          if (v && m$legend_items == 0L) {
            "expected legend items"
          } else if (!v && m$legend_items > 0L) {
            "expected no legend items"
          }
        }
      )
      add_full(
        paste0("stage_map-full_screen-", tolower(as.character(v))),
        "map_options",
        "full_screen",
        as.character(v),
        full_screen = v,
        check = function(s, m) {
          if (v && !isTRUE(m$full_shown)) {
            "expected full screen button"
          } else if (!v && isTRUE(m$full_shown)) {
            "expected no full screen button"
          }
        }
      )
      add_full(
        paste0("stage_map-panels-", tolower(as.character(v))),
        "map_options",
        "panels",
        as.character(v),
        panels = v,
        check = function(s, m) {
          if (v && !isTRUE(m$panels_shown)) {
            "expected panels shown"
          } else if (!v && isTRUE(m$panels_shown)) {
            "expected panels hidden"
          }
        }
      )
    })
  }

  cell_cards <- data.frame(
    id = paste0("c", 1:6),
    label = paste("Bay", 1:6),
    stage = "bay",
    lane = "floor",
    status = c("done", "done", "active", "waiting", "failed", "skipped")
  )
  cell_stage <- data.frame(id = "bay", label = "Sorting bay", width = 110)
  for (val in c(list(1L, 2L, 3L, 4L, 5L, 6L), list("auto"))) {
    local({
      v <- val
      w_px <- if (identical(v, "auto")) "640px" else NULL
      add(
        paste0("stage_map-cell_columns-", v),
        "map_options",
        "cell_columns",
        as.character(v),
        stagemap::stage_map(
          cell_cards,
          cell_stage,
          width = w_px,
          element_id = "map",
          options = stagemap::map_options(panels = FALSE, cell_columns = v)
        ),
        cell_cards$id,
        "bay",
        FALSE,
        TRUE,
        function(s, m) {
          xs <- vapply(s$cards, function(c) c$box[[1L]], 0)
          cols <- length(unique(round(xs / 10)))
          if (identical(v, "auto")) {
            if (abs(m$root_width - 640) > 2 || cols != 4L) {
              sprintf("expected cell_columns = 'auto' at 640px to draw 4 cols (got w=%s, cols=%d)", m$root_width, cols)
            }
          } else if (is.numeric(v) && v >= 1L && v <= 6L) {
            if (!identical(cols, as.integer(v))) sprintf("expected %d columns, got %d", v, cols)
          } else {
            sprintf("no expectation for cell_columns = '%s'", as.character(v))
          }
        }
      )
    })
  }

  add_full(
    "stage_map-focus_column-null",
    "stage_map",
    "focus_column",
    "NULL",
    focus_column = NULL,
    check = function(s, m) {
      if (m$lens_count > 0L) "expected no focus_column picker"
    }
  )
  add_full(
    "stage_map-focus_column-owner",
    "stage_map",
    "focus_column",
    "owner",
    focus_column = "owner",
    check = function(s, m) {
      if (m$lens_count == 0L) "expected focus_column picker"
    }
  )
  add_full(
    "stage_map-player-null",
    "map_options",
    "player",
    "NULL",
    widget = full_map(player = NULL, element_id = "map") |> stagemap::add_moments(moments, changes = changes),
    check = function(s, m) if (!isTRUE(m$steps_shown)) "expected player shown"
  )
  add_full(
    "stage_map-player-false",
    "map_options",
    "player",
    "FALSE",
    widget = full_map(player = FALSE, element_id = "map") |> stagemap::add_moments(moments, changes = changes),
    check = function(s, m) if (isTRUE(m$steps_shown)) "expected player hidden"
  )
  add_full(
    "stage_map-player-true",
    "map_options",
    "player",
    "TRUE",
    player = TRUE,
    check = function(s, m) if (!isTRUE(m$steps_shown)) "expected player shown when player = TRUE"
  )
  add_full("stage_map-width-null", "stage_map", "width", "NULL", width = NULL)
  add_full("stage_map-width-560px", "stage_map", "width", "560px", width = "560px", check = function(s, m) {
    if (abs(m$root_width - 560) > 2) sprintf("expected root width ~560px, got %s", m$root_width)
  })
  add_full("stage_map-height-null", "stage_map", "height", "NULL", height = NULL)
  add_full("stage_map-height-360px", "stage_map", "height", "360px", height = "360px", check = function(s, m) {
    if (abs(m$root_height - 360) > 2) sprintf("expected root height ~360px, got %s", m$root_height)
  })
  add_full("stage_map-theme-null", "stage_map", "theme", "NULL", theme = NULL, check = function(s, m) {
    if (isTRUE(m$has_look_css)) "expected no look CSS for theme = NULL"
  })
  add_full(
    "stage_map-theme-set",
    "stage_map",
    "theme",
    "map_theme",
    theme = stagemap::map_theme(accent = "#1b6b5a", bg = "#f5f7f6", fg = "#162421"),
    check = function(s, m) {
      if (!isTRUE(m$has_look_css)) {
        return("expected look CSS")
      }
      want <- list(
        accent = gallery_css_rgb("#1b6b5a"),
        page = gallery_css_rgb("#f5f7f6"),
        ink = gallery_css_rgb("#162421")
      )
      bad <- names(want)[!vapply(names(want), function(r) identical(m$roles[[r]], want[[r]]), logical(1))]
      if (length(bad) > 0L) sprintf("theme seed mismatch on %s", paste(bad, collapse = ", "))
    }
  )

  # board_map(columns) and add_moments(intro)
  bakery_cards <- data.frame(
    id = c("b1", "b2", "b3"),
    label = c("Croissant", "Sourdough", "Brioche"),
    lane = c("pastry", "hearth", "pastry"),
    status = c("done", "active", "waiting")
  )
  add(
    "board_map-columns-null",
    "board_map",
    "columns",
    "NULL",
    stagemap::board_map(bakery_cards, element_id = "map"),
    bakery_cards$id,
    c("done", "active", "waiting"),
    FALSE
  )
  add(
    "board_map-columns-set",
    "board_map",
    "columns",
    "waiting, running, done, failed",
    stagemap::board_map(bakery_cards, columns = c("waiting", "active", "done", "failed"), element_id = "map"),
    bakery_cards$id,
    c("waiting", "active", "done", "failed"),
    FALSE,
    TRUE,
    function(s, m) {
      got <- vapply(s$stages, function(st) st$id, "")
      if (!identical(got, c("waiting", "active", "done", "failed"))) "expected exact board column order"
    }
  )
  add_full(
    "add_moments-intro-null",
    "add_moments",
    "intro",
    "NULL",
    widget = full_map(element_id = "map") |> stagemap::add_moments(moments, changes = changes, intro = NULL)
  )
  add_full(
    "add_moments-intro-set",
    "add_moments",
    "intro",
    "Follow each stage.",
    widget = full_map(element_id = "map") |>
      stagemap::add_moments(moments, changes = changes, intro = "Follow each stage."),
    check = function(s, m) if (!grepl("Follow each stage.", m$caption_text, fixed = TRUE)) "expected intro caption"
  )

  # map_theme() arguments
  add_full("map_theme-mono_font-null", "map_theme", "mono_font", "NULL", theme = stagemap::map_theme())
  add_full(
    "map_theme-mono_font-set",
    "map_theme",
    "mono_font",
    "Courier New",
    theme = stagemap::map_theme(mono_font = "Courier New")
  )
  add_full("map_theme-radius-null", "map_theme", "radius", "NULL", theme = stagemap::map_theme())
  add_full("map_theme-radius-set", "map_theme", "radius", "0", theme = stagemap::map_theme(radius = 0))
  add_full(
    "map_theme-preset-null",
    "map_theme",
    "preset",
    "NULL",
    theme = stagemap::map_theme(preset = NULL),
    check = function(s, m) {
      if (isTRUE(m$has_look_css)) "expected no look CSS for preset = NULL"
    }
  )
  for (val in value_lists[["map_theme(preset)"]]$values %||% character()) {
    local({
      v <- val
      add_full(
        paste0("map_theme-preset-", v),
        "map_theme",
        "preset",
        v,
        theme = stagemap::map_theme(preset = v),
        check = function(s, m) sprintf("no expectation for preset = '%s'", v)
      )
    })
  }
  # map_theme(mode): the page's mode sets no look; light and dark keep the map in that mode, whatever the page is
  for (val in value_lists[["map_theme(mode)"]]$values) {
    local({
      v <- val
      add_full(
        paste0("map_theme-mode-", v),
        "map_theme",
        "mode",
        v,
        theme = if (identical(v, "page")) {
          stagemap::map_theme(mode = v)
        } else {
          stagemap::map_theme(accent = "#8a3b6b", mode = v)
        },
        check = function(s, m) {
          if (identical(v, "page")) {
            if (isTRUE(m$has_look_css)) "expected no look CSS for mode = page"
          } else if (!identical(m$mode, v)) {
            sprintf("expected the map in %s mode, got '%s'", v, m$mode %||% "none")
          }
        }
      )
    })
  }
  for (spec in list(
    list(
      arg = "accent",
      role = "accent",
      val = "#8a3b6b",
      theme = stagemap::map_theme(accent = "#8a3b6b"),
      override = TRUE
    ),
    list(arg = "bg", role = "page", val = "#fbf6ee", theme = stagemap::map_theme(bg = "#fbf6ee"), override = TRUE),
    list(arg = "fg", role = "ink", val = "#2e2335", theme = stagemap::map_theme(fg = "#2e2335"), override = TRUE),
    list(arg = "font", role = NULL, val = "Georgia", theme = stagemap::map_theme(font = "Georgia"), override = FALSE),
    list(
      arg = "heading_font",
      role = NULL,
      val = "Courier New",
      theme = stagemap::map_theme(font = "Georgia", heading_font = "Courier New"),
      override = FALSE
    )
  )) {
    local({
      sp <- spec
      add_full(
        paste0("map_theme-", sp$arg, "-null"),
        "map_theme",
        sp$arg,
        "NULL",
        theme = stagemap::map_theme(),
        override_fonts = sp$override,
        check = function(s, m) {
          if (isTRUE(m$has_look_css)) {
            return(sprintf("expected no look CSS for %s = NULL", sp$arg))
          }
          if (!is.null(sp$role) && identical(m$roles[[sp$role]], gallery_css_rgb(sp$val))) {
            sprintf("expected default %s, got %s", sp$role, sp$val)
          } else if (identical(sp$arg, "font") && grepl("Georgia", m$card_font, fixed = TRUE)) {
            "expected default card font without Georgia"
          } else if (identical(sp$arg, "heading_font") && grepl("Courier New", m$title_font, fixed = TRUE)) {
            "expected default title font without Courier New"
          }
        }
      )
      add_full(
        paste0("map_theme-", sp$arg, "-set"),
        "map_theme",
        sp$arg,
        sp$val,
        title = "Release notes",
        theme = sp$theme,
        override_fonts = sp$override,
        check = function(s, m) {
          if (identical(sp$arg, "font")) {
            if (!grepl("Georgia", m$card_font, fixed = TRUE)) {
              sprintf("expected card font Georgia, got '%s'", m$card_font)
            }
          } else if (identical(sp$arg, "heading_font")) {
            if (!grepl("Courier New", m$title_font, fixed = TRUE)) {
              sprintf("expected title font Courier New, got '%s'", m$title_font)
            }
          } else {
            want_rgb <- gallery_css_rgb(sp$val)
            if (!isTRUE(m$has_look_css) || !identical(m$roles[[sp$role]], want_rgb)) {
              sprintf("expected %s = %s (%s), got '%s'", sp$role, sp$val, want_rgb, m$roles[[sp$role]] %||% "")
            }
          }
        }
      )
    })
  }

  all_roles <- value_lists[["map_theme(roles)"]]$values
  role_palette <- gallery_role_palette(all_roles)
  add_full(
    "map_theme-roles-null",
    "map_theme",
    "roles",
    "NULL",
    theme = stagemap::map_theme(roles = NULL),
    covered = character(),
    check = function(s, m) {
      if (isTRUE(m$has_look_css)) {
        "expected no look CSS for roles = NULL"
      } else if (identical(m$roles$accent, gallery_css_rgb(role_palette$accent))) {
        "expected default accent when roles = NULL"
      }
    }
  )
  role_widget <- full_map(theme = stagemap::map_theme(roles = role_palette), element_id = "map")
  role_widget$x$look$mode <- "light"
  add_full(
    "map_theme-roles-all",
    "map_theme",
    "roles",
    paste0("all ", length(all_roles), " roles"),
    widget = role_widget,
    covered = all_roles,
    check = function(s, m) {
      if (!isTRUE(m$has_look_css)) {
        return("expected look CSS")
      }
      bad <- all_roles[
        !vapply(
          all_roles,
          function(r) identical(m$roles[[r]], gallery_css_rgb(role_palette[[r]])),
          logical(1)
        )
      ]
      if (length(bad) > 0L) sprintf("role colour mismatch on: %s", paste(bad, collapse = ", "))
    }
  )

  # Column and status value lists from sm_value_lists()
  known_tones <- c("accent", "good", "warn", "bad", "muted", "orange", "blue", "violet", "pink", "gold", "grey")
  known_built_in <- c("done", "active", "waiting", "failed", "skipped")
  known_lines <- c("solid", "dashed", "dotted", "dashdot", "double")
  known_ends <- c("arrow", "ring", "cross", "diamond", "bar", "tick", "none")
  known_colour_from <- c("from", "to")
  known_effects <- c("move", "back", "note", "stay", "end", "reopen")
  known_icons <- c(
    "bell",
    "calendar",
    "chart-column",
    "check",
    "chevron-down",
    "chevron-left",
    "chevron-right",
    "clock",
    "file-text",
    "flag",
    "flask-conical",
    "git-pull-request",
    "hourglass",
    "house",
    "info",
    "layout-grid",
    "list-checks",
    "lock",
    "map",
    "octagon-alert",
    "panel-left",
    "panel-right",
    "settings",
    "table",
    "triangle-alert",
    "users",
    "x"
  )

  grid_pos <- function(n, ncol = 3L) {
    idx <- seq_len(n) - 1L
    list(
      stages = paste0("s", (idx %% ncol) + 1L),
      lanes = paste0("l", (idx %/% ncol) + 1L)
    )
  }
  check_known <- function(vals, known, key) {
    unknown <- setdiff(vals, known)
    if (length(unknown) > 0L) sprintf("no expectation for %s: %s", key, paste(unknown, collapse = ", ")) else NULL
  }
  pair_links_map <- function(prefix, vals, kinds_tbl) {
    n <- length(vals)
    cards <- data.frame(
      id = c(paste0(prefix, "a_", seq_len(n)), paste0(prefix, "b_", seq_len(n))),
      label = c(vals, paste("End", vals)),
      stage = rep(c("s1", "s2"), each = n),
      lane = rep(paste0("ln_", seq_len(n)), 2L)
    )
    links <- data.frame(
      from = paste0(prefix, "a_", seq_len(n)),
      to = paste0(prefix, "b_", seq_len(n)),
      kind = kinds_tbl$id
    )
    list(
      cards = cards,
      edges = sprintf("%sa_%d -> %sb_%d", prefix, seq_len(n), prefix, seq_len(n)),
      widget = stagemap::stage_map(cards, element_id = "map", options = stagemap::map_options(panels = FALSE)) |>
        stagemap::add_links(links, kinds = kinds_tbl)
    )
  }

  # statuses (built in)
  bi_vals <- value_lists[["statuses (built in)"]]$values
  bi_ids <- paste0("bi_", seq_along(bi_vals))
  bi_pos <- grid_pos(length(bi_vals), 3L)
  bi_cards <- data.frame(
    id = bi_ids,
    label = bi_vals,
    stage = bi_pos$stages,
    lane = bi_pos$lanes,
    status = bi_vals
  )
  add(
    "col-statuses-builtin",
    "stage_map",
    "statuses (built in)",
    paste(length(bi_vals), "built-in"),
    stagemap::stage_map(bi_cards, element_id = "map", options = stagemap::map_options(panels = FALSE)),
    bi_ids,
    unique(bi_pos$stages),
    FALSE,
    TRUE,
    registry_key = "statuses (built in)",
    covered = bi_vals,
    check = function(s, m) {
      check_known(bi_vals, known_built_in, "statuses (built in)") %||%
        {
          bad <- bi_vals[
            !vapply(
              seq_along(bi_vals),
              function(i) {
                paste0("sm-s-", kit_word(bi_vals[[i]])) %in% unlist(m$cards_meta[[bi_ids[[i]]]]$chip_classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("built-in status chip class missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # statuses$icon (all icons on one clean grid)
  ic_vals <- value_lists[["statuses$icon"]]$values
  ic_ids <- paste0("ic_", seq_along(ic_vals))
  ic_pos <- grid_pos(length(ic_vals), 3L)
  ic_statuses <- data.frame(id = paste0("st_", seq_along(ic_vals)), label = ic_vals, tone = "accent", icon = ic_vals)
  ic_cards <- data.frame(
    id = ic_ids,
    label = ic_vals,
    stage = ic_pos$stages,
    lane = ic_pos$lanes,
    status = ic_statuses$id
  )
  add(
    "col-statuses_icon",
    "stage_map",
    "statuses$icon",
    paste(length(ic_vals), "icons"),
    stagemap::stage_map(
      ic_cards,
      statuses = ic_statuses,
      element_id = "map",
      options = stagemap::map_options(panels = FALSE, cell_columns = 2L)
    ),
    ic_ids,
    unique(ic_pos$stages),
    FALSE,
    TRUE,
    registry_key = "statuses$icon",
    covered = ic_vals,
    check = function(s, m) {
      check_known(ic_vals, known_icons, "statuses$icon") %||%
        {
          bad <- ic_vals[
            !vapply(
              seq_along(ic_vals),
              function(i) {
                meta <- m$cards_meta[[ic_ids[[i]]]]
                want_html <- m$icon_svg[[ic_vals[[i]]]] %||% ""
                !isTRUE(meta$is_dot) &&
                  identical(meta$glyph_tag, "g") &&
                  nzchar(want_html) &&
                  identical(meta$glyph_html, want_html)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("icon glyph mismatch or dot fallback for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # cards$tone
  ct_vals <- value_lists[["cards$tone"]]$values
  ct_ids <- paste0("ct_", seq_along(ct_vals))
  ct_pos <- grid_pos(length(ct_vals), 3L)
  ct_cards <- data.frame(
    id = ct_ids,
    label = ct_vals,
    stage = ct_pos$stages,
    lane = ct_pos$lanes,
    tone = ct_vals
  )
  add(
    "col-cards_tone",
    "stage_map",
    "cards$tone",
    paste(length(ct_vals), "tones"),
    stagemap::stage_map(
      ct_cards,
      element_id = "map",
      options = stagemap::map_options(panels = FALSE, cell_columns = 2L)
    ),
    ct_ids,
    unique(ct_pos$stages),
    FALSE,
    TRUE,
    registry_key = "cards$tone",
    covered = ct_vals,
    check = function(s, m) {
      check_known(ct_vals, known_tones, "cards$tone") %||%
        {
          bad <- ct_vals[
            !vapply(
              seq_along(ct_vals),
              function(i) {
                paste0("sm-t-", kit_word(ct_vals[[i]])) %in% unlist(m$cards_meta[[ct_ids[[i]]]]$classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("card tone class missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # stages$tone (with stage flags so drawFlag renders each stage badge)
  st_vals <- value_lists[["stages$tone"]]$values
  st_ids <- paste0("st_", seq_along(st_vals))
  st_stages <- data.frame(id = st_ids, label = st_vals, flag = st_vals, tone = st_vals)
  st_cards <- data.frame(id = paste0("sc_", seq_along(st_vals)), label = st_vals, stage = st_ids, lane = "l1")
  add(
    "col-stages_tone",
    "stage_map",
    "stages$tone",
    paste(length(st_vals), "tones"),
    stagemap::stage_map(st_cards, st_stages, element_id = "map", options = stagemap::map_options(panels = FALSE)),
    st_cards$id,
    st_ids,
    FALSE,
    TRUE,
    registry_key = "stages$tone",
    covered = st_vals,
    check = function(s, m) {
      check_known(st_vals, known_tones, "stages$tone") %||%
        {
          bad <- st_vals[
            !vapply(
              seq_along(st_vals),
              function(i) {
                paste0("sm-t-", kit_word(st_vals[[i]])) %in% unlist(m$stages_meta[[st_ids[[i]]]]$badge_classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("stage badge tone missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # lanes$tone (cards without own tone inherit lane tone in grid)
  ln_vals <- value_lists[["lanes$tone"]]$values
  ln_ids <- paste0("ln_", seq_along(ln_vals))
  ln_lanes <- data.frame(id = ln_ids, label = ln_vals, tone = ln_vals)
  ln_cards <- data.frame(id = paste0("lc_", seq_along(ln_vals)), label = ln_vals, stage = "s1", lane = ln_ids)
  add(
    "col-lanes_tone",
    "stage_map",
    "lanes$tone",
    paste(length(ln_vals), "tones"),
    stagemap::stage_map(
      ln_cards,
      lanes = ln_lanes,
      element_id = "map",
      options = stagemap::map_options(panels = FALSE)
    ),
    ln_cards$id,
    "s1",
    FALSE,
    TRUE,
    registry_key = "lanes$tone",
    covered = ln_vals,
    check = function(s, m) {
      check_known(ln_vals, known_tones, "lanes$tone") %||%
        {
          bad <- ln_vals[
            !vapply(
              seq_along(ln_vals),
              function(i) {
                paste0("sm-t-", kit_word(ln_vals[[i]])) %in% unlist(m$cards_meta[[ln_cards$id[[i]]]]$classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("lane tone inheritance missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # statuses$tone
  stt_vals <- value_lists[["statuses$tone"]]$values
  stt_ids <- paste0("stt_", seq_along(stt_vals))
  stt_pos <- grid_pos(length(stt_vals), 3L)
  stt_tbl <- data.frame(id = stt_ids, label = stt_vals, tone = stt_vals)
  stt_cards <- data.frame(
    id = paste0("stc_", seq_along(stt_vals)),
    label = stt_vals,
    stage = stt_pos$stages,
    lane = stt_pos$lanes,
    status = stt_ids
  )
  add(
    "col-statuses_tone",
    "stage_map",
    "statuses$tone",
    paste(length(stt_vals), "tones"),
    stagemap::stage_map(
      stt_cards,
      statuses = stt_tbl,
      element_id = "map",
      options = stagemap::map_options(panels = FALSE, cell_columns = 2L)
    ),
    stt_cards$id,
    unique(stt_pos$stages),
    FALSE,
    TRUE,
    registry_key = "statuses$tone",
    covered = stt_vals,
    check = function(s, m) {
      check_known(stt_vals, known_tones, "statuses$tone") %||%
        {
          bad <- stt_vals[
            !vapply(
              seq_along(stt_vals),
              function(i) {
                paste0("sm-t-", kit_word(stt_vals[[i]])) %in% unlist(m$cards_meta[[stt_cards$id[[i]]]]$chip_classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("status chip tone class missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # kinds$line
  kl_vals <- value_lists[["kinds$line"]]$values
  kl_fx <- pair_links_map("kl", kl_vals, data.frame(id = paste0("k_", kl_vals), label = kl_vals, line = kl_vals))
  add(
    "col-kinds_line",
    "stage_map",
    "kinds$line",
    paste(length(kl_vals), "lines"),
    kl_fx$widget,
    kl_fx$cards$id,
    c("s1", "s2"),
    TRUE,
    TRUE,
    registry_key = "kinds$line",
    covered = kl_vals,
    check = function(s, m) {
      check_known(kl_vals, known_lines, "kinds$line") %||%
        {
          by_edge <- stats::setNames(m$links_meta, vapply(m$links_meta, `[[`, "", "edge"))
          bad <- kl_vals[
            !vapply(
              seq_along(kl_vals),
              function(i) {
                meta <- by_edge[[kl_fx$edges[[i]]]]
                has_cls <- paste0("v-sm-", kl_vals[[i]]) %in% unlist(meta$line_classes)
                rails_ok <- if (identical(kl_vals[[i]], "double")) meta$rail_count >= 2L else meta$rail_count == 0L
                has_cls && rails_ok
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("kinds$line class/rails mismatch for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # kinds$end
  ke_vals <- value_lists[["kinds$end"]]$values
  ke_fx <- pair_links_map("ke", ke_vals, data.frame(id = paste0("ke_", ke_vals), label = ke_vals, end = ke_vals))
  add(
    "col-kinds_end",
    "stage_map",
    "kinds$end",
    paste(length(ke_vals), "ends"),
    ke_fx$widget,
    ke_fx$cards$id,
    c("s1", "s2"),
    TRUE,
    TRUE,
    registry_key = "kinds$end",
    covered = ke_vals,
    check = function(s, m) {
      check_known(ke_vals, known_ends, "kinds$end") %||%
        {
          by_edge <- stats::setNames(m$links_meta, vapply(m$links_meta, `[[`, "", "edge"))
          bad <- ke_vals[
            !vapply(
              seq_along(ke_vals),
              function(i) {
                identical(by_edge[[ke_fx$edges[[i]]]]$end_type, ke_vals[[i]])
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("kinds$end marker mismatch for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # kinds$tone
  kt_vals <- value_lists[["kinds$tone"]]$values
  kt_fx <- pair_links_map("kt", kt_vals, data.frame(id = paste0("kt_", kt_vals), label = kt_vals, tone = kt_vals))
  add(
    "col-kinds_tone",
    "stage_map",
    "kinds$tone",
    paste(length(kt_vals), "tones"),
    kt_fx$widget,
    kt_fx$cards$id,
    c("s1", "s2"),
    TRUE,
    TRUE,
    registry_key = "kinds$tone",
    covered = kt_vals,
    check = function(s, m) {
      check_known(kt_vals, known_tones, "kinds$tone") %||%
        {
          by_edge <- stats::setNames(m$links_meta, vapply(m$links_meta, `[[`, "", "edge"))
          bad <- kt_vals[
            !vapply(
              seq_along(kt_vals),
              function(i) {
                paste0("sm-t-", kit_word(kt_vals[[i]])) %in% unlist(by_edge[[kt_fx$edges[[i]]]]$group_classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("kinds$tone class missing for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # kinds$colour_from (from card's tone vs to card's tone)
  cf_vals <- value_lists[["kinds$colour_from"]]$values
  cf_n <- length(cf_vals)
  cf_from_tones <- rep("good", cf_n)
  cf_to_tones <- rep("bad", cf_n)
  cf_cards <- data.frame(
    id = c(paste0("cfa_", seq_len(cf_n)), paste0("cfb_", seq_len(cf_n))),
    label = c(paste("From", cf_vals), paste("To", cf_vals)),
    stage = rep(c("s1", "s2"), each = cf_n),
    lane = rep(paste0("ln_", seq_len(cf_n)), 2L),
    tone = c(cf_from_tones, cf_to_tones)
  )
  cf_kinds <- data.frame(id = paste0("cf_", cf_vals), label = cf_vals, tone = "muted", colour_from = cf_vals)
  cf_links <- data.frame(from = paste0("cfa_", seq_len(cf_n)), to = paste0("cfb_", seq_len(cf_n)), kind = cf_kinds$id)
  add(
    "col-kinds_colour_from",
    "stage_map",
    "kinds$colour_from",
    paste(cf_vals, collapse = ", "),
    stagemap::stage_map(cf_cards, element_id = "map", options = stagemap::map_options(panels = FALSE)) |>
      stagemap::add_links(cf_links, kinds = cf_kinds),
    cf_cards$id,
    c("s1", "s2"),
    TRUE,
    TRUE,
    registry_key = "kinds$colour_from",
    covered = cf_vals,
    check = function(s, m) {
      check_known(cf_vals, known_colour_from, "kinds$colour_from") %||%
        {
          by_edge <- stats::setNames(m$links_meta, vapply(m$links_meta, `[[`, "", "edge"))
          bad <- cf_vals[
            !vapply(
              seq_len(cf_n),
              function(i) {
                edge <- sprintf("cfa_%d -> cfb_%d", i, i)
                want_tone <- if (identical(cf_vals[[i]], "from")) cf_from_tones[[i]] else cf_to_tones[[i]]
                paste0("sm-t-", kit_word(want_tone)) %in% unlist(by_edge[[edge]]$group_classes)
              },
              logical(1)
            )
          ]
          if (length(bad) > 0L) sprintf("kinds$colour_from class mismatch for: %s", paste(bad, collapse = ", "))
        }
    }
  )

  # kinds$effect says what a link does for an item that travels along it; the engine may draw an effect its own way,
  # so this checks that every effect is taken and its link drawn.
  ef_vals <- value_lists[["kinds$effect"]]$values
  ef_fx <- pair_links_map("ef", ef_vals, data.frame(id = paste0("e_", ef_vals), label = ef_vals, effect = ef_vals))
  add(
    "col-kinds_effect",
    "stage_map",
    "kinds$effect",
    paste(length(ef_vals), "effects, each drawn"),
    ef_fx$widget,
    ef_fx$cards$id,
    c("s1", "s2"),
    TRUE,
    TRUE,
    registry_key = "kinds$effect",
    covered = ef_vals,
    check = function(s, m) {
      check_known(ef_vals, known_effects, "kinds$effect") %||%
        {
          by_edge <- stats::setNames(m$links_meta, vapply(m$links_meta, `[[`, "", "edge"))
          looks <- lapply(ef_fx$edges, function(edge) by_edge[[edge]][c("group_classes", "line_classes", "rail_count")])
          if (any(vapply(looks, function(look) is.null(look$line_classes), logical(1)))) {
            "kinds$effect: a link was not found"
          }
        }
    }
  )

  # zones$tone
  zn_vals <- value_lists[["zones$tone"]]$values
  zn_ids <- paste0("zn_", seq_along(zn_vals))
  zn_pos <- grid_pos(length(zn_vals), 3L)
  zn_tbl <- data.frame(id = zn_ids, label = zn_vals, tone = zn_vals)
  zn_cards <- data.frame(
    id = paste0("zc_", seq_along(zn_vals)),
    label = zn_vals,
    stage = zn_pos$stages,
    lane = zn_pos$lanes,
    zone = zn_ids
  )
  add(
    "col-zones_tone",
    "stage_map",
    "zones$tone",
    paste(length(zn_vals), "tones"),
    stagemap::stage_map(
      zn_cards,
      element_id = "map",
      options = stagemap::map_options(panels = FALSE, cell_columns = 2L)
    ) |>
      stagemap::add_zones(zn_tbl),
    zn_cards$id,
    unique(zn_pos$stages),
    FALSE,
    TRUE,
    registry_key = "zones$tone",
    covered = zn_vals,
    check = function(s, m) {
      check_known(zn_vals, known_tones, "zones$tone") %||%
        {
          got <- unlist(m$zone_tones)
          bad <- setdiff(paste0("sm-t-", kit_word(zn_vals)), got)
          if (length(bad) > 0L) sprintf("zone tone class missing: %s", paste(bad, collapse = ", "))
        }
    }
  )

  cases
}

# Reports any draws = TRUE argument or value list entry in R/registry.R missing from `cases`.
gallery_missing <- function(cases) {
  checkmate::assert_list(cases)
  ns <- asNamespace("stagemap")
  arguments <- ns$sm_arguments()
  draw_args <- arguments[arguments$draws, , drop = FALSE]
  value_lists <- ns$sm_value_lists()
  covered_pairs <- unique(vapply(cases, function(c) sprintf("%s(%s)", c$fn, c$argument), ""))
  want_pairs <- sprintf("%s(%s)", draw_args$fn, draw_args$argument)
  missing_args <- setdiff(want_pairs, covered_pairs)
  # sm_check() draws nothing.
  non_gallery_lists <- c(
    "sm_check(checks)",
    "map_options(outside_click)",
    "sm_trace(direction)",
    "input$<id>_pick$kind",
    "input$<id>_pick$by"
  )
  check_keys <- union(
    intersect(want_pairs, names(value_lists)),
    setdiff(names(value_lists), non_gallery_lists)
  )
  missing_values <- character()
  for (key in check_keys) {
    values <- value_lists[[key]]$values
    matched <- Filter(function(c) identical(c$registry_key, key), cases)
    seen <- unique(unlist(lapply(matched, function(c) c$covered)))
    absent <- setdiff(values, seen)
    if (length(absent) > 0L) {
      missing_values <- c(missing_values, sprintf("%s: %s", key, paste(absent, collapse = ", ")))
    }
  }
  as.character(c(
    if (length(missing_args) > 0L) {
      sprintf("Uncovered draws=TRUE argument(s): %s", paste(missing_args, collapse = ", "))
    },
    if (length(missing_values) > 0L) sprintf("Uncovered value(s): %s", paste(missing_values, collapse = "; "))
  ))
}

gallery_metrics_js <- "(() => {
  const roleNames = %s;
  const map = document.getElementById('map');
  const root = map.querySelector(':scope > div');
  const drawing = map.querySelector('.v-sm-picture > svg, .v-sm-picture > table');
  const rect = map.getBoundingClientRect();
  const title = map.querySelector('.v-sm-title');
  const moments = map.querySelector('.v-sm-steps');
  const caption = map.querySelector('.v-sm-caption');
  const detail = map.querySelector('.sm-detail');
  const panel = map.querySelector('.v-sm-panel');
  const pause = map.querySelector('[data-k=\"pause\"]');
  const full = map.querySelector('[data-k=\"full-screen\"]');
  const target = map.querySelector('.v-sm-targetbox');
  const card = map.querySelector('[data-card]');
  const visible = (el) => el !== null && !el.hidden && el.getClientRects().length > 0;
  const roles = {};
  if (root && roleNames.length > 0) {
    const probe = root.appendChild(document.createElement('span'));
    for (const r of roleNames) {
      probe.style.color = `var(--stagemap-stage-map-${r}, var(--stagemap-${r}))`;
      roles[r] = getComputedStyle(probe).color;
    }
    probe.remove();
  }
  const cards_meta = {};
  for (const el of map.querySelectorAll('[data-card]')) {
    const chip = el.querySelector('[data-part=\"chip\"]');
    const glyph = chip?.querySelector('.v-sm-glyph');
    cards_meta[el.dataset.card] = {
      classes: [...el.classList],
      chip_classes: chip ? [...chip.classList] : [],
      glyph_tag: glyph ? glyph.tagName.toLowerCase() : '',
      glyph_html: glyph && glyph.tagName.toLowerCase() === 'g' ? glyph.innerHTML : '',
      is_dot: Boolean(chip?.querySelector('path.v-sm-solid'))
    };
  }
  const stages_meta = {};
  for (const el of map.querySelectorAll('[data-stage]')) {
    const badge = el.querySelector('[data-part=\"badge\"]');
    stages_meta[el.dataset.stage] = {
      badge_classes: badge ? [...badge.classList] : []
    };
  }
  const zone_tones = [...map.querySelectorAll('g.v-sm-toned')]
    .filter((g) => g.querySelector('.v-sm-zone'))
    .flatMap((g) => [...g.classList].filter((c) => c.startsWith('sm-t-')));
  const rects = [...(drawing ? drawing.querySelectorAll('[data-card]') : [])].map((c) => {
    const t = c.querySelector('.v-sm-card, .v-sm-target, .v-sm-pill, rect, polygon') || c;
    return { id: c.dataset.card, r: t.getBoundingClientRect() };
  });
  const cardAt = (p) => {
    const found = rects
      .map((c) => ({ id: c.id, d: Math.hypot(Math.max(c.r.left - p.x, 0, p.x - c.r.right), Math.max(c.r.top - p.y, 0, p.y - c.r.bottom)) }))
      .filter((c) => c.d <= 2)
      .sort((a, b) => a.d - b.d);
    return found.length ? found[0].id : '(no card)';
  };
  // The end mark of a link, told by the shape the engine draws: a diamond is a path of the ring's class, and a bar and
  // a tick are paths of the cross's class.
  const endType = (g) => {
    if (g.querySelector('.v-sm-arrow')) return 'arrow';
    const ring = g.querySelector('.v-sm-ring');
    if (ring) return ring.tagName === 'circle' ? 'ring' : 'diamond';
    const cross = g.querySelector('.v-sm-cross');
    if (!cross) return 'none';
    const d = cross.getAttribute('d') || '';
    return d.startsWith('M-1,-5') ? 'bar' : d.startsWith('M-4,0') ? 'tick' : 'cross';
  };
  const links_meta = [...(drawing ? drawing.querySelectorAll('[data-part=\"link\"]') : [])]
    .filter((g) => !g.classList.contains('v-sm-trunk'))
    .map((g) => {
      const path = g.querySelector('path.v-sm-link');
      const len = path ? path.getTotalLength() : 0;
      const pt = (at) => path.getPointAtLength(at).matrixTransform(path.getScreenCTM());
      const edge = path ? `${cardAt(pt(0))} -> ${cardAt(pt(len))}` : '';
      return {
        edge,
        group_classes: [...g.classList],
        line_classes: path ? [...path.classList] : [],
        rail_count: g.querySelectorAll('path.v-sm-rail').length,
        end_type: endType(g)
      };
    });
  const icon_svg = {};
  if (window.stagemap?.icons && window.stagemap?.ui?.icon) {
    for (const ic of window.stagemap.icons) {
      icon_svg[ic] = window.stagemap.ui.icon(ic)?.innerHTML || '';
    }
  }
  return JSON.stringify({
    rect: { x: Math.max(0, rect.left), y: Math.max(0, rect.top), width: Math.max(1, rect.width), height: Math.max(1, rect.height) },
    root_width: Math.round(rect.width),
    root_height: Math.round(rect.height),
    drawing_tag: drawing ? drawing.tagName.toLowerCase() : '',
    title_text: title ? title.textContent.trim() : '',
    subtitle_text: map.querySelector('.v-sm-sub')?.textContent.trim() || '',
    legend_items: map.querySelectorAll('.v-sm-legend .v-sm-legbtn').length,
    summary_tiles: map.querySelectorAll('.v-sm-tiles > div').length,
    legend_text: map.querySelector('.v-sm-legend')?.textContent.trim() || '',
    steps_shown: visible(moments),
    caption_text: caption ? caption.textContent.trim() : '',
    panels_shown: visible(detail) || visible(panel),
    trunk_count: map.querySelectorAll('.v-sm-trunk path.v-sm-link').length,
    pause_shown: visible(pause),
    flow_dots: map.querySelectorAll('.v-sm-flow').length,
    item_rows: map.querySelectorAll('.v-sm-row').length,
    card_text: [...(drawing ? drawing.querySelectorAll('[data-card]') : [])].map((el) => el.textContent).join(' '),
    row_more: map.querySelectorAll('.v-sm-rowmore').length,
    item_bands: map.querySelectorAll('.v-sm-itemband').length,
    row_note_classes: [...map.querySelectorAll('.v-sm-rownote')].map((el) => [...el.classList]),
    full_shown: visible(full),
    lens_count: map.querySelectorAll('.v-sm-lens').length,
    target_card: target ? target.dataset.card : null,
    has_look_css: document.querySelector('style[data-stagemap-look-css]') !== null,
    mode: root ? root.getAttribute('data-stagemap-mode') : null,
    card_font: card ? getComputedStyle(card).fontFamily : '',
    title_font: title ? getComputedStyle(title).fontFamily : '',
    roles,
    cards_meta,
    stages_meta,
    zone_tones,
    links_meta,
    icon_svg
  });
})()"

# Remounts `#map` cleanly on the already-open page without reloading the document.
gallery_mount_one <- function(page, case) {
  checkmate::assert_list(page)
  checkmate::assert_list(case)
  css_dim <- function(v, default) {
    if (is.null(v)) {
      default
    } else if (is.numeric(v)) {
      paste0(v, "px")
    } else {
      as.character(v)
    }
  }
  font_flag <- if (isTRUE(case$override_fonts)) "true" else "false"
  x <- case$widget$x
  x_meta <- jsonlite::toJSON(x[setdiff(names(x), "data")], auto_unbox = TRUE, null = "null")
  x_data_str <- jsonlite::toJSON(as.character(x$data), auto_unbox = TRUE)
  js <- sprintf(
    "(() => {
      if (!window.__smFontSheet) {
        window.__smFontSheet = new CSSStyleSheet();
        window.__smFontSheet.replaceSync(`* {
          --stagemap-font-display: Arial, \"Liberation Sans\", sans-serif !important;
          --stagemap-font-body: Arial, \"Liberation Sans\", sans-serif !important;
          --stagemap-font-mono: \"Courier New\", \"Liberation Mono\", monospace !important;
        }`);
      }
      const sheets = document.adoptedStyleSheets.filter((s) => s !== window.__smFontSheet);
      document.adoptedStyleSheets = %s ? [...sheets, window.__smFontSheet] : sheets;
      const old = document.getElementById('map');
      const host = (old && old.parentElement) || document.getElementById('htmlwidget_container') || document.body;
      if (old) old.remove();
      for (const s of document.querySelectorAll('script[data-for=\"map\"]')) s.remove();
      const el = document.createElement('div');
      el.id = 'map';
      el.className = 'stage_map html-widget';
      el.style.width = %s;
      el.style.height = %s;
      host.appendChild(el);
      const x = %s;
      x.data = JSON.parse(%s);
      const script = document.createElement('script');
      script.type = 'application/json';
      script.setAttribute('data-for', 'map');
      script.textContent = JSON.stringify({ x, evals: [], jsHooks: [] });
      document.body.appendChild(script);
      window.HTMLWidgets.staticRender();
      return true;
    })()",
    font_flag,
    jsonlite::toJSON(css_dim(case$widget$width, "100%"), auto_unbox = TRUE),
    jsonlite::toJSON(css_dim(case$widget$height, "auto"), auto_unbox = TRUE),
    x_meta,
    x_data_str
  )
  page_js(page, js)
  invisible(page)
}

# Waits for either a drawn card or an immediate render error (never waits 30s on a broken render).
gallery_wait_drawn <- function(page, id) {
  checkmate::assert_list(page)
  checkmate::assert_string(id, min.chars = 1L)
  seconds <- browser_wait()
  deadline <- Sys.time() + seconds
  probe_js <- "(() => {
    const map = document.getElementById('map');
    if (!map) return { state: 'wait' };
    if (map.querySelector('.sm-has-error')) {
      return { state: 'error', msg: map.querySelector('.sm-has-error').textContent.trim() || 'render error' };
    }
    const text = map.textContent.trim();
    if (text.startsWith('stagemap:')) return { state: 'error', msg: text };
    if (map.querySelector('.v-sm-picture > svg [data-card], .v-sm-picture > table [data-card]')) {
      return { state: 'ready' };
    }
    return { state: 'wait' };
  })()"
  repeat {
    if (length(page$messages$seen) > 0L) {
      return(paste("console:", paste(page$messages$seen, collapse = "; ")))
    }
    reply <- page_try(page, probe_js, seconds)
    if (!is.null(reply$problem)) {
      return(reply$problem)
    }
    val <- reply$value
    if (identical(val$state, "error")) {
      return(val$msg)
    }
    if (identical(val$state, "ready")) {
      return(NULL)
    }
    if (Sys.time() >= deadline) {
      return(sprintf("timed out waiting for '%s' to draw after %s s", id, seconds))
    }
    Sys.sleep(0.03)
  }
}

gallery_check_case <- function(case, structure, metrics, messages) {
  checkmate::assert_list(case)
  checkmate::assert_list(structure)
  checkmate::assert_list(metrics)
  checkmate::assert_character(messages, any.missing = FALSE)
  problems <- if (length(messages) > 0L) paste("console:", paste(messages, collapse = "; ")) else character()
  if (any(unlist(structure$page$drawing) <= 0)) {
    problems <- c(problems, sprintf("non-positive drawing size: %s", paste(structure$page$drawing, collapse = "x")))
  }
  got_cards <- vapply(structure$cards, function(c) c$id, "")
  if (!is.null(case$expected_cards) && !setequal(got_cards, case$expected_cards)) {
    problems <- c(problems, sprintf("cards mismatch: got (%s)", paste(got_cards, collapse = ", ")))
  }
  got_stages <- vapply(structure$stages, function(st) st$id, "")
  if (!is.null(case$expected_stages) && !all(case$expected_stages %in% got_stages)) {
    problems <- c(problems, sprintf("stages missing: got (%s)", paste(got_stages, collapse = ", ")))
  }
  got_links <- sort(unlist(structure$links) %||% character())
  if (!is.null(case$expected_links) && !identical(got_links, sort(case$expected_links))) {
    problems <- c(
      problems,
      sprintf(
        "links mismatch: expected (%s), got (%s)",
        paste(sort(case$expected_links), collapse = ", "),
        paste(got_links, collapse = ", ")
      )
    )
  } else if (isTRUE(case$expect_links)) {
    if (length(got_links) == 0L) {
      problems <- c(problems, "expected links")
    }
    broken <- grep("(no card)", got_links, fixed = TRUE, value = TRUE)
    if (length(broken) > 0L) problems <- c(problems, sprintf("unattached link(s): %s", paste(broken, collapse = ", ")))
  }
  if (!is.null(case$check)) {
    problems <- c(problems, case$check(structure, metrics))
  }
  problems
}

# Runs all gallery cases on one open Chrome page, writing PNGs into `out_dir`. Returns a character vector of failures.
gallery_run <- function(cases, out_dir, env = parent.frame()) {
  checkmate::assert_list(cases, min.len = 1L)
  checkmate::assert_string(out_dir, min.chars = 1L)
  checkmate::assert_environment(env)
  first <- cases[[1L]]
  role_names_json <- jsonlite::toJSON(
    asNamespace("stagemap")$sm_value_lists()[["map_theme(roles)"]]$values,
    auto_unbox = TRUE
  )
  metrics_js <- sprintf(gallery_metrics_js, role_names_json)
  page <- open_widget(first$widget, viewport = c(1200L, 900L), env = env)
  page$session$Input$dispatchMouseEvent(type = "mouseMoved", x = 2, y = 2)
  failures <- character()
  for (i in seq_along(cases)) {
    one <- cases[[i]]
    page$messages$seen <- character()
    gallery_mount_one(page, one)
    err <- gallery_wait_drawn(page, one$id)
    if (!is.null(err)) {
      failures <- c(failures, sprintf("%s: %s", one$id, err))
      next
    }
    page_js(
      page,
      "new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)))"
    )
    structure <- parse_structure(page_js(page, sprintf(structure_js, jsonlite::toJSON("map", auto_unbox = TRUE))))
    metrics <- jsonlite::fromJSON(page_js(page, metrics_js), simplifyVector = FALSE)
    problems <- gallery_check_case(one, structure, metrics, page$messages$seen)
    if (length(problems) > 0L) {
      failures <- c(failures, sprintf("%s: %s", one$id, paste(problems, collapse = "; ")))
    }
    png <- file.path(out_dir, paste0(one$id, ".png"))
    shot <- page$session$Page$captureScreenshot(
      format = "png",
      clip = list(
        x = metrics$rect$x,
        y = metrics$rect$y,
        width = metrics$rect$width,
        height = metrics$rect$height,
        scale = 1
      ),
      captureBeyondViewport = TRUE
    )
    writeBin(jsonlite::base64_dec(shot$data), png)
  }
  failures
}
