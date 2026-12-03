# The recipe builder of the recipes app (app.R): rows read from a paste or a file, added to the tables of a recipe's
# parts, and what is wrong with them in a reader's words. Plain functions, sourced into the environment of recipes.R.
# Nothing here evaluates what a user typed: every value stays data, and the code written from it quotes it.
#
# A problem is list(problem = <what is wrong>, fix = <what to do>); a function that reads or edits gives either its
# result or list(problem, fix).

# The most rows a table holds, the most bytes of a pasted text or an uploaded file, the most bytes of a column name
# (R does not parse a name much longer), and the most unknown ids of one column that are listed one by one.
builder_max_rows <- 1000L
builder_max_bytes <- 1024L * 1024L
builder_max_name <- 200L
builder_max_listed <- 20L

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
# tabs (as a spreadsheet copies them), commas or semicolons. Every cell stays text; an empty one is NA. A data frame,
# or a problem.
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
  # A line that holds only separators, spaces or empty quotes is no line.
  filled <- grep("^(?:[ \t,;]|\"\")*$", lines, perl = TRUE, invert = TRUE, useBytes = TRUE)
  if (length(filled) < 2L) {
    return(builder_no_rows())
  }
  header <- lines[[filled[[1L]]]]
  # Tabs as a spreadsheet copies them, else commas, else semicolons, as spreadsheets in many countries save a CSV.
  sep <- Find(function(mark) grepl(mark, header, fixed = TRUE), c("\t", ",", ";"))
  if (is.null(sep)) {
    return(builder_problem(
      "The first line has no tab, comma or semicolon, so it is read as a single column.",
      "Copy at least two columns from the spreadsheet, or separate the names with commas, such as id,label."
    ))
  }
  records <- builder_records(paste(lines[filled[[1L]]:length(lines)], collapse = "\n"), sep)
  if (builder_failed(records)) {
    return(records)
  }
  if (length(records) < 2L) {
    return(builder_no_rows())
  }
  cells <- lengths(records)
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
  values <- matrix(unlist(records[-1L], use.names = FALSE), ncol = cells[[1L]], byrow = TRUE)
  values[!nzchar(values)] <- NA_character_
  columns <- lapply(seq_len(ncol(values)), function(k) values[, k])
  names(columns) <- records[[1L]]
  builder_check_rows(structure(columns, class = "data.frame", row.names = .set_row_names(nrow(values))))
}

builder_no_rows <- function() {
  builder_problem("There are no rows to add.", "Give the column names on the first line and at least one row under it.")
}

# The records of `text` (lines ending "\n" or not), each the character vector of its cells, those with nothing in them
# left out. A quotation mark opens a quoted cell only at the start of a cell (spaces may come before it), and the cell
# is quoted when a mark that is not doubled closes it at its end; anywhere else a mark is text, so 8" stays 8". Cells
# outside quotes lose the spaces around them. A problem when a mark that opens a cell is never closed.
builder_records <- function(text, sep) {
  checkmate::assert_string(text)
  checkmate::assert_choice(sep, c("\t", ",", ";"))
  mark <- if (identical(sep, "\t")) "\\t" else sep
  quoted <- " *\"(?>[^\"]++|\"\")*+\" *"
  # One cell and what ends it: a quoted one, or else everything up to the next separator or line end.
  cell <- sprintf("(?:%s(?=[%s\\n])|[^%s\\n]*+)[%s\\n]", quoted, mark, mark, mark)
  text <- paste0(sub("\n+$", "", text, useBytes = TRUE), "\n")
  # Bytes throughout: the marks, separators and line ends are ASCII, and places counted in characters are slow.
  Encoding(text) <- "bytes"
  found <- regmatches(text, gregexpr(cell, text, perl = TRUE, useBytes = TRUE))[[1L]]
  Encoding(found) <- "bytes"
  size <- nchar(found, type = "bytes")
  body <- substr(found, 1L, size - 1L)
  last <- substr(found, size, size) == "\n"
  whole <- grepl(sprintf("^%s$", quoted), body, perl = TRUE, useBytes = TRUE)
  opened <- which(!whole & grepl("^ *\"", body, perl = TRUE, useBytes = TRUE))
  if (length(opened) > 0L && builder_unclosed(text, cumsum(size)[opened] - size[opened] + 1L)) {
    return(builder_problem(
      "A quotation mark is opened and not closed.",
      "Close it, or double it inside a quoted cell."
    ))
  }
  inner <- sub("^ *\"", "", sub("\" *$", "", body[whole], useBytes = TRUE), useBytes = TRUE)
  body[whole] <- gsub("\"\"", "\"", inner, fixed = TRUE, useBytes = TRUE)
  body[!whole] <- gsub("^[ \t]+|[ \t]+$", "", body[!whole], useBytes = TRUE)
  Encoding(body) <- "UTF-8"
  record <- cumsum(c(TRUE, last[-length(last)]))
  held <- unique(record[nzchar(trimws(body))])
  unname(split(body, record)[held])
}

# TRUE when a quotation mark that opens a cell, at one of the bytes `from` of `text` or after the spaces there, has no
# mark after it that closes it: marks after it pair up (doubled ones), so only a run of an odd length closes.
builder_unclosed <- function(text, from) {
  checkmate::assert_string(text)
  checkmate::assert_numeric(from, lower = 1, min.len = 1L)
  bytes <- charToRaw(text)
  marks <- which(bytes == charToRaw("\""))
  starts <- marks[c(TRUE, diff(marks) != 1L)]
  ends <- marks[c(diff(marks) != 1L, TRUE)]
  odd <- (ends - starts + 1L) %% 2L == 1L
  last_odd <- max(0L, starts[odd])
  # The run each opening mark begins; after it, the rest of that run.
  run <- findInterval(from + 0.5, starts - 0.5)
  run <- ifelse(run >= 1L & from <= ends[pmax(run, 1L)], run, run + 1L)
  rest <- (ends[run] - starts[run]) %% 2L == 1L
  any(!rest & !(last_odd > ends[run]))
}

# Rows as read, or the problem with their names or number.
builder_check_rows <- function(rows) {
  checkmate::assert_data_frame(rows)
  names(rows) <- trimws(names(rows))
  if (any(!nzchar(names(rows)))) {
    return(builder_problem("A column on the first line has no name.", "Name every column, or leave the empty one out."))
  }
  if (any(nchar(names(rows), type = "bytes") > builder_max_name)) {
    return(builder_problem(
      sprintf("A column name on the first line is longer than %d characters.", builder_max_name),
      "Shorten it, or check that the first line holds the column names."
    ))
  }
  twice <- unique(names(rows)[duplicated(names(rows))])
  if (length(twice) > 0L) {
    return(builder_problem(
      sprintf("The first line names the column %s twice.", builder_quote(twice[[1L]])),
      "Keep one of the two."
    ))
  }
  if (nrow(rows) == 0L) {
    return(builder_no_rows())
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
    # Text becomes a number only when the number is written the same: "020" is an id, not 20.
    if (
      all(is.na(number) == is.na(new)) && (is.numeric(new) || all(as_text(number) == as.character(new), na.rm = TRUE))
    ) {
      number
    }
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
# The functions of recipes.R, sourced into the same environment.
# nolint start: object_usage_linter.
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
  fn <- builder_call_of(name)
  tryCatch(
    {
      # Rows for the main table of a call that is out, because its last row was removed or it was taken out, bring back
      # what went with it (its other tables, columns and arguments) before the table is set.
      if (nrow(table) > 0L && identical(unname(recipe_primary[fn]), name) && !is.null(parts$parked[[fn]])) {
        parts <- recipe_add_call(parts, fn)
      }
      # An optional table that comes back keeps every value that went with it, such as the kind of each link: one it
      # does not name yet is told as a mistake, not dropped.
      record <- if (nrow(table) > 0L && name %in% names(recipe_optional_tables)) parts$parked[[name]]
      if (!is.null(record)) {
        parts <- recipe_unpark_columns(parts, record$columns, record$order)
        parts$parked[[name]] <- NULL
        if (length(parts$parked) == 0L) {
          parts$parked <- NULL
        }
      }
      recipe_set_table(parts, fn, name, table)
    },
    error = function(error) {
      builder_problem(cli::ansi_strip(conditionMessage(error)), "Change the rows and try again.")
    }
  )
}

# nolint end

# `rows` with a column that names a field of the table `name` in other capitals, such as ID, named as the field is.
builder_headers <- function(rows, name) {
  checkmate::assert_data_frame(rows)
  checkmate::assert_choice(name, map_table_names)
  fields <- names(builder_fields(name))
  for (i in which(!names(rows) %in% fields)) {
    field <- fields[tolower(fields) == tolower(names(rows)[[i]])]
    if (length(field) == 1L && !field %in% names(rows)) {
      names(rows)[[i]] <- field
    }
  }
  rows
}

# The columns the engine needs in the table `name`.
builder_needed <- function(name) {
  checkmate::assert_choice(name, map_table_names)
  fields <- builder_fields(name)
  names(fields)[vapply(fields, function(field) field$required, logical(1))]
}

# The one of `columns` that is likely the needed column `needed` misspelt, or NULL: a column the table `name` has no
# field for, a letter or two away.
builder_misspelt <- function(needed, columns, name) {
  checkmate::assert_string(needed)
  checkmate::assert_character(columns)
  checkmate::assert_choice(name, map_table_names)
  others <- setdiff(columns, names(builder_fields(name)))
  others <- others[abs(nchar(others) - nchar(needed)) <= 2L]
  if (length(others) == 0L) {
    return(NULL)
  }
  far <- utils::adist(tolower(needed), tolower(others))[1L, ]
  if (min(far) <= max(1L, nchar(needed) %/% 3L)) others[[which.min(far)]]
}

# `parts` with `rows` added to the table `name`, or in its place when `replace` is TRUE; or a problem.
builder_add <- function(parts, name, rows, replace = FALSE) {
  checkmate::assert_list(parts)
  checkmate::assert_choice(name, map_table_names)
  checkmate::assert_data_frame(rows, min.rows = 1L)
  checkmate::assert_flag(replace)
  typed <- builder_type(builder_headers(rows, name), name)
  if (builder_failed(typed)) {
    return(typed)
  }
  old <- parts$tables[[name]]
  # Statuses the recipe only renames in an argument become rows, so that adding one more keeps their names.
  named <- parts$args$statuses
  if (identical(name, "statuses") && !is.data.frame(old) && is.character(named)) {
    old <- data.frame(id = names(named), label = unname(named))
  }
  # Rows without a needed column, added under rows that have it, would be blank there: the first line is at fault.
  if (!replace && is.data.frame(old) && nrow(old) > 0L) {
    lacking <- setdiff(intersect(builder_needed(name), names(old)), names(typed))
    if (length(lacking) > 0L) {
      near <- builder_misspelt(lacking[[1L]], names(typed), name)
      return(builder_problem(
        sprintf("The first line names no column %s, which every row needs.", builder_quote(lacking[[1L]])),
        if (!is.null(near)) {
          sprintf("Rename %s to %s on the first line.", builder_quote(near), lacking[[1L]])
        } else {
          sprintf("Add a column named %s to the first line of the rows.", lacking[[1L]])
        }
      ))
    }
  }
  table <- if (replace || !is.data.frame(old) || nrow(old) == 0L) typed else builder_bind(old, typed)
  # An empty cards table keeps the columns it has, so a first row without one is still told apart.
  if (identical(name, "cards") && !replace && is.data.frame(old) && nrow(old) == 0L) {
    missing <- setdiff(names(old), c(names(table), builder_needed(name)))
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

# One row of the table `name` from the form's `values` (a named list of strings), without the spaces around them. A
# blank box is left out, but one of the `needed` columns stays, empty, so the row is told as missing it.
builder_row <- function(values, needed = character()) {
  checkmate::assert_list(values, names = "unique")
  checkmate::assert_character(needed, any.missing = FALSE)
  cells <- lapply(values, function(value) {
    text <- if (is.character(value) && length(value) == 1L) trimws(value) else NA_character_
    if (!is.na(text) && nzchar(text)) text else NA_character_
  })
  filled <- !vapply(cells, is.na, logical(1))
  if (!any(filled)) {
    return(builder_problem("The row is empty.", "Fill in at least the needed boxes."))
  }
  structure(cells[filled | names(cells) %in% needed], class = "data.frame", row.names = 1L)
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
  most <- ceiling(nchar(value) / 3)
  # An id that differs in length by more cannot be near, and long ones are not compared: that takes seconds.
  candidates <- candidates[!is.na(candidates)]
  candidates <- candidates[abs(nchar(candidates) - nchar(value)) <= most & nchar(candidates) <= builder_max_name]
  # Two short ids are always near each other: nothing is guessed from them.
  if (length(candidates) == 0L || nchar(value) < 3L) {
    return(NULL)
  }
  far <- utils::adist(tolower(value), tolower(candidates))[1L, ]
  best <- which.min(far)
  # A third of its letters: two letters swapped in a word of five count as two.
  if (far[[best]] <= most) candidates[[best]]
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

# What to do about a table that has no column `needed`.
builder_column_fix <- function(needed, columns, name) {
  checkmate::assert_string(needed)
  near <- builder_misspelt(needed, columns, name)
  if (!is.null(near)) {
    return(sprintf(
      "Rename %s to %s on the first line of the rows, and replace the table.",
      builder_quote(near),
      needed
    ))
  }
  sprintf("Add a column named %s to the first line of the rows, and replace the table.", needed)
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
            builder_column_fix(column, names(table), name)
          ))
        )
        next
      }
      cells <- table[[column]]
      blank <- is.na(cells) | !nzchar(trimws(as.character(cells)))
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

# Words to choose one of: "a", "a or b", "a, b or c".
builder_either <- function(x) {
  checkmate::assert_character(x, min.len = 1L)
  if (length(x) == 1L) {
    return(x)
  }
  paste(paste(x[-length(x)], collapse = ", "), "or", x[length(x)])
}

# What is wrong with a value of a field of the kind `spec` (its type and values), as list(is, fix).
builder_value_words <- function(spec, value) {
  checkmate::assert_list(spec)
  checkmate::assert_string(value)
  if (identical(spec$type, "enum")) {
    near <- builder_nearest(value, spec$values)
    return(list(
      is = sprintf("which is not one of %s", builder_either(spec$values)),
      fix = if (!is.null(near)) {
        sprintf("Did you mean %s? Or leave the cell empty.", builder_quote(near))
      } else {
        sprintf("Use %s, or leave the cell empty.", builder_either(spec$values))
      }
    ))
  }
  if (identical(spec$type, "date")) {
    return(list(
      is = "which is not a date written year-month-day",
      fix = "Write it like 2026-03-02, or leave the cell empty."
    ))
  }
  if (identical(spec$type, "number")) {
    return(list(is = "which is not a number the map can use", fix = "Write a number, or leave the cell empty."))
  }
  list(is = "which the map cannot read", fix = "Change the value, or leave the cell empty.")
}

# Cells that hold what their column cannot, such as a tone or a line that is not one, or a date written another way:
# judged by the engine's own rules for each type of field (type_rules, in the package).
builder_value_problems <- function(tables) {
  checkmate::assert_list(tables)
  out <- list()
  # A status label of only spaces is refused by the package, though the engine's rules take it.
  label <- if (is.data.frame(tables$statuses)) as_text(tables$statuses[["label"]])
  blank <- which(!is.na(label) & !nzchar(trimws(label)))
  if (length(blank) > 0L) {
    out <- list(builder_problem(
      sprintf(
        "%s of statuses %s a blank label.",
        builder_rows_words(blank),
        if (length(blank) == 1L) "has" else "have"
      ),
      "Give the status a word, or leave the cell empty."
    ))
  }
  for (name in intersect(names(tables), map_table_names)) {
    table <- tables[[name]]
    fields <- builder_fields(name)
    for (column in intersect(names(table), names(fields))) {
      spec <- fields[[column]]
      values <- table[[column]]
      rule <- type_rules[[spec$type]]
      # Ids and needed cells have their own words.
      if (is.null(rule) || spec$type %in% c("id", "ids") || is.list(values) || !rule$ok(values, spec)) {
        next
      }
      cells <- as_text(values)
      bad <- !is.na(values) & rule$bad(values, spec)
      for (value in utils::head(unique(cells[bad]), builder_max_listed)) {
        rows <- which(bad & cells == value)
        words <- builder_value_words(spec, value)
        out <- c(
          out,
          list(builder_problem(
            sprintf(
              "%s of %s %s %s in the column %s, %s.",
              builder_rows_words(rows),
              name,
              if (length(rows) == 1L) "has" else "have",
              builder_quote(value),
              column,
              words$is
            ),
            words$fix
          ))
        )
      }
    }
  }
  out
}

# Rows of changes that change the same card at the same step.
builder_twice_problems <- function(tables) {
  checkmate::assert_list(tables)
  changes <- tables$changes
  if (!is.data.frame(changes) || !all(c("step", "card") %in% names(changes))) {
    return(list())
  }
  step <- as_text(changes$step)
  card <- as_text(changes$card)
  key <- ifelse(is.na(step) | is.na(card), NA_character_, paste(step, card, sep = "\r"))
  lapply(utils::head(unique(key[!is.na(key) & duplicated(key)]), builder_max_listed), function(one) {
    rows <- which(key == one)
    builder_problem(
      sprintf(
        "%s of changes change the card %s twice at the step %s.",
        builder_rows_words(rows),
        builder_quote(card[[rows[[1L]]]]),
        builder_quote(step[[rows[[1L]]]])
      ),
      "Keep one row for each card at each step, with all its changes on it."
    )
  })
}

# Arguments of the code that the data no longer fits: the column the lens lists, and the card or the variant an
# argument names.
builder_argument_problems <- function(parts) {
  checkmate::assert_list(parts)
  tables <- parts$tables
  args <- parts$args
  found <- new.env(parent = emptyenv())
  found$out <- list()
  say <- function(problem, fix) found$out <- c(found$out, list(builder_problem(problem, fix)))
  cards <- tables$cards
  lens <- args$lens
  if (is.character(lens) && length(lens) == 1L && !lens %in% names(cards)) {
    say(
      sprintf("The code's lens lists the column %s, which the cards table does not have.", builder_quote(lens)),
      sprintf("Add a column named %s to the cards, or change lens in the code.", lens)
    )
  }
  named <- function(arg, name) {
    value <- as_text(args[[arg]])
    known <- tables[[name]]
    if (length(value) == 1L && is.data.frame(known) && !value %in% as_text(known$id)) {
      say(
        sprintf("The code's %s is %s, which is no %s.", arg, builder_quote(value), builder_one(name)),
        sprintf("Add a %s with that id, or change %s in the code.", builder_one(name), arg)
      )
    }
  }
  named("target", "cards")
  named("variant", "variants")
  lit <- setdiff(as_text(args$highlight$ids), as_text(cards$id))
  if (length(lit) > 0L) {
    say(
      sprintf("The code lights the card %s, which is no card.", builder_quote(lit[[1L]])),
      "Add a card with that id, or take the highlight out of the code."
    )
  }
  found$out
}

# The package's message `text` for a mistake the words above do not fit, without the marks of the console and with a
# table's field said as its row and column.
builder_plain <- function(text) {
  checkmate::assert_string(text)
  text <- cli::ansi_strip(text)
  text <- gsub("\u2716|\u2139|\u2022|`", "", text)
  text <- gsub("The data cannot be turned into what the stage-map engine reads\\.", "", text)
  text <- gsub("([a-z]+)\\$([A-Za-z_]+)\\[([0-9]+)\\]", "row \\3 of \\1, column \\2,", text)
  text <- gsub("([a-z]+)\\$([A-Za-z_]+)", "the column \\2 of \\1", text)
  text <- trimws(gsub("[[:space:]]+", " ", text))
  paste0(toupper(substring(text, 1L, 1L)), substring(text, 2L))
}

# Ids given to more than one row of a table.
builder_duplicate_problems <- function(tables) {
  checkmate::assert_list(tables)
  out <- list()
  for (name in intersect(c(names(stage_map_table_words), "statuses"), names(tables))) {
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
      list(table = "changes", column = "stage", to = "stages"),
      list(table = "changes", column = "step", to = "steps")
    )
  )
  out <- list()
  for (join in joins) {
    column <- if (is.data.frame(tables[[join$table]])) tables[[join$table]][[join$column]]
    target <- tables[[join$to]]
    # Without a stages table, the stages are the ones the cards name. A table of lanes that is not there is made from
    # the cards too, and a table a later call adds may be missing.
    from_cards <- identical(join$to, "stages") && !is.data.frame(target) && !identical(join$table, "cards")
    if (is.null(column) || (!is.data.frame(target) && !from_cards && !join$to %in% c("kinds", "cards"))) {
      next
    }
    known <- if (is.data.frame(target)) {
      as_text(target$id)
    } else if (from_cards) {
      column_ids(tables$cards$stage %||% character(), FALSE)
    } else {
      character()
    }
    split <- isTRUE(join$split)
    unknown <- setdiff(column_ids(column, split), known)
    for (value in utils::head(unknown, builder_max_listed)) {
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
          } else if (from_cards && length(known) > 0L) {
            sprintf("Use a stage the cards name, such as %s, or add a card in that stage.", builder_quote(known[[1L]]))
          } else {
            sprintf("Add a %s with the id %s to the %s table, or change the row.", one, builder_quote(value), join$to)
          }
        ))
      )
    }
    if (length(unknown) > builder_max_listed) {
      out <- c(
        out,
        list(builder_problem(
          sprintf(
            "The column %s of %s has %d more unknown ids.",
            join$column,
            join$table,
            length(unknown) - builder_max_listed
          ),
          "Fix the ones listed; the others are listed after them."
        ))
      )
    }
  }
  c(out, builder_status_problems(tables, "cards"), builder_status_problems(tables, "changes"))
}

# Statuses of the table `name` (cards or changes) that the map does not know.
builder_status_problems <- function(tables, name) {
  checkmate::assert_list(tables)
  checkmate::assert_choice(name, c("cards", "changes"))
  status <- if (is.data.frame(tables[[name]])) tables[[name]]$status
  if (is.null(status)) {
    return(list())
  }
  known <- stage_map_status_ids(list(statuses = tables$statuses))
  cells <- as_text(status)
  lapply(utils::head(setdiff(unique(cells[!is.na(cells)]), known), builder_max_listed), function(value) {
    near <- builder_nearest(value, known)
    rows <- which(cells == value)
    builder_problem(
      sprintf(
        "%s of %s %s the status %s, which is not a status of the map.",
        builder_rows_words(rows),
        name,
        if (length(rows) == 1L) "has" else "have",
        builder_quote(value)
      ),
      if (!is.null(near)) {
        sprintf("Did you mean %s? Or add %s to the statuses table.", builder_quote(near), builder_quote(value))
      } else {
        sprintf("Use %s, or add %s to the statuses table.", builder_list(known), builder_quote(value))
      }
    )
  })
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
    c(
      builder_missing_problems(tables),
      builder_duplicate_problems(tables),
      builder_value_problems(tables),
      builder_join_problems(tables),
      builder_twice_problems(tables),
      builder_argument_problems(parts)
    ),
    error = function(error) list()
  )
  if (length(found) > 0L) {
    return(found)
  }
  list(builder_problem(
    builder_plain(conditionMessage(failure)),
    "Change the row it names: remove it and add it again, or replace the table."
  ))
}
