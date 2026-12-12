skip_without_chrome()

# Opens `map` on a page and waits until the engine has drawn its cards. Returns the page.
open_map <- function(map, cards = 4L, env = parent.frame()) {
  page <- open_widget(map, env = env)
  wait_for_page(page, sprintf("document.querySelectorAll('#map [data-card]').length === %d", cards))
  page
}

# Whether the first element `selector` names inside the map is not hidden (false when there is none).
shown <- function(page, selector) {
  page_js(
    page,
    sprintf("(() => { const e = document.querySelector('#map %s'); return e !== null && !e.hidden; })()", selector)
  )
}

describe("stage_map() in a browser", {
  it("draws a map with every kind of data: its cards, stages and zone, with no error and no uncaught exception", {
    page <- open_map(full_map(title = "Release notes", element_id = "map"))
    expect_false(page_js(page, "document.querySelector('#map .sm-has-error') !== null"))
    expect_match(page_js(page, "document.querySelector('#map').textContent"), "Release notes", fixed = TRUE)
    expect_identical(page_js(page, "document.querySelectorAll('#map .v-sm-node').length"), 4L)
    expect_identical(page$messages$seen, character())
  })

  it("names an untitled map \"Stage map\" for screen readers", {
    page <- open_map(full_map(element_id = "map"))
    expect_true(page_js(page, "document.querySelector('#map svg[aria-label=\"Stage map\"]') !== null"))
  })

  it("names a map by its alt for screen readers, and draws its subtitle under the title", {
    page <- open_map(full_map(
      title = "Ferry times",
      subtitle = "Summer *only*",
      alt = "Three ferries",
      element_id = "map"
    ))
    expect_true(page_js(page, "document.querySelector('#map svg[aria-label=\"Three ferries\"]') !== null"))
    expect_match(page_js(page, "document.querySelector('#map').textContent"), "Summer only", fixed = TRUE)
  })

  it("shows the card details, the stage panel and the zone notes by default", {
    page <- open_map(full_map(element_id = "map"))
    expect_true(shown(page, ".sm-detail"))
    expect_true(shown(page, ".v-sm-panel"))
    expect_true(shown(page, ".v-sm-zones"))
    expect_match(page_js(page, "document.querySelector('#map .v-sm-zones').textContent"), "Two people read it.")
  })

  it("hides the card details, the stage panel and the zone notes with panels = FALSE", {
    page <- open_map(full_map(panels = FALSE, element_id = "map"))
    expect_false(shown(page, ".sm-detail"))
    expect_false(shown(page, ".v-sm-panel"))
    expect_false(shown(page, ".v-sm-zones"))
    expect_identical(page$messages$seen, character())
  })

  it("keeps the player out of sight until moments bring it", {
    page <- open_map(full_map(element_id = "map"))
    expect_false(shown(page, ".v-sm-steps"))
    moments <- data.frame(id = c("one", "two"), label = c("Start", "Move"), stage = c("write", "check"))
    stepped <- add_moments(full_map(element_id = "map"), moments)
    page <- open_map(stepped)
    expect_true(shown(page, ".v-sm-steps"))
    expect_identical(page$messages$seen, character())
  })

  it("fades every card but the highlighted ones and the links between them", {
    map <- sm_highlight(full_map(element_id = "map"), c("a", "b"))
    page <- open_map(map)
    dimmed <- "[...document.querySelectorAll('#map .v-sm-node.v-sm-dim')].map(n => n.dataset.card).sort().join()"
    wait_for_page(page, sprintf("%s === 'c,d'", dimmed))
    expect_identical(page_js(page, dimmed), "c,d")
    expect_identical(page$messages$seen, character())
  })

  it("loads the engine from the page's own folder, with no request to another site", {
    page <- open_map(full_map(element_id = "map"))
    sources <- page_js(page, "[...document.querySelectorAll('script[src], link[href]')].map(e => e.src || e.href)")
    expect_false(any(grepl("^https?://", unlist(sources))))
    expect_true(any(grepl("stage-map.js", unlist(sources), fixed = TRUE)))
  })

  it("draws statuses given as rows, cells of several columns, bundled links and a moment's changes without error", {
    cards <- data.frame(
      id = c("a", "b", "c", "d"),
      label = c("A", "B", "C", "D"),
      stage = c("s1", "s1", "s1", "s2"),
      lane = "l",
      status = c("done", "blocked", "active", "blocked")
    )
    map <- stage_map(
      cards,
      data.frame(id = c("s1", "s2"), label = c("One", "Two")),
      data.frame(id = "l", label = "Lane"),
      statuses = data.frame(
        id = c("done", "blocked"),
        label = c("Passed", "Blocked"),
        tone = c("good", "bad"),
        icon = c(NA, "lock")
      ),
      element_id = "map",
      options = map_options(cell_columns = 3, bundle_links = "trunk")
    ) |>
      add_links(data.frame(from = "a", to = "d")) |>
      add_moments(
        data.frame(id = c("one", "two"), label = c("Start", "Move"), stage = c("s1", "s2")),
        changes = data.frame(moment = "two", card = "b", stage = "s2", status = "done")
      )
    page <- open_map(map)
    expect_false(page_js(page, "document.querySelector('#map .sm-has-error') !== null"))
    legend <- page_js(page, "document.querySelector('#map').textContent")
    expect_match(legend, "Passed", fixed = TRUE)
    expect_match(legend, "Blocked", fixed = TRUE)
    expect_identical(page$messages$seen, character())
  })

  it("draws, with no error, what R lets through: ids that join, variants cut at commas, and stages left to the cards", {
    cards <- data.frame(
      id = c("a", "b"),
      label = c("A", "B"),
      stage = c("one", "two"),
      lane = "l",
      variants = c("v1,v2", " v2 , v1,")
    )
    map <- stage_map(cards, layout = "levels", into = "b", element_id = "map") |>
      add_variants(data.frame(id = c("v1", "v2"), label = c("V1", "V2"))) |>
      sm_variant("v1") |>
      add_links(data.frame(from = "a", to = "b", moment = "p")) |>
      add_moments(data.frame(id = "p", label = "P", stage = "two"))
    page <- open_map(map, cards = 2L)
    expect_false(page_js(page, "document.querySelector('#map .sm-has-error') !== null"))
    expect_identical(page$messages$seen, character())
  })
})

describe("stage_map(orientation = \"portrait\") in a browser", {
  # The map in one orientation at 1200 px: its structure, and what the page's pick event says for a click on each card.
  seen <- function(orientation) {
    map <- full_map(element_id = "map", orientation = orientation)
    page <- open_widget(map, viewport = c(1200, 900))
    structure <- read_structure(page)
    page_js(
      page,
      "window.__picks = []; document.getElementById('map').addEventListener('stagemap:select', (e) =>
         window.__picks.push(JSON.stringify(['kind', 'id', 'ids', 'stage', 'from', 'label', 'still', 'by']
           .map((key) => [key, e.detail[key] === undefined ? null : e.detail[key]]))))"
    )
    for (i in seq_len(4L)) {
      spot <- wait_spot(page, sprintf("#map [data-card=\"%s\"] .v-sm-card", c("a", "b", "c", "d")[[i]]))
      for (type in c("mousePressed", "mouseReleased")) {
        page$session$Input$dispatchMouseEvent(
          type = type,
          x = spot[[1]],
          y = spot[[2]],
          button = "left",
          clickCount = 1L
        )
      }
      wait_page(page, sprintf("window.__picks.length === %d", i))
    }
    lanes <- jsonlite::fromJSON(page_js(
      page,
      "JSON.stringify([...document.querySelectorAll('#map .v-sm-lane')].map((lane) => {
         const box = lane.getBoundingClientRect();
         return { text: lane.textContent.trim(), x: Math.round(box.x), y: Math.round(box.y) };
       }))"
    ))
    list(
      structure = structure,
      lanes = lanes,
      picks = unlist(page_js(page, "window.__picks")),
      messages = page$messages$seen
    )
  }

  it("has the same cards, names, focus order and pick values as landscape, with the stages down the page", {
    landscape <- seen("landscape")
    portrait <- seen("portrait")
    cards <- function(x) lapply(x$structure$cards, function(card) c(card$id, card$name))
    stage_ids <- function(x) vapply(x$structure$stages, function(stage) stage$id, "")
    expect_identical(cards(portrait), cards(landscape))
    expect_identical(stage_ids(portrait), stage_ids(landscape))
    expect_identical(portrait$structure$focus, landscape$structure$focus)
    expect_identical(portrait$structure$links, landscape$structure$links)
    expect_identical(portrait$structure$summary, landscape$structure$summary)
    expect_identical(portrait$picks, landscape$picks)
    expect_identical(portrait$messages, character())
    # The first stage lies left of the last one in landscape, and above it in portrait
    corner <- function(x, at) vapply(x$structure$stages, function(stage) stage$box[[at]], 0)
    expect_true(all(diff(corner(landscape, 1L)) > 0))
    expect_true(all(diff(corner(portrait, 2L)) > 0))
    # The lanes lie one under the other in landscape, and left to right in portrait
    expect_identical(landscape$lanes$text, c("Docs", "Code"))
    expect_identical(portrait$lanes$text, c("Docs", "Code"))
    expect_gt(diff(landscape$lanes$y), 0)
    expect_gt(diff(portrait$lanes$x), 0)
    expect_lte(abs(diff(portrait$lanes$y)), 1)
  })

  it("draws a board with its statuses as rows and its lanes left to right, with no error", {
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("Draft", "Review", "Publish"),
      lane = c("docs", "code", "docs"),
      status = c("done", "active", "waiting")
    )
    page <- open_widget(
      board_map(cards, element_id = "map", options = map_options(orientation = "portrait")),
      viewport = c(1200, 900)
    )
    structure <- read_structure(page)
    expect_identical(vapply(structure$stages, function(stage) stage$id, ""), c("done", "active", "waiting"))
    expect_true(all(diff(vapply(structure$stages, function(stage) stage$box[[2L]], 0)) > 0))
    card <- function(id) Filter(function(one) one$id == id, structure$cards)[[1L]]$box
    # Draft and Publish share a lane and lie one above the other; Review is in the lane to their right
    expect_lte(abs(card("a")[[1L]] - card("c")[[1L]]), 1)
    expect_gt(card("b")[[1L]], card("a")[[1L]])
    expect_gt(card("c")[[2L]], card("a")[[2L]])
    expect_identical(page$messages$seen, character())
  })
})

describe("a folded map and a trunk bundle in a browser", {
  it("counts the links a line stands for and those inside a fold, keeps effects quiet, and raises no error", {
    cards <- data.frame(
      id = c("a", "b", "c", "d", "e"),
      label = c("Draft", "Review", "Publish", "Archive", "Share"),
      stage = c("s1", "s2", "s2", "s2", "s3"),
      lane = "l",
      status = c("done", "failed", "done", "done", "waiting")
    )
    stages <- data.frame(id = c("s1", "s2", "s3"), label = c("One", "Two", "Three"), folded = c(FALSE, TRUE, FALSE))
    # Comfortable density leaves the gap a count needs; where there is none, the engine draws a dot
    map <- stage_map(
      cards,
      stages,
      element_id = "map",
      options = map_options(density = "comfortable", bundle_links = "trunk")
    ) |>
      add_links(
        data.frame(from = c("a", "a", "a", "b"), to = c("b", "c", "d", "c"), kind = "k"),
        kinds = data.frame(id = "k", label = "Hands on", effect = "move")
      )
    page <- open_widget(map, viewport = c(1200, 900))
    wait_for_page(page, "document.querySelector('#map [data-card]') !== null")
    page_settle(page$session)
    badges <- unlist(page_js(page, "[...document.querySelectorAll('#map .v-sm-badge')].map((b) => b.textContent)"))
    # Three links from Draft end in the fold as one line, and one link runs inside it
    expect_identical(badges, "3")
    inside <- page_js(
      page,
      "[...document.querySelectorAll('#map [data-card^=\"fold:\"]')].map((p) => p.getAttribute('aria-label')).join()"
    )
    expect_match(inside, "1 link inside", fixed = TRUE)
    expect_match(inside, "failed", fixed = TRUE)
    expect_identical(page$messages$seen, character())
  })

  # Five cards in a stage that can fold, one with a status of the map's own that is given no tone
  fold_cards <- data.frame(
    id = c("a", "b", "c", "d", "e", "f", "g"),
    label = c("A", "B", "C", "D", "E", "F", "G"),
    stage = c("s1", "s2", "s2", "s2", "s2", "s2", "s3"),
    lane = "l",
    status = c("done", "done", "parked", "failed", "waiting", "skipped", "done")
  )
  fold_stages <- data.frame(id = c("s1", "s2", "s3"), label = c("One", "Two", "Three"))
  parked <- data.frame(id = "parked", label = "Parked")
  # The chips of the folded pills, by class and the count each shows, the pills' other words, and what lines show
  pills_js <- paste0(
    "(() => { const q = (s) => [...document.querySelectorAll('#map [data-card^=\"fold:\"] ' + s)]; return {",
    " chips: q('[data-part=chip]').map((c) => c.getAttribute('class')),",
    " counts: q('[data-part=chip]').map((c) => Number.parseInt(c.textContent.replace('\u2013', ''), 10)),",
    " words: q('text.v-sm-who').map((t) => t.textContent),",
    " dots: document.querySelectorAll('#map .v-sm-hand').length,",
    " badges: [...document.querySelectorAll('#map [data-part=badge]')].map((b) => b.textContent) }; })()"
  )
  drawn <- function(map, width = 1200) {
    page <- open_widget(map, viewport = c(width, 900))
    wait_for_page(page, "document.querySelector('#map [data-card]') !== null")
    page_settle(page$session)
    seen <- lapply(page_js(page, pills_js), function(x) unlist(x))
    expect_identical(page$messages$seen, character())
    seen
  }
  folded_stage <- function(...) {
    stages <- fold_stages
    stages$folded <- c(FALSE, TRUE, FALSE)
    stage_map(fold_cards, stages, statuses = parked, element_id = "map", ...) |>
      add_links(data.frame(from = "a", to = c("b", "c")))
  }

  it("keeps the worst statuses in a narrow fold, a status of your own with no tone among the muted", {
    seen <- drawn(folded_stage())
    expect_true("sm-s-failed" %in% seen$chips)
    expect_lt(length(seen$chips), 5L)
    # The statuses of equal rank leave in the order of their list, so a muted one of your own goes before "skipped"
    if ("sm-s-skipped" %in% seen$chips) {
      expect_false("sm-t-muted" %in% seen$chips)
    }
    expect_true(paste0("+", 5L - sum(seen$counts)) %in% seen$words)
    # With no room for the count of the two merged links, the line has the dot of a forward line
    expect_identical(seen$dots, 1L)
    expect_null(seen$badges)
  })

  it("draws a status of your own with no tone as muted, in the stacked view of a narrow box", {
    seen <- drawn(folded_stage(), width = 420)
    expect_true("sm-t-muted" %in% seen$chips)
    expect_null(seen$badges)
  })

  it("shows the count of merged links where there is room", {
    seen <- drawn(folded_stage(options = map_options(density = "comfortable")))
    expect_identical(seen$badges, "2")
  })

  it("keeps the worst status of a narrow folded lane and counts the cards left out", {
    cards <- fold_cards
    cards$lane <- c("top", "l", "l", "l", "l", "l", "top")
    lanes <- data.frame(id = c("top", "l"), label = c("Top", "Low"), folded = c(FALSE, TRUE))
    cards$stage <- c("s1", "s1", "s1", "s1", "s1", "s1", "s3")
    seen <- drawn(stage_map(cards, fold_stages, lanes, statuses = parked, element_id = "map"), width = 700)
    expect_true("sm-s-failed" %in% seen$chips)
    expect_true(paste0("+", 5L - sum(seen$counts)) %in% seen$words)
  })

  it("counts the links of a trunk where the gap leaves room", {
    cards <- data.frame(
      id = c("a", "b", "c", "d", "e"),
      label = c("Spec", "Parser", "Checks", "Layout", "Report"),
      stage = c("s1", "s2", "s2", "s2", "s2"),
      lane = c("docs", "docs", "code", "ops", "docs")
    )
    # A labelled link beside the trunk widens the gap
    map <- stage_map(cards, element_id = "map", options = map_options(bundle_links = "trunk")) |>
      add_links(data.frame(from = "a", to = c("b", "c", "d", "e"), label = c(NA, NA, NA, "final report")))
    page <- open_widget(map, viewport = c(1200, 900))
    wait_for_page(page, "document.querySelector('#map [data-card]') !== null")
    page_settle(page$session)
    badges <- unlist(page_js(page, "[...document.querySelectorAll('#map .v-sm-badge')].map((b) => b.textContent)"))
    expect_identical(badges, "3")
    expect_identical(page$messages$seen, character())
  })
})

describe("stage_map(class = ) in a browser", {
  cards <- data.frame(
    id = c("a", "b", "c"),
    label = c("Draft", "Review", "Publish"),
    stage = c("s", "s", "t"),
    lane = "docs",
    status = c("done", "active", "failed")
  )
  days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), date = c("2026-03-02", "2026-03-03"))

  # Every kind of map, made with `class`. A new map function joins this list (the rule in .claude/rules/r-code.md).
  classed_maps <- list(
    stage_map = function(class) stage_map(cards, class = class, element_id = "map"),
    board_map = function(class) board_map(cards, class = class, element_id = "map"),
    level_map = function(class) level_map(cards, into = "c", class = class, element_id = "map"),
    date_map = function(class) date_map(cards, days, class = class, element_id = "map"),
    relay_map = function(class) relay_map(cards[names(cards) != "lane"], class = class, element_id = "map")
  )

  for (fn in names(classed_maps)) {
    it(sprintf("puts class on the widget root of %s() beside htmlwidgets' own classes", fn), {
      page <- open_widget(classed_maps[[fn]]("release-map wide"))
      wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
      classes <- unlist(page_js(page, "[...document.getElementById('map').classList]"))
      expect_true(all(c("stage_map", "html-widget", "release-map", "wide") %in% classes))
      expect_identical(page$messages$seen, character())
    })
  }

  # In a Shiny app the widget asks for the page's light or dark mode (look mode "host"), and the drawing then declares the
  # engine's variables itself, so the documented selector names the drawing inside the classed box.
  for (mode in list(NULL, "host")) {
    where <- if (is.null(mode)) "on a static page" else "in the mode a Shiny app asks for"
    it(sprintf("lets page CSS set --stagemap-* variables for one map %s", where), {
      styled <- stage_map(cards, class = "release-map", element_id = "map")
      styled$x$look$mode <- mode
      styled$prepend <- list(htmltools::tags$style(
        paste0(
          ".release-map [data-stagemap-visual] { --stagemap-stage-map-card-radius: 0px; ",
          "--stagemap-font-body: \"Inter\", sans-serif; }"
        )
      ))
      page <- open_widget(styled)
      wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
      # The cards, drawn as rectangles, are square
      expect_identical(page_js(page, "getComputedStyle(document.querySelector('#map rect.v-sm-card')).rx"), "0px")
      expect_match(
        page_js(page, "getComputedStyle(document.querySelector('#map .v-sm')).fontFamily"),
        "Inter",
        fixed = TRUE
      )
      expect_identical(page$messages$seen, character())
    })
  }

  it("updates and removes classes on a redraw, leaving htmlwidgets' own classes intact", {
    page <- open_widget(stage_map(cards, class = "release-map wide", element_id = "map"))
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    redraw <- function(class) {
      x <- jsonlite::toJSON(stage_map(cards, class = class, element_id = "map")$x, auto_unbox = TRUE, null = "null")
      page_js(page, sprintf("HTMLWidgets.find('#map').renderValue(%s)", x))
    }
    redraw("draft-map")
    classes <- unlist(page_js(page, "[...document.getElementById('map').classList]"))
    expect_true(all(c("stage_map", "html-widget", "draft-map") %in% classes))
    expect_false(any(c("release-map", "wide") %in% classes))
    redraw(NULL)
    classes <- unlist(page_js(page, "[...document.getElementById('map').classList]"))
    expect_true(all(c("stage_map", "html-widget") %in% classes))
    expect_false("draft-map" %in% classes)
  })
})

describe("map_options(card_order =) in a browser", {
  # Two stages, one lane: the rows give a and b, then x and y, and the links a-y and b-x cross in that order.
  crossing_map <- function(order) {
    stage_map(
      data.frame(
        id = c("a", "b", "x", "y"),
        label = c("A", "B", "X", "Y"),
        stage = c("s1", "s1", "s2", "s2"),
        lane = "l"
      ),
      data.frame(id = c("s1", "s2"), label = c("One", "Two")),
      data.frame(id = "l", label = "Lane"),
      element_id = "map",
      options = map_options(card_order = order)
    ) |>
      add_links(data.frame(from = c("a", "b"), to = c("y", "x")))
  }
  # The cards of the map, top to bottom within each stage column: the ids, joined by commas, one text per stage.
  down_each_stage <- function(page) {
    page_js(
      page,
      "(() => {
        const cards = [...document.querySelectorAll('#map [data-card]')].map((el) => {
          const box = el.getBoundingClientRect();
          return { id: el.getAttribute('data-card'), left: Math.round(box.left), top: box.top };
        });
        const lefts = [...new Set(cards.map((c) => c.left))].sort((p, q) => p - q);
        return lefts.map((left) => cards.filter((c) => c.left === left).sort((p, q) => p.top - q.top)
          .map((c) => c.id).join(','));
      })()"
    )
  }

  it("keeps the table's order with \"data\" and untangles the crossing lines with \"auto\"", {
    kept <- down_each_stage(open_map(crossing_map("data")))
    expect_identical(unlist(kept), c("a,b", "x,y"))
    # The links are a-y and b-x: no line crosses when a is above b exactly where y is above x.
    untangled <- strsplit(unlist(down_each_stage(open_map(crossing_map("auto")))), ",")
    expect_setequal(unlist(untangled), c("a", "b", "x", "y"))
    expect_identical(
      match("a", untangled[[1]]) < match("b", untangled[[1]]),
      match("y", untangled[[2]]) < match("x", untangled[[2]])
    )
  })
})
