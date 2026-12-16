# The arrows of the `after` column of the cards: each id there makes a plain link from that card to the card of the row.
# They are not stored with the links of add_links(). The widget keeps the tables as given, and whatever draws or reads
# the map asks for the links with these arrows among them. So sm_tables() and sm_code() give the column back, and
# add_links() can still be called.

# The map's R data `data` as it is drawn and read: `links` holds the rows of add_links(), then one row for each card
# whose `after` names a card, in the order of the cards, but for an arrow the rows of add_links() already give (the same
# `from` and `to`: the row wins, with all its columns). An added row has only `from` and `to`, so it is named by its row
# number (see map_link_ids()). With no arrow to add, `data` comes back as it is. An id that is no card's is passed over:
# stage_map_check_data() refuses it.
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
  if (is.null(links)) {
    links <- added
  } else {
    links <- links[c(seq_len(nrow(links)), rep(NA_integer_, nrow(added))), , drop = FALSE]
    links$from <- c(given$from, added$from)
    links$to <- c(given$to, added$to)
  }
  rownames(links) <- NULL
  data$links <- links
  data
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
