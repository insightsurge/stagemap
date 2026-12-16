# The checks that look across the stage map's tables: an id given twice in a table, and an id that names a row of
# another table which is not there. They refuse only what the engine refuses when it draws the map (each case was tried
# in a browser first), and say so in R, with the ids and the fix, instead of in the widget. Callers: stage_map() and
# the layer functions, with the map's R data (the converter has already accepted it, so the columns that are required
# exist). A join to a table the map does not hold yet (zones, moments or variants that a later call may add) is left
# alone until that table arrives, and is the engine's to report if it never does.

# The tables of the map: the name of each, and the singular of a row (for a message) and the function that gives it.
stage_map_table_words <- list(
  cards = list(row = "card", given = "`cards` of `stage_map()`"),
  stages = list(row = "stage", given = "`stages` of `stage_map()`"),
  lanes = list(row = "lane", given = "`lanes` of `stage_map()`"),
  links = list(row = "link", given = "`links` of `add_links()`"),
  kinds = list(row = "kind", given = "`kinds` of `add_links()`"),
  zones = list(row = "zone", given = "`zones` of `add_zones()`"),
  moments = list(row = "moment", given = "`moments` of `add_moments()`"),
  variants = list(row = "variant", given = "`variants` of `add_variants()`"),
  items = list(row = "item", given = "`items` of `add_items()`")
)

# The joins: a column of one table that holds ids of another table. `split` is for a column of ids separated by commas.
# `changes` is checked by stage_map_check_changes(), with the moments it needs, and the moments of `stays` by
# stage_map_stay_problems(), as they name stages on a map with no moments.
stage_map_joins <- list(
  list(table = "cards", column = "stage", to = "stages"),
  list(table = "cards", column = "lane", to = "lanes"),
  list(table = "cards", column = "zone", to = "zones"),
  # A column of that name may be a table's own, with something else in it, so the error says what it is read as.
  list(
    table = "cards",
    column = "after",
    to = "cards",
    note = "`after` draws an arrow from the card it names: rename a column of your own that holds something else."
  ),
  list(table = "cards", column = "variants", to = "variants", split = TRUE),
  list(table = "links", column = "from", to = "cards"),
  list(table = "links", column = "to", to = "cards"),
  list(table = "links", column = "kind", to = "kinds"),
  list(table = "links", column = "moment", to = "moments"),
  list(table = "links", column = "variants", to = "variants", split = TRUE),
  list(table = "moments", column = "stage", to = "stages"),
  list(table = "links", column = "item", to = "items"),
  list(table = "stays", column = "item", to = "items"),
  list(table = "stays", column = "card", to = "cards")
)

# The ids a column holds, as text, with NA and blanks left out. The cells of a `split` column (ids separated by commas)
# are cut at commas and trimmed, and empty pieces are dropped ("v1," holds one id). A blank cell is left out, as the
# engine reads it: the converter has already refused one in a column that is required. `unique = FALSE` keeps each id
# as often as the column holds it.
column_ids <- function(column, split, unique = TRUE) {
  checkmate::assert_flag(split)
  checkmate::assert_flag(unique)
  ids <- as_text(column)
  if (split) {
    ids <- trimws(unlist(strsplit(ids[!is.na(ids)], ",", fixed = TRUE)))
  }
  ids <- ids[!is.na(ids) & !is_blank_text(ids)]
  if (unique) base::unique(ids) else ids
}

# One error line pair (the fault, the fix) as a cli message part, with the values escaped.
check_lines <- function(fault, fix) {
  checkmate::assert_string(fault)
  checkmate::assert_string(fix)
  c("x" = cli_escape(fault), "i" = cli_escape(fix))
}

# A column or table name as cli writes a field: `x` is a path such as "links$from".
format_field <- function(x) {
  checkmate::assert_string(x)
  cli::format_inline("{.field {x}}")
}

# The problems with ids that are given twice in a table, as cli message lines; NULL when there are none.
stage_map_duplicate_problems <- function(data) {
  checkmate::assert_list(data, names = "named")
  lines <- lapply(names(stage_map_table_words), function(name) {
    # A blank id names nothing (a link's id is optional), so it is never given twice.
    ids <- if (is.data.frame(data[[name]])) column_ids(data[[name]]$id, split = FALSE, unique = FALSE)
    twice <- unique(ids[duplicated(ids)])
    if (length(twice) == 0L) {
      return(NULL)
    }
    check_lines(
      paste0(
        format_field(paste0(name, "$id")),
        cli::format_inline(" has ids given more than once: {.val {twice}}.")
      ),
      if (identical(name, "links")) {
        "Give each link its own id: highlights and picks name a link by it."
      } else {
        paste0("Give each ", stage_map_table_words[[name]]$row, " one row.")
      }
    )
  })
  unlist(lines)
}

# The problems with joins, as cli message lines; NULL when there are none. A table that is not in `data` is skipped,
# except `kinds`: a link's kind needs the kinds that come with the links, and none can be added afterwards.
stage_map_join_problems <- function(data) {
  checkmate::assert_list(data, names = "named")
  lines <- lapply(stage_map_joins, function(join) {
    column <- if (is.data.frame(data[[join$table]])) data[[join$table]][[join$column]]
    if (is.null(column)) {
      return(NULL)
    }
    found <- column_ids(column, isTRUE(join$split))
    to <- join$to
    field <- format_field(paste0(join$table, "$", join$column))
    target_ids <- format_field(paste0(to, "$id"))
    if (!is.data.frame(data[[to]])) {
      if (identical(to, "kinds") && length(found) > 0L) {
        return(check_lines(
          paste0(field, cli::format_inline(" names kinds ({.val {found}}), but no {.arg kinds} were given.")),
          paste0("Give the kinds in ", stage_map_table_words$kinds$given, ", or leave ", field, " out.")
        ))
      }
      return(NULL)
    }
    bad <- setdiff(found, as_text(data[[to]]$id))
    if (length(bad) == 0L) {
      return(NULL)
    }
    check_lines(
      paste0(field, " has ids that ", target_ids, cli::format_inline(" lacks: {.val {bad}}.")),
      paste0(
        "Use an id from ",
        target_ids,
        ", or add that ",
        stage_map_table_words[[to]]$row,
        " to ",
        stage_map_table_words[[to]]$given,
        ".",
        if (!is.null(join$note)) paste0(" ", join$note)
      )
    )
  })
  c(unlist(lines), stage_map_stay_problems(data), stage_map_option_problems(data))
}

# The problems with the options that name a row: `variant` must be a variant and `moment` a moment (when
# the map has variants or moments; if a later call adds them, the check runs then). NULL when there are none.
stage_map_option_problems <- function(data) {
  checkmate::assert_list(data, names = "named")
  one <- function(option, to) {
    value <- as_text(data$options[[option]])
    if (length(value) != 1L || !is.data.frame(data[[to]]) || value %in% as_text(data[[to]]$id)) {
      return(NULL)
    }
    check_lines(
      cli::format_inline("{.arg {option}} is not a {stage_map_table_words[[to]]$row} of the map: {.val {value}}."),
      paste0("Use an id from ", format_field(paste0(to, "$id")), ".")
    )
  }
  c(one("variant", "variants"), one("moment", "moments"))
}

# The zones the engine refuses, by its own rule: in a grid, a zone whose cards in one lane have between them, in stage
# order, a card that is not in the zone. Only cards sure to be drawn count, on both sides: not a hidden card, one in a
# stage or lane the tables start folded, or one that belongs to some variants only. Never the order inside a cell. NULL
# when there are none, and in the other layouts.
stage_map_zone_problems <- function(data) {
  checkmate::assert_list(data, names = "named")
  cards <- data$cards
  if (!is.data.frame(data$zones) || !identical(data$options$layout %||% "grid", "grid") || is.null(cards$zone)) {
    return(NULL)
  }
  given <- function(x) if (is.list(x)) lengths(x) > 0L else !is.na(x) & !is_blank_text(x)
  stages <- as_text(data$stages$id)
  # A card is folded away only where the tables fold it and sm_fold() or sm_unfold() has not opened it again. A fold by
  # sm_fold() alone does not count: it can only come after add_zones(), as sm_code() writes it, so counting it would
  # accept in one order of calls what is refused in the other.
  tables <- widget_folded(data[setdiff(names(data), "options")])
  now <- widget_folded(data)
  shut <- list(stages = intersect(tables$stages, now$stages), lanes = intersect(tables$lanes, now$lanes))
  stage <- as_text(cards$stage)
  lane <- as_text(cards$lane)
  zone <- as_text(cards$zone)
  sure <- stage %in% stages & !is.na(lane) & !stage %in% shut$stages & !lane %in% shut$lanes
  if (!is.null(cards$hidden)) {
    sure <- sure & !as.logical(cards$hidden) %in% TRUE
  }
  if (!is.null(cards$variants)) {
    sure <- sure & !given(cards$variants)
  }
  at <- match(stage, stages)
  found <- lapply(as_text(data$zones$id), function(id) {
    mine <- sure & !is.na(zone) & zone == id
    lapply(unique(lane[mine]), function(row) {
      ends <- range(at[mine & lane == row])
      between <- which(sure & !mine & lane == row & at > ends[[1L]] & at < ends[[2L]])
      if (length(between) > 0L) {
        check_lines(
          paste(
            cli::format_inline("The zone {.val {id}} skips over a stage: in the lane {.val {row}}"),
            cli::format_inline("its cards are in the stages {.val {stages[ends]}},"),
            cli::format_inline("and the card {.val {as_text(cards$id)[[between[[1L]]]]}} between them is not in it.")
          ),
          "Add that card to the zone, move it, or make two zones."
        )
      }
    })
  })
  unlist(unname(unlist(found, recursive = FALSE)))
}

# Refuses a map whose tables give an id twice or whose ids do not join, in one error of class `stagemap_error_data`
# that lists every problem. `data` is the map's R data. Callers: stage_map() and every layer function, with `call`
# the function the user called.
stage_map_check_data <- function(data, call) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_environment(call)
  problems <- c(stage_map_duplicate_problems(data), stage_map_join_problems(data), stage_map_zone_problems(data))
  if (length(problems) > 0L) {
    sm_abort(
      c("The tables of the map do not agree.", problems),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}
