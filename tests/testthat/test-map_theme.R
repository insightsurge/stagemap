theme_cards <- data.frame(
  id = c("a", "b", "c"),
  label = c("A", "B", "C"),
  stage = c("s", "s", "t"),
  lane = "l",
  status = c("done", "active", "done")
)

three_seeds <- function() map_theme(accent = "#8a3b6b", bg = "#fbf6ee", fg = "#2e2335", font = "Inter")

describe("map_theme()", {
  it("keeps the colours as lower-case six-digit hex codes, from hex codes and from R's colour names", {
    theme <- map_theme(accent = "#B03A2E", bg = "#fFf", fg = "firebrick")
    expect_s3_class(theme, "stagemap_theme")
    # firebrick is rgb(178, 34, 34) in R's colour table.
    expect_identical(unclass(theme), list(accent = "#b03a2e", bg = "#ffffff", fg = "#b22222"))
  })

  it("keeps only what it was given, and is empty with nothing", {
    expect_identical(names(map_theme(font = "Inter")), "font")
    expect_length(map_theme(), 0L)
    expect_null(map_theme(roles = list())$roles)
  })

  it("reads a role as one colour or as a colour for each mode, in either order", {
    theme <- map_theme(roles = list(line = "#CCC", good = c(dark = "#57d07a", light = "#1A7F37")))
    expect_identical(theme$roles, list(line = "#cccccc", good = c(light = "#1a7f37", dark = "#57d07a")))
  })

  it("refuses a colour that is not one solid colour, naming the argument", {
    expect_error(map_theme(accent = "#12345678"), "accent", class = "stagemap_error_theme")
    expect_error(map_theme(bg = "rgb(1, 2, 3)"), "bg", class = "stagemap_error_theme")
    expect_error(map_theme(fg = "not-a-colour"), "fg", class = "stagemap_error_theme")
    expect_error(map_theme(roles = list(good = "#12")), "roles\\$good", class = "stagemap_error_theme")
    expect_error(
      map_theme(roles = list(good = c(light = "#fff", dark = "nope"))),
      "roles$good[\"dark\"]",
      fixed = TRUE,
      class = "stagemap_error_theme"
    )
  })

  it("refuses a role whose value is not one colour or a light and dark pair", {
    expect_error(map_theme(roles = list(good = c("#fff", "#000"))), "each mode", class = "stagemap_error_theme")
    expect_error(
      map_theme(roles = list(good = c(light = "#fff", day = "#000"))),
      "each mode",
      class = "stagemap_error_theme"
    )
    expect_error(map_theme(roles = list(good = 1)), "each mode", class = "stagemap_error_theme")
    expect_error(
      map_theme(roles = list(good = "#fff", " " = "#000")),
      "name of its role",
      class = "stagemap_error_theme"
    )
  })

  it("takes every role the map has, with _ or - between words, and refuses an unknown name with the closest one", {
    expect_identical(
      names(map_theme(roles = list(card_line = "#ccc", `good-soft` = "#eee"))$roles),
      c("card_line", "good-soft")
    )
    expect_error(map_theme(roles = list(god = "#fff")), "Did you mean \"good\"", class = "stagemap_error_theme")
    expect_error(
      map_theme(roles = list(card_lne = "#fff")),
      "Did you mean \"card_line\"",
      class = "stagemap_error_theme"
    )
    err <- expect_error(
      map_theme(roles = list(zzzzzzzzzz = "#fff")),
      "not a colour role",
      class = "stagemap_error_theme"
    )
    expect_no_match(conditionMessage(err), "Did you mean", fixed = TRUE)
    expect_error(
      map_theme(roles = list(card_line = "#fff", `card-line` = "#000")),
      "twice",
      class = "stagemap_error_theme"
    )
  })

  it("knows the map's own roles from the engine's contract", {
    own <- c("card-fill", "card-line", "band", "selected", "hover", "disabled", "into")
    expect_true(all(own %in% theme_role_names()))
    expect_false("motion-flow-speed" %in% theme_role_names())
  })

  it("takes no corner radius or line width of a part as a colour role", {
    tokens <- names(sm_read("stage-map.json")$tokens)
    sizes <- sub("^--stagemap-stage-map-", "", grep("^--stagemap-stage-map-.*-(radius|stroke)$", tokens, value = TRUE))
    expect_true(all(c("chip-radius", "link-stroke") %in% sizes))
    for (name in sizes) {
      expect_false(name %in% theme_role_names(), info = name)
    }
    expect_error(map_theme(roles = list(chip_radius = "#ffffff")), "chip_radius", class = "stagemap_error_theme")
    expect_error(map_theme(roles = list(link_stroke = "#ffffff")), "link_stroke", class = "stagemap_error_theme")
  })

  it("refuses the corner radius as a colour role, and says to give it as radius", {
    for (name in c("card_radius", "card-radius")) {
      error <- expect_error(map_theme(roles = stats::setNames(list("#fff"), name)), class = "stagemap_error_theme")
      expect_match(conditionMessage(error), "give it as `radius`", fixed = TRUE)
      expect_no_match(conditionMessage(error), "Did you mean", fixed = TRUE)
    }
  })

  it("refuses a font name with quotes or characters that would end a CSS rule", {
    expect_error(map_theme(font = "'Inter'"), "without quotes", class = "stagemap_error_theme")
    expect_error(map_theme(font = "Inter; color: red"), "font", class = "stagemap_error_theme")
  })

  it("checks the type of every argument and takes them by name only", {
    expect_error(map_theme(accent = 1), "accent")
    expect_error(map_theme(bg = c("#fff", "#000")), "bg")
    expect_error(map_theme(fg = ""), "fg")
    # A colour of a role names the role, in the function the user called
    error <- expect_error(map_theme(roles = list(good = NA_character_)), "roles\\$good")
    expect_identical(error$call[[1]], quote(map_theme))
    expect_error(map_theme(font = NA_character_), "font")
    expect_error(map_theme(roles = c(good = "#fff")), "roles")
    expect_error(map_theme(roles = list("#fff")), "roles")
    expect_error(map_theme("#fff"), class = "stagemap_error_not_yet_available")
    expect_error(map_theme(NULL, "#fff"), class = "stagemap_error_dots")
  })

  it("prints the colours and font it sets", {
    printed <- capture.output(print(map_theme(
      accent = "#b03a2e",
      roles = list(good = c(light = "#111", dark = "#eee"))
    )))
    expect_identical(
      printed,
      c("<stagemap_theme>", "  accent: #b03a2e", "  role good: light #111111, dark #eeeeee")
    )
    expect_identical(capture.output(print(map_theme())), c("<stagemap_theme>", "  (follows the page)"))
  })
})

describe("map_theme() preset and heading_font", {
  it("takes preset first, and stops for any name: there are no presets yet", {
    expect_identical(names(formals(map_theme))[1:2], c("preset", "..."))
    expect_identical(map_theme(NULL), map_theme())
    error <- expect_error(map_theme("ink"), class = "stagemap_error_not_yet_available")
    expect_match(conditionMessage(error), "ink", fixed = TRUE)
    expect_error(map_theme(preset = "ink", accent = "#000000"), class = "stagemap_error_not_yet_available")
    expect_error(map_theme(1), "preset")
    expect_error(map_theme(preset = ""), "preset")
  })

  it("says to use accent when the preset looks like a colour", {
    for (colour in c("#b03a2e", " Firebrick ")) {
      error <- expect_error(map_theme(colour), class = "stagemap_error_not_yet_available")
      expect_match(conditionMessage(error), "accent = ", fixed = TRUE, info = colour)
    }
    error <- expect_error(map_theme("ink"), class = "stagemap_error_not_yet_available")
    expect_no_match(conditionMessage(error), "accent")
  })

  it("refuses a font or heading_font of nothing but spaces", {
    expect_error(map_theme(font = "  "), "font", class = "stagemap_error_theme")
    expect_error(map_theme(heading_font = " \t"), "heading_font", class = "stagemap_error_theme")
  })

  it("checks the arguments of theme_font()", {
    expect_error(theme_font(1, "font", environment()), "value")
    expect_error(theme_font("Inter", "", environment()), "what")
    expect_error(theme_font("Inter", "font", "call"), "call")
  })

  it("sends heading_font as the engine's display and title fonts, and font as the rest", {
    expect_identical(
      theme_look(map_theme(font = "Inter", heading_font = " Georgia "))$fonts,
      list(body = "Inter", display = "Georgia", title = "Georgia")
    )
    expect_identical(
      theme_look(map_theme(heading_font = "Georgia"))$fonts,
      list(display = "Georgia", title = "Georgia")
    )
  })

  it("prints heading_font, and the code writes it", {
    theme <- map_theme(heading_font = "Georgia")
    expect_identical(format(theme), c("<stagemap_theme>", "  heading_font: Georgia"))
    map <- stage_map(theme_cards, theme = theme)
    expect_match(paste(sm_code(map), collapse = "\n"), "map_theme(heading_font = \"Georgia\")", fixed = TRUE)
    expect_code_rebuilds(map)
  })

  it("refuses a heading_font that is not one family's name", {
    expect_error(map_theme(heading_font = "'Inter'"), "heading_font", class = "stagemap_error_theme")
    expect_error(map_theme(heading_font = NA_character_), "heading_font")
    expect_error(map_theme(heading_font = c("A", "B")), "heading_font")
  })
})

describe("theme_look()", {
  it("sends the three colours as the engine's seeds, the font to the body, display and title, and each role per mode", {
    theme <- map_theme(
      accent = "#8a3b6b",
      bg = "#fbf6ee",
      fg = "#2e2335",
      font = "Inter",
      roles = list(line = "#cccccc", good = c(light = "#1a7f37", dark = "#57d07a"))
    )
    expect_identical(
      theme_look(theme),
      list(
        seeds = list(accent = "#8a3b6b", background = "#fbf6ee", foreground = "#2e2335"),
        fonts = list(body = "Inter", display = "Inter", title = "Inter"),
        light = list(line = "#cccccc", good = "#1a7f37"),
        dark = list(line = "#cccccc", good = "#57d07a")
      )
    )
  })

  it("leaves out what the theme does not set, and is NULL for an empty theme or none", {
    expect_identical(theme_look(map_theme(accent = "#b03a2e")), list(seeds = list(accent = "#b03a2e")))
    expect_null(theme_look(map_theme()))
    expect_null(theme_look(NULL))
  })
})

describe("stage_map(theme = )", {
  it("sends the theme's look with the map, and no look without a theme", {
    expect_identical(stage_map(theme_cards, theme = three_seeds())$x$look, theme_look(three_seeds()))
    expect_null(stage_map(theme_cards)$x$look)
  })

  it("reaches every kind of map, through the wrappers' dots", {
    want <- theme_look(three_seeds())
    expect_identical(board_map(theme_cards, theme = three_seeds())$x$look, want)
    expect_identical(level_map(theme_cards, into = "c", theme = three_seeds())$x$look, want)
    days <- data.frame(id = c("s", "t"), label = c("Mon", "Tue"), date = c("2026-03-02", "2026-03-03"))
    expect_identical(date_map(theme_cards, days, theme = three_seeds())$x$look, want)
  })

  it("keeps the theme through every layer", {
    map <- stage_map(theme_cards, theme = three_seeds()) |>
      add_links(data.frame(from = "a", to = "c")) |>
      add_zones(data.frame(id = "z", label = "Z", cards = "a")) |>
      sm_highlight("a")
    expect_identical(map$x$look, theme_look(three_seeds()))
  })

  it("takes the theme from the option stagemap.theme, and NULL or its own theme wins over it", {
    withr::local_options(stagemap.theme = map_theme(accent = "#006400"))
    expect_identical(stage_map(theme_cards)$x$look, list(seeds = list(accent = "#006400")))
    expect_identical(board_map(theme_cards)$x$look, list(seeds = list(accent = "#006400")))
    expect_null(stage_map(theme_cards, theme = NULL)$x$look)
    expect_identical(stage_map(theme_cards, theme = three_seeds())$x$look, theme_look(three_seeds()))
  })

  it("refuses a theme that map_theme() did not make, also from the option", {
    expect_error(stage_map(theme_cards, theme = list(accent = "#fff")), "theme")
    expect_error(stage_map(theme_cards, theme = "#fff"), "theme")
    withr::local_options(stagemap.theme = "dark")
    expect_error(stage_map(theme_cards), "theme")
  })

  it("reads back with the map's other arguments", {
    expect_identical(map_parts(stage_map(theme_cards, theme = three_seeds()))$args$theme, three_seeds())
    expect_null(map_parts(stage_map(theme_cards))$args$theme)
  })
})

describe("sm_code() with a theme", {
  it("writes the map_theme() call, and the code builds the same map with the same look", {
    theme <- map_theme(accent = "#b03a2e", font = "Inter", roles = list(good = c(light = "#1a7f37", dark = "#57d07a")))
    map <- stage_map(theme_cards, theme = theme)
    code <- expect_code_rebuilds(map)
    text <- paste(code, collapse = "\n")
    expect_match(text, "theme = map_theme(", fixed = TRUE)
    expect_match(text, "good = c(light = \"#1a7f37\", dark = \"#57d07a\")", fixed = TRUE)
    expect_identical(run_code(code)$x$look, map$x$look)
  })

  it("writes no theme for a map without one, and theme = NULL when the option would give it one", {
    expect_no_match(paste(sm_code(stage_map(theme_cards)), collapse = "\n"), "theme", fixed = TRUE)
    withr::local_options(stagemap.theme = map_theme(accent = "#006400"))
    map <- stage_map(theme_cards, theme = NULL)
    code <- sm_code(map)
    expect_match(paste(code, collapse = "\n"), "theme = NULL", fixed = TRUE)
    expect_null(run_code(code)$x$look)
  })

  it("writes a theme that came from the option as the map's own", {
    withr::local_options(stagemap.theme = map_theme(accent = "#006400"))
    code <- sm_code(stage_map(theme_cards))
    expect_match(paste(code, collapse = "\n"), "theme = map_theme(accent = \"#006400\")", fixed = TRUE)
  })
})

describe("the rule that every kind of map is themeable", {
  # The rules files say every map, layout or change to a map is themeable with map_theme(). This test holds every
  # exported function that makes a map to it: a new one that does not take `theme` fails here.
  it("gives every map-making export a theme argument, its own or through ...", {
    exports <- getNamespaceExports("stagemap")
    # A maker is named <word>_map; sm_render() and sm_output() are the Shiny pair, not makers.
    makers <- exports[grepl("^[a-z]+_map$", exports)]
    expect_setequal(makers, c("stage_map", "board_map", "level_map", "date_map", "relay_map"))
    for (fn in makers) {
      args <- names(formals(getExportedValue("stagemap", fn)))
      expect_true("theme" %in% args || "..." %in% args, info = fn)
    }
    args <- list(
      stage_map = list(theme_cards),
      board_map = list(theme_cards),
      level_map = list(theme_cards, into = "c"),
      relay_map = list(theme_cards[setdiff(names(theme_cards), "lane")]),
      date_map = list(
        theme_cards,
        data.frame(id = c("s", "t"), label = c("Mon", "Tue"), date = c("2026-03-02", "2026-03-03"))
      )
    )
    for (fn in makers) {
      map <- do.call(getExportedValue("stagemap", fn), c(args[[fn]], list(theme = three_seeds())))
      expect_identical(map$x$look, theme_look(three_seeds()), info = fn)
    }
  })
})

describe("a themed map in Shiny", {
  it("follows the page's light or dark mode, with the theme inside it", {
    skip_if_not_installed("shiny")
    session <- shiny::MockShinySession$new()
    themed <- shiny::withReactiveDomain(session, sm_checked_widget(stage_map(theme_cards, theme = three_seeds())))
    expect_identical(themed$x$look, c(theme_look(three_seeds()), list(mode = "host")))
    plain <- shiny::withReactiveDomain(session, sm_checked_widget(stage_map(theme_cards)))
    expect_identical(plain$x$look, list(mode = "host"))
  })
})

describe("map_theme(mono_font =, radius =)", {
  cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l")
  theme <- map_theme(mono_font = "Courier New", radius = 0)

  it("sends the fixed-width font as the look's mono font and the radius as its middle radius, in pixels", {
    look <- theme_look(theme)
    expect_identical(look$fonts, list(mono = "Courier New"))
    expect_identical(look$base, list(radius_m = "0px"))
    expect_identical(theme_look(map_theme(radius = 12.5))$base, list(radius_m = "12.5px"))
    expect_null(theme_look(map_theme(font = "Inter"))$base)
    # Never in scientific notation, which the engine does not read, nor with another decimal mark.
    withr::local_options(OutDec = ",")
    expect_identical(theme_look(map_theme(radius = 100000))$base$radius_m, "100000px")
    expect_identical(theme_look(map_theme(radius = 1e-5))$base$radius_m, "0px")
    expect_identical(theme_look(map_theme(radius = 2.5))$base$radius_m, "2.5px")
  })

  it("prints them and writes them back in the code of a map", {
    expect_identical(format(theme), c("<stagemap_theme>", "  mono_font: Courier New", "  radius: 0"))
    code <- paste(sm_code(stage_map(cards, theme = theme)), collapse = "\n")
    expect_match(code, "mono_font = \"Courier New\"", fixed = TRUE)
    expect_match(code, "radius = 0", fixed = TRUE)
  })

  it("refuses a radius that is not one number of pixels, and a font name it cannot take", {
    for (radius in list(-1, c(1, 2), "4px", NA_real_, Inf)) {
      expect_error(map_theme(radius = radius), "radius")
    }
    expect_error(map_theme(mono_font = 1), "mono_font")
    expect_error(map_theme(mono_font = "'Menlo'"), "without quotes", class = "stagemap_error_theme")
  })
})

describe("map_theme(mode =)", {
  dark_theme <- function() map_theme(accent = "#8a3b6b", bg = "#fbf6ee", fg = "#2e2335", mode = "dark")

  it("takes page, light or dark, with page as the default, and refuses another value", {
    expect_identical(eval(formals(map_theme)$mode), c("page", "light", "dark"))
    expect_identical(map_theme(mode = "dark")$mode, "dark")
    expect_identical(map_theme(mode = "light")$mode, "light")
    # The page's mode is no setting: the theme is the one map_theme() makes
    expect_identical(map_theme(mode = "page"), map_theme())
    expect_null(map_theme()$mode)
    # NULL is the page's mode, as it is the page's colours for accent and bg
    expect_identical(map_theme(mode = NULL), map_theme())
    expect_identical(map_theme(accent = "#8a3b6b", mode = NULL), map_theme(accent = "#8a3b6b"))
    expect_error(map_theme(mode = "night"), "mode")
    expect_error(map_theme(mode = "Dark"), "mode")
    expect_error(map_theme(mode = c("light", "dark")), "mode")
    # The whole default vector given by hand is not one of the words
    expect_error(map_theme(mode = c("page", "light", "dark")), "mode")
    expect_error(map_theme(mode = NA_character_), "mode")
    expect_error(map_theme(mode = TRUE), "mode")
  })

  it("sends the look's mode only when it is light or dark, after the seeds", {
    expect_null(theme_look(map_theme(accent = "#8a3b6b", mode = "page"))$mode)
    expect_identical(theme_look(map_theme(mode = "dark")), list(mode = "dark"))
    expect_identical(theme_look(map_theme(mode = "light"))$mode, "light")
    expect_identical(theme_look(dark_theme())$seeds, theme_look(three_seeds())$seeds)
    expect_identical(theme_look(dark_theme())$mode, "dark")
  })

  it("sends no mode outside Shiny for the page's mode, and the fixed mode for light or dark", {
    expect_null(stage_map(theme_cards, theme = three_seeds())$x$look$mode)
    expect_identical(stage_map(theme_cards, theme = dark_theme())$x$look$mode, "dark")
    expect_identical(board_map(theme_cards, theme = map_theme(mode = "light"))$x$look, list(mode = "light"))
  })

  it("is kept in a Shiny session, where the page's mode becomes host", {
    skip_if_not_installed("shiny")
    session <- shiny::MockShinySession$new()
    in_session <- function(widget) shiny::withReactiveDomain(session, sm_checked_widget(widget))
    expect_identical(in_session(stage_map(theme_cards, theme = three_seeds()))$x$look$mode, "host")
    expect_identical(in_session(stage_map(theme_cards, theme = map_theme(mode = "page")))$x$look, list(mode = "host"))
    dark <- in_session(stage_map(theme_cards, theme = dark_theme()))
    expect_identical(dark$x$look, theme_look(dark_theme()))
    expect_identical(dark$x$look$mode, "dark")
    light <- in_session(stage_map(theme_cards, theme = map_theme(accent = "#8a3b6b", mode = "light")))
    expect_identical(light$x$look$mode, "light")
    # Drawn again in the same session, it is still the same
    expect_identical(in_session(dark)$x$look$mode, "dark")
  })

  it("comes from the option stagemap.theme, and a map's own theme wins over it", {
    withr::local_options(stagemap.theme = map_theme(accent = "#006400", mode = "dark"))
    expect_identical(stage_map(theme_cards)$x$look, list(seeds = list(accent = "#006400"), mode = "dark"))
    expect_identical(board_map(theme_cards)$x$look$mode, "dark")
    expect_identical(stage_map(theme_cards, theme = map_theme(mode = "light"))$x$look, list(mode = "light"))
    # A theme of its own with the page's mode follows the page, not the option's mode
    expect_null(stage_map(theme_cards, theme = map_theme(accent = "#b03a2e"))$x$look$mode)
    expect_null(stage_map(theme_cards, theme = NULL)$x$look)
  })

  it("prints the mode it sets, and none for the page's", {
    expect_identical(
      format(map_theme(accent = "#b03a2e", mode = "dark")),
      c("<stagemap_theme>", "  accent: #b03a2e", "  mode: dark")
    )
    expect_identical(format(map_theme(mode = "page")), c("<stagemap_theme>", "  (follows the page)"))
  })

  it("is written by sm_code(), and the code builds the same theme and look", {
    theme <- map_theme(accent = "#b03a2e", roles = list(good = "#1a7f37"), mode = "dark")
    map <- stage_map(theme_cards, theme = theme)
    code <- expect_code_rebuilds(map)
    expect_match(paste(code, collapse = "\n"), "mode = \"dark\"", fixed = TRUE)
    rebuilt <- run_code(code)
    expect_identical(map_parts(rebuilt)$args$theme, theme)
    expect_identical(rebuilt$x$look, map$x$look)
    only <- run_code(sm_code(stage_map(theme_cards, theme = map_theme(mode = "light"))))
    expect_identical(only$x$look, list(mode = "light"))
    # The page's mode is the default, so nothing is written for it
    expect_no_match(
      paste(sm_code(stage_map(theme_cards, theme = map_theme(accent = "#b03a2e", mode = "page"))), collapse = "\n"),
      "mode",
      fixed = TRUE
    )
  })

  it("is in the registry as an argument that changes the drawing, with a list of values that may grow", {
    arguments <- sm_arguments()
    row <- arguments[arguments$fn == "map_theme" & arguments$argument == "mode", ]
    expect_true(row$draws)
    expect_true(row$may_grow)
    expect_identical(sm_value_lists()[["map_theme(mode)"]]$values, c("page", "light", "dark"))
  })
})
