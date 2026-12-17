# The maps with a function of their own: date_map() and relay_map() choose a layout of stage_map(). Each ends in a call
# of stage_map(), so each gives the same widget.

# Refuses what the `...` of a wrapper cannot pass to stage_map(): a value with no name, a name stage_map() does not
# take, a name given twice, and a name the wrapper sets itself or has no use for. `dots` is the list of what landed in
# `...`; `why` is named by those last arguments of stage_map() and says, for each, why it cannot be given; `call` is
# the wrapper.
check_map_dots <- function(dots, why, call) {
  checkmate::assert_list(dots)
  checkmate::assert_character(why, any.missing = FALSE, names = "unique")
  checkmate::assert_environment(call)
  set <- names(why)
  given <- names(dots) %||% rep("", length(dots))
  own <- names(formals(rlang::frame_fn(call)))
  valid <- cli::cli_vec(setdiff(names(formals(stage_map)), c(own, set)), list("vec-trunc" = 100L))
  taken <- intersect(given, set)
  unnamed <- sum(!nzchar(given))
  unknown <- setdiff(given[nzchar(given)], c(valid, set))
  twice <- unique(given[nzchar(given) & duplicated(given)])
  problems <- c(
    unlist(lapply(unique(taken), function(name) {
      c("x" = paste0(cli::format_inline("{.arg {name}} cannot be given: "), why[[name]], "."))
    })),
    if (unnamed > 0L) c("x" = sprintf("%d value%s without a name.", unnamed, if (unnamed > 1L) "s" else "")),
    if (length(unknown) > 0L) c("x" = cli::format_inline("{.fn stage_map} has no argument {.arg {unknown}}.")),
    if (length(twice) > 0L) c("x" = cli::format_inline("{.arg {twice}} {?is/are} given more than once."))
  )
  if (length(problems) > 0L) {
    sm_abort(
      c(
        "{.code ...} takes named arguments of {.fn stage_map}.",
        stats::setNames(cli_escape(problems), names(problems)),
        "i" = "It can pass on: {.arg {valid}}."
      ),
      class = "stagemap_error_dots",
      call = call
    )
  }
  invisible(NULL)
}

#' Draw cards by day in a table of lanes
#'
#' `r lifecycle::badge("experimental")` `date_map()` is [stage_map()] with the dates layout: a table of lanes by
#' stages, one stage for each day, with no links drawn. It takes the same tables and returns the same widget, so every
#' `add_*()` function and every Shiny verb works on it. [sm_code()] writes the map back as
#' a `date_map()` call.
#'
#' @inheritParams stage_map
#' @param stages A data frame with one row per stage (a day), with the columns of "Columns" in [stage_map()] and a
#'   `date` column, which is needed here: `Date` values, or text like `"2026-03-02"`; a factor is refused. Every row
#'   needs a real day, each day once, with the rows in date order. A day with no row is not drawn: the table has the
#'   days given, not every day between them. It has no default.
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title`, `theme` or `class`. `layout` cannot be
#'   given: this function sets the layout. Portrait (see [map_options()]) is not drawn on dates: a map that asks for it
#'   is drawn in landscape, with a warning of class `stagemap_warning_not_drawn`. A value with no name, a name
#'   [stage_map()] does not take and a name given twice are errors too, all of class `stagemap_error_dots`.
#' @returns The widget [stage_map()] returns. A call without `stages`, `stages` without a `date` column (or with one
#'   that holds only `NA`), a `date` column that is neither `Date` nor text, a row with no day or with a day the
#'   calendar lacks (such as `"2026-02-30"`), a day given twice and rows out of date order are errors of class
#'   `stagemap_error_data`; the last four name the rows.
#' @family stage map
#' @examples
#' # Two days of a camping trip
#' map <- date_map(
#'   cards = data.frame(
#'     id = c("tent", "lake"),
#'     label = c("Pitch the tent", "Walk to the lake"),
#'     stage = c("mon", "tue"),
#'     lane = "camp"
#'   ),
#'   stages = data.frame(
#'     id = c("mon", "tue"),
#'     label = c("Monday", "Tuesday"),
#'     date = as.Date(c("2026-03-02", "2026-03-03"))
#'   ),
#'   class = "camp-map"
#' )
#' class(map)
#' sm_code(map)
#' @examplesIf interactive()
#' map
#' @export
date_map <- function(cards, stages, lanes = NULL, ..., column_names = NULL) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  stages <- if (!missing(stages)) stages
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  why <- c(layout = "this function draws the dates layout")
  check_map_dots(list(...), why, call)
  # stage_map() checks what the dates layout needs, the days of `stages` among it; its errors name date_map().
  map <- with_caller_call(stage_map(cards, stages, lanes, ..., column_names = column_names, layout = "dates"), call)
  map_made_by(map, "date_map")
}

#' Draw items passing from card to card
#'
#' `r lifecycle::badge("experimental")` `relay_map()` is [stage_map()] with the relay layout: cards in stage columns,
#' with no lanes, and items (see [add_items()]) that pass from card to card along the links of [add_links()], such as
#' parcels between depots or garments between the stations of a laundry. Links that join the same two cards are drawn
#' as one line, with the number of links it stands for. It takes the same tables but `lanes`, and returns the same
#' widget, so every `add_*()` function and every Shiny verb works on it. [sm_code()] writes the map back as
#' a `relay_map()` call.
#'
#' Cards need no `lane`: a `lane` column is not drawn, and the call says so in a message of class
#' `stagemap_message_not_drawn`. A card can list the items that stay at it, one row each: switch that on for the whole
#' map with `map_options(item_rows = TRUE)`, or card by card with the `item_rows` column of `cards`. That column holds
#' `TRUE`, `FALSE` or `"aligned"` (each row level with its item's line); a column that holds `"aligned"` is text, and
#' its `"TRUE"` and `"FALSE"` are read as `TRUE` and `FALSE`. Any other value is an error of class `stagemap_error_data`
#' that lists the three. A card's own value wins over the switch. A press on an item's row picks that item, and pointing
#' at it lights the item's chain across the stages until the pointer leaves, without picking it. A stage's `date` and
#' `folded` are not read, and a moment of [add_moments()] cannot move a card to another column. `map_options()` switches
#' the grid alone uses, such as `orientation`, `cell_columns` and `routing`, are left out with a warning of class
#' `stagemap_warning_not_drawn`, as "What each layout draws" in [stage_map()] lists. [sm_fold()] does not fold a relay.
#'
#' @inheritParams stage_map
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title`, `subtitle`, `statuses`, `options`,
#'   `theme` or `class`. `lanes` and `layout` cannot be given: a relay has no lanes, and this function sets the
#'   layout. Those two, a value with no name, a name [stage_map()] does not take and
#'   a name given twice are errors of class `stagemap_error_dots`.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"cards"`, `"stages"` or
#'   `"statuses"`). A required column still missing is taken from a column with a common name for it, as in
#'   [stage_map()]: `name` for `label` and `phase` for `stage`; a relay has no lanes, so a `team` column stays as it
#'   is. `NULL`, the default, renames nothing of its own.
#' @returns The widget [stage_map()] returns. `lanes`, `layout`, a value with no name and a name [stage_map()]
#'   does not take are errors of class `stagemap_error_dots`; a card's `item_rows` that is not `TRUE`, `FALSE` or
#'   `"aligned"`, and the errors of [stage_map()], are of class `stagemap_error_data` and name `relay_map()`.
#' @family stage map
#' @examples
#' # A laundry: shirts and a coat pass from the counter to washing or dry cleaning, then to pressing
#' cards <- data.frame(
#'   id = c("counter", "wash", "dry", "press", "rail"),
#'   label = c("Counter", "Washing", "Dry cleaning", "Pressing", "Collection rail"),
#'   stage = c("in", "clean", "clean", "finish", "out")
#' )
#' stages <- data.frame(
#'   id = c("in", "clean", "finish", "out"),
#'   label = c("Handed in", "Cleaned", "Finished", "Ready")
#' )
#' links <- data.frame(
#'   item = c("shirt", "shirt", "shirt", "coat", "coat"),
#'   from = c("counter", "wash", "press", "counter", "dry"),
#'   to = c("wash", "press", "rail", "dry", "press")
#' )
#' map <- relay_map(cards, stages, title = "Today's laundry") |>
#'   add_links(links) |>
#'   add_items(data.frame(id = c("shirt", "coat"), label = c("White shirt", "Wool coat")))
#' class(map)
#' sm_code(map)
#' @examplesIf interactive()
#' map
#' @export
relay_map <- function(cards, stages = NULL, ..., column_names = NULL) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  why <- c(
    lanes = "a relay has no lanes",
    layout = "this function draws the relay layout"
  )
  check_map_dots(list(...), why, call)
  map <- with_caller_call(stage_map(cards, stages, ..., column_names = column_names, layout = "relay"), call)
  map_made_by(map, "relay_map")
}

# Refuses stages that the dates layout cannot lay out by day: they need a `date` column of `Date` values or text, with a
# real day in every row, each day once and in date order. The error names the rows. `call` is stage_map(), or the
# wrapper the user called.
date_map_check_stages <- function(stages, call) {
  checkmate::assert_data_frame(stages)
  checkmate::assert_environment(call)
  date <- stages[["date"]]
  # A column that holds only NA counts as left out, as stage_map() reads it.
  if (is.null(date) || (length(date) > 0L && all(is.na(date)))) {
    # The hint renames every required column of the stages that has a likely candidate, the day among them.
    hint <- if (is.null(date)) {
      fields <- sm_spec()$fields$stages$fields
      fields$date$required <- TRUE
      column_rename_hint(list(stages = stages), list(stages = list(fields = fields)))
    }
    sm_abort(
      c(
        "{.arg stages} needs a {.field date} column.",
        "i" = "Give each day as a {.cls Date} or as \"2026-03-02\".",
        bullets(cli_escape(as.character(hint)), "i")
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  if (!inherits(date, "Date") && !is.character(date) && length(date) > 0L) {
    sm_abort(
      c(
        "{.field stages$date} must hold {.cls Date} values or text like \"2026-03-02\".",
        "x" = "It is {.cls {class(date)}}."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  problems <- date_map_day_problems(date)
  if (length(problems) > 0L) {
    sm_abort(
      c("Each row of {.arg stages} must be one day, in date order.", problems),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# What is wrong with the days in `date` (`Date` values or text), as cli message lines that name the rows; NULL when
# every row holds a real day, each day once and in date order.
date_map_day_problems <- function(date) {
  checkmate::assert(checkmate::check_class(date, "Date"), checkmate::check_character(date))
  day <- if (inherits(date, "Date")) {
    floor(as.numeric(date))
  } else {
    text <- rep(NA_character_, length(date))
    written <- grepl(date_pattern, date)
    text[written] <- date[written]
    # A day that the calendar lacks, such as "2026-02-30", reads as NA.
    as.numeric(as.Date(text, format = "%Y-%m-%d"))
  }
  day[!is.finite(day)] <- NA
  missing <- is.na(date)
  dated <- which(!is.na(day))
  line <- function(rows, words) {
    if (length(rows) == 0L) {
      return(NULL)
    }
    rows <- as.character(rows)
    c("x" = cli_escape(cli::format_inline(words)))
  }
  c(
    line(which(missing), "{.field stages$date} is missing in row{?s} {rows}."),
    line(which(!missing & is.na(day)), "{.field stages$date} is not a day of the calendar in row{?s} {rows}."),
    line(
      which(!is.na(day) & (duplicated(day) | duplicated(day, fromLast = TRUE))),
      "{.field stages$date} repeats a day in row{?s} {rows}."
    ),
    line(
      dated[-1L][diff(day[dated]) < 0],
      "{.field stages$date} is earlier than the day above it in row{?s} {rows}."
    )
  )
}

# The functions that make a map, each a name sm_code() can write back.
map_makers <- c("stage_map", "date_map", "relay_map")

# `map` (a stage_map() widget) marked as made by `fn`, one of map_makers, so sm_code() writes that function again.
# Callers: the wrappers above, after stage_map() built the map.
map_made_by <- function(map, fn) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_choice(fn, map_makers)
  map$stagemap$keep$made_by <- fn
  map
}

# The function that made `map` (a stage_map() widget): one of map_makers, "stage_map" when no wrapper marked it.
map_maker <- function(map) {
  checkmate::assert_class(map, "stagemap_widget")
  map$stagemap$keep$made_by %||% "stage_map"
}
