#' Trace links from start cards
#'
#' Walks links breadth first from one or more start cards. Rows are ordered by `distance`, then the order of `cards` in
#' the map. When several links reach a card at the same distance, the first in `links` order wins (the rows of
#' [add_links()], then the arrows of the cards' `after` column). It reads the map's data, not the picture: every card
#' and link of a variant counts (see `variant`), in every layout, and hidden cards and the changes of [add_moments()]
#' are ignored. `variant` keeps the cards and links of one variant.
#'
#' With `direction = "both"`, the downstream and upstream walks run apart from the start cards and are joined, so a
#' trace never follows one link downstream and the next upstream. A card reached by both walks (in a loop, or between
#' two start cards) appears once with `direction = "both"`, the shorter `distance`, and the `through` and `kind` of
#' that walk; on a tie, the downstream walk wins. Because such a card is one row, `through` does not say which way its
#' link runs (look in `links`), and `distance` is not always the `distance` of the `through` card plus 1: the
#' `through` column forms a path only within one walk, and the row of a `"both"` card may come from the other walk.
#'
#' @param map A [stage_map()] widget.
#' @param ids Card ids to start from, as text (a factor counts as text) or whole numbers (never `NA`, never blank).
#'   `NULL` or a length-zero vector returns no rows.
#' @param ... Must stay empty. It makes every argument after it a named argument, and a typo in an argument's name an
#'   error that names it.
#' @param direction Which way to follow links: `"downstream"` (the default, from `from` to `to`), `"upstream"` (from
#'   `to` to `from`), or `"both"`.
#' @param kinds Link kind ids to follow, as text (a factor counts as text) or whole numbers (never `NA`, never blank).
#'   `NULL`, the default, follows every link, including links without a kind. `character(0)` follows no links.
#' @param max_distance Maximum number of links to follow: a whole number from `0`, or `Inf` (the default, no limit). `0`
#'   returns only the start cards.
#' @param statuses Status ids, given like `kinds`: the rows to keep, besides the start cards. The walk still goes
#'   through cards of every status, so `distance` and `through` are the same with or without it. `NULL`, the default,
#'   keeps every card reached; a card with no status is kept only then.
#' @param variant The id of one variant (see [add_variants()]), as text or a whole number: only its cards and links
#'   count. A card or a link belongs to a variant when its `variants` column lists it, or is empty. `NULL`, the
#'   default, is the variant the reader sees first: the one [sm_variant()] set, else its first variant; on a map with no
#'   variants every card and link counts, and a `variant` there stops with `stagemap_error_id`.
#' @returns A plain data frame with row names `1` to `n` and columns:
#'   * `id`, `label`, `stage`, `lane` (character): the card's id, label, stage id and lane id (`NA` on a relay map,
#'     which has no lanes).
#'   * `direction` (character): `"start"` for a start card, `"downstream"`, `"upstream"`, or `"both"` when both walks
#'     reach the card. Never `NA`.
#'   * `distance` (integer): number of links from a start card (`0L` for start cards).
#'   * `through` (character): id of the card this card was reached from, nearer the start (`NA` for start cards). In an
#'     upstream row the link itself runs from `id` to `through`; in a `"both"` row it may run either way.
#'   * `kind` (character): kind id of the link that reached this card (`NA` for start cards and unlabelled links).
#'
#'   With empty `ids`, the data frame has zero rows and the same column types. A wrong `map` stops with
#'   `stagemap_error_widget`; an id, kind, status or variant not in the map, or a start card not in `variant`, stops
#'   with `stagemap_error_id`.
#' @family trace
#' @examples
#' # Milk from the farm to the shop
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("farm", "dairy", "shop"),
#'     label = c("Farm", "Dairy", "Shop"),
#'     stage = c("collect", "bottle", "sell"),
#'     lane = "milk"
#'   )
#' ) |>
#'   add_links(
#'     data.frame(
#'       from = c("farm", "dairy"),
#'       to = c("dairy", "shop"),
#'       kind = c("sends", "sells")
#'     ),
#'     kinds = data.frame(
#'       id = c("sends", "sells"),
#'       label = c("Sends milk to", "Sells through")
#'     )
#'   )
#' sm_trace(map, "farm")
#' # Where the shop's milk comes from
#' sm_trace(map, "shop", direction = "upstream")
#' @export
sm_trace <- function(
  map,
  ids,
  ...,
  direction = c("downstream", "upstream", "both"),
  kinds = NULL,
  max_distance = Inf,
  statuses = NULL,
  variant = NULL
) {
  call <- rlang::current_env()
  assert_trace_map(map, call = call)
  if (missing(ids)) {
    sm_abort(
      "{.arg ids} is missing; supply card ids, or {.code NULL} for none.",
      class = "stagemap_error_arg",
      call = call
    )
  }
  ids <- factor_text(ids)
  kinds <- factor_text(kinds)
  assert_id_values(ids, "ids", null_ok = TRUE, call = call)
  if (identical(direction, c("downstream", "upstream", "both"))) {
    direction <- "downstream"
  }
  checkmate::assert_choice(direction, c("downstream", "upstream", "both"))
  assert_id_values(kinds, "kinds", null_ok = TRUE, call = call)
  checkmate::assert_number(max_distance, lower = 0, finite = FALSE)
  statuses <- factor_text(statuses)
  assert_id_values(statuses, "statuses", null_ok = TRUE, call = call)
  check_dots(..., call = call)
  if (is.finite(max_distance) && max_distance != floor(max_distance)) {
    sm_abort(
      "{.arg max_distance} must be a whole number or {.code Inf}, not {.val {max_distance}}.",
      class = "stagemap_error_arg",
      call = call
    )
  }

  whole <- map_read_data(map)
  start_text <- if (is.null(ids)) character() else unique(as_text(ids))
  check_known_ids(start_text, as_text(whole$cards$id), "card id", "ids", "The map has no cards.", call)
  kinds <- trace_check_kinds(kinds, whole, call)
  if (!is.null(statuses)) {
    statuses <- as_text(statuses)
    check_known_ids(
      statuses,
      stage_map_status_ids(whole),
      "status",
      "statuses",
      "The map has no statuses.",
      call,
      whats = "statuses"
    )
  }
  data <- trace_in_variant(whole, variant, call)
  cards <- data$cards
  card_ids <- as_text(cards$id)
  trace_check_in_variant(start_text, card_ids, "ids", attr(data, "variant"), call)

  n_cards <- nrow(cards)
  start_idx <- match(start_text, card_ids)
  walk <- trace_links(data, kinds)
  from_idx <- walk$from
  to_idx <- walk$to
  link_kinds <- walk$kind

  run_down <- direction %in% c("downstream", "both")
  run_up <- direction %in% c("upstream", "both")
  d_walk <- if (run_down) trace_walk(start_idx, from_idx, to_idx, link_kinds, n_cards, max_distance, down = TRUE)
  u_walk <- if (run_up) trace_walk(start_idx, from_idx, to_idx, link_kinds, n_cards, max_distance, down = FALSE)

  in_down <- if (run_down) !is.na(d_walk$distance) else rep(FALSE, n_cards)
  in_up <- if (run_up) !is.na(u_walk$distance) else rep(FALSE, n_cards)
  reached <- in_down | in_up

  dir_out <- rep(NA_character_, n_cards)
  dir_out[in_down] <- "downstream"
  dir_out[in_up] <- "upstream"
  dir_out[in_down & in_up] <- "both"
  dir_out[start_idx] <- "start"

  use_down <- if (!run_up) {
    in_down
  } else if (!run_down) {
    rep(FALSE, n_cards)
  } else {
    in_down & (!in_up | d_walk$distance <= u_walk$distance)
  }

  dist_out <- rep(NA_integer_, n_cards)
  through_idx <- rep(NA_integer_, n_cards)
  kind_out <- rep(NA_character_, n_cards)
  if (run_down) {
    dist_out[use_down] <- d_walk$distance[use_down]
    through_idx[use_down] <- d_walk$through[use_down]
    kind_out[use_down] <- d_walk$kind[use_down]
  }
  if (run_up) {
    use_up <- in_up & !use_down
    dist_out[use_up] <- u_walk$distance[use_up]
    through_idx[use_up] <- u_walk$through[use_up]
    kind_out[use_up] <- u_walk$kind[use_up]
  }

  through_out <- rep(NA_character_, n_cards)
  has_through <- !is.na(through_idx)
  through_out[has_through] <- card_ids[through_idx[has_through]]

  rows <- which(reached)
  if (!is.null(statuses)) {
    status <- if (is.null(cards[["status"]])) rep(NA_character_, n_cards) else text_or_na(cards[["status"]])
    rows <- rows[rows %in% start_idx | status[rows] %in% statuses]
  }
  rows <- rows[order(dist_out[rows], rows)]
  out <- trace_cards_df(cards, rows)
  out$direction <- dir_out[rows]
  out$distance <- dist_out[rows]
  out$through <- through_out[rows]
  out$kind <- kind_out[rows]
  rownames(out) <- NULL
  out
}

#' Find cards without links
#'
#' Lists the cards that no link joins, in the order of `cards` in the map. With no `linked_to`, a card is listed when
#' no link of `kinds` starts or ends at it. With `linked_to`, a card is listed when it has no direct link, in either
#' direction, to a card of the stages `linked_to`: a step that is missing between stages. `stages` keeps only the
#' cards of those stages; with `linked_to` and no `stages`, the cards of the `linked_to` stages themselves are left
#' out. It reads the map's data, not the picture: every card and link of a variant counts (see `variant`), in every
#' layout, and hidden cards and the changes of [add_moments()] are ignored.
#'
#' @inheritParams sm_trace
#' @param stages The ids of the stages whose cards to list, as text (a factor counts as text) or whole numbers (never
#'   `NA`, never blank); a stage with no cards gives no rows. `NULL`, the default, lists cards of every stage (but
#'   those of `linked_to`).
#' @param linked_to The ids of the stages to look for links to, given like `stages`; they may be among `stages`, and
#'   then a card linked to a card of its own stage counts as linked. `NULL`, the default, looks for any link.
#' @param kinds Link kind ids to count, as text (a factor counts as text) or whole numbers (never `NA`, never blank).
#'   `NULL`, the default, counts links of any kind. `character(0)` counts no links.
#' @returns A plain data frame with row names `1` to `n` and character columns `id`, `label`, `stage` and `lane` (`NA`
#'   on a relay map). With no matches, the data frame has zero rows and the same column types. A wrong `map` stops with
#'   `stagemap_error_widget`; an unknown stage, kind or variant stops with `stagemap_error_id`.
#' @family trace
#' @examples
#' # A library: each loan should end in a return
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("loan-1", "loan-2", "ret-1", "note"),
#'     label = c("Map book lent", "Novel lent", "Map book back", "Shelf note"),
#'     stage = c("lent", "lent", "back", "back"),
#'     lane = "desk"
#'   )
#' ) |>
#'   add_links(data.frame(from = "loan-1", to = "ret-1"))
#' # Cards no link joins
#' sm_unlinked(map)
#' # Loans with no link to a return
#' sm_unlinked(map, linked_to = "back")
#' @export
sm_unlinked <- function(map, ..., stages = NULL, linked_to = NULL, kinds = NULL, variant = NULL) {
  call <- rlang::current_env()
  assert_trace_map(map, call = call)
  stages <- factor_text(stages)
  assert_id_values(stages, "stages", null_ok = TRUE, call = call)
  linked_to <- factor_text(linked_to)
  assert_id_values(linked_to, "linked_to", null_ok = TRUE, call = call)
  kinds <- factor_text(kinds)
  assert_id_values(kinds, "kinds", null_ok = TRUE, call = call)
  check_dots(..., call = call)

  whole <- map_read_data(map)
  known_stages <- if (is.data.frame(whole$stages)) as_text(whole$stages$id) else character()
  for (arg in c("stages", "linked_to")) {
    value <- get(arg)
    if (!is.null(value)) {
      check_known_ids(as_text(value), known_stages, "stage", arg, "The map has no stages.", call)
    }
  }
  kinds <- trace_check_kinds(kinds, whole, call)
  data <- trace_in_variant(whole, variant, call)
  cards <- data$cards
  card_ids <- as_text(cards$id)
  card_stages <- as_text(cards$stage)
  walk <- trace_links(data, kinds)
  from_ids <- card_ids[walk$from]
  to_ids <- card_ids[walk$to]
  linked <- if (is.null(linked_to)) {
    c(from_ids, to_ids)
  } else {
    targets <- card_ids[card_stages %in% as_text(linked_to)]
    c(from_ids[to_ids %in% targets], to_ids[from_ids %in% targets])
  }
  keep <- !card_ids %in% linked
  if (!is.null(stages)) {
    keep <- keep & card_stages %in% as_text(stages)
  } else if (!is.null(linked_to)) {
    keep <- keep & !card_stages %in% as_text(linked_to)
  }
  trace_cards_df(cards, which(keep))
}

#' Find the path from one card to another
#'
#' Follows links in their direction, from `from` to `to`, and gives the cards of the shortest path: the fewest links.
#' Where two paths are as short, each card on the way is reached by the first link, in `links` order, that reaches it
#' at its distance from `from`; that order is the rows of [add_links()], then the arrows of the cards' `after` column.
#' For the way back, swap `from` and `to`.
#' It reads the map's data, not the picture: every card and link of a variant counts (see `variant`), in every layout,
#' and hidden cards and the changes of [add_moments()] are ignored.
#'
#' @inheritParams sm_trace
#' @param from,to The ids of the first and the last card, as text (a factor counts as text) or whole numbers (never
#'   `NA`, never blank). They may be the same card.
#' @returns A plain data frame with row names `1` to `n`, one row per card of the path in order, `from` first and `to`
#'   last, with the columns of [sm_trace()]: `id`, `label`, `stage`, `lane`, `direction` (`"start"` for `from`, else
#'   `"downstream"`), `distance` (links from `from`), `through` (the card before) and `kind` (the kind of the link from
#'   it). With no path, the data frame has zero rows and the same column types. A wrong `map` stops with
#'   `stagemap_error_widget`; a card, kind or variant not in the map, or a card not in `variant`, stops with
#'   `stagemap_error_id`.
#' @family trace
#' @examples
#' # A parcel's way from the depot to a door
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("depot", "hub", "van", "door"),
#'     label = c("Depot", "Hub", "Van", "Door"),
#'     stage = c("in", "sort", "out", "out"),
#'     lane = "parcels"
#'   )
#' ) |>
#'   add_links(data.frame(
#'     from = c("depot", "hub", "van", "depot"),
#'     to = c("hub", "van", "door", "van")
#'   ))
#' sm_path(map, "depot", "door")
#' @export
sm_path <- function(map, from, to, ..., kinds = NULL, variant = NULL) {
  call <- rlang::current_env()
  assert_trace_map(map, call = call)
  for (arg in c("from", "to")) {
    if (eval(call("missing", as.name(arg)))) {
      sm_abort("{.arg {arg}} is missing; supply a card id.", class = "stagemap_error_arg", call = call)
    }
  }
  from <- factor_text(from)
  assert_id_values(from, "from", len = 1L, call = call)
  to <- factor_text(to)
  assert_id_values(to, "to", len = 1L, call = call)
  kinds <- factor_text(kinds)
  assert_id_values(kinds, "kinds", null_ok = TRUE, call = call)
  check_dots(..., call = call)

  whole <- map_read_data(map)
  ends <- c(as_text(from), as_text(to))
  check_known_ids(ends[[1]], as_text(whole$cards$id), "card id", "from", "The map has no cards.", call)
  check_known_ids(ends[[2]], as_text(whole$cards$id), "card id", "to", "The map has no cards.", call)
  kinds <- trace_check_kinds(kinds, whole, call)
  data <- trace_in_variant(whole, variant, call)
  cards <- data$cards
  card_ids <- as_text(cards$id)
  trace_check_in_variant(ends[[1]], card_ids, "from", attr(data, "variant"), call)
  trace_check_in_variant(ends[[2]], card_ids, "to", attr(data, "variant"), call)
  walk <- trace_links(data, kinds)
  start <- match(ends[[1]], card_ids)
  found <- trace_walk(start, walk$from, walk$to, walk$kind, nrow(cards), Inf, down = TRUE)
  end <- match(ends[[2]], card_ids)
  path <- if (is.na(found$distance[[end]])) integer() else end
  while (length(path) > 0L && path[[1]] != start) {
    path <- c(found$through[[path[[1]]]], path)
  }
  out <- trace_cards_df(cards, path)
  out$direction <- rep("downstream", length(path))
  out$direction[path == start] <- "start"
  out$distance <- found$distance[path]
  out$through <- card_ids[found$through[path]]
  out$kind <- found$kind[path]
  rownames(out) <- NULL
  out
}

# Refuses a missing or non-widget `map` with `stagemap_error_widget`.
assert_trace_map <- function(map, arg = "map", call = rlang::caller_env()) {
  checkmate::assert_string(arg, min.chars = 1L)
  checkmate::assert_environment(call)
  if (missing(map)) {
    sm_abort(
      "{.arg {arg}} is missing; supply a widget made by a stagemap function.",
      class = "stagemap_error_widget",
      call = call
    )
  }
  if (!inherits(map, "stagemap_widget")) {
    sm_abort(
      c("{.arg {arg}} must be a widget made by a stagemap function.", "x" = "It is {.cls {class(map)}}."),
      class = "stagemap_error_widget",
      call = call
    )
  }
  invisible(NULL)
}

# A factor argument as text, like the data columns; anything else unchanged.
factor_text <- function(x) {
  if (is.factor(x)) as.character(x) else x
}

# Runs `expr` (a checkmate assertion, or a call of a function the user did not call) and names the function the user
# called in its errors and warnings: their own call would be the helper. Each keeps its class.
with_caller_call <- function(expr, call) {
  checkmate::assert_environment(call)
  tryCatch(
    withCallingHandlers(
      expr,
      warning = function(cnd) {
        cnd$call <- rlang::frame_call(call)
        warning(cnd)
        invokeRestart("muffleWarning")
      }
    ),
    error = function(cnd) {
      cnd$call <- rlang::frame_call(call)
      stop(cnd)
    }
  )
}

# Ids as text, a blank one as NA: the map reads a blank id in an optional column as none. Callers: sm_trace() and
# map_link_ids().
text_or_na <- function(x) {
  checkmate::assert_atomic_vector(x)
  x <- as_text(x)
  x[is_blank_text(x)] <- NA_character_
  x
}

# `kinds` as text, checked against the map's link kinds; NULL stays NULL. `data` is the map's whole R data.
trace_check_kinds <- function(kinds, data, call) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_environment(call)
  if (is.null(kinds)) {
    return(NULL)
  }
  kinds <- as_text(kinds)
  check_known_ids(kinds, map_known_kinds(data), "link kind", "kinds", "The map has no link kinds.", call)
  kinds
}

# Whether each row of a table with a `variants` column (ids separated by commas) belongs to the variant `variant`: a
# row belongs when the cell lists it, or is NA or blank (a row in every variant).
in_variant <- function(rows, variant) {
  checkmate::assert_data_frame(rows)
  checkmate::assert_string(variant)
  cells <- rows[["variants"]]
  if (is.null(cells)) {
    return(rep(TRUE, nrow(rows)))
  }
  vapply(
    as_text(cells),
    function(cell) is.na(cell) || length(column_ids(cell, split = TRUE)) == 0L || variant %in% column_ids(cell, TRUE),
    logical(1),
    USE.NAMES = FALSE
  )
}

# The variant a reader of the map sees first: the map's `variant` option when it names one of its variants, else its
# first variant; NULL for a map without variants. `data` is the map's R data.
first_variant <- function(data) {
  checkmate::assert_list(data, names = "named")
  known <- if (is.data.frame(data$variants)) as_text(data$variants$id) else character()
  if (length(known) == 0L) {
    return(NULL)
  }
  option <- as_text(as.list(data$options)[["variant"]])
  if (length(option) == 1L && option %in% known) option else known[[1L]]
}

# The map's R data `data` with only the cards and links of the variant `variant`: a link stays when it belongs to the
# variant and both its cards do. NULL is the variant the reader sees first (first_variant()), and keeps everything on a
# map without variants. A variant the map does not have, or any variant on a map without variants, stops with
# `stagemap_error_id`; `arg` names the argument. The variant used is the attribute "variant" of the result (NULL for
# none). Callers: the trace and check functions.
trace_in_variant <- function(data, variant, call, arg = "variant") {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_environment(call)
  checkmate::assert_string(arg, min.chars = 1L)
  variant <- factor_text(variant)
  assert_id_values(variant, arg, len = 1L, null_ok = TRUE, call = call)
  variant <- if (is.null(variant)) first_variant(data) else as_text(variant)
  if (is.null(variant)) {
    return(data)
  }
  known <- if (is.data.frame(data$variants)) as_text(data$variants$id) else character()
  check_known_ids(variant, known, "variant", arg, "The map has no variants: see add_variants().", call)
  data$cards <- data$cards[in_variant(data$cards, variant), , drop = FALSE]
  if (is.data.frame(data$links) && nrow(data$links) > 0L) {
    ids <- as_text(data$cards$id)
    links <- data$links
    keep <- in_variant(links, variant) & as_text(links$from) %in% ids & as_text(links$to) %in% ids
    data$links <- links[keep, , drop = FALSE]
  }
  attr(data, "variant") <- variant
  data
}

# Stops with `stagemap_error_id` when a card of `ids` is not among `card_ids`, the cards of the variant `variant`
# (`arg` names the argument). Nothing to check without a variant.
trace_check_in_variant <- function(ids, card_ids, arg, variant, call) {
  checkmate::assert_character(ids, any.missing = FALSE)
  checkmate::assert_character(card_ids, any.missing = FALSE)
  checkmate::assert_string(arg)
  checkmate::assert_environment(call)
  outside <- setdiff(ids, card_ids)
  if (is.null(variant) || length(outside) == 0L) {
    return(invisible(NULL))
  }
  sm_abort(
    c(
      paste(
        "{cli::qty(length(outside))}The card{?s} {.val {outside}} in {.arg {arg}} {?is/are} not in the variant",
        "{.val {as_text(variant)}}."
      ),
      "i" = "Start from a card of the variant, or name another in {.arg variant}."
    ),
    class = "stagemap_error_id",
    call = call
  )
}

# The links of the map's R data `data` that a walk follows: those of `kinds` (NULL: all), as the indices of their two
# cards in `data$cards` and their kinds (NA for none). A list of `from`, `to` and `kind`.
trace_links <- function(data, kinds) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_character(kinds, any.missing = FALSE, null.ok = TRUE)
  links <- data$links
  if (!is.data.frame(links) || nrow(links) == 0L) {
    return(list(from = integer(), to = integer(), kind = character()))
  }
  link_kinds <- if ("kind" %in% names(links)) text_or_na(links$kind) else rep(NA_character_, nrow(links))
  keep <- if (is.null(kinds)) rep(TRUE, nrow(links)) else link_kinds %in% kinds
  card_ids <- as_text(data$cards$id)
  list(
    from = match(as_text(links$from[keep]), card_ids),
    to = match(as_text(links$to[keep]), card_ids),
    kind = link_kinds[keep]
  )
}

# Link kinds the map knows: every id in `kinds` and every non-NA `kind` in `links`.
map_known_kinds <- function(data) {
  checkmate::assert_list(data, names = "named")
  kinds <- if (is.data.frame(data$kinds)) stats::na.omit(as_text(data$kinds$id)) else character()
  used <- if (is.data.frame(data$links) && "kind" %in% names(data$links)) {
    column_ids(data$links$kind, split = FALSE)
  } else {
    character()
  }
  unique(as.character(c(kinds, used)))
}

# Stops with `stagemap_error_id` when any value in `values` is absent from `known`. `what` names one such value and
# `whats` more than one ("status" and "statuses").
check_known_ids <- function(values, known, what, arg, empty_note, call, whats = paste0(what, "s")) {
  checkmate::assert_character(values, any.missing = FALSE)
  checkmate::assert_character(known, any.missing = FALSE)
  checkmate::assert_string(what, min.chars = 1L)
  checkmate::assert_string(whats, min.chars = 1L)
  checkmate::assert_string(arg, min.chars = 1L)
  checkmate::assert_string(empty_note, min.chars = 1L)
  checkmate::assert_environment(call)
  bad <- setdiff(values, known)
  if (length(bad) == 0L) {
    return(invisible(NULL))
  }
  known_note <- if (length(known) > 0L) {
    cli_escape(cli::format_inline(
      "Known {whats}: {.val {cli::cli_vec(known, list('vec-trunc' = 20L))}}."
    ))
  } else {
    empty_note
  }
  sm_abort(
    c(
      "Unknown {if (length(bad) == 1L) what else whats} in {.arg {arg}}: {.val {bad}}.",
      "i" = known_note
    ),
    class = "stagemap_error_id",
    call = call
  )
}

# Runs one breadth-first walk (downstream or upstream) from `start_idx` up to `max_distance` steps.
trace_walk <- function(start_idx, from_idx, to_idx, link_kinds, n_cards, max_distance, down) {
  checkmate::assert_integer(start_idx, lower = 1L, any.missing = FALSE)
  checkmate::assert_integer(from_idx, any.missing = FALSE)
  checkmate::assert_integer(to_idx, len = length(from_idx), any.missing = FALSE)
  checkmate::assert_character(link_kinds, len = length(from_idx))
  checkmate::assert_count(n_cards)
  checkmate::assert_number(max_distance, lower = 0, finite = FALSE)
  checkmate::assert_flag(down)

  dist <- rep(NA_integer_, n_cards)
  through <- rep(NA_integer_, n_cards)
  kind <- rep(NA_character_, n_cards)
  frontier <- start_idx
  dist[frontier] <- 0L
  steps <- 0L
  src <- if (down) from_idx else to_idx
  dst <- if (down) to_idx else from_idx
  # Links grouped by the card they leave, built once: each step looks at the frontier's links only.
  by_source <- split(seq_along(src), factor(src, levels = seq_len(n_cards)))
  while (length(frontier) > 0L && steps < max_distance) {
    edges <- sort.int(unlist(by_source[frontier], use.names = FALSE))
    edges <- edges[is.na(dist[dst[edges]])]
    # In link order, the first link to reach a card wins.
    edges <- edges[!duplicated(dst[edges])]
    target <- dst[edges]
    dist[target] <- steps + 1L
    through[target] <- src[edges]
    kind[target] <- link_kinds[edges]
    frontier <- target
    steps <- steps + 1L
  }
  list(distance = dist, through = through, kind = kind)
}

# Builds the four core character columns for `rows` of `cards` with row names 1 to n. Cards with no `lane` column (a
# relay's) have NA lanes.
trace_cards_df <- function(cards, rows) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_integerish(rows, lower = 1L, any.missing = FALSE)
  rows <- as.integer(rows)
  data.frame(
    id = as_text(cards$id[rows]),
    label = as_text(cards$label[rows]),
    stage = as_text(cards$stage[rows]),
    lane = if (is.null(cards$lane)) rep(NA_character_, length(rows)) else as_text(cards$lane[rows]),
    stringsAsFactors = FALSE
  )
}
