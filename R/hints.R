# What a developer's own column names may have meant: the columns a call does not send, and the column to rename when
# one is missing. Callers: assert_sm_data(), board_map() and date_map() (a missing column), stage_map() and
# sm_add_data() (a column that is not sent).

# Other words a developer may use for a column, as plain names (see plain_name()).
column_words <- list(
  label = c("name", "title"),
  from = c("source", "sourceid", "fromid"),
  to = c("target", "targetid", "toid"),
  status = "state",
  date = "day"
)

# `x` in lower case without spaces, `_`, `-` and `.`.
plain_name <- function(x) {
  checkmate::assert_character(x, any.missing = FALSE)
  tolower(gsub("[ _.-]", "", x))
}

# TRUE when `name` is nearly the column `target`: the same but for case, spaces, `_`, `-` and `.`, or for a plural "s",
# or, for a target of five letters or more, with one letter missing, extra or swapped with its neighbour. A changed
# letter does not count, so that a column `season` is not read as `reason`.
near_name <- function(name, target) {
  checkmate::assert_string(name)
  checkmate::assert_string(target, min.chars = 1L)
  a <- plain_name(name)
  b <- plain_name(target)
  if (!nzchar(a)) {
    return(FALSE)
  }
  if (a == b || paste0(a, "s") == b || a == paste0(b, "s")) {
    return(TRUE)
  }
  nchar(b) >= 5L && one_letter_off(a, b)
}

# The name among `known` with the fewest letters to change to make it `name`.
nearest_name <- function(name, known) {
  checkmate::assert_string(name)
  checkmate::assert_character(known, min.len = 1L, any.missing = FALSE)
  known[[which.min(utils::adist(name, known, ignore.case = TRUE)[1L, ])]]
}

# TRUE when the strings `a` and `b` differ by one letter missing or extra, or by two neighbours swapped.
one_letter_off <- function(a, b) {
  checkmate::assert_string(a)
  checkmate::assert_string(b)
  x <- strsplit(a, "")[[1L]]
  y <- strsplit(b, "")[[1L]]
  if (abs(length(x) - length(y)) == 1L) {
    long <- if (length(x) > length(y)) x else y
    short <- paste(if (length(x) > length(y)) y else x, collapse = "")
    return(any(vapply(seq_along(long), function(i) paste(long[-i], collapse = "") == short, NA)))
  }
  if (length(x) != length(y)) {
    return(FALSE)
  }
  at <- which(x != y)
  length(at) == 2L && at[[2L]] == at[[1L]] + 1L && x[[at[[1L]]]] == y[[at[[2L]]]] && x[[at[[2L]]]] == y[[at[[1L]]]]
}

# The column among `columns` that is likely meant as the column `target` of the table `table`, or NULL: a near name
# first, then `<target>_id`, then for `id` the table's own `<row>_id` (or the one other column ending in "id" that does
# not name a row of another table), then another word for the target (column_words).
column_candidate <- function(table, target, columns) {
  checkmate::assert_string(table, min.chars = 1L)
  checkmate::assert_string(target, min.chars = 1L)
  checkmate::assert_character(columns, any.missing = FALSE)
  plain <- plain_name(columns)
  first <- function(found) if (any(found)) columns[found][[1L]]
  near <- first(vapply(columns, near_name, NA, target = target, USE.NAMES = FALSE))
  found <- near %||% first(plain == paste0(target, "id"))
  if (is.null(found) && target == "id") {
    row <- if (table == "statuses") "status" else sub("s$", "", table)
    rows <- c("card", "stage", "lane", "zone", "status", "step", "variant", "kind", "parent")
    others <- paste0(setdiff(rows, row), "id")
    ending <- grepl("[^a-z]id$|[a-z]_id$|[a-z]Id$|[a-z]ID$", columns) & !plain %in% others
    found <- first(plain == paste0(row, "id")) %||% (if (sum(ending) == 1L) columns[ending])
  }
  found %||% first(plain %in% column_words[[target]])
}

# The `column_names` argument that renames `pairs` (a list by table of character vectors, the map's names naming the
# developer's), as R code.
column_names_code <- function(pairs) {
  checkmate::assert_list(pairs, types = "character", names = "unique", min.len = 1L)
  tables <- vapply(
    pairs,
    function(wanted) {
      paste0("c(", paste0(names(wanted), " = ", encodeString(unname(wanted), quote = "\""), collapse = ", "), ")")
    },
    character(1)
  )
  paste0("column_names = list(", paste0(names(pairs), " = ", tables, collapse = ", "), ")")
}

# A hint for the required columns that the tables of `data` lack, where a column of the table is likely meant: one
# line that gives the `column_names` that renames them; NULL when there is none. `fields` are the fields of a map's
# data.
column_rename_hint <- function(data, fields) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_list(fields, names = "named")
  pairs <- list()
  for (table in intersect(names(data), map_table_names)) {
    rows <- data[[table]]
    inner <- fields[[table]]$fields
    if (!is.data.frame(rows) || is.null(inner)) {
      next
    }
    wanted <- character()
    for (target in names(Filter(function(field) isTRUE(field$required), inner))) {
      if (target %in% names(rows)) {
        next
      }
      found <- column_candidate(table, target, setdiff(names(rows), c(names(inner), wanted)))
      if (!is.null(found)) {
        wanted[[target]] <- found
      }
    }
    if (length(wanted) > 0L) {
      pairs[[table]] <- wanted
    }
  }
  if (length(pairs) > 0L) {
    paste0("To use your own column names, give ", column_names_code(pairs), ".")
  }
}

# Says which columns of the tables one call was given are not sent although they look meant to be, once for each table:
# a column whose name is nearly one of the table's columns that the table lacks, and every column of `changes` that the
# map does not read, since that table only changes cards. Any other column the map has no field for is kept in R without
# a word. A column `lens` names and a reserved name (see inform_reserved_columns()) are passed over. `tables` is a named
# list; an item that is not a data frame is passed over.
inform_unsent_columns <- function(tables, lens = NULL) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_string(lens, min.chars = 1L, null.ok = TRUE)
  for (table in intersect(names(tables), map_table_names)) {
    if (!is.data.frame(tables[[table]])) {
      next
    }
    columns <- names(tables[[table]])
    known <- used_columns(table)
    free <- setdiff(columns, c(known, reserved_in(table), lens))
    missing <- setdiff(known, columns)
    meant <- vapply(
      free,
      function(column) {
        near <- Filter(function(target) near_name(column, target), missing)
        if (length(near) > 0L) near[[1L]] else NA_character_
      },
      character(1)
    )
    said <- if (table == "changes") free else free[!is.na(meant)]
    if (length(said) == 0L) {
      next
    }
    near <- said[!is.na(meant[said])]
    hints <- vapply(
      near,
      function(column) {
        cli::format_inline(
          "Did you mean {.field {meant[[column]]}}? Rename {.field {column}}, or give ",
          "{.code {column_names_code(stats::setNames(list(stats::setNames(column, meant[[column]])), table))}}."
        )
      },
      character(1)
    )
    sm_inform(
      c(
        paste(
          "{cli::qty(length(said))}{?This column/These columns} of {table}",
          "{cli::qty(length(said))}{?is/are} not sent to the map: {.field {said}}."
        ),
        if (table == "changes") c("i" = "A step changes a card through the columns {.field {known}}."),
        stats::setNames(cli_escape(unname(hints)), rep("i", length(hints)))
      ),
      class = "stagemap_message_unsent_column"
    )
  }
  invisible(NULL)
}
