# The surface: what a developer's code can depend on. surface_build() reads it from the package, surface_compare() says
# what changed in a way that is not an addition, surface_stale() says whether the baseline is up to date, and
# surface_accept() writes the baseline, tests/testthat/_surface/baseline.json. Callers: test-surface.R, and
# tools/surface-accept.R and tools/check-release.R, which source this file with the package loaded, so nothing here may
# call testthat.

# An R value as text that every version of R writes the same way.
surface_text <- function(x) {
  checkmate::assert(
    checkmate::check_null(x),
    checkmate::check_atomic(x),
    checkmate::check_data_frame(x),
    checkmate::check_class(x, "call"),
    checkmate::check_class(x, "name")
  )
  if (is.data.frame(x)) {
    return(paste0("a data frame with no rows: ", paste(names(x), collapse = ", ")))
  }
  paste(deparse(x, width.cutoff = 500L), collapse = "")
}

# The arguments of the exported function `fn`, in order, each `list(name, default)`; `default` is NULL for an argument
# with none.
surface_arguments <- function(fn) {
  checkmate::assert_string(fn, min.chars = 1L)
  given <- as.list(formals(getExportedValue("stagemap", fn)))
  lapply(seq_along(given), function(i) {
    # An argument with no default is the empty name.
    none <- is.name(given[[i]]) && !nzchar(as.character(given[[i]]))
    list(name = names(given)[[i]], default = if (!none) surface_text(given[[i]]))
  })
}

# The surface of the package as it is loaded.
surface_build <- function() {
  list(
    functions = lapply(
      stats::setNames(nm = sort(getNamespaceExports("stagemap"), method = "radix")),
      surface_arguments
    ),
    values = lapply(sm_value_lists(), function(one) list(values = as.list(one$values), may_grow = one$may_grow)),
    columns = lapply(sm_column_states(), as.list),
    shiny = lapply(shiny_inputs, function(fields) {
      lapply(fields, function(field) list(type = field$type, empty = surface_text(field$empty)))
    }),
    pick_kinds = lapply(shiny_pick_kinds, as.list)
  )
}

# A surface as the JSON the baseline holds.
surface_json <- function(surface) {
  checkmate::assert_list(surface, names = "unique")
  jsonlite::toJSON(surface, auto_unbox = TRUE, null = "null", pretty = 2)
}

# A surface as it reads back from the baseline, so that two surfaces compare alike whether built or read.
surface_normalise <- function(surface) {
  checkmate::assert_list(surface, names = "unique")
  jsonlite::fromJSON(surface_json(surface), simplifyVector = FALSE)
}

# The baseline at `path`.
surface_read <- function(path) {
  checkmate::assert_file_exists(path)
  jsonlite::fromJSON(path, simplifyVector = FALSE)
}

# Names in a message, each in backticks.
surface_quoted <- function(names) {
  checkmate::assert_character(names, any.missing = FALSE)
  paste0("`", names, "`", collapse = ", ")
}

# What changed in the arguments of the function `fn` that is not an addition. The arguments before `...` (all of them,
# without `...`) are given by position, so they stay as they are; one without `...` may gain arguments at its end. The
# arguments after `...` are given by name, so they may change their order. A new argument needs a default.
surface_compare_arguments <- function(fn, old, new) {
  checkmate::assert_string(fn)
  checkmate::assert_list(old)
  checkmate::assert_list(new)
  name_of <- function(args) vapply(args, function(arg) arg$name, "")
  was <- name_of(old)
  is <- name_of(new)
  where <- sprintf("`%s()`", fn)
  gone <- setdiff(was, is)
  problems <- sprintf("%s: the argument `%s` is gone (removed or renamed).", where, gone)
  dots <- match("...", was)
  before <- function(names) if ("..." %in% names) names[seq_len(match("...", names) - 1L)] else names
  kept <- if (is.na(dots)) before(is)[seq_along(was)] else before(is)
  positional <- if (is.na(dots)) was else before(was)
  if (!identical(kept, positional) && !any(c(positional, if (!is.na(dots)) "...") %in% gone)) {
    problems <- c(
      problems,
      sprintf(
        "%s: the arguments given by position changed from (%s) to (%s): add an argument after `...`, or at the end.",
        where,
        paste(positional, collapse = ", "),
        paste(before(is), collapse = ", ")
      )
    )
  }
  for (name in intersect(was, is)) {
    from <- old[[match(name, was)]]$default
    to <- new[[match(name, is)]]$default
    if (!identical(from, to)) {
      problems <- c(
        problems,
        sprintf("%s: the default of `%s` changed from %s to %s.", where, name, from %||% "none", to %||% "none")
      )
    }
  }
  for (name in setdiff(is, c(was, "..."))) {
    if (is.null(new[[match(name, is)]]$default)) {
      problems <- c(
        problems,
        sprintf("%s: the new argument `%s` has no default, so old calls would fail.", where, name)
      )
    }
  }
  problems
}

# What changed in a list of named values that is not an addition: a list that may grow may gain values.
surface_compare_values <- function(name, old, new) {
  checkmate::assert_string(name)
  checkmate::assert_list(old)
  checkmate::assert_list(new, null.ok = TRUE)
  where <- sprintf("The values of `%s`", name)
  if (is.null(new)) {
    return(sprintf("%s are gone (removed or renamed).", where))
  }
  was <- as.character(unlist(old$values))
  is <- as.character(unlist(new$values))
  gone <- setdiff(was, is)
  added <- setdiff(is, was)
  c(
    if (length(gone) > 0L) sprintf("%s lost %s (removed or renamed).", where, surface_quoted(gone)),
    if (length(added) > 0L && !isTRUE(old$may_grow)) {
      sprintf("%s gained %s, but this list is not one that may grow.", where, surface_quoted(added))
    },
    if (!identical(isTRUE(old$may_grow), isTRUE(new$may_grow))) {
      sprintf("%s changed their mark for whether the list may grow.", where)
    }
  )
}

# What changed in the columns of the table `table` that is not an addition: a free name may become reserved, and a
# reserved one may come into use.
surface_compare_columns <- function(table, old, new) {
  checkmate::assert_string(table)
  checkmate::assert_list(old)
  checkmate::assert_list(new, null.ok = TRUE)
  if (is.null(new)) {
    return(sprintf("The table `%s` is gone (removed or renamed).", table))
  }
  problems <- character()
  for (column in names(old)) {
    from <- old[[column]]
    to <- new[[column]]
    if (is.null(to)) {
      problems <- c(
        problems,
        sprintf("The column `%s$%s` was %s and is now free (removed or renamed).", table, column, from)
      )
    } else if (!identical(from, to) && !(identical(from, "reserved") && identical(to, "in use"))) {
      problems <- c(problems, sprintf("The column `%s$%s` changed from %s to %s.", table, column, from, to))
    }
  }
  for (column in setdiff(names(new), names(old))) {
    if (!identical(new[[column]], "reserved")) {
      problems <- c(
        problems,
        sprintf(
          "The column `%s$%s` was free and is now %s: a developer's own column of that name would be read. %s",
          table,
          column,
          new[[column]],
          "A name is reserved first, and comes into use later."
        )
      )
    }
  }
  problems
}

# What changed in the fields of the Shiny input `input` that is not an addition.
surface_compare_fields <- function(input, old, new) {
  checkmate::assert_string(input)
  checkmate::assert_list(old)
  checkmate::assert_list(new, null.ok = TRUE)
  where <- sprintf("`input$<id>_%s`", input)
  if (is.null(new)) {
    return(sprintf("The input %s is gone (removed or renamed).", where))
  }
  unlist(lapply(names(old), function(field) {
    was <- old[[field]]
    is <- new[[field]]
    if (is.null(is)) {
      return(sprintf("%s: the field `%s` is gone (removed or renamed).", where, field))
    }
    c(
      if (!identical(was$type, is$type)) {
        sprintf("%s: the type of `%s` changed from %s to %s.", where, field, was$type, is$type)
      },
      if (!identical(was$empty, is$empty)) {
        sprintf("%s: the empty value of `%s` changed from %s to %s.", where, field, was$empty, is$empty)
      }
    )
  }))
}

# What changed from the surface `old` to the surface `new` that is not an addition, in plain words; `character(0)` when
# `new` only adds. Both are surfaces as surface_normalise() or surface_read() give them.
surface_compare <- function(old, new) {
  checkmate::assert_list(old, names = "unique")
  checkmate::assert_list(new, names = "unique")
  each <- function(part, compare) unlist(lapply(names(old[[part]]), compare))
  problems <- c(
    each("functions", function(fn) {
      if (is.null(new$functions[[fn]])) {
        return(sprintf("The function `%s()` is gone (removed or renamed).", fn))
      }
      surface_compare_arguments(fn, old$functions[[fn]], new$functions[[fn]])
    }),
    each("values", function(name) surface_compare_values(name, old$values[[name]], new$values[[name]])),
    each("columns", function(table) surface_compare_columns(table, old$columns[[table]], new$columns[[table]])),
    each("shiny", function(input) surface_compare_fields(input, old$shiny[[input]], new$shiny[[input]])),
    each("pick_kinds", function(kind) {
      gone <- setdiff(unlist(old$pick_kinds[[kind]]), unlist(new$pick_kinds[[kind]]))
      if (length(gone) > 0L) {
        sprintf("A pick of kind `%s` no longer fills %s.", kind, surface_quoted(gone))
      }
    })
  )
  as.character(problems)
}

# The message of a surface that does more than add: what changed, and what to do.
surface_report <- function(problems) {
  checkmate::assert_character(problems, any.missing = FALSE)
  paste(
    c(
      "The surface changed in a way that is not an addition:",
      paste("-", problems),
      "Undo the change, or, if it is meant: Rscript tools/surface-accept.R --break \"<reason>\", and add a NEWS entry."
    ),
    collapse = "\n"
  )
}

# The items of one entry of the surface's part `part`, named: a function's arguments, a list's values and its mark for
# growing, a table's columns, an input's fields or the fields a pick fills.
surface_items <- function(part, entry) {
  checkmate::assert_string(part)
  checkmate::assert_list(entry)
  if (part == "values") {
    values <- as.character(unlist(entry$values))
    return(c(stats::setNames(as.list(values), values), list(may_grow = entry$may_grow)))
  }
  if (!is.null(names(entry))) {
    return(entry)
  }
  stats::setNames(entry, vapply(entry, function(item) as.character(if (is.list(item)) item$name else item), ""))
}

# How the entry `name` of the part `part` differs between two surfaces, in words, additions included; `character(0)`
# when it does not. `old` or `new` is NULL for an entry only one of them has.
surface_difference <- function(part, name, old, new) {
  checkmate::assert_string(part)
  checkmate::assert_string(name)
  checkmate::assert_list(old, null.ok = TRUE)
  checkmate::assert_list(new, null.ok = TRUE)
  if (identical(old, new)) {
    return(character())
  }
  where <- sprintf("%s: `%s`", part, name)
  if (is.null(old)) {
    return(sprintf("%s is new.", where))
  }
  if (is.null(new)) {
    return(sprintf("%s is gone.", where))
  }
  was <- surface_items(part, old)
  is <- surface_items(part, new)
  both <- intersect(names(was), names(is))
  differ <- both[!vapply(both, function(item) identical(was[[item]], is[[item]]), NA)]
  added <- setdiff(names(is), names(was))
  gone <- setdiff(names(was), names(is))
  said <- c(
    if (length(added) > 0L) sprintf("%s gained %s.", where, surface_quoted(added)),
    if (length(gone) > 0L) sprintf("%s lost %s.", where, surface_quoted(gone)),
    if (length(differ) > 0L) sprintf("%s changed %s.", where, surface_quoted(differ))
  )
  if (length(said) > 0L) said else sprintf("%s changed its order.", where)
}

# Why the baseline `old` is not the surface `new`: every difference, additions included, and the command that fixes it;
# `character(0)` when the two are the same, else one message. Both are surfaces as surface_normalise() or surface_read()
# give them.
surface_stale <- function(old, new) {
  checkmate::assert_list(old, names = "unique")
  checkmate::assert_list(new, names = "unique")
  if (identical(old, new)) {
    return(character())
  }
  differences <- unlist(lapply(union(names(old), names(new)), function(part) {
    lapply(union(names(old[[part]]), names(new[[part]])), function(name) {
      surface_difference(part, name, old[[part]][[name]], new[[part]][[name]])
    })
  }))
  if (length(differences) == 0L) {
    differences <- "The same entries, in another order."
  }
  breaks <- surface_compare(old, new)
  paste(
    c(
      "The surface differs from the baseline, tests/testthat/_surface/baseline.json:",
      paste("-", differences),
      if (length(breaks) > 0L) {
        surface_report(breaks)
      } else {
        "To accept it: Rscript tools/surface-accept.R, and commit the baseline."
      }
    ),
    collapse = "\n"
  )
}

# Writes the baseline at `baseline` from `surface`. A surface that does more than add is refused without a `reason`;
# with one, an entry that lists what changed is added to the log at `log`. A reason with nothing to explain is refused
# too. The first baseline is written as it is. Returns what changed beyond additions, invisibly.
surface_accept <- function(baseline, log, reason = NULL, surface = surface_build()) {
  checkmate::assert_path_for_output(baseline, overwrite = TRUE)
  checkmate::assert_path_for_output(log, overwrite = TRUE)
  checkmate::assert_string(reason, null.ok = TRUE)
  checkmate::assert_list(surface, names = "unique")
  if (!is.null(reason) && !nzchar(trimws(reason))) {
    cli::cli_abort("A break needs a reason.", class = "stagemap_error_surface")
  }
  new <- surface_normalise(surface)
  problems <- if (file.exists(baseline)) surface_compare(surface_read(baseline), new) else character()
  if (length(problems) > 0L && is.null(reason)) {
    cli::cli_abort("{surface_report(problems)}", class = "stagemap_error_surface")
  }
  if (length(problems) == 0L && !is.null(reason)) {
    cli::cli_abort(
      "Nothing breaks, so there is no break to record: run without a reason.",
      class = "stagemap_error_surface"
    )
  }
  writeLines(surface_json(new), baseline, useBytes = TRUE)
  if (!is.null(reason)) {
    entry <- c("", paste0("## ", format(Sys.Date()), ": ", trimws(reason)), "", paste("-", problems))
    cat(entry, file = log, sep = "\n", append = TRUE)
  }
  invisible(problems)
}
