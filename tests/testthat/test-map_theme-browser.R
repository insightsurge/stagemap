skip_without_chrome()

themed_cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("Draft", "Review", "Publish"),
  stage = c("s", "s", "t"),
  lane = "docs",
  status = c("done", "active", "failed")
)
themed_days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), date = c("2026-03-02", "2026-03-03"))

# Every kind of map, made with a theme. A new map function joins this list (the rule in .claude/rules/r-code.md).
themed_maps <- list(
  stage_map = function(theme) stage_map(themed_cards, theme = theme, element_id = "map"),
  board_map = function(theme) board_map(themed_cards, theme = theme, element_id = "map"),
  level_map = function(theme) level_map(themed_cards, into = "c", theme = theme, element_id = "map"),
  date_map = function(theme) date_map(themed_cards, themed_days, theme = theme, element_id = "map"),
  relay_map = function(theme) relay_map(themed_cards[names(themed_cards) != "lane"], theme = theme, element_id = "map")
)

# What the map shows in the page, against what the engine works out for the theme's seeds in that mode: the roles whose
# shown colour differs from the worked-out one, each status on its soft fill as a contrast ratio, and the font of a
# card's words. The engine's own derive() is the expectation, read where the map's look is read.
theme_report_js <- "(() => {
  const root = document.querySelector('#map > div');
  const mode = root.getAttribute('data-stagemap-mode');
  const seeds = %s;
  const want = stagemap.derive({ seeds }, root.parentElement)[mode];
  const shown = (role) => {
    const probe = root.appendChild(document.createElement('span'));
    probe.style.color = `var(--stagemap-${role})`;
    const got = getComputedStyle(probe).color;
    probe.remove();
    return got;
  };
  const asRgb = (colour) => {
    const probe = document.body.appendChild(document.createElement('span'));
    probe.style.color = colour;
    const got = getComputedStyle(probe).color;
    probe.remove();
    return got;
  };
  const lum = (c) => {
    const v = c.match(/[\\d.]+/g).slice(0, 3).map((n) => Number(n) / 255);
    const l = v.map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4));
    return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2];
  };
  const ratio = (a, b) => {
    const [hi, lo] = [lum(a), lum(b)].sort((p, q) => q - p);
    return (hi + 0.05) / (lo + 0.05);
  };
  const roles = Object.keys(want).filter((r) => r !== 'backdrop' && !/^shadow-\\d$/.test(r));
  const label = root.querySelector('[data-card] text, [data-card]');
  return JSON.stringify({
    mode,
    accent: shown('accent') === asRgb(want.accent),
    wrong: roles.filter((r) => shown(r) !== asRgb(want[r])),
    tones: Object.fromEntries(['good', 'warn', 'bad'].map((t) => [t, ratio(shown(t), shown(`${t}-soft`))])),
    font: getComputedStyle(label).fontFamily
  });
})()"

describe("map_theme() in a browser", {
  theme <- map_theme(accent = "#8a3b6b", bg = "#fbf6ee", fg = "#2e2335", font = "Inter")
  seeds <- jsonlite::toJSON(theme_look(theme)$seeds, auto_unbox = TRUE)

  for (fn in names(themed_maps)) {
    for (mode in c("light", "dark")) {
      it(sprintf("reaches %s() in %s mode: every colour the seeds give, readable statuses and the font", fn, mode), {
        # Given a map of this kind with a theme of three colours and a font, drawn in this mode
        widget <- themed_maps[[fn]](theme)
        widget$x$look$mode <- mode
        page <- open_widget(widget)
        wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
        # When the page is read
        seen <- jsonlite::fromJSON(page_js(page, sprintf(theme_report_js, seeds)))
        # Then the map shows the colours the engine works out for that mode, the statuses read on their soft fills
        # (4.5:1, the text floor) and the words use the theme's font
        expect_identical(seen$mode, mode)
        expect_true(seen$accent)
        expect_identical(
          unlist(seen$wrong),
          NULL,
          info = "the roles shown with another colour than the engine works out"
        )
        for (tone in names(seen$tones)) {
          expect_gte(seen$tones[[tone]], 4.5, label = sprintf("%s on %s-soft", tone, tone))
        }
        expect_match(seen$font, "Inter", fixed = TRUE)
        expect_identical(page$messages$seen, character())
      })
    }
  }

  it("draws the title and the stage headers in heading_font, and the cards in font", {
    theme <- map_theme(font = "Georgia", heading_font = "Courier New")
    page <- open_widget(stage_map(themed_cards, title = "Work", theme = theme, element_id = "map"))
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    family <- function(selector) {
      page_js(page, sprintf("getComputedStyle(document.querySelector('#map %s')).fontFamily", selector))
    }
    expect_match(family(".v-sm-title"), "Courier New", fixed = TRUE)
    # The name in a stage header, an element of the header group
    expect_match(family(".v-sm-head .v-sm-stage"), "Courier New", fixed = TRUE)
    expect_match(family("[data-card]"), "Georgia", fixed = TRUE)
  })

  it("draws a colour set by role as written, the map's own roles too, and warns once in the console when it reads badly", {
    # Given a map whose words are pinned to a light grey in light mode (about 1.9:1 on a light page) and whose cards'
    # edge is pinned to a colour of its own
    theme <- map_theme(
      roles = list(ink = c(light = "#bbbbbb", dark = "#f0f0f0"), card_line = "#7a2e8f", card_fill = "#fde2b3")
    )
    widget <- stage_map(themed_cards, theme = theme, element_id = "map")
    widget$x$look$mode <- "light"
    page <- open_widget(widget)
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    shown <- function(token) {
      page_js(
        page,
        sprintf(
          "(() => { const p = document.querySelector('#map > div').appendChild(document.createElement('span'));
            p.style.color = 'var(%s)'; const c = getComputedStyle(p).color; p.remove(); return c; })()",
          token
        )
      )
    }
    # Then both colours are drawn as written
    expect_identical(shown("--stagemap-ink"), "rgb(187, 187, 187)")
    expect_identical(shown("--stagemap-stage-map-card-line"), "rgb(122, 46, 143)")
    expect_identical(
      page_js(page, "getComputedStyle(document.querySelector('#map [data-card] .v-sm-card')).fill"),
      "rgb(253, 226, 179)"
    )
    # And the console has one warning, about the words, naming the mode, the ratio and the colours
    warned <- page$messages$seen
    expect_length(warned, 1L)
    expect_match(warned, "ink #bbbbbb has [0-9.]+:1 contrast in light mode against the page #[0-9a-f]{6}")
    # When the map is drawn again with the same data and theme, as Shiny does on a new render, and at another width
    page_js(
      page,
      "(() => { const x = JSON.parse(document.querySelector('script[data-for=\\'map\\']').textContent).x;
        HTMLWidgets.find('#map').renderValue(x); })()"
    )
    page_js(page, "document.getElementById('map').style.width = '480px'")
    wait_for_page(page, "document.querySelector('#map > div').getBoundingClientRect().width <= 480")
    # The map draws again on a later frame after its size changes: let three frames pass
    page_js(
      page,
      "new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(r))))"
    )
    # Then the warning is not repeated
    expect_identical(page$messages$seen, warned)
  })

  it("leaves a map with no theme on the page's own colours", {
    page <- open_widget(stage_map(themed_cards, element_id = "map"))
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    expect_false(page_js(page, "document.querySelector('style[data-stagemap-look-css]') !== null"))
  })

  it("takes the corner radius and the fixed-width font of the theme", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l")
    days <- data.frame(id = "s", label = "S", date = "2026-03-02")
    radius_of <- "document.querySelector('#map [data-card] .v-sm-card').getAttribute('rx')"
    page <- open_widget(stage_map(themed_cards, theme = map_theme(radius = 3), element_id = "map"))
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    expect_identical(page_js(page, radius_of), "3")
    # The number beside a lane's name is fixed-width text.
    page <- open_widget(date_map(cards, days, theme = map_theme(mono_font = "Courier New"), element_id = "map"))
    wait_for_page(page, "document.querySelector('#map .v-sm-num') !== null")
    expect_match(
      page_js(page, "getComputedStyle(document.querySelector('#map .v-sm-num')).fontFamily"),
      "Courier New",
      fixed = TRUE
    )
  })

  it("takes the corner radius of cards from the page's CSS, given to one map by its class", {
    # Given a page whose CSS sets the radius for a class, and a map with that class
    widget <- stage_map(themed_cards, class = "square", element_id = "map") |>
      htmlwidgets::prependContent(htmltools::tags$style(".square { --stagemap-stage-map-card-radius: 0px; }"))
    page <- open_widget(widget)
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    # Then its cards have square corners
    expect_identical(page_js(page, "document.querySelector('#map [data-card] .v-sm-card').getAttribute('rx')"), "0")
  })
})

describe("map_theme(mode =) in a browser", {
  light_page <- ".page-light { background: #ffffff; color: #1b1b1b; }"
  dark_page <- ".page-dark { background: #14161a; color: #eef0f3; }"

  # A map with a theme of one accent, on a page of the given look (`light` or `dark`), as it is drawn in a Shiny session
  # (the page's mode is then "host") or outside one. `html_mode`, when given, is set as the page's data-stagemap-mode.
  # Gives the mode attribute the map's root carries (NULL when none) and how light its page and card colours are, from 0
  # (black) to 1 (white).
  draw_on <- function(mode, page_look, in_shiny, html_mode = NULL, env = parent.frame()) {
    widget <- stage_map(themed_cards, theme = map_theme(accent = "#8a3b6b", mode = mode), element_id = "map")
    if (in_shiny) {
      session <- shiny::MockShinySession$new()
      widget <- shiny::withReactiveDomain(session, sm_checked_widget(widget))
    }
    widget <- htmlwidgets::prependContent(widget, htmltools::tags$style(paste(light_page, dark_page)))
    widget$sizingPolicy$knitr.figure <- FALSE
    page <- open_widget(widget, env = env)
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    page_js(page, sprintf("document.body.className = 'page-%s'", page_look))
    if (!is.null(html_mode)) {
      page_js(page, sprintf("document.documentElement.setAttribute('data-stagemap-mode', '%s')", html_mode))
    }
    # The map reads a host page's look when it is drawn, so draw it again on the page as it now is. A card drawn before
    # is kept, and the wait is for the card of the new draw to be another node.
    page_js(
      page,
      "(() => {
        window.__before = document.querySelector('#map [data-card]');
        const x = JSON.parse(document.querySelector('script[data-for=\\'map\\']').textContent).x;
        HTMLWidgets.find('#map').renderValue(x);
      })()"
    )
    wait_for_page(
      page,
      "(() => { const card = document.querySelector('#map [data-card]'); return card !== null && card !== window.__before; })()"
    )
    jsonlite::fromJSON(page_js(
      page,
      "(() => {
        const root = document.querySelector('#map > div');
        const lightness = (token) => {
          const probe = root.appendChild(document.createElement('span'));
          probe.style.color = `var(${token})`;
          const rgb = getComputedStyle(probe).color.match(/[\\d.]+/g).slice(0, 3).map(Number);
          probe.remove();
          return (0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]) / 255;
        };
        return JSON.stringify({
          mode: root.getAttribute('data-stagemap-mode'),
          page: lightness('--stagemap-page'),
          card: lightness('--stagemap-card')
        });
      })()"
    ))
  }

  it("keeps a dark map dark on a light page, in a Shiny session and outside it", {
    for (in_shiny in c(FALSE, TRUE)) {
      if (in_shiny) {
        skip_if_not_installed("shiny")
      }
      seen <- draw_on("dark", "light", in_shiny)
      expect_identical(seen$mode, "dark", info = in_shiny)
      expect_lt(seen$page, 0.3)
      expect_lt(seen$card, 0.3)
    }
  })

  it("keeps a light map light on a dark page, in a Shiny session and outside it", {
    for (in_shiny in c(FALSE, TRUE)) {
      if (in_shiny) {
        skip_if_not_installed("shiny")
      }
      seen <- draw_on("light", "dark", in_shiny)
      expect_identical(seen$mode, "light", info = in_shiny)
      expect_gt(seen$page, 0.7)
      expect_gt(seen$card, 0.7)
    }
  })

  it("follows the page in a Shiny session when the mode is page", {
    skip_if_not_installed("shiny")
    on_light <- draw_on("page", "light", TRUE)
    expect_identical(on_light$mode, "light")
    expect_gt(on_light$page, 0.7)
    on_dark <- draw_on("page", "dark", TRUE)
    expect_identical(on_dark$mode, "dark")
    expect_lt(on_dark$page, 0.3)
  })

  it("draws light outside Shiny when the mode is page, whatever the page's background is, unless the page says dark", {
    # The page's own background does not decide the mode outside Shiny
    for (look in c("light", "dark")) {
      seen <- draw_on("page", look, FALSE)
      expect_null(seen$mode, info = look)
      expect_gt(seen$page, 0.7)
      expect_gt(seen$card, 0.7)
    }
    # The page's data-stagemap-mode on its html element does
    seen <- draw_on("page", "light", FALSE, html_mode = "dark")
    expect_lt(seen$page, 0.3)
    expect_lt(seen$card, 0.3)
    # And a fixed mode wins over it
    expect_gt(draw_on("light", "light", FALSE, html_mode = "dark")$page, 0.7)
  })
})

describe("map_theme(mode =) outside Shiny, with a dark bg", {
  mode_of <- function(theme) {
    page <- open_widget(stage_map(themed_cards, theme = theme, element_id = "map"))
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    page_js(page, "document.querySelector('#map > div').getAttribute('data-stagemap-mode')")
  }

  it("draws dark with the page's mode, and keeps a light map light when mode says light", {
    dark_bg <- list(bg = "#12161c", fg = "#e6e9ee")
    expect_identical(mode_of(do.call(map_theme, dark_bg)), "dark")
    expect_identical(mode_of(do.call(map_theme, c(dark_bg, list(mode = "light")))), "light")
    expect_identical(mode_of(map_theme(accent = "#8a3b6b", mode = "dark")), "dark")
  })
})
