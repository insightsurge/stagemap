# Items: the things that pass from card to card along the links, and their stays at cards. add_items() adds them to
# any map; the relay layout draws them, the others show them in words. The checks that join items and stays to the
# rest of the map run with the map's other joins (stage_map_check_data()), so the order of the calls does not matter.

#' Add items that pass from card to card
#'
#' `r lifecycle::badge("experimental")` An item is a thing that moves from card to card, such as a parcel, a library
#' book or a garment at a laundry; a link of [add_links()] says which item travels along it in its `item` column. A stay
#' is one spell of an item at a card. Without `stays`, an item's stays are worked out from its links, in their order
#' (or by their `moment`), and the `effect` of their kind (see [add_links()]). An item with any row in `stays` takes its
#' whole history from there instead: a card that lists its items lists it on the cards its stays name, with or without
#' links, and on no other card, while its links still draw their lines.
#'
#' It works on any map. The [relay_map()] draws the items: each pair of cards that items pass between has one line, and
#' with `map_options(item_rows = TRUE)` the cards list the items that stay at them. The other layouts show the items in
#' the details of a card or a link, and in the pick of `input$<id>_pick`.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `items`: `id*` (the id that links and stays name), `label` (the item's name on screen; left out, it is the id),
#'   `group` (a group of items, such as `"Wooden"`; `map_options(item_bands = TRUE)` draws each group as a band),
#'   `status` (a status id, see the "Statuses" section of [stage_map()]: the icon at the start of the item's row),
#'   `text` (shown in the item's details, Markdown as a card's `text`). The order of the rows is the order of the rows
#'   on a card.
#' * `stays`: `item*` (an `items` id), `card*` (a card id), `moment` (the moment the stay starts at; left out, before
#'   any moment), `until_moment` (the moment it ends at; left out, it is still open), `start` and `end` (text, a number
#'   or a date, shown as given; a `Date` or a date-time is shown as ISO text, such as `"2026-03-02"` or
#'   `"2026-03-02T09:30:00"`), `note` (the same, shown at the right of the item's row on the card),
#'   `status` (the item's status at this card; left out, the item's own), `tone` (the colour of the note, one of the
#'   tones of [stage_map()]). On a map with no moments, `moment` and `until_moment` take stage ids.
#'
#' The `moment` and `until_moment` of `stays` are checked against the map's moments when the map has moments, whichever
#' of [add_items()] and [add_moments()] comes first. On a map with no moments R checks only that a stay does not end
#' before it starts: a stage id that is not a stage of the map is not caught in R.
#'
#' In a column the map may leave out, a blank cell (`""` or only spaces) counts as left out, as `NA` does. A column the
#' engine has no field for stays in the data the widget keeps in R and is not sent to the engine.
#'
#' @inheritParams add_links
#' @param items A data frame with one row per item. See "Columns". `NULL`, or a data frame with no rows (such as
#'   `data.frame()`), adds no items.
#' @param stays A data frame with one row per stay, or `NULL` (or no rows) to work every stay out from the links. Added
#'   only with `items`: `stays` without items is an error of class `stagemap_error_layer`. See "Columns".
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"items"` or `"stays"`), each
#'   item a character vector whose names are the map's columns and whose values are yours, such as `list(stays = c(item
#'   = "parcel"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the tables and the
#'   map's column names are checked all the same. No column of these tables is taken from a common name, as
#'   [stage_map()] takes some: none of their required columns has one. `NULL`, the default, renames nothing.
#' @returns The widget, with the items added. A widget that has items already is an error of class
#'   `stagemap_error_layer`. These are errors of class `stagemap_error_data` that name the ids or rows: an id given
#'   twice in `items`; an `item` of a link or of `stays` that is not in `items`; a `card` of `stays` that is not a card
#'   of the map; a `status` that is not a status of the map; a `moment` or `until_moment` of `stays` that is not a
#'   moment of the map, once the map has moments; and a stay that ends before it
#'   starts. A link's `item` is checked when the items arrive, in either order; a map without items takes a link's
#'   `item` as the item's name. An item that is on no link and in no stay, once the map has links of [add_links()] (the
#'   arrows of the cards' `after` column carry no items), is named in a message of class
#'   `stagemap_message_lone_item`. With `map_options(item_bands = TRUE)`, items with no `group` are a warning
#'   of class `stagemap_warning_no_groups`.
#' @family stage map
#' @examples
#' # A library: two books lent, returned and shelved, one of them sent to be mended first
#' map <- relay_map(
#'   cards = data.frame(
#'     id = c("desk", "reader", "mend", "shelf"),
#'     label = c("Lending desk", "On loan", "Bindery", "Shelf"),
#'     stage = c("lend", "out", "back", "back")
#'   ),
#'   stages = data.frame(id = c("lend", "out", "back"), label = c("Lent", "Out", "Back")),
#'   options = map_options(item_rows = TRUE)
#' ) |>
#'   add_links(data.frame(
#'     item = c("atlas", "atlas", "atlas", "novel", "novel"),
#'     from = c("desk", "reader", "mend", "desk", "reader"),
#'     to = c("reader", "mend", "shelf", "reader", "shelf")
#'   )) |>
#'   add_items(
#'     data.frame(id = c("atlas", "novel"), label = c("Old atlas", "Crime novel")),
#'     stays = data.frame(
#'       item = "atlas",
#'       card = c("desk", "reader", "mend"),
#'       moment = c("lend", "out", "back"),
#'       until_moment = c("out", "back", NA),
#'       note = c(NA, NA, "spine loose"),
#'       tone = c(NA, NA, "warn")
#'     )
#'   )
#' class(map)
#' sm_tables(map)$stays
#' @examplesIf interactive()
#' map
#' @export
add_items <- function(map, items, ..., stays = NULL, column_names = NULL) {
  checkmate::assert_data_frame(items, null.ok = TRUE)
  checkmate::assert_data_frame(stays, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  renamed <- layer_rename(list(items = items, stays = stays), column_names, call)
  items <- none_if_empty(renamed$items)
  stays <- none_if_empty(renamed$stays)
  if (is.null(items) && !is.null(stays)) {
    sm_abort(
      c(
        "{.arg stays} needs {.arg items} in the same call.",
        "i" = "A map takes its items once, with their stays: give both in one call of {.fn add_items}."
      ),
      class = "stagemap_error_layer",
      call = call
    )
  }
  added <- sm_add_data(map, list(items = items, stays = stays), call = call)
  data <- sm_widget_data(added)
  # After the data's own checks, so a wrong type, a missing column or "already has items" comes first.
  stage_map_check_data(data, call)
  stage_map_check_item_statuses(data, call)
  if (!is.null(items)) {
    items_warn_no_groups(data, call)
    items_inform_lone(data)
  }
  added
}

# Refuses a `status` of `items` or `stays` that is not a status of the map, with the ids and the fix. `data` is the
# map's R data, already accepted by the converter. Caller: add_items(), as the statuses come with stage_map() and so
# are there before any item.
stage_map_check_item_statuses <- function(data, call) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_environment(call)
  problems <- c(
    if (is.data.frame(data$items)) stage_map_status_problems(data$items[["status"]], "items$status", data),
    if (is.data.frame(data$stays)) stage_map_status_problems(data$stays[["status"]], "stays$status", data)
  )
  if (length(problems) > 0L) {
    sm_abort(
      c("The statuses do not match the items.", problems),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# The problems with the stays' moments, as cli message lines; NULL when there are none: a `moment` or `until_moment`
# that is not a moment of the map, and a row whose `until_moment` comes before its `moment`. On a map with no moments
# the stays name stages, but a later add_moments() may give the moments they name, so then only the order is checked,
# of rows whose two ids are both stages; add_moments() checks the rest. Caller: stage_map_join_problems(), with the
# map's R data.
stage_map_stay_problems <- function(data) {
  checkmate::assert_list(data, names = "named")
  stays <- data$stays
  if (!is.data.frame(stays)) {
    return(NULL)
  }
  moments <- is.data.frame(data$moments)
  known <- as_text(if (moments) data$moments$id else data$stages$id)
  row <- if (moments) "moment" else "stage"
  lines <- if (moments) {
    lapply(intersect(c("moment", "until_moment"), names(stays)), function(column) {
      bad <- setdiff(column_ids(stays[[column]], split = FALSE), known)
      if (length(bad) > 0L) {
        check_lines(
          paste0(
            format_field(paste0("stays$", column)),
            cli::format_inline(" has ids that {.field moments$id} lacks: {.val {bad}}.")
          ),
          paste0("Use an id from ", format_field("moments$id"), ", or add that moment to `moments` of `add_moments()`.")
        )
      }
    })
  }
  if ("until_moment" %in% names(stays)) {
    given <- if ("moment" %in% names(stays)) as_text(stays$moment) else rep(NA_character_, nrow(stays))
    # A stay left without a moment starts before the first one.
    from <- ifelse(is.na(given) | is_blank_text(given), 0L, match(given, known))
    until <- match(as_text(stays$until_moment), known)
    early <- which(!is.na(until) & !is.na(from) & until < from)
    if (length(early) > 0L) {
      lines <- c(
        lines,
        list(check_lines(
          paste0(
            format_field("stays$until_moment"),
            cli::format_inline(" comes before {.field stays$moment} in {cli::qty(length(early))}row{?s} {early}.")
          ),
          paste0("A stay ends at or after the ", row, " it starts at.")
        ))
      )
    }
  }
  unlist(lines)
}

# Warns when the map draws item bands but no item has a `group`, so there is no band to draw. `data` is the map's R
# data. Caller: add_items().
items_warn_no_groups <- function(data, call) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_environment(call)
  if (!isTRUE(as.list(data$options)[["item_bands"]])) {
    return(invisible(NULL))
  }
  groups <- column_ids(data$items[["group"]], split = FALSE)
  if (length(groups) > 0L) {
    return(invisible(NULL))
  }
  sm_warn(
    c(
      "{.code map_options(item_bands = TRUE)} draws no band: no item has a {.field group}.",
      "i" = "Give {.arg items} a {.field group} column, or leave {.arg item_bands} out."
    ),
    class = "stagemap_warning_no_groups",
    call = call
  )
}

# Says, in one message of class `stagemap_message_lone_item`, which items are on no link and in no stay, once the map
# has both items and links of add_links() (whichever of the two calls comes second). The arrows of the `after` column do
# not count: no item travels along them. `data` is the map's R data.
items_inform_lone <- function(data) {
  checkmate::assert_list(data, names = "named")
  if (!is.data.frame(data$items) || !is.data.frame(data$links)) {
    return(invisible(NULL))
  }
  used <- c(column_ids(data$links[["item"]], split = FALSE), column_ids(data$stays[["item"]], split = FALSE))
  lone <- setdiff(column_ids(data$items$id, split = FALSE), used)
  if (length(lone) > 0L) {
    sm_inform(
      c(
        "{cli::qty(length(lone))}{?This item is/These items are} on no link and in no stay: {.val {lone}}.",
        "i" = paste(
          "{cli::qty(length(lone))}Name {?it/them} in a link's {.field item},",
          "or give {?it/them} a row in {.arg stays}."
        )
      ),
      class = "stagemap_message_lone_item",
      lone = lone
    )
  }
  invisible(NULL)
}
