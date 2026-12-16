# The one reader of a map: map_parts() gives back the tables a stage_map() widget was built from and the arguments
# that build it again. Callers: sm_tables() and sm_code().

# The tables a map can hold, in the order they are given back.
map_table_names <- c(
  "cards",
  "stages",
  "lanes",
  "statuses",
  "links",
  "kinds",
  "zones",
  "moments",
  "changes",
  "variants",
  "items",
  "stays"
)

#' The tables a stage map was built from
#'
#' Gives back the data frames a [stage_map()] widget holds, as they were given to [stage_map()] and the `add_*()`
#' functions, with every column (also the columns the engine does not read). Use it to look at a map's data in R, or to
#' change a table and build the map again.
#'
#' The arrows that the `after` column of `cards` makes (see [stage_map()]) are not rows of `links`: the column comes
#' back with the cards, and `links` holds what [add_links()] was given.
#'
#' The list holds only the tables the map has, in the order `cards`, `stages`, `lanes`, `statuses`, `links`, `kinds`,
#' `zones`, `moments`, `changes`, `variants`, `items` and `stays`. `stages` is always there, and so is `lanes` but on a
#' relay map, which has none: when [stage_map()] was not given them, they are the tables it took from the cards.
#' `statuses` is there only when it was given as a data frame; given as a named character vector, it is an argument, not
#' a table. [sm_code()] gives the code that builds the map again.
#'
#' @param map A [stage_map()] widget, with any layers added.
#' @returns A named list of data frames. A `map` that is not a [stage_map()] widget, or a map whose `hosted` option no
#'   argument of [stage_map()] gives, is an error of class `stagemap_error_widget`.
#' @family stage map
#' @examples
#' # A beekeeper's year: the hive is checked in summer, the honey jarred in autumn
#' map <- stage_map(
#'   data.frame(
#'     id = c("hive", "jars"),
#'     label = c("Check the hive", "Fill the jars"),
#'     stage = c("summer", "autumn"),
#'     lane = "bees"
#'   )
#' ) |>
#'   add_links(data.frame(from = "hive", to = "jars"))
#' tables <- sm_tables(map)
#' names(tables)
#' tables$stages
#' @export
sm_tables <- function(map) {
  map_parts(map, call = rlang::current_env())$tables
}

# The parts of the map `map` (a stage_map() widget): `tables`, the data frames it holds (see sm_tables()), and
# `args`, every argument of stage_map() but `cards`, `stages`, `lanes` and `...`, with the value that builds this map,
# plus `intro` (of add_moments()), `highlight` (`list(ids, links)` of sm_highlight(), or NULL), the start options the
# state verbs set, and `made_by`, the function that made the map (one of map_makers). An entry may be NULL. `call` is
# the function the user called, for the errors: a `map` that is not a widget, and a `hosted` option no
# argument can give.
map_parts <- function(map, call = rlang::caller_env()) {
  checkmate::assert_environment(call)
  if (!inherits(map, "stagemap_widget")) {
    sm_abort(
      c("{.arg map} must be a widget made by a stagemap function.", "x" = "It is {.cls {class(map)}}."),
      class = "stagemap_error_widget",
      call = call
    )
  }
  data <- sm_widget_data(map)
  options <- as.list(data$options)
  tables <- data[intersect(map_table_names, names(data))]
  tables <- tables[vapply(tables, is.data.frame, logical(1))]
  player <- map$stagemap$keep$player
  hosted <- as.character(options[["hosted"]])
  panels <- !all(stage_map_panel_regions %in% hosted)
  map_check_hosted(hosted, panels, player, !is.null(tables$moments), call)
  highlight <- options[["highlight"]]
  cell_columns <- options[["cell_columns"]]
  # An argument of stage_map() is the option of its name, but for these, which the widget keeps elsewhere or in another
  # shape. `column_names` is not kept: the tables are held under the map's own names.
  elsewhere <- list(
    column_names = NULL,
    statuses = if (is.character(options[["status_labels"]])) options[["status_labels"]],
    cell_columns = if (is.numeric(cell_columns)) as.numeric(cell_columns) else cell_columns,
    player = player %||% "auto",
    panels = panels,
    theme = map$stagemap$keep$theme,
    class = map$stagemap$keep$class,
    width = map$width,
    height = map$height,
    element_id = map$elementId
  )
  # Read from the function itself, so no argument is left out.
  # The switches of map_options() come back as arguments of their own, beside stage_map()'s, as the map holds them.
  given <- setdiff(
    c(names(formals(stage_map)), names(map_option_defaults)),
    c("cards", "stages", "lanes", "...", "options")
  )
  args <- lapply(stats::setNames(nm = given), function(name) {
    if (name %in% names(elsewhere)) elsewhere[[name]] else options[[name]]
  })
  args <- c(
    args,
    list(
      intro = options[["intro"]],
      highlight = if (!is.null(highlight)) {
        list(
          ids = as.character(unclass(highlight$ids)),
          links = if (!is.null(highlight$links)) as.character(unclass(highlight$links))
        )
      },
      # What the state verbs set for the first draw (see sm_start.R), as plain lists of text.
      selected = start_plain(options[["selected"]]),
      focus = start_plain(options[["focus"]]),
      folded = start_plain(options[["folded"]]),
      moment = options[["moment"]],
      variant = options[["variant"]],
      made_by = map_maker(map)
    )
  )
  list(tables = tables, args = args)
}

# A start option of the widget (a list of fields, each text or ids) as a plain list: each field's values as text,
# without the class that keeps a single id an array. NULL stays NULL.
start_plain <- function(value) {
  if (is.null(value)) {
    return(NULL)
  }
  checkmate::assert_list(value, names = "unique")
  lapply(value, function(field) as.character(unclass(unlist(field))))
}

# Refuses a `hosted` option that stage_map() and add_moments() would not give with `panels` and `player`: the three
# panel regions all or none (`panels`), and "moments" when the player is off (`player` FALSE, or NULL with no moments).
map_check_hosted <- function(hosted, panels, player, has_moments, call) {
  checkmate::assert_character(hosted, any.missing = FALSE)
  checkmate::assert_flag(panels)
  checkmate::assert_flag(player, null.ok = TRUE)
  checkmate::assert_flag(has_moments)
  checkmate::assert_environment(call)
  regions <- intersect(stage_map_panel_regions, hosted)
  moments_off <- isFALSE(player) || (is.null(player) && !has_moments)
  good <- all(hosted %in% c(stage_map_panel_regions, "moments")) &&
    length(regions) %in% c(0L, length(stage_map_panel_regions)) &&
    identical("moments" %in% hosted, moments_off)
  if (!good) {
    sm_abort(
      c(
        "The map's {.field options$hosted} cannot be given by the arguments of {.fn stage_map}.",
        "x" = "It holds {.val {hosted}}."
      ),
      class = "stagemap_error_widget",
      call = call
    )
  }
  invisible(NULL)
}
