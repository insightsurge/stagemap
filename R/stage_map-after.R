# The arrows of the `after` column of the cards: each id there makes a plain link from that card to the card of the row.
# They are not stored with the links of add_links(). The widget keeps the tables as given, and whatever draws or reads
# the map asks for the links with these arrows among them. So sm_tables() and sm_code() give the column back, and
# add_links() can still be called.

# The map's R data `data` as it is drawn and read: `links` holds the rows of add_links(), then one row for each card
# whose `after` names a card, in the order of the cards, but for an arrow the rows of add_links() already give (the same
# `from` and `to`: the row wins, with all its columns). An added row has `from`, `to` and the `id` of after_link_ids(),
# so its name stays when rows are added or cards move. With no arrow to add, `data` comes back as it is. An id
# that is no card's is passed over: stage_map_check_data() refuses it.
map_drawn <- function(data) {
  checkmate::assert_list(data, names = "named")
  cards <- data$cards
  if (!is.data.frame(cards) || is.null(cards[["after"]])) {
    return(data)
  }
  from <- text_or_na(cards[["after"]])
  to <- as_text(cards$id)
  links <- if (is.data.frame(data$links) && nrow(data$links) > 0L) as.data.frame(data$links)
  given <- data.frame(from = as_text(links[["from"]]), to = as_text(links[["to"]]))
  added <- data.frame(from = from, to = to)[!is.na(from) & from %in% to, , drop = FALSE]
  added <- added[!duplicated(rbind(given, added))[nrow(given) + seq_len(nrow(added))], , drop = FALSE]
  if (nrow(added) == 0L) {
    return(data)
  }
  own <- if (is.null(links[["id"]])) rep(NA_character_, nrow(given)) else as_text(links[["id"]])
  added$id <- after_link_ids(added$from, added$to, own)
  if (is.null(links)) {
    links <- added
  } else {
    links <- links[c(seq_len(nrow(links)), rep(NA_integer_, nrow(added))), , drop = FALSE]
    links$from <- c(given$from, added$from)
    links$to <- c(given$to, added$to)
    links$id <- c(own, added$id)
  }
  rownames(links) <- NULL
  data$links <- links
  data
}

# The ids of the arrows from the cards `from` to the cards `to`: `after:<from>:<to>`, made of both cards, so each arrow
# into a card has its own. NA, which leaves the arrow to be named by its row number, where a link of add_links() (`own`
# are their ids) or an arrow before it has that id already.
after_link_ids <- function(from, to, own) {
  checkmate::assert_character(from, any.missing = FALSE)
  checkmate::assert_character(to, any.missing = FALSE, len = length(from))
  checkmate::assert_character(own)
  ids <- sprintf("after:%s:%s", from, to)
  ids[ids %in% own | duplicated(ids)] <- NA_character_
  ids
}

# The widget `map`, to which add_links() has just added links, with each link that its start options name kept: an arrow
# of the `after` column that a row of add_links() now gives is named as that row is. `before` is the map's drawn data
# from before the call; `call` is add_links().
after_keep_picks <- function(map, before, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_list(before, names = "named")
  checkmate::assert_environment(call)
  data <- sm_widget_data(map)
  now <- map_drawn(data)
  old <- map_link_ids(before)
  new <- map_link_ids(now)
  ends <- function(links) data.frame(from = as_text(links$from), to = as_text(links$to))
  renamed <- function(ids) {
    vapply(
      as.character(unlist(ids)),
      function(id) {
        at <- match(id, old)
        if (id %in% new || is.na(at)) {
          return(id)
        }
        arrow <- ends(before$links)[at, ]
        new[[which(ends(now$links)$from == arrow$from & ends(now$links)$to == arrow$to)[[1L]]]]
      },
      "",
      USE.NAMES = FALSE
    )
  }
  options <- as.list(data$options)
  changed <- FALSE
  for (name in c("selected", "highlight")) {
    option <- options[[name]]
    fields <- c("links", if (identical(option$kind, "link")) "id")
    for (field in intersect(fields, names(option))) {
      ids <- renamed(option[[field]])
      if (!identical(ids, as.character(unlist(option[[field]])))) {
        option[[field]] <- if (inherits(option[[field]], "AsIs")) I(ids) else ids
        changed <- TRUE
      }
    }
    options[[name]] <- option
  }
  if (!changed) {
    return(map)
  }
  data$options <- options
  sm_rebuild(map, data, call = call)
}

# The data of the widget `map` with the arrows of the `after` column among its links (see map_drawn()): what the
# functions that trace, check and light a map read.
map_read_data <- function(map) {
  checkmate::assert_class(map, "stagemap_widget")
  map_drawn(sm_widget_data(map))
}

# `fields` (the engine's fields of a map's data) with `after` among the columns of the cards, so it is judged as a
# link's `from` is, but may be left out. For the checks only: the engine has no such field, so it is not sent. A spec
# without cards or links comes back as it is.
after_checked_fields <- function(fields) {
  checkmate::assert_list(fields, names = "named")
  from <- fields$links$fields$from
  if (is.null(from) || is.null(fields$cards)) {
    return(fields)
  }
  from$required <- FALSE
  fields$cards$fields$after <- from
  fields
}

# The notes of the columns R reads itself (see r_columns) that `problems`, lines with paths such as cards$after[2], are
# about; `character(0)` for none.
r_column_notes <- function(problems) {
  checkmate::assert_character(problems, any.missing = FALSE)
  notes <- lapply(names(r_columns), function(table) {
    lapply(names(r_columns[[table]]), function(column) {
      if (any(grepl(paste0("`", table, "$", column), problems, fixed = TRUE))) r_columns[[table]][[column]]$note
    })
  })
  as.character(unlist(notes))
}
