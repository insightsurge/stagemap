# The code that builds a map again: code_map() writes it from a map's parts (as map_parts() gives them), with the
# builders of R/code.R. Caller: sm_code().

#' The R code that builds a stage map
#'
#' Writes the R code that builds a [stage_map()] widget again: the tables as `data.frame()` calls, then the pipeline of
#' the function that made the map ([stage_map()], [board_map()], [level_map()], [date_map()] or [relay_map()]) and the
#' `add_*()` functions, and the verbs that set its first draw ([sm_variant()], [sm_moment()],
#' [sm_unfold()] and [sm_fold()], [sm_focus()], [sm_select()] and [sm_highlight()], in that order). Run the code and you
#' get a map that sends the same data to the engine, and that [sm_trace()] and [sm_unlinked()] answer in the same way.
#'
#' The code starts with `library(stagemap)`. A table that would not let the call that takes it fit on one line is
#' written first, as a variable named after its argument; the others are written in place. Lines keep to 80 characters,
#' except where a single string or number is longer, as it is never cut. Only arguments that differ from their defaults
#' are written, and `stages` and `lanes` are left out when they are what [stage_map()] takes from the cards. The
#' switches of [map_options()] are written as `options = map_options(...)`: those that differ from their defaults, and
#' those that the option `stagemap.options` sets where the code is written, so the code builds the same map in a session
#' without that option (as `theme` is written when `stagemap.theme` is set). A column that holds only `NA` is not
#' written: the map reads it as left out, so it is the one column [sm_tables()] of the rebuilt map lacks (the
#' `focus_column` is written even then). Text, numbers, `TRUE` and `FALSE`, factors and dates are written as you would
#' type them; a column of another class is written as its values inside `structure()`, with its attributes.
#'
#' The text is UTF-8, with every letter as it is. To save it so that it reads back the same in any locale, write the
#' bytes as they are and parse the file as UTF-8, as the example does: `writeLines(code, path, useBytes = TRUE)`, then
#' `eval(parse(path, encoding = "UTF-8"))`. ([source()] with `encoding = "UTF-8"` cannot read letters beyond ASCII in a
#' session whose locale is not UTF-8.) In a C or POSIX locale, text with no declared encoding, such as a string read
#' from a file there, is taken to be UTF-8 when its bytes are valid UTF-8; the map's data is written the same way. A
#' matrix column comes back as the separate columns [data.frame()] makes of it, and a raw column comes back without its
#' names.
#'
#' @inheritParams sm_tables
#' @returns A character vector of class `stagemap_code`, one line of code per element; it prints as the code. A `map`
#'   that is not a [stage_map()] widget, or a map whose `hosted` option no argument of [stage_map()] gives, is an error
#'   of class `stagemap_error_widget`.
#' @family stage map
#' @examples
#' # A village fair: the stalls go up before the gates open
#' map <- stage_map(
#'   data.frame(
#'     id = c("stalls", "gates"),
#'     label = c("Set up stalls", "Open the gates"),
#'     stage = c("am", "pm"),
#'     lane = "fair"
#'   ),
#'   title = "The village fair"
#' ) |>
#'   add_links(data.frame(from = "stalls", to = "gates"))
#' code <- sm_code(map)
#' code
#' # Save it as a script, and run it to get the map back.
#' path <- tempfile(fileext = ".R")
#' writeLines(code, path, useBytes = TRUE)
#' again <- eval(parse(path, encoding = "UTF-8"))
#' class(again)
#' unlink(path)
#' @export
sm_code <- function(map) {
  parts <- utf8_marked(map_parts(map, call = rlang::current_env()))
  structure(code_map(parts), class = "stagemap_code")
}

#' @export
#' @noRd
format.stagemap_code <- function(x, ...) {
  as.character(unclass(x))
}

#' @export
#' @noRd
print.stagemap_code <- function(x, ...) {
  cli::cat_line(format(x, ...))
  invisible(x)
}

# The code of a map, as lines: `library(stagemap)`, a blank line, the tables written as variables (if any) and a blank
# line, then the pipeline. `parts` is `list(tables, args)` as map_parts() gives it; nothing here checks the data, so
# parts that do not build a map still give their code. A table is written in place when the call that takes it still
# fits on one line with it; otherwise the longest table in place becomes a variable (named as its argument), until the
# call fits or has no table in place. So a table whose `data.frame()` needs more than one line is always a variable.
code_map <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_list(parts$tables, types = "data.frame", names = "unique")
  checkmate::assert_list(parts$args, names = "unique")
  tables <- parts$tables
  args <- parts$args
  # stage_map() needs cards: parts without them are written with an empty table.
  tables$cards <- tables$cards %||% data.frame()
  tables <- code_map_tables(tables, args)
  calls <- code_map_calls(tables, args)
  # Which tables are variables: the call's line with its suffix, at its indent, must fit.
  variables <- character()
  for (i in seq_along(calls)) {
    repeat {
      node <- code_map_node(calls[[i]], tables, variables, args$focus_column)
      line <- paste0(strrep(" ", calls[[i]]$indent), code_flat(node), calls[[i]]$suffix)
      inline <- setdiff(code_map_table_args(calls[[i]]), variables)
      if (nchar(line) <= code_width || length(inline) == 0L) {
        break
      }
      sizes <- vapply(
        inline,
        function(name) nchar(code_flat(code_map_frame(tables, name, args$focus_column))),
        integer(1)
      )
      variables <- c(variables, inline[[which.max(sizes)]])
    }
  }
  variables <- intersect(map_table_names, variables)
  defined <- unlist(lapply(variables, function(name) {
    code_lines(code_map_frame(tables, name, args$focus_column), prefix = paste0(name, " <- "))
  }))
  pipeline <- unlist(lapply(calls, function(call) {
    code_lines(code_map_node(call, tables, variables, args$focus_column), call$indent, suffix = call$suffix)
  }))
  c("library(stagemap)", "", if (length(defined) > 0L) c(defined, ""), pipeline)
}

# The calls of the pipeline, each `list(fn, args, indent, suffix)`: `args` is a named list ("" for a positional
# argument) whose values are values to write or `list(table = <name>)` for a table. Arguments equal to their
# function's default are left out, and so are layers with no rows. Caller: code_map(), which checked the parts.
code_map_calls <- function(tables, args) {
  has <- function(name) is.data.frame(tables[[name]]) && nrow(tables[[name]]) > 0L
  table <- function(name) list(table = name)
  derived <- function(column, name) {
    is.data.frame(tables[[name]]) &&
      identical(as.list(tables[[name]]), as.list(ids_from_cards(tables$cards, column)))
  }
  maker <- args$made_by %||% "stage_map"
  board <- identical(maker, "board_map")
  # A board's stages are its columns, made from the statuses; a date map needs its stages, which hold the days.
  write_stages <- !board &&
    is.data.frame(tables$stages) &&
    (identical(maker, "date_map") || !derived("stage", "stages"))
  write_lanes <- !identical(maker, "relay_map") && is.data.frame(tables$lanes) && !derived("lane", "lanes")
  # The tables a call takes by position, in its order: lanes come third, so they are named when the stages are not
  # written, and always on a board, whose second argument is `...`.
  map_args <- c(
    list(table("cards")),
    if (write_stages) list(table("stages")),
    if (write_lanes) stats::setNames(list(table("lanes")), if (write_stages) "" else "lanes")
  )
  names(map_args) <- names(map_args) %||% rep("", length(map_args))
  columns <- if (board) code_map_board_columns(tables, args)
  if (!is.null(columns)) {
    map_args <- c(map_args, list(columns = columns))
  }
  own <- setdiff(
    names(formals(stage_map)),
    c("cards", "stages", "lanes", "...", "options", code_map_refused[[maker]])
  )
  options <- args[own]
  names(options) <- own
  options$options <- code_map_switches(args)
  # In the order of stage_map()'s arguments, `options` among them.
  options <- options[intersect(names(formals(stage_map)), names(options))]
  if (has("statuses")) {
    options$statuses <- table("statuses")
  }
  # The theme is written whenever the map has one, and as NULL when it has none but the option would give one, so the
  # code builds the same map whatever the option holds where it runs.
  theme <- options$theme
  options$theme <- NULL
  map_args <- c(map_args, code_map_given(options, stage_map))
  if (!is.null(theme) || !is.null(getOption("stagemap.theme"))) {
    map_args <- c(map_args, list(theme = theme))
  }
  calls <- list(list(fn = maker, args = map_args))
  if (has("links")) {
    links_args <- list(table("links"), kinds = if (has("kinds")) table("kinds"))
    calls <- c(calls, list(list(fn = "add_links", args = code_map_given(links_args, add_links))))
  }
  if (has("zones")) {
    calls <- c(calls, list(list(fn = "add_zones", args = list(table("zones")))))
  }
  if (has("moments")) {
    moments_args <- list(table("moments"), changes = if (has("changes")) table("changes"), intro = args$intro)
    calls <- c(calls, list(list(fn = "add_moments", args = code_map_given(moments_args, add_moments))))
  }
  if (has("variants")) {
    calls <- c(calls, list(list(fn = "add_variants", args = list(table("variants")))))
  }
  # After the moments, which the stays may name.
  if (has("items")) {
    items_args <- list(table("items"), stays = if (has("stays")) table("stays"))
    calls <- c(calls, list(list(fn = "add_items", args = code_map_given(items_args, add_items))))
  }
  calls <- c(calls, code_map_start_calls(tables, args))
  highlight <- args$highlight
  if (!is.null(highlight) && length(highlight$ids) > 0L) {
    lit <- list(highlight$ids, links = highlight$links)
    calls <- c(calls, list(list(fn = "sm_highlight", args = code_map_given(lit, sm_highlight))))
  }
  n <- length(calls)
  for (i in seq_len(n)) {
    names(calls[[i]]$args) <- names(calls[[i]]$args) %||% rep("", length(calls[[i]]$args))
    calls[[i]]$indent <- if (i == 1L) 0L else 2L
    calls[[i]]$suffix <- if (i < n) " |>" else ""
  }
  calls
}

# The arguments of stage_map() each map function sets itself, so its call never writes them.
code_map_refused <- list(
  stage_map = character(),
  board_map = c("layout", "into"),
  level_map = "layout",
  date_map = c("layout", "into"),
  relay_map = c("layout", "into")
)

# The `columns` of a board as board_map() takes them: `args$columns` when the parts give them (the recipes app keeps a
# board's parts without stages), else the ids of its stages, or NULL when they are the order the board chooses from the
# cards' statuses by itself or the parts hold no stages. Caller: code_map_calls(), which checked the parts.
code_map_board_columns <- function(tables, args) {
  checkmate::assert_list(tables, types = "data.frame", names = "unique")
  checkmate::assert_list(args, names = "unique")
  if (!is.null(args$columns)) {
    return(as_text(args$columns))
  }
  if (!is.data.frame(tables$stages)) {
    return(NULL)
  }
  columns <- as_text(tables$stages$id)
  found <- as_text(tables$cards[["status"]])
  # Parts that do not build a map still give their code: a card with no status has no column.
  found <- found[!is.na(found)]
  statuses <- tables$statuses %||% args$statuses
  if (identical(columns, board_map_order(found, statuses))) NULL else columns
}

# The tables as the call of `args$made_by` takes them: a board's cards are written without the `stage` column that
# board_map() made from their statuses. Caller: code_map().
code_map_tables <- function(tables, args) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_list(args, names = "unique")
  if (identical(args$made_by, "board_map") && is.data.frame(tables$cards)) {
    tables$cards$stage <- NULL
  }
  tables
}

# The calls of the state verbs that set what `args` holds for the first draw (`variant`, `moment`, `folded`, `focus`
# and `selected`; see sm_start.R), each `list(fn, args)`, in that order, after the layers that add what they name.
code_map_start_calls <- function(tables, args) {
  checkmate::assert_list(args)
  calls <- list()
  call_of <- function(fn, fn_args) list(list(fn = fn, args = fn_args))
  if (!is.null(args$variant)) {
    calls <- c(calls, call_of("sm_variant", list(args$variant)))
  }
  if (!is.null(args$moment)) {
    calls <- c(calls, call_of("sm_moment", list(args$moment)))
  }
  folded <- args$folded
  if (!is.null(folded)) {
    rows <- widget_folded(c(tables, list(options = list())))
    target <- list(stages = folded$stages %||% character(), lanes = folded$lanes %||% character())
    within <- all(rows$stages %in% target$stages) && all(rows$lanes %in% target$lanes)
    some <- length(target$stages) + length(target$lanes) > 0L
    # Folding adds to the rows' own folds: unfold everything first when the set leaves one of them out, or is empty.
    if (!within || !some) {
      calls <- c(calls, call_of("sm_unfold", list(stages = TRUE, lanes = TRUE)))
    }
    if (some) {
      folds <- drop_nulls(list(
        stages = if (length(target$stages) > 0L) target$stages,
        lanes = if (length(target$lanes) > 0L) target$lanes
      ))
      calls <- c(calls, call_of("sm_fold", folds))
    }
  }
  if (!is.null(args$focus)) {
    focus <- args$focus[intersect(c("kinds", "statuses", "values", "column"), names(args$focus))]
    calls <- c(calls, call_of("sm_focus", focus))
  }
  selected <- args$selected
  if (!is.null(selected)) {
    # The short forms sm_select() builds (cards with a stage beside them, a stage, one link with a stage beside it)
    # are written as such; any other record, a lead card or a link's two cards among them, is written whole.
    fields <- names(selected)
    kind <- selected$kind
    one <- function(field) if (length(selected[[field]]) > 0L) selected[[field]]
    short <- switch(
      kind,
      card = all(fields %in% c("kind", "ids", "stage")),
      stage = all(fields %in% c("kind", "stage")),
      link = all(fields %in% c("kind", "links", "stage")) && length(selected$links) == 1L,
      FALSE
    )
    select_args <- if (!short) {
      list(selected)
    } else if (identical(kind, "card")) {
      drop_nulls(list(selected$ids, stage = one("stage")))
    } else if (identical(kind, "link")) {
      drop_nulls(list(link = selected$links, stage = one("stage")))
    } else {
      list(stage = selected$stage)
    }
    calls <- c(calls, call_of("sm_select", select_args))
  }
  calls
}

# The switches of `args` (see map_parts()) to write as `options = map_options(...)`, as a `stagemap_options` object, or
# NULL when there are none: each switch that differs from its default, and each that the option `stagemap.options`
# sets where the code is written, so the code builds the same map wherever that option is set otherwise. The order is
# map_options()'s.
code_map_switches <- function(args) {
  checkmate::assert_list(args)
  global <- getOption("stagemap.options")
  pinned <- if (inherits(global, "stagemap_options")) names(global) else character()
  keep <- vapply(
    names(map_option_defaults),
    function(name) {
      default <- map_option_defaults[[name]]
      # A switch the session's option sets is written at the map's value, its default when the map has none. Of the
      # switches whose default is NULL, only `summary` has a value that says "off"; the others, left out by the map's
      # layout, are not written (the layout ignores them wherever the code runs).
      value <- args[[name]] %||% if (name %in% pinned) default %||% if (identical(name, "summary")) FALSE
      if (is.null(value)) {
        return(FALSE)
      }
      if (name %in% pinned || is.null(default)) {
        return(TRUE)
      }
      if (is.numeric(value) && is.numeric(default)) !isTRUE(value == default) else !identical(value, default)
    },
    logical(1)
  )
  if (!any(keep)) {
    return(NULL)
  }
  written <- names(map_option_defaults)[keep]
  values <- lapply(stats::setNames(nm = written), function(name) {
    args[[name]] %||% map_option_defaults[[name]] %||% FALSE
  })
  structure(values, class = "stagemap_options")
}

# `args` without the named arguments that equal their default in `formals(fn)` (a number compares by value, so `1L`
# is the default `1`). Positional arguments (no name) stay. Caller: code_map_calls().
code_map_given <- function(args, fn) {
  checkmate::assert_list(args)
  checkmate::assert_function(fn)
  defaults <- formals(fn)
  arg_names <- names(args) %||% rep("", length(args))
  keep <- vapply(
    seq_along(args),
    function(i) {
      name <- arg_names[[i]]
      value <- args[[i]]
      if (!nzchar(name)) {
        return(TRUE)
      }
      default <- eval(defaults[[name]])
      if (is.null(value) || is.null(default)) {
        return(!is.null(value))
      }
      if (is.numeric(value) && is.numeric(default) && length(value) == 1L && length(default) == 1L) {
        return(!isTRUE(value == default))
      }
      !identical(value, default)
    },
    logical(1)
  )
  out <- args[keep]
  names(out) <- arg_names[keep]
  out
}

# The names of the tables a call takes.
code_map_table_args <- function(call) {
  checkmate::assert_list(call)
  tables <- vapply(call$args, function(value) if (code_map_is_table(value)) value$table else NA_character_, "")
  tables[!is.na(tables)]
}

# TRUE for a `list(table = <name>)` argument of a call.
code_map_is_table <- function(value) {
  is.list(value) && !is.data.frame(value) && identical(names(value), "table")
}

# The table `name` as its `data.frame()` node. The cards and links keep their `focus_column` even when it holds only NA:
# the map needs it.
code_map_frame <- function(tables, name, focus_column) {
  checkmate::assert_list(tables)
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_string(focus_column, null.ok = TRUE)
  code_frame(tables[[name]], keep = if (name %in% c("cards", "links")) focus_column)
}

# A call of the pipeline as a node: a table in `variables` is its name, any other table its `data.frame()` call.
code_map_node <- function(call, tables, variables, focus_column = NULL) {
  checkmate::assert_list(call)
  checkmate::assert_list(tables)
  checkmate::assert_character(variables, any.missing = FALSE)
  checkmate::assert_string(focus_column, null.ok = TRUE)
  args <- lapply(call$args, function(value) {
    if (inherits(value, "stagemap_theme")) {
      return(code_map_theme(value))
    }
    if (inherits(value, "stagemap_options")) {
      return(code_call("map_options", lapply(unclass(value), code_value)))
    }
    if (!code_map_is_table(value)) {
      return(code_value(value))
    }
    if (value$table %in% variables) code_atom(value$table) else code_map_frame(tables, value$table, focus_column)
  })
  code_call(call$fn, args)
}

# The theme `theme` (a map_theme() list) as the `map_theme()` call that makes it, with the arguments it sets.
code_map_theme <- function(theme) {
  checkmate::assert_class(theme, "stagemap_theme")
  given <- unclass(theme)[intersect(
    c("accent", "bg", "fg", "font", "heading_font", "mono_font", "radius", "roles", "mode"),
    names(theme)
  )]
  code_call("map_theme", lapply(given, code_value))
}
