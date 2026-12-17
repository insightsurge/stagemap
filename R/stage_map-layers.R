# The stage map's data layers: each adds one list of the map's own data to a stage_map() widget, with the pipe. They
# are thin wrappers on the core's sm_add_data(), which refuses a field the engine does not take and one the widget
# already has.

# The tables of a layer function renamed by its `column_names` (see apply_column_names()). `tables` names every table
# the function takes, NULL for one the call does not add. What can be checked without rows always is: the shape of
# `column_names`, that it names tables of the function, and that it names columns the map has in them. Your own columns
# are looked for only in a table that adds rows, so a pipeline that filtered a table down to nothing still runs.
# `focus_column` is the map's, for a links column of that name.
layer_rename <- function(tables, column_names, call, focus_column = NULL) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  checkmate::assert_environment(call)
  adds <- names(Filter(function(table) is.data.frame(table) && nrow(table) > 0L, tables))
  problems <- character()
  for (table in names(column_names)) {
    wanted <- column_names[[table]]
    checkmate::assert_character(
      wanted,
      min.chars = 1L,
      any.missing = FALSE,
      names = "unique",
      .var.name = paste0("column_names$", table)
    )
    if (!table %in% names(tables)) {
      problems <- c(
        problems,
        cli::format_inline(
          "This function renames only the tables it takes, {.val {names(tables)}}, not {.val {table}}."
        )
      )
    } else if (!table %in% adds) {
      for (column in setdiff(names(wanted), used_columns(table))) {
        problems <- c(problems, cli::format_inline("{table}: the map has no column {.field {column}}."))
      }
    }
  }
  if (length(problems) > 0L) {
    sm_abort(
      c("{.arg column_names} does not fit the tables.", bullets(cli_escape(problems), "x")),
      class = "stagemap_error_data",
      call = call
    )
  }
  apply_column_names(tables, column_names[intersect(names(column_names), adds)], call, focus_column = focus_column)
}

# A data frame with no rows (also `data.frame()`, which has no columns) as NULL, which a layer reads as "none": a
# pipeline that filters its links down to nothing can still call add_links().
none_if_empty <- function(x) {
  checkmate::assert_data_frame(x, null.ok = TRUE)
  if (is.null(x) || nrow(x) == 0L) NULL else x
}

#' Add links between cards to a stage map
#'
#' Draws an arrow, or another kind of line, from one card to another: what leads to what, or what
#' passes from one to the next. Plain arrows where each card follows at most one other can also come from the `after`
#' column of the cards (see [stage_map()]); this function adds to them.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `links`: `id` (the link's own id, which [sm_highlight()] and `input$<id>_pick` name it by; left out, a link is
#'   named by its row number), `from*`, `to*` (card ids), `kind` (a `kinds` id), `label`, `text` (the words in the
#'   link's details when it is picked, Markdown as a card's `text`), `moment` (the id of the moment the link plays
#'   at, see [add_moments()]), `variants` (variant ids separated by commas, see [add_variants()]), `item` (the id of the
#'   item that travels along the link, see [add_items()]; on a map without items it is the item's name; the relay
#'   layout draws it).
#' * `kinds`: `id*`, `label*`, `line` (`"solid"`, `"dashed"`, `"dotted"`, `"dashdot"` or `"double"`), `end` (`"arrow"`,
#'   `"ring"`, `"cross"`, `"diamond"`, `"bar"`, `"tick"` or `"none"`), `tone`, `quiet` (`TRUE` draws the links of that
#'   kind faint until the reader hovers over, focuses or picks them, or a moment plays them; in print and in forced
#'   colours they are full strength; left out, it is `r sm_default("kinds", "quiet")`). Use it for a kind that would
#'   otherwise crowd the picture. `colour_from` (`"from"` or `"to"`) colours each link of the kind after its start or
#'   end card; left out, links take the colour of their kind. `effect` says what a link of the kind does for an item
#'   that travels along it: `"move"` (the default, also when left out, `NA` or blank), `"back"`, `"note"`, `"stay"`,
#'   `"end"` or `"reopen"`. As in the other columns that take a set of words, any other value is an error of class
#'   `stagemap_error_data`. Where an item's stays are worked out from its links (see [add_items()]), a link of kind
#'   `"note"` or `"stay"` leaves the item where it is, one of kind `"end"` ends its journey at the link's `to` card, and
#'   the others take it there; every layout shows the effect in words only. `strong` (`TRUE` draws the links of the kind
#'   with a heavier line, never a width that stands for a number; left out, it is `r sm_default("kinds", "strong")`).
#'
#' In a column the map may leave out, a blank cell (`""` or only spaces) counts as left out, as `NA` does.
#'
#' A column the engine has no field for stays in the data the widget keeps in R and is not sent to the engine.
#'
#' @param map A [stage_map()] widget.
#' @param links A data frame with one row per link. See "Columns". `NULL`, or a data frame with no rows (such as
#'   `data.frame()`), adds no links.
#' @param ... Must stay empty. It makes every argument after it a named argument.
#' @param kinds A data frame with one row per kind of link, named in the legend, or `NULL`: every link is then a
#'   plain arrow. Added only with `links`: when `links` adds none, so do the kinds.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"links"` or `"kinds"`), each
#'   item a character vector whose names are the map's columns and whose values are yours, such as `list(links = c(from
#'   = "start", to = "end"))`. In a table that adds nothing (`NULL` or no rows, and the kinds when there are no links)
#'   your columns are not looked for; the tables and the map's column names are checked all the same. A required column
#'   still missing is taken from a column with a common name for it, as in [stage_map()]: `source` for `from`, `target`
#'   for `to`, and `name` for `label` in `kinds`. `NULL`, the default, renames nothing of its own.
#' @returns The widget, with the links added. A widget that has links already is an error of class
#'   `stagemap_error_layer`. A `from` or `to` that is not the id of a card, a `kind` that is not in `kinds` (or a
#'   `kind` with no `kinds` given), a `variants` id that [add_variants()] has not given, a `moment` that
#'   [add_moments()] has not given, and an id given twice in `links` or `kinds`, are errors of class
#'   `stagemap_error_data` that name the ids. A `moment` or `variants` id is checked when the table it names arrives, in
#'   either order. On a map with items (see [add_items()]), an `item` that is not in `items` is an error of the same
#'   class, and the items on no link and in no stay are named in a message of class `stagemap_message_lone_item`.
#' @family stage map
#' @examples
#' # A bike repair shop: the part is needed before the tyre is fitted
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("part", "tyre"),
#'     label = c("Order the part", "Fit the tyre"),
#'     stage = c("in", "fix"),
#'     lane = "bench"
#'   ),
#'   stages = data.frame(id = c("in", "fix"), label = c("Booked in", "Repair")),
#'   lanes = data.frame(id = "bench", label = "Bench")
#' ) |>
#'   add_links(
#'     data.frame(from = "part", to = "tyre", kind = "needed"),
#'     kinds = data.frame(id = "needed", label = "Needed for", line = "dashed")
#'   )
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_links <- function(map, links, ..., kinds = NULL, column_names = NULL) {
  checkmate::assert_data_frame(links, null.ok = TRUE)
  checkmate::assert_data_frame(kinds, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  # The kinds are added only with links, so without links they add nothing.
  adds <- !is.null(links) && nrow(links) > 0L
  focus_column <- if (inherits(map, "stagemap_widget")) as.list(sm_widget_data(map)$options)[["focus_column"]]
  renamed <- layer_rename(list(links = links, kinds = if (adds) kinds), column_names, call, focus_column)
  links <- none_if_empty(renamed$links)
  kinds <- renamed$kinds
  # A links column of the focus_column name is checked only where it is sent.
  if ("links" %in% focus_tables(focus_column)) {
    stage_map_check_focus_type(links[[focus_column]], focus_column, "links", call)
  }
  # The kinds belong to the links: with no links there is nothing to name, so none are added (a later call can).
  kinds <- if (!is.null(links)) none_if_empty(kinds)
  before <- if (inherits(map, "stagemap_widget")) map_read_data(map)
  added <- sm_add_data(map, list(links = links, kinds = kinds), call = call)
  # After the data's own checks, so a wrong type or a missing column comes first.
  stage_map_check_data(sm_widget_data(added), call)
  if (!is.null(links)) {
    items_inform_lone(sm_widget_data(added))
    added <- after_keep_picks(added, before, call)
  }
  added
}

#' Add zones to a stage map
#'
#' Draws a labelled outline around a group of cards, such as "On loan". A card joins a zone through its `zone`
#' column. The map shows the zone notes beside the picture unless [map_options()] has `panels = FALSE`.
#'
#' In a grid, one outline cannot step over a card: where a lane has a card that is not in the zone in a stage between
#' two of the zone's cards, the call is an error of class `stagemap_error_data`. Only cards that are sure to be drawn
#' count: not a hidden card, one in a stage or lane whose `folded` column starts it folded, or one that belongs to some
#' variants only. Folding with [sm_fold()] does not count, so give the `folded` column where a zone needs it; and
#' [sm_show()] or [sm_unfold()] that brings such a card back stops with the same error.
#' Where the drawing still cannot make one outline (several lanes, a fold, a variant, a moment), it draws several,
#' each with the zone's name.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `zones`: `id*`, `label*`, `text`, `tone`.
#'
#' @inheritParams add_links
#' @param zones A data frame with one row per zone. See "Columns". `NULL`, or a data frame with no rows (such as
#'   `data.frame()`), adds no zones.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"zones"`), each item a
#'   character vector whose names are the map's columns and whose values are yours, such as `list(zones = c(id =
#'   "zone_id"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the tables and the
#'   map's column names are checked all the same. A required column still missing is taken from a column with a common
#'   name for it, as in [stage_map()]: `name` for `label`. `NULL`, the default, renames nothing of its own.
#' @returns The widget, with the zones added. A widget that has zones already is an error of class
#'   `stagemap_error_layer`. A `zone` of a card that is not in `zones`, and an id given twice in `zones`, are errors of
#'   class `stagemap_error_data` that name the ids.
#' @family stage map
#' @examples
#' # A museum: a vase another museum has lent for a show
#' map <- stage_map(
#'   cards = data.frame(
#'     id = "vase",
#'     label = "Blue vase",
#'     stage = "show",
#'     lane = "hall",
#'     zone = "lent"
#'   ),
#'   stages = data.frame(id = "show", label = "On show"),
#'   lanes = data.frame(id = "hall", label = "East hall")
#' ) |>
#'   add_zones(data.frame(id = "lent", label = "On loan"))
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_zones <- function(map, zones, ..., column_names = NULL) {
  checkmate::assert_data_frame(zones, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  zones <- layer_rename(list(zones = zones), column_names, call)$zones
  added <- sm_add_data(map, list(zones = none_if_empty(zones)), call = call)
  stage_map_check_data(sm_widget_data(added), call)
  added
}

#' Add moments to play through a stage map
#'
#' Turns the map into a story the reader plays step by step, with a caption for each moment. Without moments, the map
#' has one moment per stage and shows no player. Adding moments brings the player, unless [map_options()] has
#' `player = FALSE`.
#'
#' A moment can also change cards. `changes` lists, for each moment, the cards whose status, stage or visibility change
#' when the reader reaches it, and they keep the change in the moments after it. A card moved to another stage glides
#' there, following the map's motion (see [stage_map()]). The change shows in the picture as a map drawn again at that
#' moment. In the `"grid"` layout a selected card stays selected while a moment hides, moves or restyles it, and
#' `input$<id>_pick` does not change; a selected stage is let go of when the reader moves the player. The `"dates"`
#' layout lets go of a selected card that a moment hides, and reports it again, by `"data"`, when a moment
#' changes its status.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `moments`: `id*`, `label*`, `overline`, `text`, `stage` (the stage the moment is about), `snippet_title`,
#'   `snippet`, `snippet_lines` (a text such as a file's, and the lines to mark, as for a stage).
#' * `changes`: `moment*` (a `moments` id), `card*` (a card id from the map's `cards`), `status` (a status id, see the
#'   "Statuses" section of [stage_map()]), `stage` (a stage id: the card moves there), `hidden` (`TRUE` hides the card,
#'   `FALSE` shows it again). One row per card per moment. `NA` in `status`, `stage` or `hidden` leaves that
#'   property as it was; a status can be changed to another, but not cleared.
#'
#' @inheritParams add_links
#' @param moments A data frame with one row per moment, in playing order. See "Columns". `NULL`, or a data frame with no
#'   rows (such as `data.frame()`), adds no moments and no player.
#' @param changes A data frame with one row per card per moment, or `NULL` (or no rows) for moments that change no card.
#'   Every `changes$moment` must be an id in `moments$id`, every `changes$card` an id in the map's `cards$id`, every
#'   `changes$stage` an id in its `stages$id` and every `changes$status` a status of the map; a card can change once
#'   at a moment. An id that does not match, or a card changed twice at a moment, is an error of class
#'   `stagemap_error_data` that names the ids or rows. `changes` without `moments` is an error of class
#'   `stagemap_error_layer`. See "Columns". A column of `changes` that the map does not read is named in a message of
#'   class `stagemap_message_unsent_column`.
#' @param intro The caption shown before the first moment, as one string, or `NULL` for none. Added only with `moments`.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"moments"` or `"changes"`),
#'   each item a character vector whose names are the map's columns and whose values are yours, such as `list(changes =
#'   c(card = "card_id"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the
#'   tables and the map's column names are checked all the same. A required column still missing is taken from a column
#'   with a common name for it, as in [stage_map()]: `name` for a moment's `label`. `NULL`, the default, renames nothing
#'   of its own.
#' @returns The widget, with the moments added. A widget that has moments already is an error of class
#'   `stagemap_error_layer`. A `stage` of a moment that is not a stage of the map, a `moment` of a link that is not in
#'   `moments`, and an id given twice in `moments`, are errors of class `stagemap_error_data` that name the ids.
#' @family stage map
#' @examples
#' # Birds that spend the summer in the north and fly south for the winter
#' map <- stage_map(
#'   cards = data.frame(
#'     id = "flock",
#'     label = "Swallows",
#'     stage = "north",
#'     lane = "sky",
#'     status = "active"
#'   ),
#'   stages = data.frame(id = c("north", "south"), label = c("North", "South")),
#'   lanes = data.frame(id = "sky", label = "Sky")
#' ) |>
#'   add_moments(
#'     data.frame(
#'       id = c("summer", "autumn"),
#'       label = c("Summer in the north", "The flock flies south")
#'     ),
#'     changes = data.frame(moment = "autumn", card = "flock", status = "done", stage = "south"),
#'     intro = "A swallow's year"
#'   )
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_moments <- function(map, moments, ..., changes = NULL, intro = NULL, column_names = NULL) {
  checkmate::assert_data_frame(moments, null.ok = TRUE)
  checkmate::assert_data_frame(changes, null.ok = TRUE)
  checkmate::assert_string(intro, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  renamed <- layer_rename(list(moments = moments, changes = changes), column_names, call)
  moments <- none_if_empty(renamed$moments)
  changes <- none_if_empty(renamed$changes)
  # The caption belongs to the moments: with no moments there is nothing to introduce, so none is added (a later call
  # can).
  added <- sm_add_data(
    map,
    list(moments = moments, changes = changes),
    options = list(intro = if (!is.null(moments)) intro),
    call = call
  )
  # After the data's own checks, so a wrong type, a missing column or "already has moments" comes first.
  stage_map_check_data(sm_widget_data(added), call)
  stage_map_check_changes(changes, moments, sm_widget_data(added), call)
  if (is.null(moments)) added else stage_map_show_player(added, call)
}

# Refuses `changes` the engine would refuse in the browser, with the values and the fix, in one error: a moment
# `moments` lacks, a card or a stage the map lacks, a status the map does not know, a card changed twice at one moment,
# or `changes` with no moments at all. `map_data` is the map's R data (its cards, stages and statuses). Caller:
# add_moments(), which has asserted its arguments (`moments` is NULL when it was given none). A row's NA in moment or
# card is the converter's to report, and so is a missing column, so the data keeps one message for each mistake.
stage_map_check_changes <- function(changes, moments, map_data, call) {
  if (is.null(changes)) {
    return(invisible(NULL))
  }
  if (is.null(moments)) {
    sm_abort(
      c(
        "{.arg changes} needs {.arg moments}.",
        "i" = "Each row of {.arg changes} happens at a moment: add the moments too."
      ),
      class = "stagemap_error_layer",
      call = call
    )
  }
  # A blank cell names nothing (the map leaves it out), as column_ids() reads it.
  unlisted <- function(found, known) {
    found <- column_ids(found, split = FALSE)
    found[!found %in% as_text(known)]
  }
  bad_moments <- if ("moment" %in% names(changes) && "id" %in% names(moments)) unlisted(changes$moment, moments$id)
  bad_cards <- if ("card" %in% names(changes)) unlisted(changes$card, map_data$cards$id)
  bad_stages <- if ("stage" %in% names(changes)) unlisted(changes$stage, map_data$stages$id)
  problems <- c(
    if (length(bad_moments) > 0L) {
      c(
        "x" = "{.field changes$moment} has ids that {.field moments$id} lacks: {.val {bad_moments}}.",
        "i" = "Use an id from {.field moments$id}, or add that moment to {.arg moments}."
      )
    },
    if (length(bad_cards) > 0L) {
      c(
        "x" = "{.field changes$card} has ids that are not cards of the map: {.val {bad_cards}}.",
        "i" = "Use an id from the map's {.field cards$id}."
      )
    },
    if (length(bad_stages) > 0L) {
      c(
        "x" = "{.field changes$stage} has ids that are not stages of the map: {.val {bad_stages}}.",
        "i" = "Use an id from the map's {.field stages$id}."
      )
    },
    stage_map_status_problems(changes[["status"]], "changes$status", map_data),
    stage_map_twice_problems(changes)
  )
  if (length(problems) > 0L) {
    sm_abort(
      c("{.arg changes} does not match the moments and cards.", problems),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# The error line for cards that `changes` changes twice at one moment (the engine allows one row per card per moment),
# with the rows to look at; NULL when there are none. Rows with an NA moment or card are the converter's to report.
# Caller: stage_map_check_changes(), after the converter accepted `changes`, so its `moment` and `card` columns exist.
stage_map_twice_problems <- function(changes) {
  moment <- as_text(changes$moment)
  card <- as_text(changes$card)
  key <- ifelse(is.na(moment) | is.na(card), NA_character_, paste(moment, card, sep = "\r"))
  repeated <- unique(key[!is.na(key) & duplicated(key)])
  if (length(repeated) == 0L) {
    return(NULL)
  }
  where <- vapply(
    repeated,
    function(one) {
      rows <- which(key == one)
      sprintf(
        "card \"%s\" at moment \"%s\" (rows %s)",
        card[rows[[1]]],
        moment[rows[[1]]],
        paste(rows, collapse = ", ")
      )
    },
    ""
  )
  c(
    "x" = cli_escape(paste0(
      cli::format_inline("{.field changes} changes a card twice at one moment: "),
      paste(where, collapse = "; "),
      "."
    )),
    "i" = "Keep one row for each card at each moment, with all its changes on it."
  )
}

#' Add variants to a stage map
#'
#' `r lifecycle::badge("experimental")`
#'
#' Variants are versions of one map that the reader switches between, such as a concert's full set and its short one. A
#' card or a link lists the variants it belongs to in its `variants` column, and one that lists none is in every
#' variant. The map draws the cards and links of the selected variant, in every layout; it starts on the first, or on
#' the one that [sm_variant()] names.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `variants`: `id*`, `label*`.
#'
#' @inheritParams add_links
#' @param variants A data frame with one row per variant. See "Columns". `NULL`, or a data frame with no rows (such
#'   as `data.frame()`), adds no variants.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"variants"`), each item a
#'   character vector whose names are the map's columns and whose values are yours, such as `list(variants = c(id =
#'   "variant_id"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the tables and
#'   the map's column names are checked all the same. A required column still missing is taken from a column with a
#'   common name for it, as in [stage_map()]: `name` for `label`. `NULL`, the default, renames nothing of its own.
#' @returns The widget, with the variants added. A widget that has variants already is an error of class
#'   `stagemap_error_layer`. A variant id of a card or a link that is not in `variants`, and an id given twice in
#'   `variants`, are errors of class `stagemap_error_data` that name the ids.
#' @family stage map
#' @examples
#' # A concert: the short set leaves out the ballad and the encore
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("opener", "ballad", "encore"),
#'     label = c("Opening song", "Slow ballad", "Encore"),
#'     stage = c("first", "first", "last"),
#'     lane = "stage",
#'     variants = c(NA, "full", "full")
#'   ),
#'   stages = data.frame(id = c("first", "last"), label = c("First half", "Second half"))
#' ) |>
#'   add_variants(data.frame(id = c("full", "short"), label = c("Full set", "Short set"))) |>
#'   sm_variant("short")
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_variants <- function(map, variants, ..., column_names = NULL) {
  checkmate::assert_data_frame(variants, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  variants <- layer_rename(list(variants = variants), column_names, call)$variants
  added <- sm_add_data(map, list(variants = none_if_empty(variants)), call = call)
  stage_map_check_data(sm_widget_data(added), call)
  added
}
