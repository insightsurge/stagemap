# The stage map's data layers: each adds one list of the map's own data to a stage_map() widget, with the pipe. They
# are thin wrappers on the core's sm_add_data(), which refuses a field the engine does not take and one the widget
# already has.

# The tables of a layer function renamed by its `column_names` (see apply_column_names()). `tables` names every table
# the function takes, NULL for one the call does not add. What can be checked without rows always is: the shape of
# `column_names`, that it names tables of the function, and that it names columns the map has in them. Your own columns
# are looked for only in a table that adds rows, so a pipeline that filtered a table down to nothing still runs.
layer_rename <- function(tables, column_names, call) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  checkmate::assert_environment(call)
  adds <- names(Filter(function(table) is.data.frame(table) && nrow(table) > 0L, tables))
  problems <- character()
  for (table in names(column_names)) {
    wanted <- column_names[[table]]
    checkmate::assert_character(
      wanted,
      min.chars = 1L,
      any.missing = FALSE,
      names = "unique",
      .var.name = paste0("column_names$", table)
    )
    if (!table %in% names(tables)) {
      problems <- c(
        problems,
        cli::format_inline(
          "This function renames only the tables it takes, {.val {names(tables)}}, not {.val {table}}."
        )
      )
    } else if (!table %in% adds) {
      for (column in setdiff(names(wanted), used_columns(table))) {
        problems <- c(problems, cli::format_inline("{table}: the map has no column {.field {column}}."))
      }
    }
  }
  if (length(problems) > 0L) {
    sm_abort(
      c("{.arg column_names} does not fit the tables.", bullets(cli_escape(problems), "x")),
      class = "stagemap_error_data",
      call = call
    )
  }
  apply_column_names(tables, column_names[intersect(names(column_names), adds)], call)
}

# `kinds` (a data frame or NULL) with its `effect` column read as the engine reads it: a blank is left out (NA). A word
# the engine does not take is a `stagemap_error_data` that names it, lists the effects and suggests a near one. A column
# that is not text is the converter's to refuse.
stage_map_effects <- function(kinds, call) {
  checkmate::assert_data_frame(kinds, null.ok = TRUE)
  checkmate::assert_environment(call)
  effect <- kinds[["effect"]]
  if (!is.character(effect) && !is.factor(effect)) {
    return(kinds)
  }
  words <- as.character(effect)
  blank <- !is.na(words) & !nzchar(trimws(words))
  words[blank] <- NA
  known <- sm_spec()$fields$kinds$fields$effect$values
  wrong <- unique(words[!is.na(words) & !words %in% known])
  if (length(wrong) > 0L) {
    lines <- vapply(
      wrong,
      function(word) {
        # A near one only: a word far from every effect is not a typo of one.
        near <- nearest_name(trimws(word), known)
        close <- utils::adist(trimws(word), near, ignore.case = TRUE)[1L, 1L] <= 2L
        paste0(
          cli::format_inline("{.field kinds$effect}: {.val {word}} is not an effect."),
          if (close) cli::format_inline(" Did you mean {.val {near}}?")
        )
      },
      character(1)
    )
    sm_abort(
      c(
        "{.field kinds$effect} holds a word the map does not take.",
        stats::setNames(cli_escape(unname(lines)), rep("x", length(lines))),
        "i" = "The effects are {.val {known}}."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  if (any(blank)) {
    kinds$effect <- words
  }
  kinds
}

# A data frame with no rows (also `data.frame()`, which has no columns) as NULL, which a layer reads as "none": a
# pipeline that filters its links down to nothing can still call add_links().
none_if_empty <- function(x) {
  checkmate::assert_data_frame(x, null.ok = TRUE)
  if (is.null(x) || nrow(x) == 0L) NULL else x
}

#' Add links between cards to a stage map
#'
#' Draws an arrow, or another kind of line, from one card to another: who handed what to whom.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `links`: `from*`, `to*` (card ids), `kind` (a `kinds` id), `label`, `step` (the id of the step the link plays
#'   at, see [add_steps()]), `variants` (variant ids separated by commas, see [add_variants()]).
#' * `kinds`: `id*`, `label*`, `line` (`"solid"`, `"dashed"`, `"dotted"`, `"dashdot"` or `"double"`), `end` (`"arrow"`,
#'   `"ring"`, `"cross"` or `"none"`), `tone`, `quiet` (`TRUE` draws the links of that kind faint until the reader
#'   hovers over, focuses or picks them, or a step plays them; in print and in forced colours they are full strength;
#'   left out, it is `r sm_default("kinds", "quiet")`). Use it for a kind that would otherwise crowd the picture.
#'   `colour_from` (`"from"` or `"to"`) colours each link of the kind after its start or end card; left out, links take
#'   the colour of their kind. `effect` says what a link of the kind does for an item that travels along it: `"move"`
#'   (the default, also when left out or blank), `"back"`, `"ask"`, `"stay"`, `"end"` or `"reopen"`. Any other word is
#'   an error of class `stagemap_error_data` that suggests a near one. It changes nothing in the picture, and a map
#'   takes no items yet: `links$item` is a reserved name.
#'
#' A column the engine has no field for stays in the data the widget keeps in R and is not sent to the engine.
#'
#' @param map A [stage_map()] widget.
#' @param links A data frame with one row per link. See "Columns". `NULL`, or a data frame with no rows (such as
#'   `data.frame()`), adds no links.
#' @param ... Must stay empty. It makes every argument after it a named argument.
#' @param kinds A data frame with one row per kind of link, named in the legend, or `NULL`: every link is then a
#'   plain arrow. Added only with `links`: when `links` adds none, so do the kinds.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"links"` or `"kinds"`), each
#'   item a character vector whose names are the map's columns and whose values are yours, such as `list(links = c(from
#'   = "source", to = "target"))`. In a table that adds nothing (`NULL` or no rows, and the kinds when there are no
#'   links) your columns are not looked for; the tables and the map's column names are checked all the same. `NULL`,
#'   the default, renames nothing.
#' @returns The widget, with the links added. A widget that has links already is an error of class
#'   `stagemap_error_layer`. A `from` or `to` that is not the id of a card, a `kind` that is not in `kinds` (or a
#'   `kind` with no `kinds` given), a `variants` id that [add_variants()] has not given, a `step` that
#'   [add_steps()] has not given, and an id given twice in `kinds`, are errors of class `stagemap_error_data` that
#'   name the ids. A `step` or `variants` id is checked when the table it names arrives, in either order.
#' @family stage map
#' @examples
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("a", "b"),
#'     label = c("Draft", "Review"),
#'     stage = c("w", "c"),
#'     lane = "docs"
#'   ),
#'   stages = data.frame(id = c("w", "c"), label = c("Write", "Check")),
#'   lanes = data.frame(id = "docs", label = "Docs")
#' ) |>
#'   add_links(
#'     data.frame(from = "a", to = "b", kind = "hand"),
#'     kinds = data.frame(id = "hand", label = "Handed over", line = "dashed")
#'   )
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_links <- function(map, links, ..., kinds = NULL, column_names = NULL) {
  checkmate::assert_data_frame(links, null.ok = TRUE)
  checkmate::assert_data_frame(kinds, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  # The kinds are added only with links, so without links they add nothing.
  adds <- !is.null(links) && nrow(links) > 0L
  renamed <- layer_rename(list(links = links, kinds = if (adds) kinds), column_names, call)
  links <- none_if_empty(renamed$links)
  kinds <- renamed$kinds
  lens <- if (inherits(map, "stagemap_widget")) as.list(sm_widget_data(map)$options)[["lens"]]
  # A links column of the lens name is checked only where it is sent.
  if ("links" %in% lens_tables(lens)) {
    stage_map_check_lens_column(links[[lens]], lens, "links", call)
  }
  # The kinds belong to the links: with no links there is nothing to name, so none are added (a later call can).
  kinds <- if (!is.null(links)) none_if_empty(kinds)
  kinds <- stage_map_effects(kinds, call)
  added <- sm_add_data(map, list(links = links, kinds = kinds), call = call)
  # After the data's own checks, so a wrong type or a missing column comes first.
  stage_map_check_data(sm_widget_data(added), call)
  added
}

#' Add zones to a stage map
#'
#' Draws a labelled outline around a group of cards, such as "Needs sign-off". A card joins a zone through its `zone`
#' column. The map shows the zone notes beside the picture unless [stage_map()] was given `panels = FALSE`.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `zones`: `id*`, `label*`, `text`, `note`, `tone`.
#'
#' @inheritParams add_links
#' @param zones A data frame with one row per zone. See "Columns". `NULL`, or a data frame with no rows (such as
#'   `data.frame()`), adds no zones.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"zones"`), each item a
#'   character vector whose names are the map's columns and whose values are yours, such as `list(zones = c(id =
#'   "zone_id"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the tables and the
#'   map's column names are checked all the same. `NULL`, the default, renames nothing.
#' @returns The widget, with the zones added. A widget that has zones already is an error of class
#'   `stagemap_error_layer`. A `zone` of a card that is not in `zones`, and an id given twice in `zones`, are errors of
#'   class `stagemap_error_data` that name the ids.
#' @family stage map
#' @examples
#' map <- stage_map(
#'   cards = data.frame(id = "a", label = "Draft", stage = "w", lane = "docs", zone = "sign"),
#'   stages = data.frame(id = "w", label = "Write"),
#'   lanes = data.frame(id = "docs", label = "Docs")
#' ) |>
#'   add_zones(data.frame(id = "sign", label = "Needs sign-off"))
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_zones <- function(map, zones, ..., column_names = NULL) {
  checkmate::assert_data_frame(zones, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  zones <- layer_rename(list(zones = zones), column_names, call)$zones
  added <- sm_add_data(map, list(zones = none_if_empty(zones)), call = call)
  stage_map_check_data(sm_widget_data(added), call)
  added
}

#' Add steps to play through a stage map
#'
#' Turns the map into a story the reader plays step by step, with a caption for each step. Without steps, the map
#' has one step per stage and shows no player. Adding steps brings the step player, unless [stage_map()] was given
#' `player = FALSE`.
#'
#' A step can also change cards. `changes` lists, for each step, the cards whose status, stage or visibility change
#' when the reader reaches it, and they keep the change in the steps after it. A card moved to another stage glides
#' there, following the map's motion (see [stage_map()]). The change shows in the picture as a map drawn again at that
#' step.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `steps`: `id*`, `label*`, `kicker`, `text`, `stage` (the stage the step is about), `file`, `code`, `code_lines`
#'   (a file's text and the lines to mark, as for a stage).
#' * `changes`: `step*` (a `steps` id), `card*` (a card id from the map's `cards`), `status` (a status id, see the
#'   "Statuses" section of [stage_map()]), `stage` (a stage id: the card moves there), `hidden` (`TRUE` hides the card,
#'   `FALSE` shows it again). One row per card per step. `NA` in `status`, `stage` or `hidden` leaves that
#'   property as it was; a status can be changed to another, but not cleared.
#'
#' @inheritParams add_links
#' @param steps A data frame with one row per step, in playing order. See "Columns". `NULL`, or a data frame with no
#'   rows (such as `data.frame()`), adds no steps and no player.
#' @param changes A data frame with one row per card per step, or `NULL` (or no rows) for steps that change no card.
#'   Every `changes$step` must be an id in `steps$id`, every `changes$card` an id in the map's `cards$id`, every
#'   `changes$stage` an id in its `stages$id` and every `changes$status` a status of the map; a card can change once
#'   at a step. An id that does not match, or a card changed twice at a step, is an error of class
#'   `stagemap_error_data` that names the ids or rows. `changes` without `steps` is an error of class
#'   `stagemap_error_layer`. See "Columns". A column of `changes` that the map does not read is named in a message of
#'   class `stagemap_message_unsent_column`.
#' @param intro The caption shown before the first step, as one string, or `NULL` for none. Added only with `steps`.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"steps"` or `"changes"`),
#'   each item a character vector whose names are the map's columns and whose values are yours, such as `list(changes =
#'   c(card = "card_id"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the
#'   tables and the map's column names are checked all the same. `NULL`, the default, renames nothing.
#' @returns The widget, with the steps added. A widget that has steps already is an error of class
#'   `stagemap_error_layer`. A `stage` of a step that is not a stage of the map, a `step` of a link that is not in
#'   `steps`, and an id given twice in `steps`, are errors of class `stagemap_error_data` that name the ids.
#' @family stage map
#' @examples
#' map <- stage_map(
#'   cards = data.frame(id = "a", label = "Draft", stage = "w", lane = "docs", status = "running"),
#'   stages = data.frame(id = c("w", "c"), label = c("Write", "Check")),
#'   lanes = data.frame(id = "docs", label = "Docs")
#' ) |>
#'   add_steps(
#'     data.frame(id = c("one", "two"), label = c("The draft starts", "The draft moves on")),
#'     changes = data.frame(step = "two", card = "a", status = "done", stage = "c"),
#'     intro = "How the notes were written"
#'   )
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_steps <- function(map, steps, ..., changes = NULL, intro = NULL, column_names = NULL) {
  checkmate::assert_data_frame(steps, null.ok = TRUE)
  checkmate::assert_data_frame(changes, null.ok = TRUE)
  checkmate::assert_string(intro, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  renamed <- layer_rename(list(steps = steps, changes = changes), column_names, call)
  steps <- none_if_empty(renamed$steps)
  changes <- none_if_empty(renamed$changes)
  # The caption belongs to the steps: with no steps there is nothing to introduce, so none is added (a later call can).
  added <- sm_add_data(
    map,
    list(steps = steps, changes = changes),
    options = list(intro = if (!is.null(steps)) intro),
    call = call
  )
  # After the data's own checks, so a wrong type, a missing column or "already has steps" comes first.
  stage_map_check_data(sm_widget_data(added), call)
  stage_map_check_changes(changes, steps, sm_widget_data(added), call)
  if (is.null(steps)) added else stage_map_show_player(added, call)
}

# Refuses `changes` the engine would refuse in the browser, with the values and the fix, in one error: a step `steps`
# lacks, a card or a stage the map lacks, a status the map does not know, a card changed twice at one step, or
# `changes` with no steps at all. `map_data` is the map's R data (its cards, stages and statuses). Caller: add_steps(),
# which has asserted its arguments (`steps` is NULL when it was given none). A row's NA in step or card is the
# converter's to report, and so is a missing column, so the data keeps one message for each mistake.
stage_map_check_changes <- function(changes, steps, map_data, call) {
  if (is.null(changes)) {
    return(invisible(NULL))
  }
  if (is.null(steps)) {
    sm_abort(
      c("{.arg changes} needs {.arg steps}.", "i" = "Each row of {.arg changes} happens at a step: add the steps too."),
      class = "stagemap_error_layer",
      call = call
    )
  }
  unlisted <- function(found, known) {
    found <- as_text(found)
    unique(found[!is.na(found) & !found %in% as_text(known)])
  }
  bad_steps <- if ("step" %in% names(changes) && "id" %in% names(steps)) unlisted(changes$step, steps$id)
  bad_cards <- if ("card" %in% names(changes)) unlisted(changes$card, map_data$cards$id)
  bad_stages <- if ("stage" %in% names(changes)) unlisted(changes$stage, map_data$stages$id)
  problems <- c(
    if (length(bad_steps) > 0L) {
      c(
        "x" = "{.field changes$step} has ids that {.field steps$id} lacks: {.val {bad_steps}}.",
        "i" = "Use an id from {.field steps$id}, or add that step to {.arg steps}."
      )
    },
    if (length(bad_cards) > 0L) {
      c(
        "x" = "{.field changes$card} has ids that are not cards of the map: {.val {bad_cards}}.",
        "i" = "Use an id from the map's {.field cards$id}."
      )
    },
    if (length(bad_stages) > 0L) {
      c(
        "x" = "{.field changes$stage} has ids that are not stages of the map: {.val {bad_stages}}.",
        "i" = "Use an id from the map's {.field stages$id}."
      )
    },
    stage_map_status_problems(changes[["status"]], "changes$status", map_data),
    stage_map_twice_problems(changes)
  )
  if (length(problems) > 0L) {
    sm_abort(
      c("{.arg changes} does not match the steps and cards.", problems),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# The error line for cards that `changes` changes twice at one step (the engine allows one row per card per step), with
# the rows to look at; NULL when there are none. Rows with an NA step or card are the converter's to report. Caller:
# stage_map_check_changes(), after the converter accepted `changes`, so its `step` and `card` columns exist.
stage_map_twice_problems <- function(changes) {
  step <- as_text(changes$step)
  card <- as_text(changes$card)
  key <- ifelse(is.na(step) | is.na(card), NA_character_, paste(step, card, sep = "\r"))
  repeated <- unique(key[!is.na(key) & duplicated(key)])
  if (length(repeated) == 0L) {
    return(NULL)
  }
  where <- vapply(
    repeated,
    function(one) {
      rows <- which(key == one)
      sprintf(
        "card \"%s\" at step \"%s\" (rows %s)",
        card[rows[[1]]],
        step[rows[[1]]],
        paste(rows, collapse = ", ")
      )
    },
    ""
  )
  c(
    "x" = cli_escape(paste0(
      cli::format_inline("{.field changes} changes a card twice at one step: "),
      paste(where, collapse = "; "),
      "."
    )),
    "i" = "Keep one row for each card at each step, with all its changes on it."
  )
}

#' Add variants to a stage map
#'
#' `r lifecycle::badge("experimental")`
#'
#' Variants are versions of one map that the reader switches between, such as a full release and a docs-only one. A
#' card or a link lists the variants it belongs to in its `variants` column, and one that lists none is in every
#' variant. The map draws the cards and links of the chosen variant, in every layout; [stage_map()]'s `variant` says
#' which to start on.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#' * `variants`: `id*`, `label*`.
#'
#' @inheritParams add_links
#' @param variants A data frame with one row per variant. See "Columns". `NULL`, or a data frame with no rows (such
#'   as `data.frame()`), adds no variants.
#' @param column_names Your own column names, as in [stage_map()]: a list named by table (`"variants"`), each item a
#'   character vector whose names are the map's columns and whose values are yours, such as `list(variants = c(id =
#'   "variant_id"))`. In a table that adds nothing (`NULL` or no rows) your columns are not looked for; the tables and
#'   the map's column names are checked all the same. `NULL`, the default, renames nothing.
#' @returns The widget, with the variants added. A widget that has variants already is an error of class
#'   `stagemap_error_layer`. A variant id of a card or a link, or the `variant` of [stage_map()], that is not in
#'   `variants`, and an id given twice in `variants`, are errors of class `stagemap_error_data` that name the ids.
#' @family stage map
#' @examples
#' map <- stage_map(
#'   cards = data.frame(id = "a", label = "Draft", stage = "w", lane = "docs", variants = "full"),
#'   stages = data.frame(id = "w", label = "Write"),
#'   lanes = data.frame(id = "docs", label = "Docs"),
#'   variant = "full"
#' ) |>
#'   add_variants(data.frame(id = c("full", "docs"), label = c("Full release", "Docs only")))
#' class(map)
#' @examplesIf interactive()
#' map
#' @export
add_variants <- function(map, variants, ..., column_names = NULL) {
  checkmate::assert_data_frame(variants, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  check_dots(...)
  call <- rlang::current_env()
  variants <- layer_rename(list(variants = variants), column_names, call)$variants
  added <- sm_add_data(map, list(variants = none_if_empty(variants)), call = call)
  stage_map_check_data(sm_widget_data(added), call)
  added
}
