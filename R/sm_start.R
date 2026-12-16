# What the state verbs do to a stage_map() widget before it is drawn: they set the start options the engine reads at
# the first draw (selected, focus, folded, moment, variant), or the cards' own columns (hidden, disabled, reason), and
# return the widget drawn again. Callers: the verbs in stage_map-shiny.R; sm_code() writes them back.

# The ids of `table` in a widget's R data `data`, as the verbs check them: a link's as the engine names it, a status's
# own or built in, else the table's `id` column as text. `character(0)` for a table the map has not got.
widget_ids <- function(data, table) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_choice(table, c("cards", "stages", "lanes", "links", "kinds", "statuses", "moments", "variants"))
  switch(
    table,
    links = map_link_ids(map_drawn(data)),
    statuses = stage_map_status_ids(data),
    if (is.data.frame(data[[table]])) as_text(data[[table]]$id) else character()
  )
}

# Stops with `stagemap_error_id` when `values` holds an id of `table` that the widget's data `data` has not got. `what`
# and `whats` name one and more of them; `arg` is the argument; `call` is the verb.
widget_check_ids <- function(data, table, values, what, arg, call, whats = paste0(what, "s"), empty = NULL) {
  checkmate::assert_character(values, any.missing = FALSE)
  checkmate::assert_string(empty, null.ok = TRUE)
  if (length(values) == 0L) {
    return(invisible(NULL))
  }
  known <- widget_ids(data, table)
  empty <- empty %||% cli::format_inline("The map has no {whats}.")
  check_known_ids(values, known, what, arg, empty, call, whats = whats)
}

# The options the verbs set for the first draw, in the order the widget keeps them: after every other option, so a
# map whose verbs ran in another order, or whose code sm_code() wrote, holds the same data.
widget_start_options <- c("variant", "moment", "folded", "focus", "selected", "highlight")

# The widget `map` drawn again with its option `name` set to `value`; NULL takes the option away. `call` is the verb.
# A start option goes in the order of widget_start_options.
widget_set_option <- function(map, name, value, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_environment(call)
  data <- sm_widget_data(map)
  options <- as.list(data$options)
  options[name] <- list(value)
  options <- drop_nulls(options)
  start <- intersect(widget_start_options, names(options))
  data$options <- c(options[setdiff(names(options), start)], options[start])
  sm_rebuild(map, data, call = call)
}

# sm_select() on a widget: checks the select record `record` (NULL lets go) against the map and sets it as the pick at
# the first draw.
widget_select <- function(map, record, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(record, null.ok = TRUE)
  data <- sm_widget_data(map)
  flat <- function(x) as_text(unlist(x))
  # A record's `id` names what its kind picks: a card, a link or a stage.
  id_table <- switch(record$kind %||% "card", link = "links", stage = "stages", item = NA, "cards")
  ids <- flat(record[["id"]])
  widget_check_ids(data, "cards", c(flat(record$ids), if (identical(id_table, "cards")) ids), "card", "ids", call)
  widget_check_ids(
    data,
    "stages",
    c(flat(record$stage), if (identical(id_table, "stages")) ids),
    "stage",
    "stage",
    call
  )
  widget_check_ids(data, "links", c(flat(record$links), if (identical(id_table, "links")) ids), "link", "link", call)
  widget_set_option(map, "selected", record, call)
}

# sm_focus() on a widget: checks the kinds and statuses of the focus `focus` (NULL lets go) and sets it for the first
# draw.
widget_focus <- function(map, focus, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(focus, null.ok = TRUE)
  data <- sm_widget_data(map)
  # Values need a column to look in, as on the page: without one, a warning and no change.
  column <- focus$column %||% as.list(data$options)$focus_column
  if (length(focus$values) > 0L && length(column) == 0L) {
    cli::cli_warn(
      c(
        "{.arg values} needs a column to look in: the focus is not changed.",
        "i" = "Give {.arg column}, or {.arg focus_column} to {.fn stage_map}."
      ),
      class = "stagemap_warning_focus",
      call = call
    )
    return(map)
  }
  widget_check_ids(data, "kinds", as_text(unlist(focus$kinds)), "kind", "kinds", call)
  widget_check_ids(data, "statuses", as_text(unlist(focus$statuses)), "status", "statuses", call, whats = "statuses")
  widget_set_option(map, "focus", focus, call)
}

# The stages and lanes a widget's data `data` folds now: its `folded` option when it has one, else the rows whose own
# `folded` is TRUE. A list of `stages` and `lanes`, ids as text in table order.
widget_folded <- function(data) {
  checkmate::assert_list(data, names = "named")
  option <- as.list(data$options)$folded
  rows <- function(table) {
    rows <- data[[table]]
    if (!is.data.frame(rows) || is.null(rows$folded)) {
      return(character())
    }
    as_text(rows$id[!is.na(rows$folded) & as.logical(rows$folded)])
  }
  if (!is.null(option)) {
    return(list(stages = as_text(unlist(option$stages)), lanes = as_text(unlist(option$lanes))))
  }
  list(stages = rows("stages"), lanes = rows("lanes"))
}

# sm_fold() and sm_unfold() on a widget: `stages` and `lanes` are TRUE or ids (see sm_fold_ids()); folding adds them to
# what the map folds now, unfolding takes them away. The whole set goes in the `folded` option, an empty one included,
# so a row's own `folded` does not come back.
widget_fold <- function(map, fold, stages, lanes, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_flag(fold)
  checkmate::assert_environment(call)
  # Nothing named folds or unfolds nothing, as on the page.
  if (!isTRUE(stages) && !isTRUE(lanes) && length(stages) + length(lanes) == 0L) {
    return(map)
  }
  data <- sm_widget_data(map)
  now <- widget_folded(data)
  change <- function(kind, table, ids) {
    all <- widget_ids(data, table)
    ids <- if (isTRUE(ids)) all else ids
    widget_check_ids(data, table, ids, kind, table, call)
    kept <- if (fold) union(now[[table]], ids) else setdiff(now[[table]], ids)
    I(all[all %in% kept])
  }
  folded <- list(stages = change("stage", "stages", stages), lanes = change("lane", "lanes", lanes))
  # After the ids are checked, so a wrong one is an error in every layout.
  drawn_as <- support_drawn_as(data$options$layout %||% "grid", data$options$orientation)
  if (identical(sm_support("options", "folded", drawn_as), "ignores")) {
    warn_not_drawn(if (fold) "sm_fold()" else "sm_unfold()", drawn_as, call)
    return(map)
  }
  changed <- widget_set_option(map, "folded", folded, call)
  # A stage or lane unfolded can bring a card back between a zone's cards.
  stage_map_check_data(sm_widget_data(changed), call)
  changed
}

# sm_show(), sm_hide(), sm_enable() and sm_disable() on a widget: sets the cards' `hidden` or `disabled` column (and
# `reason`, one for all or one for each id) for the cards in `ids`. A column the cards lack is added, empty for the
# others.
widget_cards <- function(map, ids, column, value, reason, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_character(ids, any.missing = FALSE)
  checkmate::assert_choice(column, c("hidden", "disabled"))
  checkmate::assert_flag(value)
  checkmate::assert_character(reason, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_environment(call)
  data <- sm_widget_data(map)
  widget_check_ids(data, "cards", ids, "card", "ids", call)
  if (length(ids) == 0L) {
    return(map)
  }
  cards <- data$cards
  rows <- match(ids, as_text(cards$id))
  # A card hidden or disabled is let go of, as on the page.
  if (value) {
    data$options <- widget_let_go(as.list(data$options), ids)
  }
  if (is.null(cards[[column]])) {
    cards[[column]] <- NA
  }
  cards[[column]][rows] <- value
  if (!is.null(reason)) {
    if (is.null(cards$reason)) {
      cards$reason <- NA_character_
    }
    # A factor keeps only its levels: the reason column becomes text first.
    cards$reason <- as.character(cards$reason)
    cards$reason[rows] <- reason
  }
  data$cards <- cards
  # A card shown again can stand between a zone's cards.
  stage_map_check_data(data, call)
  sm_rebuild(map, data, call = call)
}

# sm_moment() on a widget: the moment `id` (NULL is the start) shown at the first draw. It is an id of the map's
# moments, or of a stage when the map has none, as the engine reads it.
widget_moment <- function(map, id, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_string(id, null.ok = TRUE)
  data <- sm_widget_data(map)
  if (is.data.frame(data$moments)) {
    widget_check_ids(data, "moments", id %||% character(), "moment", "id", call)
  } else {
    widget_check_ids(data, "stages", id %||% character(), "stage", "id", call)
  }
  widget_set_option(map, "moment", id, call)
}

# sm_variant() on a widget: the variant `id` shown at the first draw. The map needs its variants first.
widget_variant <- function(map, id, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_string(id)
  data <- sm_widget_data(map)
  empty <- cli::format_inline("The map has no variants: add them with {.fn add_variants} before {.fn sm_variant}.")
  widget_check_ids(data, "variants", id, "variant", "id", call, empty = empty)
  widget_set_option(map, "variant", id, call)
}

# `options` with the cards `ids` taken out of the pick of the first draw: a card pick without them, or no pick when no
# card is left (a stage beside it stays as a stage pick).
widget_let_go <- function(options, ids) {
  checkmate::assert_list(options)
  checkmate::assert_character(ids, any.missing = FALSE)
  selected <- options$selected
  if (is.null(selected) || !identical(selected$kind, "card")) {
    return(options)
  }
  kept <- setdiff(as_text(unlist(selected$ids)), ids)
  start <- intersect(widget_start_options, names(options))
  options$selected <- if (length(kept) > 0L) {
    lead <- selected[["id"]]
    lead <- if (!is.null(lead) && !as_text(unlist(lead)) %in% ids) lead
    drop_nulls(list(kind = "card", id = lead, ids = I(kept), stage = selected$stage))
  } else if (!is.null(selected$stage)) {
    list(kind = "stage", stage = selected$stage)
  }
  options <- drop_nulls(options)
  c(options[setdiff(names(options), start)], options[intersect(widget_start_options, names(options))])
}
