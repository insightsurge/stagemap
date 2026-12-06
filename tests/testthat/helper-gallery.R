# Gallery cases built from R/registry.R and a single-page runner shared by test-gallery-browser.R and tools/gallery.R.
# Callers include tools/gallery.R outside testthat, so nothing here may call testthat.

gallery_depot_tables <- function() {
  cards <- data.frame(
    id = c("p1", "p2", "p3", "p4", "p5", "p6"),
    label = c("Scan label", "Weigh parcel", "Customs check", "Sort bay", "Load van", "Sign route"),
    stage = c("intake", "intake", "sort", "sort", "dispatch", "dispatch"),
    lane = c("local", "local", "local", "trunk", "local", "trunk"),
    status = c("done", "running", "waiting", "failed", "skipped", "done")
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
    "stage-map-target"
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
  check = NULL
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
  list(
    id = id,
    fn = fn,
    argument = argument,
    value = value,
    widget = widget,
    expected_cards = expected_cards,
    expected_stages = expected_stages,
    expect_links = expect_links,
    override_fonts = override_fonts,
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
  add_full <- function(id, fn, arg, val, widget = NULL, override_fonts = TRUE, check = NULL, ...) {
    if (is.null(widget)) {
      widget <- full_map(..., element_id = "map")
    }
    add(id, fn, arg, val, widget, full_cards, full_stages, TRUE, override_fonts, check)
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
          target = "p6",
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
          want_tag <- if (identical(v, "dates")) "table" else "svg"
          if (!identical(m$drawing_tag, want_tag)) sprintf("expected <%s> drawing, got <%s>", want_tag, m$drawing_tag)
        }
      )
    })
  }

  for (val in value_lists[["stage_map(orientation)"]]$values) {
    local({
      v <- val
      add_full(
        paste0("stage_map-orientation-", v),
        "stage_map",
        "orientation",
        v,
        orientation = v,
        check = function(s, m) {
          xs <- vapply(s$stages, function(st) st$box[[1L]], 0)
          ys <- vapply(s$stages, function(st) st$box[[2L]], 0)
          if (identical(v, "landscape") && !all(diff(xs) > 0)) {
            "expected stages left-to-right in landscape"
          } else if (identical(v, "portrait") && !all(diff(ys) > 0)) {
            "expected stages top-to-bottom in portrait"
          }
        }
      )
    })
  }

  steps <- data.frame(id = c("s1", "s2"), label = c("Start", "Finish"), stage = c("write", "ship"))
  changes <- data.frame(step = "s2", card = "b", stage = "ship", status = "done")
  for (val in value_lists[["stage_map(motion)"]]$values) {
    local({
      v <- val
      add_full(
        paste0("stage_map-motion-", v),
        "stage_map",
        "motion",
        v,
        widget = full_map(motion = v, element_id = "map") |> stagemap::add_steps(steps, changes = changes),
        check = function(s, m) if (!isTRUE(m$steps_shown)) "expected step player shown"
      )
    })
  }

  bundle_cards <- data.frame(
    id = c("hub", "b1", "b2", "b3", "b4"),
    label = c("Hub", "Route A", "Route B", "Route C", "Route D"),
    stage = c("in", "out", "out", "out", "out"),
    lane = c("l1", "l1", "l2", "l1", "l2"),
    status = c("done", "running", "waiting", "done", "waiting")
  )
  bundle_links <- data.frame(from = rep("hub", 4L), to = c("b1", "b2", "b3", "b4"), kind = rep("send", 4L))
  for (val in value_lists[["stage_map(bundle_links)"]]$values) {
    local({
      v <- val
      add(
        paste0("stage_map-bundle_links-", v),
        "stage_map",
        "bundle_links",
        v,
        stagemap::stage_map(bundle_cards, bundle_links = v, element_id = "map") |>
          stagemap::add_links(bundle_links, kinds = data.frame(id = "send", label = "Sent")),
        bundle_cards$id,
        c("in", "out"),
        TRUE,
        TRUE,
        function(s, m) {
          if (identical(v, "trunk") && m$trunk_count == 0L) {
            "expected trunk paths for bundle_links = 'trunk'"
          } else if (identical(v, "none") && m$trunk_count > 0L) {
            "expected no trunk paths for bundle_links = 'none'"
          }
        }
      )
    })
  }

  for (val in value_lists[["stage_map(flow)"]]$values) {
    local({
      v <- val
      add_full(paste0("stage_map-flow-", v), "stage_map", "flow", v, flow = v, check = function(s, m) {
        if (identical(v, "on") && !isTRUE(m$pause_shown)) {
          "expected pause button for flow = 'on'"
        } else if (identical(v, "off") && isTRUE(m$pause_shown)) {
          "expected no pause button for flow = 'off'"
        }
      })
    })
  }

  for (val in value_lists[["stage_map(density)"]]$values) {
    local({
      v <- val
      add_full(paste0("stage_map-density-", v), "stage_map", "density", v, density = v, check = function(s, m) {
        h <- vapply(s$cards, function(c) c$box[[4L]], 0)
        if (identical(v, "compact") && !all(h <= 55)) {
          "expected compact height <= 55 px"
        } else if (identical(v, "comfortable") && !all(h >= 70)) {
          "expected comfortable height >= 70 px"
        }
      })
    })
  }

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
  add_full("stage_map-target-null", "stage_map", "target", "NULL", target = NULL)
  for (tgt in c("p6", "p4")) {
    local({
      t <- tgt
      w <- stagemap::stage_map(
        depot$cards,
        depot$stages,
        depot$lanes,
        layout = "levels",
        target = t,
        element_id = "map"
      ) |>
        stagemap::add_links(depot$links, kinds = depot$kinds)
      add(
        paste0("stage_map-target-", t),
        "stage_map",
        "target",
        t,
        w,
        depot$cards$id,
        NULL,
        TRUE,
        TRUE,
        function(s, m) {
          if (!identical(m$target_card, t)) sprintf("expected target '%s', got '%s'", t, m$target_card %||% "")
        }
      )
      add(
        paste0("level_map-target-", t),
        "level_map",
        "target",
        t,
        stagemap::level_map(
          depot$cards,
          depot$stages,
          depot$lanes,
          target = t,
          element_id = "map"
        ) |>
          stagemap::add_links(depot$links, kinds = depot$kinds),
        depot$cards$id,
        NULL,
        TRUE,
        TRUE
      )
    })
  }

  var_cards <- transform(
    depot$cards,
    variants = c("express,standard", "standard", "express,standard", "standard", "express,standard", "standard")
  )
  var_map <- function(variant) {
    stagemap::stage_map(
      var_cards,
      depot$stages,
      depot$lanes,
      variant = variant,
      element_id = "map"
    ) |>
      stagemap::add_variants(data.frame(id = c("express", "standard"), label = c("Express", "Standard")))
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

  add_full("stage_map-statuses-null", "stage_map", "statuses", "NULL", statuses = NULL)
  add_full(
    "stage_map-statuses-named",
    "stage_map",
    "statuses",
    "named character",
    statuses = c(done = "Cleared", running = "Active"),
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
        "stage_map",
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
        "stage_map",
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
        "stage_map",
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
    status = c("done", "done", "running", "waiting", "failed", "skipped")
  )
  cell_stage <- data.frame(id = "bay", label = "Sorting bay", width = 110)
  for (val in c(list(1L, 2L, 3L, 4L, 5L, 6L), list("auto"))) {
    local({
      v <- val
      add(
        paste0("stage_map-cell_columns-", v),
        "stage_map",
        "cell_columns",
        as.character(v),
        stagemap::stage_map(cell_cards, cell_stage, panels = FALSE, cell_columns = v, element_id = "map"),
        cell_cards$id,
        "bay",
        FALSE,
        TRUE,
        function(s, m) {
          xs <- vapply(s$cards, function(c) c$box[[1L]], 0)
          if (identical(v, 1L) && length(unique(round(xs / 10))) > 1L) {
            "expected 1 column when cell_columns = 1"
          } else if (is.numeric(v) && v >= 2L && length(unique(round(xs / 10))) < 2L) {
            sprintf("expected >= 2 columns for cell_columns = %s", v)
          }
        }
      )
    })
  }

  add_full("stage_map-lens-null", "stage_map", "lens", "NULL", lens = NULL, check = function(s, m) {
    if (m$lens_count > 0L) "expected no lens picker"
  })
  add_full("stage_map-lens-owner", "stage_map", "lens", "owner", lens = "owner", check = function(s, m) {
    if (m$lens_count == 0L) "expected lens picker"
  })
  add_full(
    "stage_map-player-null",
    "stage_map",
    "player",
    "NULL",
    widget = full_map(player = NULL, element_id = "map") |> stagemap::add_steps(steps, changes = changes),
    check = function(s, m) if (!isTRUE(m$steps_shown)) "expected player shown"
  )
  add_full(
    "stage_map-player-false",
    "stage_map",
    "player",
    "FALSE",
    widget = full_map(player = FALSE, element_id = "map") |> stagemap::add_steps(steps, changes = changes),
    check = function(s, m) if (isTRUE(m$steps_shown)) "expected player hidden"
  )
  add_full(
    "stage_map-player-true",
    "stage_map",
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
  add_full("stage_map-theme-null", "stage_map", "theme", "NULL", theme = NULL)
  add_full(
    "stage_map-theme-set",
    "stage_map",
    "theme",
    "map_theme",
    theme = stagemap::map_theme(accent = "#1b6b5a", bg = "#f5f7f6", text = "#162421"),
    check = function(s, m) if (!isTRUE(m$has_look_css)) "expected look CSS"
  )

  # board_map(columns) and add_steps(intro)
  bakery_cards <- data.frame(
    id = c("b1", "b2", "b3"),
    label = c("Croissant", "Sourdough", "Brioche"),
    lane = c("pastry", "hearth", "pastry"),
    status = c("done", "running", "waiting")
  )
  add(
    "board_map-columns-null",
    "board_map",
    "columns",
    "NULL",
    stagemap::board_map(bakery_cards, element_id = "map"),
    bakery_cards$id,
    c("done", "running", "waiting"),
    FALSE
  )
  add(
    "board_map-columns-set",
    "board_map",
    "columns",
    "waiting, running, done, failed",
    stagemap::board_map(bakery_cards, columns = c("waiting", "running", "done", "failed"), element_id = "map"),
    bakery_cards$id,
    c("waiting", "running", "done", "failed"),
    FALSE,
    TRUE,
    function(s, m) {
      got <- vapply(s$stages, function(st) st$id, "")
      if (!identical(got, c("waiting", "running", "done", "failed"))) "expected exact board column order"
    }
  )
  add_full(
    "add_steps-intro-null",
    "add_steps",
    "intro",
    "NULL",
    widget = full_map(element_id = "map") |> stagemap::add_steps(steps, changes = changes, intro = NULL)
  )
  add_full(
    "add_steps-intro-set",
    "add_steps",
    "intro",
    "Follow each stage.",
    widget = full_map(element_id = "map") |>
      stagemap::add_steps(steps, changes = changes, intro = "Follow each stage."),
    check = function(s, m) if (!grepl("Follow each stage.", m$caption_text, fixed = TRUE)) "expected intro caption"
  )

  # map_theme() arguments
  add_full("map_theme-preset-null", "map_theme", "preset", "NULL", theme = stagemap::map_theme(preset = NULL))
  for (val in value_lists[["map_theme(preset)"]]$values %||% character()) {
    add_full(paste0("map_theme-preset-", val), "map_theme", "preset", val, theme = stagemap::map_theme(preset = val))
  }
  for (spec in list(
    list(arg = "accent", val = "#8a3b6b", theme = stagemap::map_theme(accent = "#8a3b6b"), override = TRUE),
    list(arg = "bg", val = "#fbf6ee", theme = stagemap::map_theme(bg = "#fbf6ee"), override = TRUE),
    list(arg = "text", val = "#2e2335", theme = stagemap::map_theme(text = "#2e2335"), override = TRUE),
    list(arg = "font", val = "Georgia", theme = stagemap::map_theme(font = "Georgia"), override = FALSE),
    list(
      arg = "display_font",
      val = "Courier New",
      theme = stagemap::map_theme(font = "Georgia", display_font = "Courier New"),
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
        override_fonts = sp$override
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
          if (identical(sp$arg, "font") && !grepl("Georgia", m$card_font, fixed = TRUE)) {
            sprintf("expected card font Georgia, got '%s'", m$card_font)
          } else if (identical(sp$arg, "display_font") && !grepl("Courier New", m$title_font, fixed = TRUE)) {
            sprintf("expected title font Courier New, got '%s'", m$title_font)
          } else if (!sp$arg %in% c("font", "display_font") && !isTRUE(m$has_look_css)) {
            "expected look CSS"
          }
        }
      )
    })
  }

  add_full("map_theme-roles-null", "map_theme", "roles", "NULL", theme = stagemap::map_theme(roles = NULL))
  all_roles <- value_lists[["map_theme(roles)"]]$values
  role_widget <- full_map(theme = stagemap::map_theme(roles = gallery_role_palette(all_roles)), element_id = "map")
  role_widget$x$look$mode <- "light"
  add_full(
    "map_theme-roles-all",
    "map_theme",
    "roles",
    paste0("all ", length(all_roles), " roles"),
    widget = role_widget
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
  missing_values <- character()
  for (key in intersect(want_pairs, names(value_lists))) {
    values <- value_lists[[key]]$values
    matched <- Filter(function(c) identical(paste0(c$fn, "(", c$argument, ")"), key), cases)
    seen <- if (identical(key, "map_theme(roles)")) {
      unique(unlist(lapply(matched, function(c) names(c$widget$stagemap$keep$theme$roles))))
    } else {
      unique(vapply(matched, function(c) c$value, ""))
    }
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
  const map = document.getElementById('map');
  const drawing = map.querySelector('.v-sm-picture > svg, .v-sm-picture > table');
  const rect = map.getBoundingClientRect();
  const title = map.querySelector('.v-sm-title');
  const steps = map.querySelector('.v-sm-steps');
  const caption = map.querySelector('.v-sm-caption');
  const detail = map.querySelector('.sm-detail');
  const panel = map.querySelector('.v-sm-panel');
  const pause = map.querySelector('[data-k=\"pause\"]');
  const full = map.querySelector('[data-k=\"full-screen\"]');
  const target = map.querySelector('.v-sm-targetbox');
  const card = map.querySelector('[data-card]');
  const visible = (el) => el !== null && !el.hidden && el.getClientRects().length > 0;
  return JSON.stringify({
    rect: { x: Math.max(0, rect.left), y: Math.max(0, rect.top), width: Math.max(1, rect.width), height: Math.max(1, rect.height) },
    root_width: Math.round(rect.width),
    root_height: Math.round(rect.height),
    drawing_tag: drawing ? drawing.tagName.toLowerCase() : '',
    title_text: title ? title.textContent.trim() : '',
    legend_items: map.querySelectorAll('.v-sm-legend .v-sm-legbtn').length,
    legend_text: map.querySelector('.v-sm-legend')?.textContent.trim() || '',
    steps_shown: visible(steps),
    caption_text: caption ? caption.textContent.trim() : '',
    panels_shown: visible(detail) || visible(panel),
    trunk_count: map.querySelectorAll('.v-sm-trunk path.v-sm-link').length,
    pause_shown: visible(pause),
    full_shown: visible(full),
    lens_count: map.querySelectorAll('.v-sm-lens').length,
    target_card: target ? target.dataset.card : null,
    has_look_css: document.querySelector('style[data-stagemap-look-css]') !== null,
    card_font: card ? getComputedStyle(card).fontFamily : '',
    title_font: title ? getComputedStyle(title).fontFamily : ''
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
  if (isTRUE(case$expect_links)) {
    if (length(structure$links) == 0L) {
      problems <- c(problems, "expected links")
    }
    broken <- grep("(no card)", unlist(structure$links), fixed = TRUE, value = TRUE)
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
    metrics <- jsonlite::fromJSON(page_js(page, gallery_metrics_js), simplifyVector = FALSE)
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
