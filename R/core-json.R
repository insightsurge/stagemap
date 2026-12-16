# The data converter, second half: the JSON. Callers: sm_widget() (the map's data) and sm_send() (the data of a
# command). convert_json() writes the JSON the engine reads, and it is the only place that does: rows for data frames,
# ids as text, NA as null, scalars unboxed because the spec says they are scalars (never because they have length
# one), objects and lists inside rows shaped the same way at any depth, an object that is already `json` embedded as
# it is, and every "<" escaped. The text is UTF-8, in a C locale too (see utf8_marked()). Call it after
# convert_problems() found nothing.

# The helpers below run once per column, row or value and are reached only from convert_prepare(), which asserts its
# own inputs, so they do not repeat the assertions.

# Returns the names of a container to keep: those the spec has a field for. An unknown column of a data frame is left
# out of what is sent, quietly: it stays in the R data (`sm_widget_data()`), for the functions that read the map in R
# and for Shiny events, so a table with many columns draws without a warning (inform_unsent_columns() says which look
# meant to be sent). An unknown name inside an object or a record (a misspelt option) is noted in `dropped`, an
# environment filled while converting, for one warning; the row number is left out of the path so that every row of a
# column adds to one entry. `what` is "column" for a data frame and "name" for an object.
drop_unknown <- function(found, spec_fields, label, dropped, what = "name") {
  unknown <- setdiff(found, names(spec_fields))
  if (length(unknown) == 0L) {
    return(found)
  }
  if (!identical(what, "column")) {
    key <- gsub("\\[[0-9]+\\]", "", label)
    if (!nzchar(key)) {
      key <- "."
    }
    seen <- dropped$items[[key]]
    dropped$items[[key]] <- list(names = union(seen$names, unknown), valid = names(spec_fields), what = what)
  }
  intersect(found, names(spec_fields))
}

# Data with no spec (a command's data, or a column the spec lacks). Length-one atomic values become scalars unless
# wrapped in I(); a named vector is an object; a `json` object is kept as it is.
prepare_any <- function(x) {
  if (inherits(x, "json")) {
    x
  } else if (is.data.frame(x)) {
    x[] <- lapply(x, function(column) if (is.list(column)) lapply(column, prepare_any) else column)
    x
  } else if (is.list(x)) {
    lapply(x, prepare_any)
  } else if (is.atomic(x) && !is.null(names(x)) && !inherits(x, "AsIs")) {
    lapply(as.list(x), prepare_any)
  } else if (inherits(x, "scalar")) {
    x
  } else if (is.atomic(x) && length(x) == 1L && !inherits(x, "AsIs")) {
    jsonlite::unbox(if (is.factor(x)) as.character(x) else unname(x))
  } else {
    x
  }
}

# One cell of an object, list or words column as it will be written: NULL (null) when the cell is empty.
prepare_cell <- function(cell, spec, label, dropped) {
  if (empty_cell(cell)) NULL else prepare_field(cell, spec, label, dropped)
}

prepare_frame <- function(x, spec, label, dropped) {
  frame <- as.data.frame(x, stringsAsFactors = FALSE)
  keep <- drop_unknown(names(frame), spec$fields, label, dropped, what = "column")
  frame <- frame[keep]
  for (name in keep) {
    field <- spec$fields[[name]]
    label_name <- join_path(label, name)
    if (identical(field$type, "any")) {
      next
    }
    if (field$type %in% c("object", "list", vector_types)) {
      cells <- column_cells(frame[[name]])
      frame[[name]] <- lapply(seq_along(cells), function(i) {
        cell <- cells[[i]]
        if (name %in% spaced_word_columns && !empty_cell(cell)) {
          cell <- as.character(unlist(split_words(as.character(cell), commas = TRUE)))
        }
        prepare_cell(cell, field, sprintf("%s[%d]", label_name, i), dropped)
      })
    } else if (identical(field$type, "enum") && length(field$flags) > 0L) {
      frame[[name]] <- enum_cells(blank_as_na(frame[[name]], field), field)
    } else {
      frame[[name]] <- type_rules[[field$type]]$to(blank_as_na(frame[[name]], field))
    }
  }
  frame
}

prepare_field <- function(x, spec, label, dropped) {
  switch(
    spec$type,
    any = prepare_any(x),
    object = {
      written <- prepare_object(as.list(x), spec$fields, label, dropped)
      # An object with nothing in it is {}: R writes an empty list as [].
      if (length(written) == 0L) structure("{}", class = "json") else written
    },
    list = if (is_records(x)) {
      lapply(seq_along(x), function(i) {
        prepare_object(as.list(x[[i]]), spec$fields, sprintf("%s[%d]", label, i), dropped)
      })
    } else {
      prepare_frame(x, spec, label, dropped)
    },
    words = ,
    ids = type_rules[[spec$type]]$to(x),
    {
      # A blank optional value is left out (see blank_cells()); prepare_object() drops the NULL.
      if (any(blank_cells(x, spec))) {
        return(NULL)
      }
      if (identical(spec$type, "enum") && length(spec$flags) > 0L) {
        return(enum_cells(x, spec)[[1L]])
      }
      jsonlite::unbox(unname(type_rules[[spec$type]]$to(x)))
    }
  )
}

prepare_object <- function(value, fields, label, dropped) {
  keep <- drop_unknown(names(value), fields, label, dropped)
  out <- lapply(keep, function(name) {
    if (is.null(value[[name]])) {
      return(NULL)
    }
    prepare_field(value[[name]], fields[[name]], join_path(label, name), dropped)
  })
  names(out) <- keep
  out[!vapply(out, is.null, logical(1))]
}

# `value` prepared for writing: it follows the spec and drops what the spec lacks (a name inside an object, with one
# warning; a column of a data frame, quietly); with NULL for `fields` it takes any value as it is (a command's data).
# Not yet text, so a caller can put it inside a larger tree.
convert_prepare <- function(value, fields = NULL, path = "", call = rlang::caller_env()) {
  checkmate::assert_list(fields, names = "named", null.ok = TRUE)
  checkmate::assert_string(path)
  checkmate::assert_environment(call)
  dropped <- new.env(parent = emptyenv())
  dropped$items <- list()
  prepared <- if (is.null(fields)) {
    prepare_any(value)
  } else {
    prepare_object(as.list(value), fields, path, dropped)
  }
  if (length(dropped$items) > 0L) {
    warn_dropped(dropped, call)
  }
  prepared
}

# In a C or POSIX locale R knows no letter beyond ASCII: text read or typed there has no declared encoding, and
# converting it writes each such byte as "<c3>". There, returns `x` (a value or a tree of them) with every string that
# is valid UTF-8 marked as such, names and factor levels included; the bytes do not change. In any other locale,
# returns `x` as it is. Callers: write_json() and sm_code().
utf8_marked <- function(x) {
  if (Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX")) mark_utf8(x) else x
}

# One step of utf8_marked(), which takes any value, so there is nothing to assert. A list is walked without its class,
# so no method of the class changes what is inside it.
mark_utf8 <- function(x) {
  if (is.list(x)) {
    out <- unclass(x)
    out[] <- lapply(out, mark_utf8)
    oldClass(out) <- oldClass(x)
    x <- out
  } else if (is.character(x)) {
    Encoding(x)[Encoding(x) == "unknown" & validUTF8(x)] <- "UTF-8"
  } else if (is.factor(x)) {
    attr(x, "levels") <- mark_utf8(levels(x))
  }
  if (!is.null(attr(x, "names"))) {
    attr(x, "names") <- mark_utf8(attr(x, "names"))
  }
  x
}

# Prepared data as JSON text (class "json").
write_json <- function(prepared) {
  json <- jsonlite::toJSON(
    utf8_marked(prepared),
    dataframe = "rows",
    auto_unbox = FALSE,
    na = "null",
    null = "null",
    digits = NA,
    rownames = FALSE,
    keep_vec_names = FALSE,
    json_verbatim = TRUE
  )
  structure(gsub("<", "\\u003c", as.character(json), fixed = TRUE), class = "json")
}

# `value` as JSON text (class "json"), by convert_prepare() and write_json().
convert_json <- function(value, fields = NULL, path = "", call = rlang::caller_env()) {
  write_json(convert_prepare(value, fields, path, call))
}
