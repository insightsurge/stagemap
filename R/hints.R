# What a developer's own column names may have meant: the column to use or to rename when a required one is missing,
# and the columns a call does not send. Callers: apply_column_names() (a column picked up by its own name),
# assert_sm_data() and date_map() (a missing column), stage_map() and sm_add_data() (a column that is not sent).

# Other words a developer may use for a column, as plain names (see plain_name()). TRUE: a column of that name is used
# where the table lacks the required column (see use_column_words()). FALSE: an error about the missing column only
# suggests it.
column_words <- list(
  label = c(name = TRUE, title = FALSE),
  stage = c(phase = TRUE),
  lane = c(team = TRUE),
  from = c(source = TRUE, sourceid = FALSE, fromid = FALSE),
  to = c(target = TRUE, targetid = FALSE, toid = FALSE),
  status = c(state = FALSE),
  date = c(day = FALSE)
)

# `x` in lower case without spaces, `_`, `-` and `.`.
plain_name <- function(x) {
  checkmate::assert_character(x, any.missing = FALSE)
  tolower(gsub("[ _.-]", "", x))
}

# TRUE when `name` is nearly the column `target`: the same but for case, spaces, `_`, `-` and `.`, or for a plural "s";
# or, for a target of five letters or more, with two neighbours swapped or one letter of a pair doubled or dropped; or,
# for a target of seven letters or more with the same first letter, with any one letter missing or extra. A changed
# letter never counts, and a shorter name with a letter missing is left alone: "stats", "with" and "eight" are words of
# their own, not "status", "width" and "height".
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
  if (nchar(b) < 5L) {
    return(FALSE)
  }
  if (swapped_neighbours(a, b)) {
    return(TRUE)
  }
  at <- one_letter_extra(a, b)
  if (is.null(at)) {
    return(FALSE)
  }
  long <- strsplit(if (nchar(a) > nchar(b)) a else b, "")[[1L]]
  paired <- long[[at]] %in% long[intersect(c(at - 1L, at + 1L), seq_along(long))]
  paired || (nchar(b) >= 7L && substr(a, 1L, 1L) == substr(b, 1L, 1L))
}

# The name among `known` with the fewest letters to change to make it `name`.
nearest_name <- function(name, known) {
  checkmate::assert_string(name)
  checkmate::assert_character(known, min.len = 1L, any.missing = FALSE)
  known[[which.min(utils::adist(name, known, ignore.case = TRUE)[1L, ])]]
}

# TRUE when the strings `a` and `b` are the same but for two neighbouring letters in each other's place.
swapped_neighbours <- function(a, b) {
  checkmate::assert_string(a)
  checkmate::assert_string(b)
  x <- strsplit(a, "")[[1L]]
  y <- strsplit(b, "")[[1L]]
  if (length(x) != length(y)) {
    return(FALSE)
  }
  at <- which(x != y)
  length(at) == 2L && at[[2L]] == at[[1L]] + 1L && x[[at[[1L]]]] == y[[at[[2L]]]] && x[[at[[2L]]]] == y[[at[[1L]]]]
}

# Where the longer of the strings `a` and `b` holds the one letter the other lacks (the last such place), or NULL when
# they do not differ by one letter alone.
one_letter_extra <- function(a, b) {
  checkmate::assert_string(a)
  checkmate::assert_string(b)
  if (abs(nchar(a) - nchar(b)) != 1L) {
    return(NULL)
  }
  long <- strsplit(if (nchar(a) > nchar(b)) a else b, "")[[1L]]
  short <- if (nchar(a) > nchar(b)) b else a
  found <- which(vapply(seq_along(long), function(i) paste(long[-i], collapse = "") == short, NA))
  if (length(found) > 0L) found[[length(found)]]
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
    rows <- c("card", "stage", "lane", "zone", "status", "moment", "variant", "kind", "parent")
    others <- paste0(setdiff(rows, row), "id")
    ending <- grepl("[^a-z]id$|[a-z]_id$|[a-z]Id$|[a-z]ID$", columns) & !plain %in% others
    found <- first(plain == paste0(row, "id")) %||% (if (sum(ending) == 1L) columns[ending])
  }
  found %||% first(plain %in% names(column_words[[target]]))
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

# For each required column of `fields` that the data frame `rows` lacks, the column that `find(target, others)` picks
# among those the table has no field for, as c(<the map's name> = "<column>"); no name is picked twice. Callers:
# use_column_words() and column_rename_hint().
missing_column_matches <- function(rows, fields, find) {
  checkmate::assert_data_frame(rows)
  checkmate::assert_list(fields, names = "unique", null.ok = TRUE)
  checkmate::assert_function(find)
  wanted <- character()
  for (target in names(Filter(function(field) isTRUE(field$required), fields))) {
    if (target %in% names(rows)) {
      next
    }
    # A column without a name (NA) is never offered: plain_name() refuses NA.
    found <- find(target, setdiff(names(rows), c(names(fields), wanted, NA)))
    if (!is.null(found)) {
      wanted[[target]] <- found
    }
  }
  wanted
}

# `tables` (a list by table, NULL for one left out) with a required column that is missing taken from a column named by
# one of its words marked to use in column_words, in any capitals, where exactly one column is so named; one message
# says which. `fields` are the fields of a map's data; the column `focus_column` names is left where it is sent. A
# table with no rows is left as it is. Caller: apply_column_names().
use_column_words <- function(tables, fields, focus_column = NULL) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_list(fields, names = "named")
  checkmate::assert_string(focus_column, min.chars = 1L, null.ok = TRUE)
  said <- character()
  for (table in intersect(names(tables), map_table_names)) {
    rows <- tables[[table]]
    if (!is.data.frame(rows) || nrow(rows) == 0L) {
      next
    }
    kept <- if (table %in% focus_tables(focus_column)) focus_column
    wanted <- missing_column_matches(rows, fields[[table]]$fields, function(target, others) {
      use <- column_words[[target]]
      others <- setdiff(others, kept)
      found <- others[plain_name(others) %in% names(use)[use]]
      if (length(found) == 1L) found
    })
    if (length(wanted) > 0L) {
      names(tables[[table]])[match(wanted, names(rows))] <- names(wanted)
      pairs <- cli::ansi_collapse(sprintf("`%s` as `%s`", wanted, names(wanted)), sep2 = " and ", last = " and ")
      said <- c(said, sprintf("%s: %s.", table, pairs))
    }
  }
  if (length(said) > 0L) {
    sm_inform(
      c(
        "The map used these columns of yours for the ones it needs:",
        bullets(cli_escape(said), "*"),
        "i" = "Give {.arg column_names} to choose the columns yourself."
      ),
      class = "stagemap_message_used_column"
    )
  }
  tables
}

# The words that column_words marks to use, as the help of stage_map() lists them, such as "`name` for `label` and
# `phase` for `stage`".
used_column_words_help <- function() {
  pairs <- unlist(lapply(names(column_words), function(target) {
    use <- column_words[[target]]
    sprintf("`%s` for `%s`", names(use)[use], rep(target, sum(use)))
  }))
  cli::ansi_collapse(pairs, sep2 = " and ", last = " and ")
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
    wanted <- missing_column_matches(rows, inner, function(target, others) column_candidate(table, target, others))
    if (length(wanted) > 0L) {
      pairs[[table]] <- wanted
    }
  }
  if (length(pairs) > 0L) {
    paste0("To use your own column names, give ", column_names_code(pairs), ".")
  }
}

# The columns the map once read under another name, by table: each old name, named by itself, gives the new one. An
# old column is named in the unsent-column message with its new name (see inform_unsent_columns()).
renamed_columns <- list(
  cards = c(sub = "subtitle"),
  stages = c(kicker = "overline", file = "snippet_title", code = "snippet", code_lines = "snippet_lines"),
  moments = c(kicker = "overline", file = "snippet_title", code = "snippet", code_lines = "snippet_lines"),
  links = c(step = "moment"),
  changes = c(step = "moment"),
  zones = c(note = "text")
)

# Says which columns of the tables one call was given are not sent although they look meant to be, once for each table:
# a column whose name is nearly one of the table's columns that the table lacks, or is its old name (renamed_columns),
# and every column of `changes` that the
# map does not read, since that table only changes cards. Any other column the map has no field for is kept in R without
# a word. A column `focus_column` names is passed over in the tables it is sent from (see focus_tables()), and a
# reserved name has its own message (see inform_reserved_columns()). `tables` is a named list; an item that is not a
# data frame is passed over.
inform_unsent_columns <- function(tables, focus_column = NULL) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_string(focus_column, min.chars = 1L, null.ok = TRUE)
  for (table in intersect(names(tables), map_table_names)) {
    if (!is.data.frame(tables[[table]])) {
      next
    }
    columns <- names(tables[[table]])
    known <- used_columns(table)
    sent <- if (table %in% focus_tables(focus_column)) focus_column
    free <- setdiff(columns, c(known, reserved_in(table), sent))
    missing <- setdiff(known, columns)
    meant <- vapply(
      free,
      function(column) {
        old <- unname(renamed_columns[[table]][column])
        if (length(old) == 1L && !is.na(old) && old %in% missing) {
          return(old)
        }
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
        code <- column_names_code(stats::setNames(list(stats::setNames(column, meant[[column]])), table))
        give <- cli::format_inline("{.code {x}}", .envir = list2env(list(x = code), parent = baseenv()))
        if (identical(unname(renamed_columns[[table]][column]), meant[[column]])) {
          return(paste0(
            cli::format_inline(
              "The map reads {.field {column}} as {.field {meant[[column]]}} now. Rename it, or give "
            ),
            give,
            "."
          ))
        }
        paste0(
          cli::format_inline("Did you mean {.field {meant[[column]]}}? Rename {.field {column}}, or give "),
          give,
          "."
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
        if (table == "changes") c("i" = "A moment changes a card through the columns {.field {known}}."),
        stats::setNames(cli_escape(unname(hints)), rep("i", length(hints)))
      ),
      class = "stagemap_message_unsent_column"
    )
  }
  invisible(NULL)
}
