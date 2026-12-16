# map_options(): the switches for how a map looks and behaves, set for one map through stage_map(options =) or for
# every map through the option `stagemap.options`. stage_map() merges the two field by field (map_options_merge()).

#' Set how a stage map looks and behaves
#'
#' `map_options()` gathers the switches of a map: which way it runs, its motion, legend, summary tiles, cell columns,
#' the order of the cards, the items listed on relay cards, the words for the card colours, merged links, flowing dots,
#' density, full screen button, what a click outside does, the player, the panels and how links are routed. Give it to
#' [stage_map()] as `options`, or to every map at once with `options(stagemap.options = map_options(...))`.
#'
#' Every argument is `NULL` by default, which means not set: a switch the map's `options` leaves out comes from the
#' option `stagemap.options`, and one neither sets takes the default named below. The two are merged switch by switch,
#' so a document can set the motion of every map and one map its own legend. The wrappers [date_map()] and [relay_map()]
#' take `options` too.
#'
#' Some switches mean something only in some layouts (each says which, and "What each layout draws" in [stage_map()]
#' has the table). A switch given to a map whose layout does not use it is left out with a warning of class
#' `stagemap_warning_not_drawn`; set for every map through `stagemap.options`, it is left out without a word.
#'
#' @param ... Must stay empty. It makes every argument after it a named argument, and a typo in a switch's name an
#'   error of class `stagemap_error_dots`.
#' @param orientation Which way the stages run. `"landscape"`, the default, draws the stages as columns from left to
#'   right and the lanes as rows. `"portrait"` draws the stages as rows from top to bottom and the lanes as columns,
#'   with the text upright. Only the `"grid"` layout draws portrait: the others are drawn in landscape, with the warning
#'   above where the map itself asks for portrait. A box under 500 pixels wide
#'   keeps the stacked drawing, stage by stage. A portrait map reads no stage `width` and no lane `height`, and says so
#'   in a note above the picture. One wider than its box scrolls sideways inside it. What stays in view and what the map
#'   scrolls to differ in portrait (see "Scrolling and moving" in [stage_map()]). The list of values may grow.
#' @param motion `"on"`, the default, allows travelling dots between moments and the card gliding to its new stage;
#'   `"off"` moves between moments without them. `"once"`, motion on the first draw only, is not available yet: it stops
#'   with an error of class `stagemap_error_not_yet_available`. The reader's own reduced-motion setting is always
#'   respected.
#' @param legend `FALSE` hides the legend; `TRUE`, the default, shows it.
#' @param cell_columns How many columns of cards a cell holds when a stage has several cards in one lane: a whole
#'   number from 1 to 6, or `"auto"` to let the map's width decide (up to 6). The default is `1`. Six is the most
#'   because six cards side by side are wider than a screen and would scroll. It is one number for the whole map, and a
#'   stage with several columns is wider than the others. Only the `"grid"` layout uses it, and a box under 500
#'   pixels wide, which stacks stage by stage, ignores it. In portrait it is a lane that widens: when the lanes do not
#'   fit the box, `"auto"` takes columns away, a lane at a time, until they do or every lane has one, and a number falls
#'   back to one column in every lane.
#' @param card_order The order of the cards down each stage column. `"auto"`, the default, starts from the order of
#'   the table's rows and moves a card only where that makes fewer lines cross. It counts the links that go to a later
#'   stage, not links back or links within a stage, and keeps lanes, zones and item bands together. In a relay map, a
#'   card that lists its items keeps its place. `"data"` draws the order of the table, whatever it crosses: in the grid
#'   the order of the card rows within each cell (the cards of a zone stay together, where its first card is), in the
#'   relay each card's first item row, ties in card row order, and a card with no item last. Use `"data"` when the order
#'   of the rows means something, such as a roster or a ranked list. The order is read from the data alone, so the same
#'   data always draws the same picture: a Shiny update with the same tables does not reshuffle the cards. The search
#'   finds a good order, not always the best one, and where `cell_columns` is above 1 the cards of a cell are ordered as
#'   one list. Where `"auto"` helps it can draw a relay map taller; a few maps cross more lines with it than with
#'   `"data"`. In a portrait grid `"auto"` keeps the table's order of pulling (each cell by the places of the cards its
#'   cards come from), without a search, because the cards of a portrait cell stand side by side; `"data"` still draws
#'   the order of the table. Only the `"grid"` and `"relay"` layouts use it, and the box under 500 pixels wide that
#'   stacks the grid follows the grid's order; the relay's narrow list keeps the table's order, and the `"dates"` layout
#'   ignores it. Any other value is an error. The list of values may grow.
#' @param item_rows `TRUE` lists on each card of a relay map the items that stay there (see [add_items()]), one row
#'   each, with the item's status and the `note` of its stay. `FALSE`, the default, draws the cards without them, so the
#'   first picture is one line for each pair of cards. A card's own `item_rows` column wins over this switch (see
#'   [relay_map()]). A card lists the items of the links drawn to it, and an item with `stays` on the cards its stays
#'   name, with or without links. A press on a row picks that item. Pointing at a row with a mouse or a pen lights that
#'   item's whole chain across the stages, with the other items faded, until the pointer leaves; it is a look, not a
#'   pick, so it sends no input, leaves a pick in place and does not change the details panel. A touch screen has no
#'   hover. Only the `"relay"` layout uses it.
#' @param item_rows_max The most item rows a card lists, as a whole number of 1 or more; a card with more lists that
#'   many and then "+n more". `NULL`, the default, lists them all. Only the `"relay"` layout uses it, and only where
#'   cards list their items (see `item_rows`).
#' @param item_bands `r lifecycle::badge("experimental")` `TRUE` draws the items of one `group` (see [add_items()]) as a
#'   band across the relay, with the group's name. A card that items of several groups pass through, or that an item
#'   with a group and one with none pass through, may sit inside one band. An item with no group sits in none, and the
#'   order of the cards never moves one of its cards into a band. `FALSE`, the default, draws no bands. Only the
#'   `"relay"` layout uses it.
#' @param tone_labels The word each card colour stands for, as a named character vector such as `c(blue = "North",
#'   orange = "South")`: names are tones (see "Columns" in [stage_map()]), values the words. The map lists them as a key
#'   of the card colours in the legend, and writes each word on the cards of its tone and in their details and their
#'   names for screen readers. `NULL`, the default, gives no words. A name that is not a tone, a name given twice and a
#'   missing or empty word are errors. Every layout uses it.
#' @param tone_labels_at Where the words of `tone_labels` show: `"cards"`, the default, on every toned card and in the
#'   key; `"key"` in the key alone, for a map whose cards already say their group in their own words. Either way a
#'   card's word stays in its details and its name for screen readers, so colour is never the only sign. Every layout
#'   uses it. The list of values may grow.
#' @param bundle_links How links that run between the same cards are drawn. In the grid, `"none"`, the default, draws
#'   every link on its own, and `"trunk"` draws the forward links of one card as a single trunk that splits next to the
#'   cards they reach, when three or more of them have the same kind and no label, and shows how many there are where
#'   the gap leaves room; other links are drawn as usual; a box under 500 pixels wide ignores it. A relay map left
#'   without it, or given `"trunk"`, draws one line for each pair of cards, with the number of links it stands for;
#'   `"none"` draws every link on its own there too. The `"dates"` layout ignores it. `"pair"`, all
#'   links between the same two cards as one line in the grid, is not available yet: it stops with an error of class
#'   `stagemap_error_not_yet_available`.
#' @param flow `r lifecycle::badge("experimental")` `"off"`, the default, draws no dots. `"on"` runs a short dot along
#'   the links, in each link's colour, to show a process that is going on, and adds a button that pauses it. On a map
#'   with more than 40 links, only the links of the card the reader points at or picks, and of the moment being played,
#'   have a dot. There are no dots in the `"dates"` layout, in a box under 500 pixels wide, with
#'   `motion = "off"`, or when the reader asks for reduced motion. `"once"` (dots run once when the map draws or a
#'   moment changes) and `"picked"` (dots only on the links of the selected card) are not available yet: they stop with
#'   an error of class `stagemap_error_not_yet_available`.
#' @param density `r lifecycle::badge("experimental")` How much room the grid takes, one of the values the engine
#'   lists: `"auto"` (the default), `"compact"` (shorter, narrower cards with the label on one line), `"comfortable"`
#'   (taller, wider cards and more room for links) or `"fit"` (each stage as wide as its longest card label needs; a
#'   stage's own `width` wins; in portrait it is each lane's column that takes the width its longest card label needs,
#'   when they all fit the box, the lanes share one card width when they do not, and a stage's `width` is not read).
#'   A box under 500 pixels wide changes only the cards' height and the gaps, and the
#'   `"dates"` layout ignores it. The list of values may grow.
#' @param full_screen `r lifecycle::badge("experimental")` `TRUE` shows a "Full screen" button that puts the map over
#'   the whole window; the button or Escape closes it. `FALSE`, the default, shows none.
#' @param outside_click What a click outside the map does to what the reader has selected (a card or a stage).
#'   `"drop"`, the default, lets go of it on any click outside the map, as the engine does. `"keep"` keeps it, so a
#'   click on a Shiny button, a filter or a tab beside the map leaves it alone and a bookmark button can save it. With
#'   either value the reader still lets go with Escape, a second click on what is selected, or a click on empty space in
#'   the map. Folding and unfolding keep a selected card, and so does the player in the grid layout; the player lets go
#'   of a selected stage. One of the values the engine lists.
#' @param player The player: its buttons, caption and moment list. `"auto"`, the default, shows it once the map has
#'   moments from [add_moments()] and hides it before. `TRUE` always shows it (without moments, the engine plays one
#'   moment per stage), and `FALSE` never does. Give `"auto"` to a map whose `stagemap.options` sets another.
#' @param panels `TRUE`, the default, shows what the map holds below and beside the picture: the details of the card
#'   under the pointer or selected, the side panel of the selected stage and the notes of the zones. `FALSE` hides all
#'   three, for a page that shows them itself or none at all.
#' @param summary `TRUE` shows a row of summary tiles above the map: the number of cards, the first and last stage,
#'   and the lanes. `FALSE`, the default, shows none.
#' @param routing `r lifecycle::badge("experimental")` How a grid routes its links, one of the values the engine lists:
#'   `"fine"` takes each around the cards, `"fast"` draws each straight to its end, so it may cross cards, and `"auto"`,
#'   the default, is fine until the map has very many links and rows of cards, then fast, with a note above the picture.
#'   Only the `"grid"` layout uses it, and a box under 500 pixels wide ignores it. Fine routing is slow on a very large
#'   map. The list of values may grow.
#' @returns A list of class `stagemap_options` holding the switches set, as given; it prints as one line for each. A
#'   value a switch does not take is an error: checkmate's for the wrong type, and of class
#'   `stagemap_error_not_yet_available` for a value the map cannot draw yet.
#' @family stage map
#' @examples
#' # A tidy map for a printed report: no motion, no legend, two cards side by side
#' quiet <- map_options(motion = "off", legend = FALSE, cell_columns = 2)
#' quiet
#'
#' # A seed swap at a village hall: seeds handed in, sorted, then given out
#' map <- stage_map(
#'   data.frame(
#'     id = c("in", "sorted", "out"),
#'     label = c("Seeds handed in", "Sorted by kind", "Given out"),
#'     stage = c("arrive", "sort", "leave"),
#'     lane = "table"
#'   ),
#'   options = quiet
#' )
#'
#' # Every map after this line runs without motion, unless its own options say otherwise.
#' old <- options(stagemap.options = map_options(motion = "off"))
#' map <- stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"))
#' options(old)
#' @examplesIf interactive()
#' map
#' @export
map_options <- function(
  ...,
  orientation = NULL,
  motion = NULL,
  legend = NULL,
  summary = NULL,
  cell_columns = NULL,
  card_order = NULL,
  item_rows = NULL,
  item_rows_max = NULL,
  item_bands = NULL,
  tone_labels = NULL,
  tone_labels_at = NULL,
  bundle_links = NULL,
  flow = NULL,
  density = NULL,
  full_screen = NULL,
  outside_click = NULL,
  player = NULL,
  panels = NULL,
  routing = NULL
) {
  check_dots(...)
  checkmate::assert_choice(orientation, stage_map_choices$orientation, null.ok = TRUE)
  checkmate::assert_choice(motion, stage_map_choices$motion, null.ok = TRUE)
  checkmate::assert_flag(legend, null.ok = TRUE)
  checkmate::assert_flag(summary, null.ok = TRUE)
  checkmate::assert(
    checkmate::check_null(cell_columns),
    checkmate::check_int(cell_columns, lower = 1L, upper = 6L),
    checkmate::check_choice(cell_columns, "auto"),
    .var.name = "cell_columns (a whole number from 1 to 6, or \"auto\")"
  )
  checkmate::assert_choice(card_order, sm_spec()$fields$options$fields$card_order$values, null.ok = TRUE)
  checkmate::assert_flag(item_rows, null.ok = TRUE)
  checkmate::assert_count(item_rows_max, positive = TRUE, null.ok = TRUE)
  checkmate::assert_flag(item_bands, null.ok = TRUE)
  checkmate::assert_character(tone_labels, min.chars = 1L, any.missing = FALSE, min.len = 1L, null.ok = TRUE)
  if (!is.null(tone_labels)) {
    checkmate::assert_names(
      names(tone_labels),
      type = "unique",
      subset.of = names(sm_spec()$fields$options$fields$tone_labels$fields),
      .var.name = "names(tone_labels)"
    )
  }
  checkmate::assert_choice(tone_labels_at, sm_spec()$fields$options$fields$tone_labels_at$values, null.ok = TRUE)
  checkmate::assert_choice(bundle_links, stage_map_choices$bundle_links, null.ok = TRUE)
  checkmate::assert_choice(flow, stage_map_choices$flow, null.ok = TRUE)
  checkmate::assert_choice(density, sm_spec()$fields$options$fields$density$values, null.ok = TRUE)
  checkmate::assert_flag(full_screen, null.ok = TRUE)
  if (!is.null(outside_click)) {
    assert_outside_click(outside_click)
  }
  checkmate::assert(
    checkmate::check_null(player),
    checkmate::check_flag(player),
    checkmate::check_choice(player, "auto"),
    .var.name = "player (TRUE, FALSE or \"auto\")"
  )
  checkmate::assert_flag(panels, null.ok = TRUE)
  checkmate::assert_choice(routing, sm_spec()$fields$options$fields$routing$values, null.ok = TRUE)
  call <- rlang::current_env()
  # A value the map cannot draw yet, in any layout. What one layout does not draw is for stage_map(), which knows it.
  stage_map_check_available(
    drop_nulls(list(motion = motion, bundle_links = bundle_links, flow = flow)),
    call
  )
  given <- list(
    orientation = orientation,
    motion = motion,
    legend = legend,
    summary = summary,
    cell_columns = cell_columns,
    card_order = card_order,
    item_rows = item_rows,
    item_rows_max = item_rows_max,
    item_bands = item_bands,
    tone_labels = tone_labels,
    tone_labels_at = tone_labels_at,
    bundle_links = bundle_links,
    flow = flow,
    density = density,
    full_screen = full_screen,
    outside_click = outside_click,
    player = player,
    panels = panels,
    routing = routing
  )
  structure(drop_nulls(given), class = "stagemap_options")
}

# The value each switch of map_options() takes when neither the map nor the option `stagemap.options` sets it. NULL
# for a switch whose absence is its default (`summary` is not sent).
map_option_defaults <- list(
  orientation = "landscape",
  motion = "on",
  legend = TRUE,
  summary = NULL,
  cell_columns = 1,
  card_order = "auto",
  item_rows = FALSE,
  item_rows_max = NULL,
  item_bands = FALSE,
  tone_labels = NULL,
  tone_labels_at = "cards",
  bundle_links = "none",
  flow = "off",
  density = "auto",
  full_screen = FALSE,
  outside_click = "drop",
  player = "auto",
  panels = TRUE,
  routing = "auto"
)

# The switches of a map: `map` (stage_map()'s `options`) over `global` (the option `stagemap.options`), switch by
# switch, then the defaults. A list of `values` (every switch, NULL where none applies) and `from`, a named character
# vector saying where each value came from: "map", "global" or "default". Either may be NULL; anything else, or an
# object holding a name or a value map_options() does not take, is an error of class `stagemap_error_options` naming
# where it came from. `call` is stage_map().
map_options_merge <- function(map, global, call) {
  checkmate::assert_environment(call)
  check <- function(value, what) {
    if (!is.null(value) && !(inherits(value, "stagemap_options") && is.list(value))) {
      sm_abort(
        c(
          "{what} must be made by {.fn map_options}.",
          "x" = "It is {.cls {class(value)}}."
        ),
        class = "stagemap_error_options",
        call = call
      )
    }
  }
  check(map, cli::format_inline("{.arg options}"))
  check(global, cli::format_inline("The option {.code stagemap.options}"))
  # An object made otherwise may hold a name map_options() does not take: refused, never passed over.
  for (value in list(map, global)) {
    unknown <- setdiff(names(value), names(map_option_defaults))
    if (length(unknown) > 0L) {
      sm_abort(
        c("A {.cls stagemap_options} holds {.val {unknown}}, which {.fn map_options} does not take."),
        class = "stagemap_error_options",
        call = call
      )
    }
  }
  # An object made otherwise may hold a value map_options() refuses, so each is put through it again.
  check_values <- function(value, what) {
    if (!is.null(value)) {
      tryCatch(
        do.call(map_options, unclass(value), quote = TRUE),
        error = function(error) {
          sm_abort(
            "{what} holds a value {.fn map_options} does not take.",
            class = "stagemap_error_options",
            parent = error,
            call = call
          )
        }
      )
    }
  }
  check_values(map, cli::format_inline("{.arg options}"))
  check_values(global, cli::format_inline("The option {.code stagemap.options}"))
  names <- names(map_option_defaults)
  from <- vapply(
    names,
    function(name) {
      if (!is.null(map[[name]])) {
        "map"
      } else if (!is.null(global[[name]])) {
        "global"
      } else {
        "default"
      }
    },
    ""
  )
  values <- lapply(stats::setNames(nm = names), function(name) {
    switch(from[[name]], map = map[[name]], global = global[[name]], default = map_option_defaults[[name]])
  })
  list(values = values, from = from)
}

#' @export
#' @noRd
format.stagemap_options <- function(x, ...) {
  lines <- vapply(
    names(x),
    function(name) {
      value <- x[[name]]
      shown <- if (is.null(names(value))) format(value) else paste0(names(value), " = ", format(value))
      paste0(name, ": ", paste(shown, collapse = ", "))
    },
    ""
  )
  c("<stagemap_options>", if (length(lines) > 0L) paste0("  ", lines) else "  (nothing set)")
}

#' @export
#' @noRd
print.stagemap_options <- function(x, ...) {
  cli::cat_line(format(x, ...))
  invisible(x)
}
