# The maps with a function of their own: level_map(), date_map() and relay_map() choose a layout of stage_map(), and
# board_map() makes the stages of a grid from the cards' statuses. Each ends in a call of stage_map(), so each gives the
# same widget.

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

#' Draw cards flowing in levels into one card
#'
#' `r lifecycle::badge("experimental")` `level_map()` is [stage_map()] with the levels layout: each lane is a band that
#' flows into the card `into` names. It takes the same tables and returns the same widget, so every `add_*()` function
#' and every Shiny verb works on it. [sm_code()] writes the map back as a `level_map()` call.
#'
#' @inheritParams stage_map
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title`, `options`, `theme` or `class`.
#'   `layout` is set by this function. Portrait (see [map_options()]) is not drawn on levels: a map that asks for it is
#'   drawn in landscape, with a warning of class `stagemap_warning_not_drawn`. A value with no name, a name
#'   [stage_map()] does not take, a name given twice and `layout` are errors of class `stagemap_error_dots`.
#' @param into The id of the card the levels flow into, as text or a whole number. It must be a card of the map. It
#'   has no default and must be named.
#' @returns The widget [stage_map()] returns. A call without `into` is an error of class `stagemap_error_data`.
#' @family stage map
#' @examples
#' # A garden wall: the footing and the bricks go into the finished wall
#' cards <- data.frame(
#'   id = c("footing", "bricks", "wall"),
#'   label = c("Footing", "Bricks", "Finished wall"),
#'   stage = c("ground", "courses", "top"),
#'   lane = c("wall", "wall", "wall")
#' )
#' map <- level_map(cards, into = "wall", class = "wall-map") |>
#'   add_links(data.frame(from = c("footing", "bricks"), to = "wall"))
#' class(map)
#' sm_code(map)
#' @examplesIf interactive()
#' map
#' @export
level_map <- function(cards, stages = NULL, lanes = NULL, ..., column_names = NULL, into) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_map_dots(list(...), c(layout = "this function draws the levels layout"), call)
  # stage_map() checks what the levels layout needs, `into` among it; its errors name level_map(), which the user
  # called.
  into <- if (!missing(into)) into
  map <- with_caller_call(
    stage_map(cards, stages, lanes, ..., column_names = column_names, layout = "levels", into = into),
    call
  )
  map_made_by(map, "level_map")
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
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title`, `theme` or `class`. `layout` and
#'   `into` cannot be given: this function sets the layout, and the dates layout flows into no card.
#'   Portrait (see [map_options()]) is not drawn on dates: a map that asks for it is drawn in landscape, with a warning
#'   of class `stagemap_warning_not_drawn`. A value with no name, a name [stage_map()] does not take and a name given
#'   twice are errors too, all of class `stagemap_error_dots`.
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
  why <- c(layout = "this function draws the dates layout", into = "the dates layout flows into no card")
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
#'   `theme` or `class`. `lanes`, `layout` and `into` cannot be given: a relay has no lanes, this function sets the
#'   layout, and the relay flows into no card. Those three, a value with no name, a name [stage_map()] does not take and
#'   a name given twice are errors of class `stagemap_error_dots`.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"cards"`, `"stages"` or
#'   `"statuses"`). `NULL`, the default, renames nothing.
#' @returns The widget [stage_map()] returns. `lanes`, `layout`, `into`, a value with no name and a name [stage_map()]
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
    layout = "this function draws the relay layout",
    into = "the relay flows into no card"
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

#' Draw cards in one column or row for each status
#'
#' `r lifecycle::badge("experimental")` `board_map()` draws a board: the stages of the map are the statuses, so each
#' card sits in the column of its `status`, or in its row in portrait (see [map_options()]). It returns the widget
#' [stage_map()] returns, so every `add_*()` function and every Shiny verb works on it.
#'
#' A moment of [add_moments()] that changes a card's status moves the card to that status's column, unless the change
#' gives its own `stage`. The columns are made once, from the cards as given, so name in `columns` every status a card
#' takes at a later moment: a change to a status with no column is an error of class `stagemap_error_data`.
#' [sm_code()] writes the map back as a `board_map()` call, with `columns` where they differ from the order the board
#' would choose.
#'
#' Each column (a row in portrait) is headed by the word of its status: the one `statuses` gives (see "Statuses" in
#' [stage_map()]), or else the engine's own word, which for a status of your own is its id.
#'
#' @param cards A data frame with one row per card, with the columns of "Columns" in [stage_map()]. Every card needs a
#'   `status`; `stage` is not needed, and a `stage` column is replaced by the status. It has no default.
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title`, `statuses`, `options`, `theme` or
#'   `class`. `stages`, `layout` and `into` cannot be given: this function makes the stages and draws a grid. A value
#'   with no name, a name [stage_map()] does not take and a name given twice are errors too, all of class
#'   `stagemap_error_dots`.
#' @param column_names Your own column names, as in [stage_map()], for the tables `"cards"`, `"lanes"` and `"statuses"`;
#'   the stages are made here. `NULL`, the default, renames nothing.
#' @param lanes A data frame with one row per lane, or `NULL` to take the lanes from the `lane` column of `cards`, as
#'   in [stage_map()]. It must be named.
#' @param columns The status ids to draw as columns (rows in portrait), in order, as text that is not blank or whole
#'   numbers, each once. It may name a status that no card has, which is then an empty column or row; every card's
#'   status must be in it. `NULL`, the default, takes them from the cards: when `status` is a factor, all its levels in
#'   their order, used or not; else the statuses the cards have, in the order of `statuses`, then of the engine's own
#'   five.
#' @returns The widget [stage_map()] returns. A card with no status, a card whose status is not in `columns` and a
#'   column (or a level of a factor `status`) that is not a status of the map are errors of class `stagemap_error_data`
#'   that name them.
#' @family stage map
#' @examples
#' # A dress being sewn: the pattern is cut, the seams are being sewn, the hem waits
#' cards <- data.frame(
#'   id = c("pattern", "seams", "hem"),
#'   label = c("Cut the pattern", "Sew the seams", "Turn up the hem"),
#'   lane = "dress",
#'   status = c("done", "active", "waiting")
#' )
#' map <- board_map(
#'   cards,
#'   columns = c("waiting", "active", "done", "failed"),
#'   class = "board-view"
#' ) |>
#'   add_links(data.frame(from = c("pattern", "seams"), to = c("seams", "hem")))
#' sm_tables(map)$stages
#' @examplesIf interactive()
#' map
#' @export
board_map <- function(cards, ..., column_names = NULL, lanes = NULL, columns = NULL) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  assert_id_values(columns, "columns", null_ok = TRUE)
  dots <- list(...)
  why <- c(
    stages = "the columns of a board are its statuses, which `columns` sets",
    layout = "a board is a grid",
    into = "a board flows into no card"
  )
  check_map_dots(dots, why, call)
  own <- list(cards = cards, lanes = lanes, statuses = if (is.data.frame(dots[["statuses"]])) dots[["statuses"]])
  named <- apply_column_names(own, column_names, call)
  # The columns are made from the cards' statuses, so the cards and lanes are renamed here; stage_map() renames only
  # the statuses, which it gets as they were given.
  cards <- named$cards
  lanes <- named$lanes
  statuses <- normalise_statuses(named$statuses %||% dots[["statuses"]])
  found <- board_map_statuses(cards, call)
  status <- cards[["status"]]
  columns <- if (!is.null(columns)) {
    board_map_check_columns(as_text(columns), cards, found, statuses, "{.arg columns}", call)
  } else if (is.factor(status)) {
    levels <- levels(status)[!is.na(levels(status))]
    board_map_check_columns(levels, cards, found, statuses, "the levels of {.field cards$status}", call)
  } else {
    board_map_order(found, statuses)
  }
  # Always the last column, so the cards sm_code() writes without it build the same board.
  cards$stage <- NULL
  cards$stage <- found
  stages <- data.frame(id = columns, label = board_map_words(columns, statuses))
  rest <- column_names[intersect("statuses", names(column_names))]
  map <- with_caller_call(stage_map(cards, stages, lanes, ..., column_names = rest), call)
  # Kept so that add_moments() moves a card to the column of its new status, and sm_code() writes board_map().
  map_made_by(map, "board_map")
}

# The functions that make a map, each a name sm_code() can write back.
map_makers <- c("stage_map", "board_map", "level_map", "date_map", "relay_map")

# `map` (a stage_map() widget) marked as made by `fn`, one of map_makers, so sm_code() writes that function again and
# add_moments() knows a board. Callers: the wrappers above, after stage_map() built the map.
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

# `changes` of add_moments() on a board, with the `stage` of every row that gives a status and no stage set to that
# status's column, so the card moves there. A status the board has no column for gets no stage (see
# board_map_check_moves()); a table with no such row is returned as it is.
board_map_moves <- function(changes, map_data) {
  checkmate::assert_data_frame(changes)
  checkmate::assert_list(map_data, names = "named")
  status <- changes[["status"]]
  if (is.null(status)) {
    return(changes)
  }
  status <- as_text(status)
  stage <- if (is.null(changes[["stage"]])) rep(NA_character_, nrow(changes)) else as_text(changes[["stage"]])
  move <- !is.na(status) & status %in% as_text(map_data$stages$id) & (is.na(stage) | is_blank_text(stage))
  if (any(move)) {
    stage[move] <- status[move]
    changes$stage <- stage
  }
  changes
}

# Refuses `changes` of a board that give a card a status the board has no column for, after board_map_moves() and the
# checks of the changes themselves, so an unknown status is reported as such first.
board_map_check_moves <- function(changes, call) {
  checkmate::assert_data_frame(changes)
  checkmate::assert_environment(call)
  status <- changes[["status"]]
  if (is.null(status)) {
    return(invisible(NULL))
  }
  status <- as_text(status)
  stage <- if (is.null(changes[["stage"]])) rep(NA_character_, nrow(changes)) else as_text(changes[["stage"]])
  lost <- unique(status[!is.na(status) & !is_blank_text(status) & (is.na(stage) | is_blank_text(stage))])
  if (length(lost) > 0L) {
    sm_abort(
      c(
        "The board has no column for a status the changes give.",
        "x" = cli_escape(cli::format_inline("No column for {.val {lost}}.")),
        "i" = "Name every status a card can take in {.arg columns} of {.fn board_map}."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# The cards named for a message: their ids, or their row numbers when the table has no id column.
board_map_cards <- function(cards, rows) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_logical(rows, any.missing = FALSE)
  ids <- cards[["id"]]
  if (is.null(ids)) which(rows) else as_text(ids[rows])
}

# The status of each card as text. Every card needs one (neither missing nor blank). `call` is board_map().
board_map_statuses <- function(cards, call) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_environment(call)
  status <- cards[["status"]]
  found <- if (is.null(status)) rep(NA_character_, nrow(cards)) else as_text(status)
  without <- is.na(found) | !nzchar(trimws(found))
  if (any(without)) {
    none <- cli::format_inline("These cards have none: {.val {board_map_cards(cards, without)}}.")
    # The hint renames every column a board needs that has a likely candidate: the status instead of the stage.
    hint <- if (is.null(status)) {
      fields <- sm_spec()$fields$cards$fields
      fields$stage <- NULL
      fields$status$required <- TRUE
      column_rename_hint(list(cards = cards), list(cards = list(fields = fields)))
    }
    sm_abort(
      c(
        "Every card of a board needs a {.field status}.",
        "x" = cli_escape(none),
        bullets(cli_escape(as.character(hint)), "i")
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  found
}

# The status ids `statuses` names, in its order: the names of the short form, or the ids of the data frame.
board_map_named <- function(statuses) {
  checkmate::assert(
    checkmate::check_character(statuses, null.ok = TRUE),
    checkmate::check_data_frame(statuses)
  )
  if (is.data.frame(statuses)) as_text(statuses[["id"]]) else as.character(names(statuses))
}

# The columns of a board when none are named: the statuses in `found`, in the order of `statuses`, then of the engine's
# built-in ones. A status neither knows comes last, and stage_map() refuses it.
board_map_order <- function(found, statuses) {
  checkmate::assert_character(found, any.missing = FALSE)
  built_in <- names(sm_spec()$fields$options$fields$status_labels$fields)
  order <- unique(c(board_map_named(statuses), built_in, found))
  order[order %in% found]
}

# The columns of a board as board_map() was given them (in `columns`, or as the levels of a factor), checked: each once,
# each a status of the map, and holding the status of every card. `from` names where they came from, as cli text.
# `call` is board_map().
board_map_check_columns <- function(columns, cards, found, statuses, from, call) {
  checkmate::assert_character(columns, any.missing = FALSE)
  checkmate::assert_data_frame(cards)
  checkmate::assert_character(found, any.missing = FALSE)
  checkmate::assert_string(from, min.chars = 1L)
  checkmate::assert_environment(call)
  source <- cli::format_inline(from)
  twice <- unique(columns[duplicated(columns)])
  known <- stage_map_status_ids(list(statuses = if (is.data.frame(statuses)) statuses))
  unknown <- setdiff(columns, known)
  outside <- !found %in% columns
  problems <- c(
    if (length(twice) > 0L) c("x" = cli::format_inline("{.arg columns} names {.val {twice}} more than once.")),
    if (length(unknown) > 0L) {
      c(
        "x" = paste0("Not known as statuses in ", source, cli::format_inline(": {.val {unknown}}.")),
        "i" = cli::format_inline("Known statuses: {.val {known}}. Add one of your own to {.arg statuses}.")
      )
    },
    if (any(outside)) {
      c(
        "x" = cli::format_inline(
          "Not in {.arg columns}: the status {.val {unique(found[outside])}} of the cards ",
          "{.val {board_map_cards(cards, outside)}}."
        )
      )
    }
  )
  if (length(problems) > 0L) {
    sm_abort(
      c("The columns of the board do not fit.", stats::setNames(cli_escape(problems), names(problems))),
      class = "stagemap_error_data",
      call = call
    )
  }
  columns
}

# The word at the head of each column: the one `statuses` gives, else the engine's default word from its contract, else
# the id (a status of your own with no word).
board_map_words <- function(columns, statuses) {
  checkmate::assert_character(columns, any.missing = FALSE)
  built_in <- sm_spec()$fields$options$fields$status_labels$fields
  given <- if (is.data.frame(statuses)) {
    labels <- statuses[["label"]]
    if (!is.null(labels)) stats::setNames(as_text(labels), as_text(statuses[["id"]]))
  } else {
    statuses
  }
  vapply(
    columns,
    function(id) {
      word <- if (id %in% names(given)) given[[id]] else NA_character_
      if (!is.na(word)) word else built_in[[id]]$default %||% id
    },
    character(1),
    USE.NAMES = FALSE
  )
}
