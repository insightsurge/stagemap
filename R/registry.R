# The registry: what a developer's code can depend on that the engine's contract does not say. What the contract
# already says (field names, types, allowed values, defaults) is read through sm_spec() and not repeated here; whatever
# reads it is a function, so nothing is read while the package installs. Readers: the checks of stage_map(), the layer
# functions and sm_widget(), the pick handler's tests, and the surface test (tests/testthat/helper-surface.R).

# --- Named values ------------------------------------------------------------------------------------------------

# The values `layout`, `orientation`, `motion`, `bundle_links` and `flow` take, the default first. The layouts are
# listed here and not read from the engine's contract: a layout of the engine needs its tables read in R too.
stage_map_choices <- list(
  layout = c("grid", "dates", "relay"),
  orientation = c("landscape", "portrait"),
  motion = c("on", "off", "once"),
  bundle_links = c("none", "trunk", "pair"),
  flow = c("off", "on", "once", "picked")
)

# Those of `stage_map_choices` that the map cannot draw yet.
stage_map_later <- list(motion = "once", bundle_links = "pair", flow = c("once", "picked"))

# The lists of values that stay as they are. Every other list may gain values.
closed_value_lists <- c("sm_trace(direction)", "kinds$colour_from", "input$<id>_pick$by")

# Every list of named values a developer's code can use, named by where it is used: each `list(values, may_grow)`. An
# argument is written `fn(arg)` and a column `table$column`. A value the map cannot draw yet is not listed: it promises
# nothing.
sm_value_lists <- function() {
  fields <- sm_spec()$fields
  options <- fields$options$fields
  drawn <- lapply(stats::setNames(nm = names(stage_map_choices)), function(name) {
    setdiff(stage_map_choices[[name]], stage_map_later[[name]])
  })
  columns <- unlist(
    lapply(map_table_names, function(table) {
      listed <- Filter(function(field) !is.null(field$values), fields[[table]]$fields)
      listed <- listed[unreserved_names(as.character(names(listed)), table)]
      stats::setNames(lapply(listed, function(field) field$values), sprintf("%s$%s", table, names(listed)))
    }),
    recursive = FALSE
  )
  lists <- c(
    # The layout is stage_map()'s; the other choices are switches of map_options().
    stats::setNames(
      drawn,
      sprintf("%s(%s)", ifelse(names(drawn) == "layout", "stage_map", "map_options"), names(drawn))
    ),
    list(
      "map_options(density)" = options$density$values,
      "map_options(routing)" = options$routing$values,
      "map_options(card_order)" = options$card_order$values,
      "map_options(tone_labels_at)" = options$tone_labels_at$values,
      "map_options(outside_click)" = options$outside_click$values,
      "sm_trace(direction)" = eval(formals(sm_trace)$direction),
      "sm_check(checks)" = check_names,
      "map_theme(roles)" = theme_role_names(),
      "map_theme(mode)" = eval(formals(map_theme)$mode),
      "statuses (built in)" = names(options$status_labels$fields),
      "statuses$icon" = sm_icon_names(),
      "input$<id>_pick$kind" = names(shiny_pick_kinds),
      # "host" is a verb's own choice, which never reaches the pick.
      "input$<id>_pick$by" = setdiff(unlist(sm_spec()$event_data[["stagemap:select"]]$by$values), "host")
    ),
    columns
  )
  lapply(stats::setNames(nm = names(lists)), function(name) {
    list(values = as.character(unlist(lists[[name]])), may_grow = !name %in% closed_value_lists)
  })
}

# --- Arguments ---------------------------------------------------------------------------------------------------

# The arguments that take the map or a table of its data.
table_arguments <- c(
  "map",
  "cards",
  "stages",
  "lanes",
  "links",
  "kinds",
  "zones",
  "moments",
  "changes",
  "variants",
  "items",
  "stays"
)

# For each argument of the functions that make, extend or theme a map, but for the tables and `...`: whether another
# value changes the drawing.
argument_draws <- list(
  stage_map = c(
    column_names = FALSE,
    title = TRUE,
    subtitle = TRUE,
    alt = FALSE,
    layout = TRUE,
    statuses = TRUE,
    focus_column = TRUE,
    options = TRUE,
    theme = TRUE,
    class = FALSE,
    width = TRUE,
    height = TRUE,
    element_id = FALSE
  ),
  relay_map = c(column_names = FALSE),
  date_map = c(column_names = FALSE),
  add_links = c(column_names = FALSE),
  add_zones = c(column_names = FALSE),
  add_moments = c(intro = TRUE, column_names = FALSE),
  add_variants = c(column_names = FALSE),
  add_items = c(column_names = FALSE),
  map_options = c(
    orientation = TRUE,
    motion = TRUE,
    legend = TRUE,
    summary = TRUE,
    cell_columns = TRUE,
    card_order = TRUE,
    item_rows = TRUE,
    item_rows_max = TRUE,
    item_bands = TRUE,
    tone_labels = TRUE,
    tone_labels_at = TRUE,
    bundle_links = TRUE,
    flow = TRUE,
    density = TRUE,
    full_screen = TRUE,
    outside_click = FALSE,
    player = TRUE,
    panels = TRUE,
    routing = TRUE
  ),
  map_theme = c(
    accent = TRUE,
    bg = TRUE,
    fg = TRUE,
    font = TRUE,
    heading_font = TRUE,
    mono_font = TRUE,
    radius = TRUE,
    roles = TRUE,
    mode = TRUE
  )
)

# The arguments of `argument_draws` as a data frame with a row each: `fn`, `argument`, `draws`, and `may_grow`, which
# is NA for an argument with no list of named values.
sm_arguments <- function() {
  lists <- sm_value_lists()
  rows <- lapply(names(argument_draws), function(fn) {
    draws <- argument_draws[[fn]]
    argument <- as.character(names(draws))
    may_grow <- vapply(sprintf("%s(%s)", fn, argument), function(key) lists[[key]]$may_grow %||% NA, logical(1))
    data.frame(fn = rep(fn, length(argument)), argument = argument, draws = unname(draws), may_grow = unname(may_grow))
  })
  do.call(rbind, rows)
}

# --- Columns -----------------------------------------------------------------------------------------------------

# Column names that are set aside, each `list(tables, feature)`: the tables that set the name aside and the feature that
# will read it there. The map reads nothing from such a column yet, so it is not sent to the engine; in any other table
# the name is free. A table that is not in `map_table_names` is one no function takes yet.
reserved_names <- list(
  planned_stage = list(tables = "cards", feature = "plan against actual"),
  value = list(tables = c("cards", "links"), feature = "quantities on cards and links"),
  parent = list(tables = c("stages", "lanes"), feature = "nested stages and lanes"),
  gate = list(tables = c("stages", "lanes"), feature = "gates and queues"),
  severity = list(tables = "statuses", feature = "the worst status shown for a group of cards"),
  group = list(tables = "links", feature = "branch groups of links"),
  need = list(tables = "groups", feature = "how many branches of a group are needed")
)

# The names reserved in the table `table`, in the order of `reserved_names`.
reserved_in <- function(table) {
  checkmate::assert_string(table, min.chars = 1L)
  as.character(names(Filter(function(name) table %in% name$tables, reserved_names)))
}

# The tables that reserve names but that no function takes yet.
later_tables <- function() {
  setdiff(unique(unlist(lapply(reserved_names, function(name) name$tables), use.names = FALSE)), map_table_names)
}

# `names`, columns of the table `table`, without those reserved in it.
unreserved_names <- function(names, table) {
  checkmate::assert_character(names, any.missing = FALSE)
  checkmate::assert_string(table, min.chars = 1L)
  setdiff(names, reserved_in(table))
}

# The columns R reads itself and turns into something the engine takes, by table: `as`, the table and field of the
# engine each is drawn as, and `note`, what an error about its content adds, as a table may have a column of that name
# with something else in it. `after` of the cards makes links (see map_drawn()).
r_columns <- list(
  cards = list(
    after = list(
      as = c("links", "from"),
      note = "`after` draws an arrow from the card it names: rename a column of your own that holds something else.",
      several = "One id per cell: add a second arrow with `add_links()`."
    )
  )
)

# The columns of the map's table `table` that are in use: the fields the engine's contract gives it and those R reads
# itself (see r_columns), less the names reserved in it.
used_columns <- function(table) {
  checkmate::assert_choice(table, map_table_names)
  unreserved_names(c(as.character(names(sm_spec()$fields[[table]]$fields)), names(r_columns[[table]])), table)
}

# The state of every column that has one, as a list by table of character vectors named by column: "in use" or
# "reserved". Any other name is free: the map keeps such a column in R. A table no function takes yet holds only
# reserved names.
sm_column_states <- function() {
  lapply(stats::setNames(nm = c(map_table_names, later_tables())), function(table) {
    used <- if (table %in% map_table_names) used_columns(table) else character()
    reserved <- reserved_in(table)
    c(
      stats::setNames(rep("in use", length(used)), used),
      stats::setNames(rep("reserved", length(reserved)), reserved)
    )
  })
}

# The reserved names by table, as the help of stage_map() lists them: the map's tables first, then those no function
# takes yet.
reserved_names_help <- function() {
  listed <- function(tables) {
    tables <- tables[lengths(lapply(tables, reserved_in)) > 0L]
    each <- vapply(
      tables,
      function(table) paste0("`", table, "` (", paste0("`", reserved_in(table), "`", collapse = ", "), ")"),
      character(1)
    )
    paste(each, collapse = ", ")
  }
  list(taken = listed(map_table_names), later = listed(later_tables()))
}

# The tables whose column `focus_column` names is sent: the cards always, and the links unless the name is reserved in
# them.
focus_tables <- function(focus_column) {
  checkmate::assert_string(focus_column, min.chars = 1L, null.ok = TRUE)
  if (is.null(focus_column)) {
    return(character())
  }
  c("cards", if (!focus_column %in% reserved_in("links")) "links")
}

# Says, once for each table and name, that a column of a table has a reserved name and is not sent, and what the name is
# set aside for. `tables` is a named list of the tables one call was given (an item that is not a data frame is passed
# over). A column that `focus_column` names and sends (see focus_tables()) gets no message.
inform_reserved_columns <- function(tables, focus_column = NULL) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_string(focus_column, min.chars = 1L, null.ok = TRUE)
  for (table in names(tables)) {
    if (!is.data.frame(tables[[table]])) {
      next
    }
    sent <- if (table %in% focus_tables(focus_column)) focus_column
    # Only a column of the cards can be named in `focus_column`.
    hint <- switch(
      table,
      cards = "Name it in {.arg focus_column} to send it, or give it another name.",
      links = "Give it another name; a {.arg focus_column} is a column of the cards.",
      "It stays in the table in R."
    )
    for (column in setdiff(intersect(names(tables[[table]]), reserved_in(table)), sent)) {
      sm_inform(
        c(
          paste(
            "The column {.field {table}${column}} is not sent to the map:",
            "the name {.val {column}} is reserved for {reserved_names[[column]]$feature}."
          ),
          "i" = hint
        ),
        class = "stagemap_message_reserved_column"
      )
    }
  }
  invisible(NULL)
}

# `fields` (the fields of a map's data) without the names reserved in each table, so the converter leaves those columns
# out even when the engine's contract lists one.
sm_unreserved_fields <- function(fields) {
  checkmate::assert_list(fields, names = "named")
  for (table in intersect(names(fields), map_table_names)) {
    inner <- fields[[table]]$fields
    if (!is.null(inner)) {
      fields[[table]]$fields <- inner[unreserved_names(names(inner), table)]
    }
  }
  fields
}

# --- Shiny inputs ------------------------------------------------------------------------------------------------

# The kinds of Shiny field, each `list(type, empty)`, where `empty` is the value of a field with nothing to say. A
# "record" is always there and holds fields of its own.
text_field <- list(type = "text", empty = NULL)
ids_field <- list(type = "ids", empty = character())
list_field <- list(type = "list", empty = NULL)
record_field <- list(type = "record", empty = NULL)
flag_field <- list(type = "flag", empty = FALSE)

# The fields of each input a map gives a Shiny server, by the suffix of `input$<id>_<suffix>`, in order. A field inside
# another is written `outer$inner`; `value` is an input that is one value.
shiny_inputs <- list(
  selected = list(value = ids_field),
  hovered = list(value = ids_field),
  pick = list(
    kind = text_field,
    id = text_field,
    ids = ids_field,
    items = ids_field,
    links = ids_field,
    stage = text_field,
    previous = text_field,
    label = text_field,
    kept = list_field,
    "kept$kind" = text_field,
    "kept$id" = text_field,
    "kept$ids" = ids_field,
    "kept$items" = ids_field,
    "kept$links" = ids_field,
    "kept$stage" = text_field,
    by = text_field,
    cleared = flag_field
  ),
  state = list(
    kind = text_field,
    id = text_field,
    ids = ids_field,
    items = ids_field,
    links = ids_field,
    stage = text_field,
    moment = text_field,
    variant = text_field,
    highlight = record_field,
    "highlight$ids" = ids_field,
    "highlight$links" = ids_field,
    "highlight$items" = ids_field,
    hidden = ids_field,
    disabled = ids_field,
    focus = record_field,
    "focus$kinds" = ids_field,
    "focus$statuses" = ids_field,
    "focus$values" = ids_field,
    "focus$column" = text_field,
    folded = record_field,
    "folded$stages" = ids_field,
    "folded$lanes" = ids_field,
    full_screen = flag_field,
    paused = flag_field
  )
)

# The fields of a pick (`input$<id>_pick`), in order. The engine's `select` event holds more (`details`, `about`, `via`,
# `at`, `seq`, `part` and `name`); they are not passed, and fields may be added here later but none removed.
pick_fields <- grep("$", names(shiny_inputs$pick), fixed = TRUE, value = TRUE, invert = TRUE)

# The fields of a pick, beside `kind`, that each kind of pick can fill; every other field is empty.
shiny_pick_kinds <- list(
  card = c("id", "ids", "items", "previous", "label", "kept", "by"),
  stage = c("stage", "previous", "label", "kept", "by"),
  all = c("previous", "by", "cleared"),
  link = c("ids", "links", "items", "previous", "label", "kept", "by"),
  bundle = c("ids", "links", "items", "label", "kept", "by"),
  item = c("ids", "items", "previous", "label", "kept", "by")
)

# --- Words in one string -----------------------------------------------------------------------------------------

# The columns of words that may hold several words in one string ("dashed strikethrough"), which the converter splits:
# the engine reads each item of the list it is sent as one word. Other columns of words keep a string whole.
spaced_word_columns <- "appearance"

# --- Style hooks -------------------------------------------------------------------------------------------------

# The public names a style can reach, names only: the colour roles map_theme() takes, the CSS variables the engine's
# contract lists and the attribute on the element a map is drawn in.
sm_style_hooks <- function() {
  contract <- sm_read("stage-map.json")
  list(colour_roles = theme_role_names(), tokens = names(contract$tokens), root_attribute = contract$root$attribute)
}
