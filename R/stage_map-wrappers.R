# The maps with a function of their own: level_map() and date_map() choose a layout of stage_map(), and board_map()
# makes the stages of a grid from the cards' statuses. Each ends in a call of stage_map(), so each gives the same
# widget.

# Refuses what the `...` of a wrapper cannot pass to stage_map(): a value with no name, a name stage_map() does not
# take, a name given twice, and a name the wrapper sets itself. `dots` is the list of what landed in `...`; `set` names
# the arguments of stage_map() the wrapper sets; `call` is the wrapper.
check_map_dots <- function(dots, set, call) {
  checkmate::assert_list(dots)
  checkmate::assert_character(set, any.missing = FALSE)
  checkmate::assert_environment(call)
  given <- names(dots) %||% rep("", length(dots))
  own <- names(formals(rlang::frame_fn(call)))
  valid <- cli::cli_vec(setdiff(names(formals(stage_map)), c(own, set)), list("vec-trunc" = 100L))
  taken <- intersect(given, set)
  unnamed <- sum(!nzchar(given))
  unknown <- setdiff(given[nzchar(given)], c(valid, set))
  twice <- unique(given[nzchar(given) & duplicated(given)])
  problems <- c(
    if (length(taken) > 0L) {
      c("x" = cli::format_inline("{.arg {taken}} cannot be given: this function sets it itself."))
    },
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
#' flows into the card `target`. It takes the same tables and returns the same widget, so every `add_*()` function and
#' every Shiny verb works on it. [stage_map_code()] writes the map back as `stage_map(layout = "levels", ...)`, which
#' builds the same map.
#'
#' @inheritParams stage_map
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title` or `variant`. `layout` is set by this
#'   function. A value with no name, a name [stage_map()] does not take, a name given twice and `layout` are errors of
#'   class `stagemap_error_dots`.
#' @param target The id of the card the levels flow into, as text or a whole number. It must be a card of the map. It
#'   has no default and must be named.
#' @returns The widget [stage_map()] returns. A call without `target` is an error of class `stagemap_error_data`.
#' @family stage map
#' @examples
#' cards <- data.frame(
#'   id = c("unit", "system", "release"),
#'   label = c("Unit checks", "System checks", "Release"),
#'   stage = c("build", "check", "ship"),
#'   lane = c("code", "code", "code")
#' )
#' map <- level_map(cards, target = "release") |>
#'   add_links(data.frame(from = c("unit", "system"), to = "release"))
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
level_map <- function(cards, stages = NULL, lanes = NULL, ..., target) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  check_map_dots(list(...), "layout", call)
  if (missing(target) || is.null(target)) {
    sm_abort(
      c("{.arg target} is needed.", "i" = "Name the card the levels flow into, such as {.code target = \"release\"}."),
      class = "stagemap_error_data",
      call = call
    )
  }
  assert_id_values(target, "target", len = 1L)
  # An error of stage_map() names level_map(), which the user called.
  with_caller_call(stage_map(cards, stages, lanes, ..., layout = "levels", target = target), call)
}

#' Draw cards by day in a table of lanes
#'
#' `r lifecycle::badge("experimental")` `date_map()` is [stage_map()] with the dates layout: a table of lanes by
#' stages, one stage for each day, with no links drawn. It takes the same tables and returns the same widget, so every
#' `add_*()` function and every Shiny verb works on it. [stage_map_code()] writes the map back as
#' `stage_map(layout = "dates", ...)`, which builds the same map.
#'
#' @inheritParams stage_map
#' @param stages A data frame with one row per stage (a day), with the columns of "Columns" in [stage_map()] and a
#'   `date` column, which is needed here: `Date` values, or text like `"2026-03-02"`. A `Date` column is kept in the
#'   widget as that text. A factor is refused. It has no default.
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title`. `layout` and `target` cannot be
#'   given: this function sets the layout, and the dates layout has no target. A value with no name, a name
#'   [stage_map()] does not take and a name given twice are errors too, all of class `stagemap_error_dots`.
#' @returns The widget [stage_map()] returns. A call without `stages`, `stages` without a `date` column (or with one
#'   that holds only `NA`) and a `date` column that is neither `Date` nor text are errors of class
#'   `stagemap_error_data`.
#' @family stage map
#' @examples
#' map <- date_map(
#'   cards = data.frame(
#'     id = c("plan", "run"),
#'     label = c("Plan", "Run"),
#'     stage = c("mon", "tue"),
#'     lane = "study"
#'   ),
#'   stages = data.frame(
#'     id = c("mon", "tue"),
#'     label = c("Monday", "Tuesday"),
#'     date = as.Date(c("2026-03-02", "2026-03-03"))
#'   )
#' )
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
date_map <- function(cards, stages, lanes = NULL, ...) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  if (missing(stages) || is.null(stages)) {
    sm_abort(
      c("{.arg stages} is needed.", "i" = "Give one row for each day, with a {.field date} column."),
      class = "stagemap_error_data",
      call = call
    )
  }
  checkmate::assert_data_frame(stages)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  check_map_dots(list(...), c("layout", "target"), call)
  stages <- date_map_stages(stages, call)
  with_caller_call(stage_map(cards, stages, lanes, ..., layout = "dates"), call)
}

# The stages of date_map(): they need a `date` column of `Date` values or text, and `Date` values become text such as
# "2026-03-02". The converter judges the text. `call` is date_map().
date_map_stages <- function(stages, call) {
  checkmate::assert_data_frame(stages)
  checkmate::assert_environment(call)
  date <- stages[["date"]]
  # A column that holds only NA counts as left out, as stage_map() reads it.
  if (is.null(date) || (length(date) > 0L && all(is.na(date)))) {
    sm_abort(
      c("{.arg stages} needs a {.field date} column.", "i" = "Give each day as a {.cls Date} or as \"2026-03-02\"."),
      class = "stagemap_error_data",
      call = call
    )
  }
  if (inherits(date, "Date")) {
    stages$date <- format(date, "%Y-%m-%d")
  } else if (!is.character(date) && length(date) > 0L) {
    sm_abort(
      c(
        "{.field stages$date} must hold {.cls Date} values or text like \"2026-03-02\".",
        "x" = "It is {.cls {class(date)}}."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  stages
}

#' Draw cards in one column for each status
#'
#' `r lifecycle::badge("experimental")` `board_map()` draws a board: the stages of the map are the statuses, so each
#' card sits in the column of its `status`. It returns the widget [stage_map()] returns, so every `add_*()` function
#' and every Shiny verb works on it. The columns are made once, from the cards as given: a status that changes later,
#' at a step of [add_steps()], does not move the card unless the step gives its `stage` too (the status id).
#' [stage_map_code()] writes the map back as a [stage_map()] call, with the stages written out.
#'
#' Each column is headed by the word of its status: the one `statuses` gives (see "Statuses" in [stage_map()]), or else
#' the engine's own word, which for a status of your own is its id.
#'
#' @param cards A data frame with one row per card, with the columns of "Columns" in [stage_map()]. Every card needs a
#'   `status`; `stage` is not needed, and a `stage` column is replaced by the status. It has no default.
#' @param ... Named arguments of [stage_map()], passed on to it, such as `title` or `statuses`. `stages`, `layout` and
#'   `target` cannot be given: this function makes the stages and draws a grid. A value with no name, a name
#'   [stage_map()] does not take and a name given twice are errors too, all of class `stagemap_error_dots`.
#' @param lanes A data frame with one row per lane, or `NULL` to take the lanes from the `lane` column of `cards`, as
#'   in [stage_map()]. It must be named.
#' @param columns The status ids to draw as columns, in order, as text that is not blank or whole numbers, each once. It
#'   may name a status that no card has, which is then an empty column; every card's status must be in it. `NULL`, the
#'   default, draws the statuses the cards have, in the order of `statuses`, then of the engine's own five.
#' @returns The widget [stage_map()] returns. A card with no status, a card whose status is not in `columns` and a
#'   column that is not a status of the map are errors of class `stagemap_error_data` that name them.
#' @family stage map
#' @examples
#' cards <- data.frame(
#'   id = c("draft", "review", "publish"),
#'   label = c("Draft", "Review", "Publish"),
#'   lane = "docs",
#'   status = c("done", "running", "waiting")
#' )
#' map <- board_map(cards, columns = c("waiting", "running", "done", "failed")) |>
#'   add_links(data.frame(from = c("draft", "review"), to = c("review", "publish")))
#' stage_map_tables(map)$stages
#' @examplesIf interactive()
#' map
#' @export
board_map <- function(cards, ..., lanes = NULL, columns = NULL) {
  call <- rlang::current_env()
  checkmate::assert_data_frame(cards)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  assert_id_values(columns, "columns", null_ok = TRUE)
  dots <- list(...)
  check_map_dots(dots, c("stages", "layout", "target"), call)
  statuses <- normalise_statuses(dots[["statuses"]])
  found <- board_map_statuses(cards, call)
  columns <- if (is.null(columns)) {
    board_map_order(found, statuses)
  } else {
    board_map_check_columns(as_text(columns), cards, found, statuses, call)
  }
  cards$stage <- found
  stages <- data.frame(id = columns, label = board_map_words(columns, statuses))
  with_caller_call(stage_map(cards, stages, lanes, ...), call)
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
    sm_abort(
      c("Every card of a board needs a {.field status}.", "x" = cli_escape(none)),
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
  built_in <- names(sm_spec()$fields$options$fields$statuses$fields)
  order <- unique(c(board_map_named(statuses), built_in, found))
  order[order %in% found]
}

# `columns` as board_map() was given them, checked: each once, each a status of the map, and holding the status of every
# card. `call` is board_map().
board_map_check_columns <- function(columns, cards, found, statuses, call) {
  checkmate::assert_character(columns, any.missing = FALSE)
  checkmate::assert_data_frame(cards)
  checkmate::assert_character(found, any.missing = FALSE)
  checkmate::assert_environment(call)
  twice <- unique(columns[duplicated(columns)])
  known <- stage_map_status_ids(list(statuses = if (is.data.frame(statuses)) statuses))
  unknown <- setdiff(columns, known)
  outside <- !found %in% columns
  problems <- c(
    if (length(twice) > 0L) c("x" = cli::format_inline("{.arg columns} names {.val {twice}} more than once.")),
    if (length(unknown) > 0L) {
      c(
        "x" = cli::format_inline("{.arg columns} names statuses that are not known: {.val {unknown}}."),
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
  built_in <- sm_spec()$fields$options$fields$statuses$fields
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
