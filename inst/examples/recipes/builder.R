# The recipe builder of the recipes app (app.R): rows read from a paste or a file, added to the tables of a recipe's
# parts, and what is wrong with them in a reader's words. Plain functions, sourced into the environment of recipes.R.
# Nothing here evaluates what a user typed: every value stays data, and the code written from it quotes it.
#
# A problem is list(problem = <what is wrong>, fix = <what to do>); a function that reads or edits gives either its
# result or list(problem, fix).

# The most rows a table holds, and the most bytes of a pasted text or an uploaded file.
builder_max_rows <- 1000L
builder_max_bytes <- 1024L * 1024L

builder_problem <- function(problem, fix) {
  checkmate::assert_string(problem, min.chars = 1L)
  checkmate::assert_string(fix, min.chars = 1L)
  list(problem = problem, fix = fix)
}

# TRUE for what builder_problem() gives.
builder_failed <- function(x) {
  is.list(x) && !is.data.frame(x) && !is.null(x$problem)
}

# A value shown inside a message, in quotes.
builder_quote <- function(x) {
  checkmate::assert_character(x)
  sprintf("\"%s\"", x)
}

# Words joined as a sentence joins them: "a", "a and b", "a, b and c".
builder_list <- function(x) {
  checkmate::assert_character(x, min.len = 1L)
  if (length(x) == 1L) {
    return(x)
  }
  paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])
}

# --- The tables and their columns ------------------------------------------------------------------------------------

# The engine's fields of the table `name`, from its contract.
builder_fields <- function(name) {
  checkmate::assert_choice(name, map_table_names)
  sm_spec()$fields[[name]]$fields
}

# The columns the one-row form offers for the table `name`: the needed ones, a few that are often wanted, and every
# column the table has already.
builder_columns <- function(name, table = NULL) {
  checkmate::assert_choice(name, map_table_names)
  checkmate::assert_data_frame(table, null.ok = TRUE)
  fields <- builder_fields(name)
  needed <- names(fields)[vapply(fields, function(field) field$required, logical(1))]
  often <- list(
    cards = c("status", "sub"),
    stages = character(),
    lanes = character(),
    statuses = c("label", "tone"),
    links = c("kind", "label"),
    kinds = "line",
    zones = "note",
    steps = "stage",
    changes = c("status", "stage"),
    variants = character()
  )
  unique(c(needed, often[[name]], names(table)))
}

# --- Reading rows ----------------------------------------------------------------------------------------------------

# The rows of a pasted text or a file's text: a header line of column names, then one line a row, cells separated by
# tabs (as a spreadsheet copies them) or commas. Every cell stays text; an empty one is NA. A data frame, or a problem.
builder_read <- function(text) {
  checkmate::assert_string(text, na.ok = FALSE)
  if (!validUTF8(text)) {
    return(builder_problem("The text cannot be read: it is not UTF-8.", "Save the file as CSV in UTF-8 and try again."))
  }
  if (nchar(text, type = "bytes") > builder_max_bytes) {
    return(builder_problem("This is more than 1 MB of text.", "Add the rows in smaller parts."))
  }
  Encoding(text) <- "UTF-8"
  text <- sub("^\ufeff", "", text)
  text <- gsub("\r\n?", "\n", text)
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  filled <- which(nzchar(trimws(lines)))
  if (length(filled) < 2L) {
    return(builder_problem(
      "There are no rows to add.",
      "Give the column names on the first line and at least one row under it."
    ))
  }
  header <- lines[[filled[[1L]]]]
  sep <- if (grepl("\t", header, fixed = TRUE)) "\t" else ","
  if (!grepl(sep, header, fixed = TRUE)) {
    return(builder_problem(
      "The first line has no tab or comma, so it is read as a single column.",
      "Copy at least two columns from the spreadsheet, or separate the names with commas, such as id,label."
    ))
  }
  unclosed <- builder_problem(
    "A quotation mark is opened and not closed.",
    "Close it, or double it inside a quoted cell."
  )
  # A doubled quote counts two, so an odd number of them leaves one open.
  if (sum(utf8ToInt(text) == utf8ToInt("\"")) %% 2L == 1L) {
    return(unclosed)
  }
  # A doubled quote counts two, so an odd number of them leaves one open.
  if (sum(utf8ToInt(text) == utf8ToInt("\"")) %% 2L == 1L) {
    return(builder_problem(
      "A quotation mark is opened and not closed.",
      "Close it, or double it inside a quoted cell."
    ))
  }
  count <- builder_count(text, sep)
  if (builder_failed(count)) {
    return(count)
  }
  rows <- tryCatch(
    utils::read.table(
      text = text,
      sep = sep,
      header = TRUE,
      quote = "\"",
      comment.char = "",
      check.names = FALSE,
      na.strings = "",
      colClasses = "character",
      strip.white = TRUE,
      blank.lines.skip = TRUE,
      encoding = "UTF-8",
      stringsAsFactors = FALSE
    ),
    error = function(error) NULL,
    warning = function(warning) NULL
  )
  if (is.null(rows)) {
    return(builder_problem("These rows cannot be read.", "Check the quotation marks: each one opened needs closing."))
  }
  builder_check_rows(rows)
}

# NULL when every line of `text` has as many cells as its first, and every quoted cell is closed; else the problem.
builder_count <- function(text, sep) {
  checkmate::assert_string(text)
  checkmate::assert_choice(sep, c("\t", ","))
  connection <- textConnection(text, encoding = "UTF-8")
  on.exit(close(connection))
  cells <- utils::count.fields(connection, sep = sep, quote = "\"", comment.char = "", blank.lines.skip = TRUE)
  # A line inside a quoted cell counts as NA; the line that closes it counts the whole row.
  cells <- cells[!is.na(cells)]
  if (length(cells) == 0L) {
    return(builder_problem("These rows cannot be read.", "Check the quotation marks: each one opened needs closing."))
  }
  odd <- which(cells != cells[[1L]])
  if (length(odd) > 0L) {
    found <- cells[[odd[[1L]]]]
    return(builder_problem(
      sprintf(
        "Row %d has %d cell%s, and the first line names %d columns.",
        odd[[1L]] - 1L,
        found,
        if (found == 1L) "" else "s",
        cells[[1L]]
      ),
      "Give every row as many cells as there are columns; put a cell that holds a separator in quotation marks."
    ))
  }
  NULL
}

# Rows as read, or the problem with their names or number.
builder_check_rows <- function(rows) {
  checkmate::assert_data_frame(rows)
  names(rows) <- trimws(names(rows))
  if (any(!nzchar(names(rows)))) {
    return(builder_problem("A column on the first line has no name.", "Name every column, or leave the empty one out."))
  }
  twice <- unique(names(rows)[duplicated(names(rows))])
  if (length(twice) > 0L) {
    return(builder_problem(
      sprintf("The first line names the column %s twice.", builder_quote(twice[[1L]])),
      "Keep one of the two."
    ))
  }
  if (nrow(rows) == 0L) {
    return(builder_problem("There are no rows to add.", "Give at least one row under the column names."))
  }
  if (nrow(rows) > builder_max_rows) {
    return(builder_problem(
      sprintf("That is %d rows; a table holds %d.", nrow(rows), builder_max_rows),
      "Add fewer rows."
    ))
  }
  rows
}

# The rows of the file at `path` (an upload of `size` bytes), or a problem.
builder_read_file <- function(path, size) {
  checkmate::assert_string(path)
  checkmate::assert_number(size, lower = 0)
  if (size > builder_max_bytes) {
    return(builder_problem("The file is larger than 1 MB.", "Upload a smaller file, or paste the rows in parts."))
  }
  unreadable <- builder_problem("The file cannot be read as text.", "Upload a CSV file saved as UTF-8.")
  if (!file.exists(path)) {
    return(unreadable)
  }
  bytes <- readBin(path, "raw", n = builder_max_bytes + 1L)
  if (any(bytes == as.raw(0L))) {
    return(unreadable)
  }
  text <- rawToChar(bytes)
  if (!validUTF8(text)) {
    return(unreadable)
  }
  Encoding(text) <- "UTF-8"
  builder_read(text)
}

# --- Types -----------------------------------------------------------------------------------------------------------

builder_true <- c("true", "t", "yes", "1")
builder_false <- c("false", "f", "no", "0")

# `rows` (text columns) with the columns the engine reads as TRUE or FALSE, or as numbers, made so; the rest stays
# text, so an id such as "007" or the word "NA" keeps its letters. A problem for a cell that is neither.
builder_type <- function(rows, name) {
  checkmate::assert_data_frame(rows)
  checkmate::assert_choice(name, map_table_names)
  fields <- builder_fields(name)
  for (column in intersect(names(rows), names(fields))) {
    type <- fields[[column]]$type
    if (!type %in% c("boolean", "number")) {
      next
    }
    cells <- trimws(as.character(rows[[column]]))
    given <- !is.na(cells) & nzchar(cells)
    value <- if (type == "boolean") {
      ifelse(
        !given,
        NA,
        ifelse(tolower(cells) %in% builder_true, TRUE, ifelse(tolower(cells) %in% builder_false, FALSE, NA))
      )
    } else {
      suppressWarnings(as.numeric(ifelse(given, cells, NA)))
    }
    bad <- which(given & is.na(value))
    if (length(bad) > 0L) {
      return(builder_problem(
        sprintf(
          "Row %d has %s in the column %s, which is not %s.",
          bad[[1L]],
          builder_quote(cells[[bad[[1L]]]]),
          column,
          if (type == "boolean") "TRUE or FALSE" else "a number"
        ),
        if (type == "boolean") "Write TRUE or FALSE, or leave the cell empty." else "Write a number, or leave it empty."
      ))
    }
    rows[[column]] <- if (type == "boolean") as.logical(value) else value
  }
  rows
}

# The column `new` (text, numbers or TRUE and FALSE) made like the column `old`, or both as text when it cannot be.
builder_match <- function(old, new) {
  checkmate::assert_atomic(old)
  checkmate::assert_atomic(new)
  if (identical(class(old), class(new))) {
    return(list(old = old, new = new))
  }
  empty <- all(is.na(new))
  like <- if (inherits(old, "Date")) {
    day <- as.Date(as.character(new), format = "%Y-%m-%d")
    if (all(is.na(day) == is.na(new))) day
  } else if (is.numeric(old) && !is.factor(old)) {
    number <- suppressWarnings(as.numeric(as.character(new)))
    if (all(is.na(number) == is.na(new))) number
  } else if (is.logical(old) && empty) {
    as.logical(new)
  }
  if (!is.null(like)) {
    return(list(old = old, new = like))
  }
  if (all(is.na(old))) {
    return(list(old = rep(NA, length(old)), new = new))
  }
  text <- function(x) if (is.numeric(x) && !is.factor(x)) as_text(x) else as.character(x)
  list(old = text(old), new = text(new))
}

# The rows of `old` followed by those of `new`, with every column of either.
builder_bind <- function(old, new) {
  checkmate::assert_data_frame(old)
  checkmate::assert_data_frame(new)
  columns <- union(names(old), names(new))
  both <- lapply(columns, function(column) {
    first <- if (column %in% names(old)) old[[column]] else rep(NA, nrow(old))
    second <- if (column %in% names(new)) new[[column]] else rep(NA, nrow(new))
    if (is.list(first) || is.list(second)) {
      return(c(as.list(first), as.list(second)))
    }
    matched <- builder_match(first, second)
    if (inherits(matched$old, "Date")) {
      c(matched$old, matched$new)
    } else {
      c(as.vector(matched$old), as.vector(matched$new))
    }
  })
  out <- lapply(both, function(column) if (is.list(column)) I(column) else column)
  names(out) <- columns
  structure(out, class = "data.frame", row.names = .set_row_names(nrow(old) + nrow(new)))
}

# --- Editing the tables ----------------------------------------------------------------------------------------------

# Empty tables to start from.
builder_empty <- function() {
  cards <- data.frame(id = character(), label = character(), stage = character(), lane = character())
  list(tables = list(cards = cards), args = list(title = "Your own map"))
}

# The call that takes the table `name`.
builder_call_of <- function(name) {
  checkmate::assert_choice(name, map_table_names)
  calls <- c(
    cards = "stage_map",
    stages = "stage_map",
    lanes = "stage_map",
    statuses = "stage_map",
    links = "add_links",
    kinds = "add_links",
    zones = "add_zones",
    steps = "add_steps",
    changes = "add_steps",
    variants = "add_variants"
  )
  calls[[name]]
}

# `parts` with `table` as the table `name`, or a problem.
builder_set <- function(parts, name, table) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(name, map_table_names)
  checkmate::assert_data_frame(table)
  if (identical(name, "cards")) {
    parts$tables$cards <- table
    return(parts)
  }
  needs <- c(kinds = "links", changes = "steps")
  if (name %in% names(needs) && nrow(table) > 0L && !is.data.frame(parts$tables[[needs[[name]]]])) {
    return(builder_problem(
      sprintf("The %s table needs %s first.", name, needs[[name]]),
      sprintf("Add rows to the %s table, then add these again.", needs[[name]])
    ))
  }
  if (nrow(table) == 0L && !is.data.frame(parts$tables[[name]])) {
    return(parts)
  }
  tryCatch(
    # recipe_set_table() is in recipes.R, sourced into the same environment.
    recipe_set_table(parts, builder_call_of(name), name, table), # nolint: object_usage_linter.
    error = function(error) {
      builder_problem(cli::ansi_strip(conditionMessage(error)), "Change the rows and try again.")
    }
  )
}

# `parts` with `rows` added to the table `name`, or in its place when `replace` is TRUE; or a problem.
builder_add <- function(parts, name, rows, replace = FALSE) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(name, map_table_names)
  checkmate::assert_data_frame(rows, min.rows = 1L)
  checkmate::assert_flag(replace)
  typed <- builder_type(rows, name)
  if (builder_failed(typed)) {
    return(typed)
  }
  old <- parts$tables[[name]]
  table <- if (replace || !is.data.frame(old) || nrow(old) == 0L) typed else builder_bind(old, typed)
  # An empty cards table keeps the columns it has, so a first row without one is still told apart.
  if (identical(name, "cards") && !replace && is.data.frame(old) && nrow(old) == 0L) {
    missing <- setdiff(names(old), names(table))
    table[missing] <- rep(list(rep(NA_character_, nrow(table))), length(missing))
    table <- table[c(intersect(names(old), names(table)), setdiff(names(table), names(old)))]
  }
  if (nrow(table) > builder_max_rows) {
    return(builder_problem(
      sprintf("That would be %d rows; a table holds %d.", nrow(table), builder_max_rows),
      "Add fewer rows, or replace the table."
    ))
  }
  builder_set(parts, name, table)
}

# `parts` without row number `row` of the table `name`, or a problem.
builder_remove <- function(parts, name, row) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(name, map_table_names)
  table <- parts$tables[[name]]
  if (!is.data.frame(table) || !checkmate::test_int(row, lower = 1L, upper = nrow(table))) {
    return(builder_problem("There is no such row to remove.", "Choose a row of the table."))
  }
  kept <- table[-as.integer(row), , drop = FALSE]
  rownames(kept) <- NULL
  builder_set(parts, name, kept)
}

# One row of the table `name` from the form's `values` (a named list of strings); a blank cell is left empty.
builder_row <- function(values) {
  checkmate::assert_list(values, names = "unique")
  cells <- lapply(values, function(value) {
    if (is.character(value) && length(value) == 1L && !is.na(value) && nzchar(trimws(value))) value else NA_character_
  })
  filled <- !vapply(cells, is.na, logical(1))
  if (!any(filled)) {
    return(builder_problem("The row is empty.", "Fill in at least the needed boxes."))
  }
  structure(cells[filled], class = "data.frame", row.names = 1L)
}

# What names each row of `table` in the list of rows to remove: its number and its id, or its first cell.
builder_row_names <- function(table) {
  checkmate::assert_data_frame(table, null.ok = TRUE)
  if (is.null(table) || nrow(table) == 0L) {
    return(character())
  }
  named <- if ("id" %in% names(table)) table$id else table[[1L]]
  words <- as.character(named)
  words[is.na(words)] <- "(empty)"
  sprintf("%d: %s", seq_len(nrow(table)), words)
}

# --- What is wrong ---------------------------------------------------------------------------------------------------

# One row of a table in words: "card", "link" and so on.
builder_one <- function(name) {
  checkmate::assert_choice(name, map_table_names)
  words <- c(
    cards = "card",
    stages = "stage",
    lanes = "lane",
    statuses = "status",
    links = "link",
    kinds = "kind",
    zones = "zone",
    steps = "step",
    changes = "change",
    variants = "variant"
  )
  words[[name]]
}

# The closest of `candidates` to `value`, when it is close enough to be what was meant; else NULL.
builder_nearest <- function(value, candidates) {
  checkmate::assert_string(value)
  checkmate::assert_character(candidates)
  candidates <- candidates[!is.na(candidates)]
  # Two short ids are always near each other: nothing is guessed from them.
  if (length(candidates) == 0L || nchar(value) < 3L) {
    return(NULL)
  }
  far <- utils::adist(tolower(value), tolower(candidates))[1L, ]
  best <- which.min(far)
  # A third of its letters: two letters swapped in a word of five count as two.
  if (far[[best]] <= ceiling(nchar(value) / 3)) candidates[[best]]
}

# "Row 3" or "Rows 3 and 7".
builder_rows_words <- function(rows) {
  checkmate::assert_integerish(rows, min.len = 1L)
  shown <- as.character(utils::head(rows, 5L))
  if (length(rows) > 5L) {
    shown <- c(shown, "others")
  }
  paste(if (length(rows) == 1L) "Row" else "Rows", builder_list(shown))
}

# Missing columns and empty needed cells.
builder_missing_problems <- function(tables) {
  checkmate::assert_list(tables)
  out <- list()
  for (name in intersect(names(tables), map_table_names)) {
    table <- tables[[name]]
    fields <- builder_fields(name)
    for (column in names(fields)[vapply(fields, function(field) field$required, logical(1))]) {
      if (!column %in% names(table)) {
        out <- c(
          out,
          list(builder_problem(
            sprintf("The %s table has no column %s.", name, builder_quote(column)),
            sprintf("Add a column named %s to the first line of the rows, and replace the table.", column)
          ))
        )
        next
      }
      cells <- table[[column]]
      blank <- is.na(cells) | (fields[[column]]$type == "id" & !nzchar(trimws(as.character(cells))))
      if (any(blank)) {
        rows <- which(blank)
        out <- c(
          out,
          list(builder_problem(
            sprintf(
              "%s of %s %s no %s.",
              builder_rows_words(rows),
              name,
              if (length(rows) == 1L) "has" else "have",
              column
            ),
            sprintf("Remove the row and add it again with its %s filled in.", column)
          ))
        )
      }
    }
  }
  out
}

# Ids given to more than one row of a table.
builder_duplicate_problems <- function(tables) {
  checkmate::assert_list(tables)
  out <- list()
  for (name in intersect(names(stage_map_table_words), names(tables))) {
    ids <- as_text(tables[[name]]$id)
    for (twice in unique(ids[!is.na(ids) & duplicated(ids)])) {
      out <- c(
        out,
        list(builder_problem(
          sprintf(
            "%s of %s have the same id, %s.",
            builder_rows_words(which(ids == twice)),
            name,
            builder_quote(twice)
          ),
          sprintf(
            "Give each %s its own id: remove one of the rows, or add it again under another id.",
            builder_one(name)
          )
        ))
      )
    }
  }
  out
}

# Ids that name a row of another table which is not there, and statuses that are not known.
builder_join_problems <- function(tables) {
  checkmate::assert_list(tables)
  joins <- c(
    stage_map_joins,
    list(
      list(table = "changes", column = "card", to = "cards"),
      list(table = "changes", column = "step", to = "steps")
    )
  )
  out <- list()
  for (join in joins) {
    column <- if (is.data.frame(tables[[join$table]])) tables[[join$table]][[join$column]]
    target <- tables[[join$to]]
    # A table of stages or lanes that is not there is made from the cards; a table a later call adds may be missing.
    if (is.null(column) || (!is.data.frame(target) && !join$to %in% c("kinds", "cards"))) {
      next
    }
    known <- if (is.data.frame(target)) as_text(target$id) else character()
    split <- isTRUE(join$split)
    for (value in setdiff(column_ids(column, split), known)) {
      cells <- as_text(column)
      rows <- which(
        if (split) vapply(cells, function(x) value %in% column_ids(x, TRUE), logical(1)) else cells == value
      )
      near <- builder_nearest(value, known)
      one <- builder_one(join$to)
      out <- c(
        out,
        list(builder_problem(
          sprintf(
            "%s of %s %s %s in the column %s, and no %s has that id.",
            builder_rows_words(unname(rows)),
            join$table,
            if (length(rows) == 1L) "names" else "name",
            builder_quote(value),
            join$column,
            one
          ),
          if (!is.null(near)) {
            sprintf("Did you mean %s? Or add a %s with the id %s.", builder_quote(near), one, builder_quote(value))
          } else {
            sprintf("Add a %s with the id %s to the %s table, or change the row.", one, builder_quote(value), join$to)
          }
        ))
      )
    }
  }
  status <- tables$cards$status
  if (!is.null(status)) {
    known <- stage_map_status_ids(list(statuses = tables$statuses))
    cells <- as_text(status)
    for (value in setdiff(unique(cells[!is.na(cells)]), known)) {
      near <- builder_nearest(value, known)
      out <- c(
        out,
        list(builder_problem(
          sprintf(
            "%s of cards has the status %s, which is not a status of the map.",
            builder_rows_words(which(cells == value)),
            builder_quote(value)
          ),
          if (!is.null(near)) {
            sprintf("Did you mean %s? Or add %s to the statuses table.", builder_quote(near), builder_quote(value))
          } else {
            sprintf("Use %s, or add %s to the statuses table.", builder_list(known), builder_quote(value))
          }
        ))
      )
    }
  }
  out
}

# What is wrong with the data of `parts`, as a list of problems; an empty list when the map builds. The map is the
# judge: only a map that does not build has problems, and one that none of the words below fits is told in the
# package's own.
builder_problems <- function(parts) {
  checkmate::assert_list(parts)
  tables <- parts$tables
  others <- tables[setdiff(names(tables), "cards")]
  if (NROW(tables$cards) == 0L && all(vapply(others, NROW, integer(1)) == 0L)) {
    return(list())
  }
  failure <- tryCatch(
    {
      suppressWarnings(recipe_build(parts)) # nolint: object_usage_linter. From recipes.R, in the same environment.
      NULL
    },
    error = function(error) error
  )
  if (is.null(failure)) {
    return(list())
  }
  found <- tryCatch(
    c(builder_missing_problems(tables), builder_duplicate_problems(tables), builder_join_problems(tables)),
    error = function(error) list()
  )
  if (length(found) > 0L) {
    return(found)
  }
  list(builder_problem(cli::ansi_strip(conditionMessage(failure)), "Change the rows the message names."))
}
