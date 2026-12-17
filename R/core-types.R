# What each field type of the engine's contract accepts and how it is written. Callers: convert_problems() and
# convert_json(). The types are the contract's own (string, id, markdown, scalar, number, boolean, enum,
# words, ids, date and icon); object, list and any (the contract's `json`) are handled by the converter itself.
# A rule has four parts, each a function of the values `x` and the field's `spec`:
#   ok(x, spec)    does x have an accepted class?
#   bad(x, spec)   which non-missing values are not accepted? (a logical vector the length of x)
#   want(spec)     the accepted values in words, for a message
#   to(x)          x as the vector that goes into the JSON

# Numbers become text without exponents or padding: as.character(1e5) is "1e+05", which would break an id.
as_text <- function(x) {
  if (is.numeric(x)) {
    out <- vapply(
      as.numeric(x),
      function(v) if (is.na(v)) NA_character_ else format(v, scientific = FALSE, trim = TRUE, digits = 15),
      ""
    )
    return(out)
  }
  as.character(x)
}

# TRUE for each value of `x` (text, a factor or anything as.character() takes) that is blank: empty, or only white
# space as JavaScript's trim() reads it (Unicode spaces, the no-break space and the byte order mark included), so R
# calls blank what the engine does. NA is not blank. Callers: id_bad(), blank_cells(), column_ids() and
# text_or_na().
blank_pattern <- paste0("(*UCP)^[\\s\\p{Z}", "\ufeff", "]*$")

is_blank_text <- function(x) {
  # Marked as UTF-8 where it is, so a C locale reads the no-break space as one (see utf8_marked()).
  text <- as.character(x)
  if (length(text) == 0L) {
    return(logical())
  }
  text <- mark_utf8(text)
  # The byte order mark is written as itself, so the pattern is UTF-8 and PCRE reads it in UTF mode.
  !is.na(text) & grepl(blank_pattern, text, perl = TRUE)
}

# The words of each string of `x`, as a list: split at white space, the no-break space included, and with `commas` at
# commas too, as the engine splits a string of words. Callers: normalise_class() and prepare_frame().
split_words <- function(x, commas = FALSE) {
  checkmate::assert_character(x)
  checkmate::assert_flag(commas)
  # The byte order mark is written as itself, so the pattern is UTF-8 and PCRE reads it in UTF mode.
  at <- paste0("(*UCP)[\\s\\p{Z}", "\ufeff", if (commas) ",", "]+")
  lapply(strsplit(mark_utf8(x), at, perl = TRUE), function(words) words[nzchar(words)])
}

# A number from 2^53 on is not exact in R: it was rounded before the package saw it, so two ids can become one, or an
# id can stop matching the one it came from. Callers: id_bad() and large_id_hint().
too_large_id <- function(x) {
  if (!is.numeric(x)) {
    return(rep(FALSE, length(x)))
  }
  is.finite(x) & abs(x) >= 2^53
}

# What to add to the refusal of the values `x` when the first is a number too large to be an id; else "". Callers:
# vector_problems() and check_id_values().
large_id_hint <- function(x) {
  if (length(x) > 0L && too_large_id(x[[1L]])) " A number this large is not exact in R: give the ids as text." else ""
}

# The one rule for an id, in a table and in an argument: text that is not blank, or a whole number below 2^53 (the
# check on a number is not capped at the largest integer, as checkmate's integerish checks are). A factor is its text.
# `id_bad()` says which non-missing values of a column are not ids; `check_id_values()` and `assert_id_values()` judge
# an argument.
id_bad <- function(x) {
  if (is.numeric(x)) {
    return(!is.finite(x) | x != round(x) | too_large_id(x))
  }
  is_blank_text(x)
}

# `TRUE` when `x` is a vector of ids, none missing (`len` is the length it must have, `NULL` for any, zero included);
# else why not, in checkmate's wording.
check_id_values <- function(x, len = NULL) {
  if (is.factor(x)) {
    x <- as.character(x)
  }
  if (!is.character(x) && !is.numeric(x)) {
    return(sprintf("Must be text or whole numbers, not '%s'", class(x)[[1]]))
  }
  if (!is.null(len) && length(x) != len) {
    return(sprintf("Must have length %d, but has length %d", len, length(x)))
  }
  if (anyNA(x)) {
    return(sprintf("Contains missing values (element %d)", which(is.na(x))[[1]]))
  }
  bad <- which(id_bad(x))
  if (length(bad) > 0L) {
    out <- sprintf("Element %d is not an id: an id is text that is not blank, or a whole number", bad[[1]])
    # Checkmate ends its message with a full stop, so the hint gives up its own.
    hint <- sub("[.]$", "", large_id_hint(x[bad]))
    return(if (nzchar(hint)) paste0(out, ".", hint) else out)
  }
  TRUE
}

# Stops, with checkmate's own error, unless `x` is ids (see check_id_values()); `null_ok` lets `NULL` pass. `label`
# names the argument; `call`, when given, is the function the user called, named in the error in place of this helper.
assert_id_values <- function(x, label, len = NULL, null_ok = FALSE, call = NULL) {
  checkmate::assert_string(label, min.chars = 1L)
  checkmate::assert_count(len, null.ok = TRUE)
  checkmate::assert_flag(null_ok)
  checkmate::assert_environment(call, null.ok = TRUE)
  found <- if (null_ok && is.null(x)) TRUE else check_id_values(x, len)
  if (is.null(call)) {
    return(checkmate::makeAssertion(x, found, label, NULL))
  }
  with_caller_call(checkmate::makeAssertion(x, found, label, NULL), call)
}

# The engine's blank rule: blank text (see is_blank_text()) in a field a row or the options may leave out is left out,
# as NA is. A required field still refuses it (an id is never blank), and free text keeps it (string, Markdown and the
# lists of words or ids), since there the blank is text the engine reads as nothing. `blank_cells()` says which values
# of `x` (a column or one value of the field `spec`) are such blanks; `blank_as_na()` gives `x` with them as NA, as they
# are written.
blank_cells <- function(x, spec) {
  checkmate::assert_list(spec)
  if (isTRUE(spec$required) || spec$type %in% c("string", "markdown", vector_types)) {
    return(rep(FALSE, length(x)))
  }
  if (!is.character(x) && !is.factor(x)) {
    return(rep(FALSE, length(x)))
  }
  is_blank_text(x)
}

blank_as_na <- function(x, spec) {
  checkmate::assert_list(spec)
  blank <- blank_cells(x, spec)
  if (!any(blank)) {
    return(x)
  }
  x <- as.character(x)
  x[blank] <- NA_character_
  x
}

# The values of a column of the enum field `spec` whose contract values hold TRUE or FALSE, as a list of JSON scalars,
# one per row, so that one column holds booleans and words: TRUE and FALSE, as logicals or as text, become booleans,
# NA becomes null and a word stays a word. Callers: prepare_frame() and prepare_field().
enum_cells <- function(x, spec) {
  checkmate::assert_list(spec)
  text <- as.character(x)
  lapply(text, function(value) {
    if (is.na(value)) {
      jsonlite::unbox(NA)
    } else if (value %in% as.character(spec$flags)) {
      jsonlite::unbox(as.logical(value))
    } else {
      jsonlite::unbox(value)
    }
  })
}

date_pattern <- "^[0-9]{4}-[0-9]{2}-[0-9]{2}$"

# TRUE for a `Date` or a date-time (`POSIXct` or `POSIXlt`).
is_date_value <- function(x) {
  inherits(x, c("Date", "POSIXt"))
}

# The field types that hold a vector, always written as a JSON array, even with one item.
vector_types <- c("words", "ids")

type_rules <- list(
  string = list(
    ok = function(x, spec) is.character(x) || is.factor(x) || is.numeric(x),
    bad = function(x, spec) rep(FALSE, length(x)),
    want = function(spec) "text (a character vector, a factor or numbers)",
    to = function(x) as_text(x)
  ),
  # A reference to a row (a card, a stage, a kind): text that is not blank. A number is accepted too, when it is whole,
  # and written as text, so that 7 and "7" are the same id and a join on it holds.
  id = list(
    ok = function(x, spec) is.character(x) || is.factor(x) || is.numeric(x),
    bad = function(x, spec) id_bad(x),
    want = function(spec) "an id (text that is not blank, or a whole number)",
    to = function(x) as_text(x)
  ),
  # Text the engine reads as inline or block Markdown: a string, never a number.
  markdown = list(
    ok = function(x, spec) is.character(x) || is.factor(x),
    bad = function(x, spec) rep(FALSE, length(x)),
    want = function(spec) "text (a character vector or a factor)",
    to = function(x) as.character(x)
  ),
  # A word, a number or a date that is shown as it is (a label can be a year); written as text, so that joins on it
  # hold. A date is written as ISO text: a `Date` as "2026-03-02", a date-time as "2026-03-02T09:30:00" in its own
  # time zone.
  scalar = list(
    ok = function(x, spec) is.character(x) || is.factor(x) || is.numeric(x) || is_date_value(x),
    bad = function(x, spec) if (is.numeric(x) && !is_date_value(x)) !is.finite(x) else rep(FALSE, length(x)),
    want = function(spec) "text, a finite number or a date",
    to = function(x) {
      if (inherits(x, "Date")) {
        format(x, "%Y-%m-%d")
      } else if (inherits(x, "POSIXt")) {
        format(x, "%Y-%m-%dT%H:%M:%S")
      } else {
        as_text(x)
      }
    }
  ),
  # A size or a measure the engine draws with: a number, never text. The engine applies its own limits.
  number = list(
    ok = function(x, spec) is.numeric(x),
    bad = function(x, spec) !is.finite(x),
    want = function(spec) "a finite number",
    to = function(x) as.numeric(x)
  ),
  # A count the engine draws with, such as a most number of rows: a whole number, never text.
  integer = list(
    ok = function(x, spec) is.numeric(x),
    bad = function(x, spec) !is.finite(x) | x != round(x),
    want = function(spec) "a whole number",
    to = function(x) as.integer(x)
  ),
  boolean = list(
    ok = function(x, spec) is.logical(x),
    bad = function(x, spec) rep(FALSE, length(x)),
    want = function(spec) "TRUE or FALSE",
    to = function(x) as.logical(x)
  ),
  # A set of words. Where the contract's values hold TRUE or FALSE beside words, a logical value is taken too, and
  # TRUE and FALSE (or their text) are written as JSON booleans: see enum_cells().
  enum = list(
    ok = function(x, spec) is.character(x) || is.factor(x) || (length(spec$flags) > 0L && is.logical(x)),
    bad = function(x, spec) !(as.character(x) %in% spec$values),
    want = function(spec) {
      shown <- ifelse(spec$values %in% as.character(spec$flags), spec$values, paste0("\"", spec$values, "\""))
      paste0("one of ", paste(shown, collapse = ", "))
    },
    to = function(x) as.character(x)
  ),
  # Plain words, always written as a JSON array, even with one word. `values` limit them, when the spec has them.
  words = list(
    ok = function(x, spec) is.character(x) || is.factor(x),
    bad = function(x, spec) {
      if (is.null(spec$values)) rep(FALSE, length(x)) else !(as.character(x) %in% spec$values)
    },
    want = function(spec) {
      if (is.null(spec$values)) {
        "words (text)"
      } else {
        paste0("words from ", paste0("\"", spec$values, "\"", collapse = ", "))
      }
    },
    to = function(x) as.character(x)
  ),
  date = list(
    ok = function(x, spec) inherits(x, "Date") || is.character(x),
    bad = function(x, spec) !inherits(x, "Date") & !grepl(date_pattern, as.character(x)),
    want = function(spec) "a Date, or text like \"2026-03-02\"",
    to = function(x) if (inherits(x, "Date")) format(x, "%Y-%m-%d") else as.character(x)
  ),
  # The name of one of the engine's icons. R accepts any text here; stage_map() checks it against sm_icon_names().
  icon = list(
    ok = function(x, spec) is.character(x) || is.factor(x),
    bad = function(x, spec) rep(FALSE, length(x)),
    want = function(spec) "the name of an icon (text)",
    to = function(x) as.character(x)
  ),
  # Ids, always a JSON array. An id is text or a whole number, written as text.
  ids = list(
    ok = function(x, spec) is.character(x) || is.factor(x) || is.numeric(x),
    bad = function(x, spec) id_bad(x),
    want = function(spec) "ids (text that is not blank, or whole numbers)",
    to = function(x) as_text(x)
  )
)
