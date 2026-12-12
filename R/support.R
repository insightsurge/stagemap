# What each layout draws. The engine's contract gives every field a `layouts` entry saying, layout by layout, whether
# the map "draws" it, "describes" it (in the details, a panel or text only) or "ignores" it; this file is its only
# reader. A map says so for what it ignores: a warning for a setting given to the map itself, nothing for one from the
# option `stagemap.options`, and a message for a column, since tables are often shared between maps. Callers:
# stage_map(), sm_add_data(), widget_fold() and the help of stage_map().

# The word for the field `field` of the table `table` ("options" for a setting of the whole map) where the map is drawn
# as `drawn_as`: a layout, or "portrait", the grid turned, which takes the field's own portrait word and else the
# grid's. NULL where the contract gives none, as for an id.
sm_support <- function(table, field, drawn_as) {
  checkmate::assert_string(table, min.chars = 1L)
  checkmate::assert_string(field, min.chars = 1L)
  checkmate::assert_string(drawn_as, min.chars = 1L)
  contract <- sm_read("stage-map.json")
  fields <- if (table == "options") contract$options$fields else contract$data[[table]]$fields
  cells <- fields[[field]]$layouts
  if (drawn_as == "portrait") cells[["portrait"]] %||% cells[["grid"]] else cells[[drawn_as]]
}

# The column of the contract's table that a map of this layout and orientation reads.
support_drawn_as <- function(layout, orientation) {
  checkmate::assert_choice(layout, stage_map_choices$layout)
  checkmate::assert_string(orientation, min.chars = 1L, null.ok = TRUE)
  if (layout == "grid" && identical(orientation, "portrait")) "portrait" else layout
}

# The map named for a message: its layout, or a portrait map.
support_map_words <- function(drawn_as) {
  checkmate::assert_string(drawn_as, min.chars = 1L)
  if (drawn_as == "portrait") "a portrait map" else cli::format_inline("the {.val {drawn_as}} layout")
}

# The settings of a map as its layout takes them: `merged` is what map_options_merge() gave, `into` and `lanes`
# stage_map()'s arguments. A setting the layout ignores is put back to its default (and `into` to NULL), so it is not
# sent; where it was given to this map, one warning of class `stagemap_warning_not_drawn` names each such setting. A
# value that is the default anyway changes nothing and says nothing. The relay has no lanes: a `lanes` table given to
# it is named in the same warning (stage_map() leaves it out). A list of `values` and `into`. `call` is stage_map().
support_settings <- function(merged, layout, into, call, lanes = NULL) {
  checkmate::assert_list(merged, names = "named")
  checkmate::assert_choice(layout, stage_map_choices$layout)
  checkmate::assert_environment(call)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  values <- merged$values
  # The orientation first: it says which column the other switches read.
  drawn_as <- layout
  ignored <- function(name) identical(sm_support("options", name, drawn_as), "ignores")
  dropped <- character()
  for (name in c("orientation", setdiff(names(values), "orientation"))) {
    default <- map_option_defaults[[name]]
    value <- values[[name]]
    same <- if (is.numeric(value) && is.numeric(default)) value == default else identical(value, default)
    if (!is.null(value) && !same && ignored(name)) {
      if (merged$from[[name]] == "map") {
        dropped <- c(dropped, paste0("map_options(", name, " =)"))
      }
      values[name] <- list(default)
    }
    if (name == "orientation") {
      drawn_as <- support_drawn_as(layout, values$orientation)
    }
  }
  if (!is.null(into) && ignored("into")) {
    dropped <- c(dropped, "into")
    into <- NULL
  }
  if (!is.null(lanes) && identical(layout, "relay")) {
    dropped <- c(dropped, "lanes")
  }
  warn_not_drawn(dropped, drawn_as, call)
  list(values = values, into = into)
}

# One warning of class `stagemap_warning_not_drawn` for the settings in `dropped`, written as the user gives them; none
# when there are none.
warn_not_drawn <- function(dropped, drawn_as, call) {
  checkmate::assert_character(dropped, any.missing = FALSE)
  checkmate::assert_string(drawn_as, min.chars = 1L)
  checkmate::assert_environment(call)
  if (length(dropped) == 0L) {
    return(invisible(NULL))
  }
  where <- support_map_words(drawn_as)
  lines <- vapply(dropped, function(name) cli::format_inline("{.code {name}} is not drawn by "), "")
  sm_warn(
    c(
      "Left out what this map does not draw.",
      stats::setNames(cli_escape(paste0(lines, where, ".")), rep("x", length(lines))),
      "i" = "The help of {.fn stage_map} lists what each layout draws."
    ),
    class = "stagemap_warning_not_drawn",
    not_drawn = unname(dropped),
    call = call
  )
}

# Says, in one message of class `stagemap_message_not_drawn`, which columns of the tables one call was given hold values
# the map's layout does not draw. `tables` is a named list (an item that is not a data frame is passed over), `options`
# the map's options. A column that holds only blanks or FALSE says nothing, nor does a column `focus_column` names in a
# table it is sent from.
inform_not_drawn <- function(tables, options) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_list(options, null.ok = TRUE)
  drawn_as <- support_drawn_as(options[["layout"]] %||% "grid", options[["orientation"]])
  focus_column <- options[["focus_column"]]
  found <- unlist(lapply(intersect(names(tables), map_table_names), function(table) {
    rows <- tables[[table]]
    if (!is.data.frame(rows)) {
      return(NULL)
    }
    sent <- if (table %in% focus_tables(focus_column)) focus_column
    columns <- setdiff(intersect(names(rows), used_columns(table)), sent)
    held <- Filter(
      function(column) {
        value <- rows[[column]]
        set <- !is.na(value) & !(is.logical(value) & value %in% FALSE)
        any(set & nzchar(trimws(as.character(value)))) &&
          identical(sm_support(table, column, drawn_as), "ignores")
      },
      columns
    )
    if (length(held) > 0L) paste0(table, "$", held)
  }))
  if (length(found) > 0L) {
    sm_inform(
      c(
        paste0(
          cli::format_inline("{cli::qty(length(found))}{?This column is/These columns are} not drawn by "),
          cli_escape(support_map_words(drawn_as)),
          cli_escape(cli::format_inline(": {.field {found}}."))
        ),
        "i" = "The tables keep them in R."
      ),
      class = "stagemap_message_not_drawn",
      not_drawn = found
    )
  }
  invisible(NULL)
}

# --- The table in the help ---------------------------------------------------------------------------------------

# The layouts the help's table has a column for: those the map can draw, with portrait beside the grid.
support_help_columns <- function() {
  layouts <- setdiff(stage_map_choices$layout, stage_map_later$layout)
  append(layouts, "portrait", after = match("grid", layouts))
}

# The rows of the help's table, each `list(name, table, field)`: the settings R gives the engine and the columns of the
# map's tables.
support_help_rows <- function() {
  row <- function(name, table, field) list(name = name, table = table, field = field)
  settings <- c(
    list(row("`into`", "options", "into"), row("`alt`", "options", "alt")),
    lapply(names(map_option_defaults), function(name) row(sprintf("`map_options(%s =)`", name), "options", name)),
    list(row("`sm_fold()`, `sm_unfold()`", "options", "folded"))
  )
  columns <- unlist(
    lapply(map_table_names, function(table) {
      lapply(used_columns(table), function(field) row(sprintf("`%s$%s`", table, field), table, field))
    }),
    recursive = FALSE
  )
  c(settings, columns)
}

# The section of the help of stage_map() that says what each layout draws, as roxygen lines: one table of every setting
# and column that some layout does not draw in the picture.
support_help_section <- function() {
  columns <- support_help_columns()
  words <- c(draws = "yes", describes = "in words", ignores = "no")
  heads <- c(grid = "Grid", portrait = "Portrait grid", levels = "Levels", dates = "Dates", relay = "Relay")
  lines <- unlist(lapply(support_help_rows(), function(row) {
    cells <- unlist(lapply(columns, function(column) sm_support(row$table, row$field, column)))
    if (length(cells) != length(columns) || all(cells == "draws")) {
      return(NULL)
    }
    paste0("| ", paste(c(row$name, words[cells]), collapse = " | "), " |")
  }))
  c(
    "@section What each layout draws:",
    paste(
      "A layout leaves some settings and columns out. In this table \"yes\" means it is drawn in the picture,",
      "\"in words\" that it shows only in the details, a panel or the text for screen readers, and \"no\" that the",
      "layout does not use it. A setting given to a map that does not use it warns with class",
      "`stagemap_warning_not_drawn` and is left out; the same setting from `options(stagemap.options = )` is left out",
      "without a word; a column is named in a message of class `stagemap_message_not_drawn`. Whatever is not listed",
      "is drawn by every layout."
    ),
    "",
    paste0("| Setting or column | ", paste(heads[columns], collapse = " | "), " |"),
    paste0("|", strrep("---|", length(columns) + 1L)),
    lines
  )
}
