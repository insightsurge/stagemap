# The theme of a map: map_theme() makes one, theme_look() turns it into the look the engine takes. Callers: stage_map()
# (its `theme` argument), map_parts() and the code writer, which write it back.

#' Set a map's colours, fonts and corner radius
#'
#' `map_theme()` gives a stage map its own colours, fonts and corner radius. Pass it as `theme =` to [stage_map()] or to
#' any function that ends in it ([date_map()], [relay_map()]). Without a theme, a map follows the colours
#' of the page it is drawn on.
#'
#' Three colours are enough: from `accent`, `bg` and `fg` the engine works out every other colour of the map (its
#' panels, lines, muted text, status colours and the colours of link kinds; the first link colour follows the accent),
#' for light and dark, and moves a derived colour until it reads on the surfaces it sits on. Give one, two or all
#' three; a colour left out keeps the page's. `bg` and `fg` belong to the mode their lightness suits (a light `bg` to
#' light mode), and the other mode takes their hue at its own lightness.
#'
#' A themed map follows the page's light or dark mode: in a Shiny app, it changes with the page's light or dark switch.
#' To keep a map in one mode whatever the page does, for a dark map on a light page, say, set `mode = "dark"` (or
#' `"light"`): the seeds are then worked into that mode, in a Shiny app and outside it. In a Shiny app `bg` is a colour
#' seed and does not decide the mode: a dark `bg` with the default `mode` still follows the page. Outside Shiny, a map
#' with the default `mode` is drawn light, unless the page's `<html>` element has the attribute
#' `data-stagemap-mode="dark"` or `bg` is dark; the browser's colour scheme, the page's own background and a Bootstrap
#' `data-bs-theme` do not change it. Set `mode` to settle it.
#'
#' `roles` sets single colours by name, after everything else. A colour given here is drawn as written and never moved.
#' When the map is drawn, a status, link or text colour given here that does not reach its contrast floor on the page
#' behind it (3:1 for a mark, 4.5:1 for words) gives one warning in the browser's console, with the role, the mode, the
#' ratio and the colours, and the colour is kept. The names, with `_` or `-` between words (`card_line` or `card-line`):
#'
#' * Statuses: `good` (done), `warn`, `bad` (failed), `info` (a blue the status `"active"` takes), and the soft fill
#'   behind the first three, `good_soft`, `warn_soft`, `bad_soft`.
#' * Tones: the colours a `tone` column names, on cards, lanes, stage flags and link kinds. `cat_1` is the accent tone
#'   and follows `accent`; `cat_2` to `cat_6` are `"orange"`, `"blue"`, `"violet"`, `"pink"` and `"gold"`, and `cat_8`
#'   is `"grey"`, which is also the colour of the link kind `"other"`. These six stay as the theme gives them under any
#'   `accent`, so a tone looks the same under every accent. If `bg` or `fg` is also set, a tone may move a little in
#'   lightness, never in hue, to keep its contrast. The accent can equal a tone's colour: the key's word and the
#'   card's mark still tell them apart. `cat_7` and the scale colours `seq_lo`, `seq_hi`, `div_lo`, `div_mid` and
#'   `div_hi` are taken too, but no map uses them today.
#' * Cards, the map's own: `card_fill` (the fill of cards and targets), `card_line` (a card's edge), `band` (a lane's
#'   band), `selected`, `hover`, `disabled`, `active` (the status `"active"`), `fg` (the map's words and lines);
#'   `into` is taken too, but no map uses it today. A `card_fill` must keep the
#'   words readable, at 4.5:1 or more with both `ink` and `muted`; the map does not check this.
#' * Text: `ink` (words), `muted` (quieter words), `accent_ink` (words in the accent colour), `on_accent` (words on an
#'   accent fill).
#' * Surfaces and lines: `page`, `card`, `panel`, `panel_soft`, `sidebar`, `drawer`, `popup`, `line`, `line_strong`,
#'   `mark_muted`, `accent`, `accent_soft`, `accent_line` and `focus` (the focus ring).
#'
#' A name not in this list is an error that suggests the closest name. The corner radius is not a colour: set it with
#' `radius`. For one part of the map alone, set its CSS variable, such as `--stagemap-stage-map-chip-radius`, in the
#' page's CSS, with the `class` argument of [stage_map()] to give it to one map.
#'
#' To theme every map of a document or an app, set the option once: `options(stagemap.theme = map_theme(...))`. A
#' map's own `theme =` wins over it, and `theme = NULL` follows the page again. In a Shiny app the option holds for
#' the whole R process, so every session and every map share it: to give two maps different looks, give each its own
#' `theme =`. The font is not shipped with the
#' package: name a font the page already loads (with [bslib::font_google()] in a Shiny app, or in the document's own
#' style), or the browser draws the next one it has. A status is never told by colour alone: it also has its word and
#' its mark.
#'
#' @param ... Must stay empty. It makes every argument after it a named argument: a colour given first, by position,
#'   stops with an error of class `stagemap_error_dots` that says to name it, as in `accent = "#b03a2e"`.
#' @param accent The main colour, used for the selected card, the focus ring, buttons and the first link kind. One
#'   colour: a hex code such as `"#b03a2e"` or `"#b3e"`, or a name R knows, such as `"firebrick"`. `NULL`, the default,
#'   keeps the page's.
#' @param bg The background colour, written like `accent`. `NULL` keeps the page's.
#' @param fg The colour of the words and lines, written like `accent`. `NULL` keeps the page's.
#' @param font The name of one font family for the map's words, such as `"Inter"`, without quotes. `NULL` keeps the
#'   page's font.
#' @param heading_font The name of one font family for the map's title and stage headers, written like `font`. `NULL`,
#'   the default, uses `font`.
#' @param mono_font The name of one font family for the map's fixed-width text (the code of a snippet and the small
#'   numbers beside names), written like `font`. `NULL`, the default, keeps the page's.
#' @param radius The corner radius of the map's cards and other boxes, in pixels: one number, 0 or more, where 0 gives
#'   square corners. No shape is drawn rounder than half its height. `NULL`, the default, keeps the map's own.
#' @param mode Which light or dark mode the map draws in. `"page"`, the default, follows the page: in a Shiny app the
#'   map changes with the page's light or dark switch, and outside Shiny it is drawn light, or dark when the page's
#'   `<html>` element has `data-stagemap-mode="dark"` or `bg` is dark. `"light"` or `"dark"` keeps that mode whatever
#'   the page or its dark switch does, in a Shiny app and outside it, with the theme's `accent`, `bg`, `fg` and `roles`
#'   worked into that mode. `NULL` is `"page"`, as `NULL` keeps the page's colours for the other arguments. One of the
#'   three words, or `NULL`.
#' @param roles Single colours, as a named list: each name is a colour role (`good` or `card_line`; `_` and `-` both
#'   work; the names are listed above) and each value is one colour for light and dark, or a character vector
#'   `c(light = , dark = )` with a colour for each mode. `NULL`, the default, sets none.
#' @returns A list of class `stagemap_theme`, with the colours as lower-case six-digit hex codes. It prints as the
#'   colours, fonts, radius and mode it sets.
#' @family stage map
#' @seealso [stage_map()], whose `theme` argument takes it.
#' @examples
#' theme <- map_theme(accent = "#b03a2e", font = "Inter")
#' theme
#'
#' # A bakery's morning: the dough is mixed and the loaves are in the oven
#' cards <- data.frame(
#'   id = c("dough", "loaf"),
#'   label = c("Mix the dough", "Bake the loaves"),
#'   stage = c("mix", "bake"),
#'   lane = "bread",
#'   status = c("done", "active")
#' )
#' map <- stage_map(cards, theme = theme)
#'
#' # Another theme, with two colours set by name.
#' stage_map(
#'   cards,
#'   theme = map_theme(
#'     bg = "#101418",
#'     fg = "#e8eef2",
#'     accent = "#4cc9f0",
#'     roles = list(good = c(light = "#1a7f37", dark = "#57d07a"))
#'   )
#' )
#'
#' # A dark map that stays dark on a light page, and in a Shiny app when the page switches to light
#' map_theme(accent = "#4cc9f0", bg = "#101418", fg = "#e8eef2", mode = "dark")
#'
#' # Every map after this line takes the theme, until the option is set back.
#' old <- options(stagemap.theme = map_theme(accent = "darkgreen"))
#' map <- stage_map(cards)
#' options(old)
#' @examplesIf interactive()
#' map
#' @export
map_theme <- function(
  ...,
  accent = NULL,
  bg = NULL,
  fg = NULL,
  font = NULL,
  heading_font = NULL,
  mono_font = NULL,
  radius = NULL,
  roles = NULL,
  mode = c("page", "light", "dark")
) {
  # A colour given first, by position, lands in `...`: the error says to name it.
  first <- if (...length() > 0L && !nzchar((...names() %||% "")[[1L]])) ..1
  hint <- if (checkmate::test_string(first) && theme_looks_like_colour(first)) {
    cli::format_inline("To set a colour, name it, as in {.code accent = \"{trimws(first)}\"}.")
  }
  check_dots(..., hint = hint)
  checkmate::assert_string(accent, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_string(bg, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_string(fg, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_string(font, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_string(heading_font, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_string(mono_font, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_number(radius, lower = 0, finite = TRUE, null.ok = TRUE)
  checkmate::assert_list(roles, names = "unique", null.ok = TRUE)
  # Left out or NULL is the page's mode. The default is the list of words, so it is told from a vector given by hand.
  if (missing(mode) || is.null(mode)) {
    mode <- "page"
  }
  checkmate::assert_choice(mode, c("page", "light", "dark"))
  call <- rlang::current_env()
  theme <- list(
    accent = theme_colour(accent, "accent", call),
    bg = theme_colour(bg, "bg", call),
    fg = theme_colour(fg, "fg", call),
    font = theme_font(font, "font", call),
    heading_font = theme_font(heading_font, "heading_font", call),
    mono_font = theme_font(mono_font, "mono_font", call),
    radius = radius,
    roles = theme_roles(roles, call),
    # "page" is the absence of a mode, so map_theme(mode = "page") is the theme map_theme() makes.
    mode = if (!identical(mode, "page")) mode
  )
  structure(drop_nulls(theme), class = "stagemap_theme")
}

#' @export
#' @noRd
format.stagemap_theme <- function(x, ...) {
  lines <- c(
    if (!is.null(x$accent)) paste0("accent: ", x$accent),
    if (!is.null(x$bg)) paste0("bg: ", x$bg),
    if (!is.null(x$fg)) paste0("fg: ", x$fg),
    if (!is.null(x$font)) paste0("font: ", x$font),
    if (!is.null(x$heading_font)) paste0("heading_font: ", x$heading_font),
    if (!is.null(x$mono_font)) paste0("mono_font: ", x$mono_font),
    if (!is.null(x$radius)) paste0("radius: ", x$radius),
    if (!is.null(x$mode)) paste0("mode: ", x$mode),
    vapply(
      names(x$roles),
      function(role) {
        value <- x$roles[[role]]
        shown <- if (is.null(names(value))) value else paste0(names(value), " ", value, collapse = ", ")
        paste0("role ", role, ": ", shown)
      },
      ""
    )
  )
  c("<stagemap_theme>", if (length(lines) > 0L) paste0("  ", lines) else "  (follows the page)")
}

#' @export
#' @noRd
print.stagemap_theme <- function(x, ...) {
  cli::cat_line(format(x, ...))
  invisible(x)
}

# One font family of a theme, trimmed; NULL stays NULL. A blank name, or one with quotes or with characters that would
# end a CSS rule, is a `stagemap_error_theme` naming the argument `what`.
theme_font <- function(value, what, call) {
  checkmate::assert_string(value, null.ok = TRUE)
  checkmate::assert_string(what, min.chars = 1L)
  checkmate::assert_environment(call)
  if (is.null(value)) {
    return(NULL)
  }
  if (!nzchar(trimws(value))) {
    sm_abort("{.arg {what}} must name a font family: it is blank.", class = "stagemap_error_theme", call = call)
  }
  if (grepl("[\"';{}<>\\\\]|/\\*", value)) {
    sm_abort(
      c(
        "{.arg {what}} must be the name of one font family, without quotes.",
        "x" = cli_escape(cli::format_inline("It is {.val {value}}."))
      ),
      class = "stagemap_error_theme",
      call = call
    )
  }
  trimws(value)
}

# One colour of a theme as a lower-case six-digit hex code: a hex code of six or three digits, or a colour name R
# knows (grDevices::colors()). NULL stays NULL. Anything else, a hex code with alpha among it (the engine needs a solid
# colour), is a `stagemap_error_theme` naming the argument `what`.
theme_colour <- function(value, what, call) {
  checkmate::assert_string(what, min.chars = 1L)
  checkmate::assert_environment(call)
  # Named as the user wrote it (such as `roles$good`), in the function they called.
  with_caller_call(checkmate::assert_string(value, null.ok = TRUE, .var.name = what), call)
  if (is.null(value)) {
    return(NULL)
  }
  given <- trimws(value)
  if (grepl("^#[0-9a-fA-F]{6}$", given)) {
    return(tolower(given))
  }
  if (grepl("^#[0-9a-fA-F]{3}$", given)) {
    digits <- strsplit(substring(given, 2L), "", fixed = TRUE)[[1]]
    return(tolower(paste0("#", paste0(digits, digits, collapse = ""))))
  }
  if (tolower(given) %in% grDevices::colors()) {
    rgb <- grDevices::col2rgb(tolower(given))
    return(tolower(grDevices::rgb(rgb[1L], rgb[2L], rgb[3L], maxColorValue = 255)))
  }
  sm_abort(
    c(
      "{.arg {what}} must be one solid colour.",
      "x" = cli_escape(cli::format_inline("It is {.val {value}}.")),
      "i" = "Write a hex code such as {.val #b03a2e} or {.val #b3e}, or a colour name R knows ({.val firebrick})."
    ),
    class = "stagemap_error_theme",
    call = call
  )
}

# The `roles` of a theme, read: a named list whose values are one colour (a string) or c(light = , dark = ), each
# colour as theme_colour() gives it. NULL and an empty list are NULL. A blank name or a value of another shape is a
# `stagemap_error_theme`.
theme_roles <- function(roles, call) {
  checkmate::assert_list(roles, names = "unique", null.ok = TRUE)
  checkmate::assert_environment(call)
  if (length(roles) == 0L) {
    return(NULL)
  }
  if (any(!nzchar(trimws(names(roles))))) {
    sm_abort(
      "Every colour in {.arg roles} needs the name of its role.",
      class = "stagemap_error_theme",
      call = call
    )
  }
  theme_check_role_names(trimws(names(roles)), call)
  out <- lapply(names(roles), function(role) {
    value <- roles[[role]]
    what <- paste0("roles$", role)
    modes <- names(value)
    one <- is.character(value) && length(value) == 1L && is.null(modes)
    two <- is.character(value) && length(value) == 2L && setequal(modes %||% "", c("light", "dark"))
    if (!one && !two) {
      sm_abort(
        c(
          "{.arg {what}} must be one colour, or {.code c(light = , dark = )} with a colour for each mode.",
          "x" = cli_escape(cli::format_inline("It is {.cls {class(value)}} of length {length(value)}."))
        ),
        class = "stagemap_error_theme",
        call = call
      )
    }
    if (one) {
      return(theme_colour(value, what, call))
    }
    c(
      light = theme_colour(value[["light"]], paste0(what, "[\"light\"]"), call),
      dark = theme_colour(value[["dark"]], paste0(what, "[\"dark\"]"), call)
    )
  })
  stats::setNames(out, trimws(names(roles)))
}

# The look the engine takes for the theme `theme` (a map_theme() list, or NULL for none): the three colours as its
# seeds, the font for the body, the display font (or else the font) for display and title text, the fixed-width font,
# the corner radius as the look's middle radius, the roles as colours pinned in each mode, and a fixed light or dark
# mode as the look's mode (a theme with the page's mode sends none, and a Shiny session then adds "host"; see
# sm_checked_widget()). A theme that sets nothing gives NULL, as no theme does: the map follows the page.
theme_look <- function(theme) {
  checkmate::assert_class(theme, "stagemap_theme", null.ok = TRUE)
  if (is.null(theme)) {
    return(NULL)
  }
  seeds <- drop_nulls(list(accent = theme$accent, background = theme$bg, foreground = theme$fg))
  heading <- theme$heading_font %||% theme$font
  fonts <- drop_nulls(list(body = theme$font, display = heading, title = heading, mono = theme$mono_font))
  # A number alone is not a CSS length to the engine, so the radius goes with its unit.
  # Written in full: the engine does not read "1e+05px". sprintf() writes a point whatever R's decimal mark is.
  base <- if (!is.null(theme$radius)) list(radius_m = paste0(sub("\\.?0+$", "", sprintf("%.4f", theme$radius)), "px"))
  mode_roles <- function(mode) {
    if (length(theme$roles) == 0L) {
      return(NULL)
    }
    lapply(theme$roles, function(value) if (is.null(names(value))) value else value[[mode]])
  }
  look <- drop_nulls(list(
    seeds = if (length(seeds) > 0L) seeds,
    fonts = if (length(fonts) > 0L) fonts,
    base = base,
    light = mode_roles("light"),
    dark = mode_roles("dark"),
    mode = theme$mode
  ))
  if (length(look) > 0L) look
}

# The colour roles a look takes, as the engine names them: its MODE_ROLES (inst/kit/stage-map.js) less the backdrop and
# the shadows, which are not single colours. The contract does not list them, so they are kept here; test-kit.R checks
# this list against the bundled engine after every copy.
theme_engine_roles <- c(
  "page",
  "panel",
  "panel-soft",
  "card",
  "sidebar",
  "drawer",
  "popup",
  "ink",
  "muted",
  "line",
  "line-strong",
  "accent",
  "accent-soft",
  "accent-ink",
  "accent-line",
  "on-accent",
  "good",
  "good-soft",
  "warn",
  "warn-soft",
  "bad",
  "bad-soft",
  "info",
  "mark-muted",
  "focus",
  paste0("cat-", 1:8),
  "seq-lo",
  "seq-hi",
  "div-lo",
  "div-mid",
  "div-hi"
)

# TRUE when `value` (one string) reads as a colour: a hex code or a colour name R knows, spaces and case aside. Caller:
# map_theme(), for the hint on a colour given by position.
theme_looks_like_colour <- function(value) {
  checkmate::assert_string(value)
  given <- trimws(value)
  startsWith(given, "#") || tolower(given) %in% grDevices::colors()
}

# The map's own tokens that are not colours, so `roles` does not take them: the corner radius and the line width of the
# map's parts, and the line width of links. The contract does not say which tokens are colours; test-kit.R checks the
# others against the engine's list after every copy.
theme_not_colours <- c(
  paste0(c("card", "chip", "badge", "pill", "band", "zone", "stage", "into"), "-radius"),
  paste0(c("card", "chip", "badge", "pill", "band", "zone", "stage", "into", "link"), "-stroke")
)

# Every role name `roles` takes, with `-` between words: the engine's colour roles and the map's own, which the
# contract lists as tokens (`--stagemap-stage-map-<role>`).
theme_role_names <- function() {
  tokens <- names(sm_read("stage-map.json")$tokens)
  own <- sub("^--stagemap-stage-map-", "", tokens[startsWith(tokens, "--stagemap-stage-map-")])
  c(theme_engine_roles, setdiff(own, theme_not_colours))
}

# Refuses a role name the engine does not take, naming it and the closest known name, and two names for one role
# (`card_line` and `card-line`). `given` are the names as written; `_` and `-` count as the same.
theme_check_role_names <- function(given, call) {
  checkmate::assert_character(given, any.missing = FALSE, min.chars = 1L)
  checkmate::assert_environment(call)
  known <- theme_role_names()
  wanted <- gsub("_", "-", given, fixed = TRUE)
  unknown <- unique(given[!wanted %in% known])
  if (length(unknown) > 0L) {
    hints <- vapply(
      unknown,
      function(name) {
        wanted_name <- gsub("_", "-", name, fixed = TRUE)
        # A token that is not a colour has no near colour role to suggest.
        if (wanted_name %in% theme_not_colours) {
          return(NA_character_)
        }
        distance <- utils::adist(wanted_name, known, ignore.case = TRUE)[1L, ]
        if (min(distance) <= 3L) gsub("-", "_", known[[which.min(distance)]], fixed = TRUE) else NA_character_
      },
      ""
    )
    lines <- vapply(
      seq_along(unknown),
      function(i) {
        if (is.na(hints[[i]])) {
          cli::format_inline("{.val {unknown[[i]]}} is not a colour role.")
        } else {
          cli::format_inline("{.val {unknown[[i]]}} is not a colour role. Did you mean {.val {hints[[i]]}}?")
        }
      },
      ""
    )
    sm_abort(
      c(
        "{.arg roles} names a colour role the map does not have.",
        stats::setNames(cli_escape(lines), rep("x", length(lines))),
        if ("card-radius" %in% wanted) {
          c("i" = "The corner radius is not a colour: give it as {.code radius}, in pixels.")
        },
        "i" = "The roles are listed in the help of {.fn map_theme}."
      ),
      class = "stagemap_error_theme",
      call = call
    )
  }
  twice <- unique(wanted[duplicated(wanted)])
  if (length(twice) > 0L) {
    sm_abort(
      c(
        "{.arg roles} names a colour role twice.",
        "x" = cli_escape(cli::format_inline(
          "{.val {twice}} {?is/are} given twice, once with {.code _} and once with {.code -}."
        ))
      ),
      class = "stagemap_error_theme",
      call = call
    )
  }
  invisible(NULL)
}
