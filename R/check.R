# The checks of a map's data and the comparison of two variants: sm_check(), sm_compare() and the summary() method.
# They read the map's R data (map_read_data()), as the trace functions in R/trace.R do, and share their helpers.

# The checks sm_check() knows, in the order of its help.
check_names <- c("unlinked", "dead_end", "loop", "done_before_input")

#' Check a stage map for gaps in its links
#'
#' Looks through a map's cards and links for the gaps a reader would want to know of, and lists each card that has
#' one. It reads the map's data, not the picture: every card and link of a variant counts (see `variant`), in every
#' layout, and hidden cards and the changes of [add_moments()] are ignored. The checks, each a word in `checks`:
#'
#' * `"unlinked"`: no link starts or ends at the card.
#' * `"dead_end"`: links arrive at the card but none leave it, and its stage is not the last stage, in the order of
#'   `stages`, that has cards in the variant checked.
#' * `"loop"`: the card is on a loop: following links from it leads back to it. A link from a card to itself is a loop.
#' * `"done_before_input"`: the card's status is one of `done` while a card that links to it has a status that is not.
#'   A card with no status is never named here, nor is an input with no status. When no card of the variant has a
#'   status of `done`, the check cannot tell anything: it is not run, and a message of class
#'   `stagemap_message_check_not_run` says so.
#'
#' @inheritParams sm_trace
#' @param checks The checks to run, as words from the list above, in the order to report them; the default runs every
#'   one. The list may grow.
#' @param done The ids of the statuses that count as finished, as text or whole numbers (never `NA`, never blank), for
#'   `"done_before_input"`: by default the built-in `"done"` and `"skipped"`. A status of your own can be one (see the
#'   `statuses` of [stage_map()]).
#' @returns A plain data frame with row names `1` to `n`, one row for each card and check it fails, in the order of
#'   `checks` and then of `cards`, with character columns `check`, `id`, `label`, `stage`, `lane` (`NA` on a relay map)
#'   and `about` (the finding in words, such as the card a loop leads through). A map with nothing to report gives zero
#'   rows and the same column types. The checks that were not run are its attribute `"not_run"` (`character(0)` when all
#'   ran). A wrong `map` stops with `stagemap_error_widget`; an unknown variant or status stops with
#'   `stagemap_error_id`; a `checks` word it does not know, or an argument of the wrong type, stops with checkmate's
#'   error.
#' @family trace
#' @examples
#' # A kitchen: a dish is plated before its sauce is ready
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("stock", "sauce", "plate", "bread"),
#'     label = c("Stock", "Sauce", "Plate", "Bread"),
#'     stage = c("prep", "cook", "serve", "cook"),
#'     lane = "line",
#'     status = c("done", "active", "done", "done")
#'   )
#' ) |>
#'   add_links(data.frame(from = c("stock", "sauce"), to = c("sauce", "plate")))
#' sm_check(map)
#' sm_check(map, checks = "unlinked")
#' @export
sm_check <- function(
  map,
  ...,
  checks = c("unlinked", "dead_end", "loop", "done_before_input"),
  done = c("done", "skipped"),
  variant = NULL
) {
  call <- rlang::current_env()
  assert_trace_map(map, call = call)
  checkmate::assert_character(checks, min.len = 1L, any.missing = FALSE)
  checkmate::assert_subset(checks, check_names)
  done <- factor_text(done)
  assert_id_values(done, "done", call = call)
  check_dots(..., call = call)
  whole <- map_read_data(map)
  done <- as_text(done)
  check_known_ids(done, stage_map_status_ids(whole), "status", "done", "The map has no statuses.", call, "statuses")
  data <- trace_in_variant(whole, variant, call)
  cards <- data$cards
  walk <- trace_links(data, NULL)
  checks <- unique(checks)
  status <- if (is.null(cards[["status"]])) rep(NA_character_, nrow(cards)) else text_or_na(cards[["status"]])
  not_run <- if ("done_before_input" %in% checks && !any(status %in% done)) "done_before_input" else character()
  if (length(not_run) > 0L) {
    sm_inform(
      c(
        "{.val done_before_input} was not run: no card has a status of {.arg done} ({.val {done}}).",
        "i" = "Give the statuses that count as finished on this map in {.arg done}."
      ),
      class = "stagemap_message_check_not_run"
    )
  }
  found <- lapply(setdiff(checks, not_run), function(check) {
    about <- switch(
      check,
      unlinked = check_unlinked(cards, walk),
      dead_end = check_dead_end(cards, walk, data$stages),
      loop = check_loop(cards, walk),
      done_before_input = check_done_before_input(cards, walk, done)
    )
    rows <- which(!is.na(about))
    out <- trace_cards_df(cards, rows)
    cbind(data.frame(check = rep(check, length(rows))), out, data.frame(about = as.character(about[rows])))
  })
  out <- do.call(rbind, c(found, list(check_empty())))
  rownames(out) <- NULL
  attr(out, "not_run") <- not_run
  out
}

# The columns of sm_check()'s result with no rows.
check_empty <- function() {
  cbind(data.frame(check = character()), trace_cards_df(data.frame(id = character()), integer()), about = character())
}

# What each check finds, as one sentence per card of `cards` (NA where the card passes). `walk` is trace_links() of all
# links. Callers: sm_check(), which has checked the map.
check_unlinked <- function(cards, walk) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_list(walk)
  out <- rep(NA_character_, nrow(cards))
  out[!seq_len(nrow(cards)) %in% c(walk$from, walk$to)] <- "No link starts or ends here."
  out
}

check_dead_end <- function(cards, walk, stages) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_list(walk)
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  # The last stage, in the order of `stages`, that has cards here.
  order <- if (is.data.frame(stages)) as_text(stages$id) else character()
  used <- order[order %in% as_text(cards$stage)]
  last <- if (length(used) > 0L) utils::tail(used, 1L) else NA_character_
  index <- seq_len(nrow(cards))
  out <- rep(NA_character_, nrow(cards))
  dead <- index %in% walk$to & !index %in% walk$from & as_text(cards$stage) != last
  out[dead %in% TRUE] <- "Links arrive here but none leave, and its stage is not the last."
  out
}

check_loop <- function(cards, walk) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_list(walk)
  card_ids <- as_text(cards$id)
  n <- nrow(cards)
  out <- rep(NA_character_, n)
  for (i in unique(walk$to[walk$from %in% walk$to])) {
    down <- trace_walk(i, walk$from, walk$to, walk$kind, n, Inf, down = TRUE)$distance
    # A card is on a loop when a link leads back to it from a card it reaches (itself included).
    if (!any(walk$to == i & !is.na(down[walk$from]))) {
      next
    }
    up <- trace_walk(i, walk$from, walk$to, walk$kind, n, Inf, down = FALSE)$distance
    others <- setdiff(which(!is.na(down) & !is.na(up)), i)
    out[[i]] <- if (length(others) == 0L) {
      "A link leads from this card back to itself."
    } else {
      sprintf("On a loop with %s.", paste0("\"", card_ids[others], "\"", collapse = ", "))
    }
  }
  out
}

check_done_before_input <- function(cards, walk, done) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_list(walk)
  checkmate::assert_character(done, any.missing = FALSE)
  status <- if (is.null(cards[["status"]])) rep(NA_character_, nrow(cards)) else text_or_na(cards[["status"]])
  card_ids <- as_text(cards$id)
  vapply(
    seq_len(nrow(cards)),
    function(i) {
      inputs <- walk$from[walk$to == i]
      open <- inputs[!is.na(status[inputs]) & !status[inputs] %in% done]
      if (!status[[i]] %in% done || length(open) == 0L) {
        return(NA_character_)
      }
      words <- sprintf("\"%s\" is \"%s\"", card_ids[open], status[open])
      paste0("Done, while its input ", paste(words, collapse = " and "), ".")
    },
    character(1)
  )
}

#' Compare two variants of a stage map
#'
#' Lists the cards and links that one variant has and the other has not (see [add_variants()]): what changes when the
#' reader switches from the variant `from` to the variant `to`. A card or a link belongs to a variant when its
#' `variants` column lists it, or is empty; a link belongs only when both its cards do. It reads the map's data, not
#' the picture. It gives a list because cards and links are told apart by different columns.
#'
#' @inheritParams sm_trace
#' @param from,to The ids of the two variants, as text (a factor counts as text) or whole numbers (never `NA`, never
#'   blank). Both are needed.
#' @param ... Must stay empty. It makes every argument after it a named argument.
#' @returns A list of two plain data frames, each with a character column `change`: `"added"` for what `to` has and
#'   `from` has not, `"removed"` for what `from` has and `to` has not. `cards` has the columns `id`, `label`, `stage`,
#'   `lane` (`NA` on a relay map) and `change`, in the order of `cards`; `links` has `id` (the link's `id`, else its row
#'   number), `from`, `to`, `kind` and `change`, in the order of the links. With no difference both have zero rows. A
#'   wrong `map` stops with `stagemap_error_widget`, a variant the map does not have with `stagemap_error_id`, and a
#'   `from` or `to` that is not one id with checkmate's error.
#' @family trace
#' @examples
#' # A course: the short course drops a session and its homework
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("intro", "lab", "homework", "exam"),
#'     label = c("Introduction", "Lab", "Homework", "Exam"),
#'     stage = c("week-1", "week-2", "week-2", "week-3"),
#'     lane = "class",
#'     variants = c(NA, "full", "full", NA)
#'   )
#' ) |>
#'   add_links(data.frame(from = c("intro", "lab", "intro"), to = c("lab", "exam", "exam"))) |>
#'   add_variants(data.frame(id = c("full", "short"), label = c("Full course", "Short course")))
#' sm_compare(map, "full", "short")
#' @export
sm_compare <- function(map, from, to, ...) {
  call <- rlang::current_env()
  assert_trace_map(map, call = call)
  for (arg in c("from", "to")) {
    if (eval(call("missing", as.name(arg)))) {
      sm_abort("{.arg {arg}} is missing; supply a variant id.", class = "stagemap_error_arg", call = call)
    }
  }
  # Both are needed: NULL would be the variant the reader sees first, which is not a comparison anyone asked for.
  assert_id_values(factor_text(from), "from", len = 1L, call = call)
  assert_id_values(factor_text(to), "to", len = 1L, call = call)
  check_dots(..., call = call)
  whole <- map_read_data(map)
  one <- trace_in_variant(whole, from, call, "from")
  other <- trace_in_variant(whole, to, call, "to")
  card_ids <- as_text(whole$cards$id)
  in_one <- card_ids %in% as_text(one$cards$id)
  in_other <- card_ids %in% as_text(other$cards$id)
  changed <- function(was, is) {
    out <- rep(NA_character_, length(was))
    out[is & !was] <- "added"
    out[was & !is] <- "removed"
    out
  }
  card_change <- changed(in_one, in_other)
  cards <- trace_cards_df(whole$cards, which(!is.na(card_change)))
  cards$change <- card_change[!is.na(card_change)]
  link_ids <- map_link_ids(whole)
  link_change <- changed(link_ids %in% map_link_ids_of(one, whole), link_ids %in% map_link_ids_of(other, whole))
  rows <- which(!is.na(link_change))
  all_links <- whole$links
  kind <- if (is.data.frame(all_links) && "kind" %in% names(all_links)) text_or_na(all_links$kind) else NULL
  links <- data.frame(
    id = link_ids[rows],
    from = if (length(rows) > 0L) as_text(all_links$from[rows]) else character(),
    to = if (length(rows) > 0L) as_text(all_links$to[rows]) else character(),
    kind = if (is.null(kind)) rep(NA_character_, length(rows)) else kind[rows],
    change = link_change[rows]
  )
  list(cards = cards, links = links)
}

# The link ids of `part` (the map's data cut to a variant by trace_in_variant()), as the whole map `whole` names its
# links: the rows of `part$links` are rows of `whole$links`, found by their row names.
map_link_ids_of <- function(part, whole) {
  checkmate::assert_list(part, names = "named")
  checkmate::assert_list(whole, names = "named")
  if (!is.data.frame(part$links) || nrow(part$links) == 0L) {
    return(character())
  }
  map_link_ids(whole)[match(rownames(part$links), rownames(whole$links))]
}

#' Summarise a stage map
#'
#' Counts what a map holds: the rows of each of its tables (`links` counts every arrow, those from the `after` column of
#' the cards among them), the cards of each status, and the cards each check of
#' [sm_check()] names, in the variant the reader sees first.
#'
#' @param object A [stage_map()] widget.
#' @param ... Must stay empty.
#' @returns A list of class `stagemap_summary` with three named integer vectors: `tables` (the rows of `cards`,
#'   `stages`, `lanes`, `links`, `kinds`, `zones`, `moments`, `changes`, `variants`, `statuses`, `items` and `stays`;
#'   `0` for a table the map has not got), `statuses` (the cards of each status: the statuses of the `statuses` table
#'   first, in its order, then the built-in ones, then any other, and `"(none)"` last for cards with no status) and
#'   `checks` (the cards each check names; `NA` for a check that was not run, which prints as "not run"). It prints as a
#'   few lines. A wrong `object` stops with `stagemap_error_widget`.
#' @family trace
#' @examples
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("seed", "sprout", "crop"),
#'     label = c("Seed", "Sprout", "Crop"),
#'     stage = c("sow", "grow", "pick"),
#'     lane = "bed",
#'     status = c("done", "active", "waiting")
#'   )
#' ) |>
#'   add_links(data.frame(from = c("seed", "sprout"), to = c("sprout", "crop")))
#' summary(map)
#' @export
summary.stagemap_widget <- function(object, ...) {
  call <- rlang::current_env()
  assert_trace_map(object, arg = "object", call = call)
  check_dots(..., call = call)
  data <- map_read_data(object)
  tables <- vapply(
    map_table_names,
    function(table) if (is.data.frame(data[[table]])) nrow(data[[table]]) else 0L,
    integer(1)
  )
  tables <- tables[c(
    "cards",
    "stages",
    "lanes",
    "links",
    "kinds",
    "zones",
    "moments",
    "changes",
    "variants",
    "statuses",
    "items",
    "stays"
  )]
  status <- if (is.null(data$cards[["status"]])) {
    rep(NA_character_, nrow(data$cards))
  } else {
    text_or_na(data$cards[["status"]])
  }
  own <- if (is.data.frame(data$statuses)) as_text(data$statuses$id) else character()
  built_in <- names(sm_spec()$fields$options$fields$status_labels$fields)
  status[is.na(status)] <- "(none)"
  order <- unique(c(own, built_in, setdiff(status, "(none)"), "(none)"))
  statuses <- table(factor(status, levels = order[order %in% status]))
  # The checks speak for themselves here: a check not run is NA, not a message.
  found <- suppressMessages(sm_check(object), classes = "stagemap_message_check_not_run")
  checks <- vapply(check_names, function(check) sum(found$check == check), integer(1))
  checks[attr(found, "not_run")] <- NA_integer_
  structure(
    list(tables = tables, statuses = stats::setNames(as.integer(statuses), names(statuses)), checks = checks),
    class = "stagemap_summary"
  )
}

#' @export
format.stagemap_summary <- function(x, ...) {
  checkmate::assert_class(x, "stagemap_summary")
  pairs <- function(counts) {
    if (length(counts) == 0L) {
      return("none")
    }
    paste(sprintf("%s %s", names(counts), ifelse(is.na(counts), "not run", counts)), collapse = ", ")
  }
  shown <- x$tables[x$tables > 0L]
  c(
    "<stagemap_summary>",
    paste0("  tables: ", pairs(shown)),
    if (length(x$statuses) > 0L) paste0("  statuses: ", pairs(x$statuses)),
    paste0("  checks: ", pairs(x$checks))
  )
}

#' @export
print.stagemap_summary <- function(x, ...) {
  checkmate::assert_class(x, "stagemap_summary")
  cli::cat_line(format(x, ...))
  invisible(x)
}
