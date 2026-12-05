# The names the package keeps for itself. Callers: stage_map(), the layer functions (sm_add_data()) and sm_widget().

# Column names that are set aside: the map reads nothing from a column with one of these names yet, so such a column is
# not sent to the engine.
reserved_columns <- c(
  "parent",
  "gate",
  "item",
  "group",
  "order",
  "actor",
  "planned_stage",
  "state",
  "effect",
  "need"
)

# Says, once for each table and name, that a column of a table has a reserved name and is not sent. `tables` is a named
# list of the tables one call was given (an item that is not a data frame is passed over). The column `lens` names is
# sent, so it gets no message.
inform_reserved_columns <- function(tables, lens = NULL) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_string(lens, min.chars = 1L, null.ok = TRUE)
  for (table in names(tables)) {
    if (!is.data.frame(tables[[table]])) {
      next
    }
    # `lens` can name a column of the cards and the links only.
    by_lens <- table %in% c("cards", "links")
    sent <- if (by_lens) lens
    hint <- if (by_lens) {
      "Name it in {.arg lens} to send it, or give it another name."
    } else {
      "It stays in the table in R."
    }
    for (column in setdiff(intersect(names(tables[[table]]), reserved_columns), sent)) {
      sm_inform(
        c(
          "The column {.field {table}${column}} is not sent to the map: the name {.val {column}} is reserved.",
          "i" = hint
        ),
        class = "stagemap_message_reserved_column"
      )
    }
  }
  invisible(NULL)
}

# `fields` (the fields of a map's data) without the reserved names in any table, so the converter leaves those columns
# out even when the engine's contract lists one.
sm_unreserved_fields <- function(fields) {
  checkmate::assert_list(fields, names = "named")
  for (table in intersect(names(fields), map_table_names)) {
    inner <- fields[[table]]$fields
    if (!is.null(inner)) {
      fields[[table]]$fields <- inner[setdiff(names(inner), reserved_columns)]
    }
  }
  fields
}
