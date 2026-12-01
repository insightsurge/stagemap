# The recipes of the recipes app (inst/examples/recipes/app.R) and the functions that turn one into a map, its code
# and its argument list. The app and tests/testthat/test-recipes.R run this file with sys.source() in an environment
# under the package's namespace, so internal helpers (code_map(), code_tokens(), studio_build()-style code) are in
# reach without `:::`.
#
# A recipe is `list(id, title, about, parts)`, where `parts` is `list(tables, args)`: the shape map_parts() returns and
# code_map() takes. The app keeps the chain as these parts; the map is built from them and the code is printed from
# them, never parsed back.
#
# CONTRACT (step one of #151). Builders keep these names and return shapes; anything else here is theirs to change.
#
# recipes_all()                      named list of recipes (at least five), names are the recipe ids.
# recipe_build(parts)                the htmlwidget map; never errors for a recipe from recipes_all().
# recipe_code(parts)                 list(lines = character(), spans = list()): one entry of `spans` per line, each a
#                                    list of `list(text, class, key)`. `class` as code_tokens() gives it. `key` says
#                                    which part of the chain the span belongs to:
#                                      "<call>"        the function name of call number <call> (1 = stage_map());
#                                      "<call>:<arg>"  an argument of that call, name and value (`1:layout`,
#                                                      `1:cards`, `2:links`); a table lifted into a variable line
#                                                      (`cards <- data.frame(`) keys to the argument that takes it;
#                                      NA              anything else (`library(stagemap)`, `|>`, blank lines).
#                                    Keys come from the call list (code_map_calls()), never from parsing the text.
#                                    paste0() of a line's span texts gives the line back.
# recipe_args(parts)                 data.frame, one row per stage_map() argument except cards, stages, lanes and
#                                    `...`: name, written (logical), value (the R text as written, or the default's
#                                    text when not written), kind ("text", "choice", "flag", "count", "table",
#                                    "kept"), choices (list column; character() when none), help (one line),
#                                    levels_only (logical: only the levels layout uses it), why (the reason a "kept"
#                                    argument is not edited here; NA otherwise).
# recipe_set_arg(parts, name, value) parts with `args[[name]]` set; a value equal to the default is removed, so the
#                                    code stops writing it.
# recipe_id_columns()                data.frame(table, column, refers): the columns that hold a card, stage, lane or
#                                    link id, for the Data view's cross-table highlight (`refers` is the table whose
#                                    `id` the cell names, such as cards$stage -> "stages").

recipes_all <- function() {
  list(
    fixture = list(
      id = "fixture",
      title = "Fixture",
      about = "A placeholder recipe until the recipes are written.",
      parts = list(
        tables = list(cards = data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s1", "s2"), lane = "l1")),
        args = list(layout = "grid")
      )
    )
  )
}

recipe_build <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  do.call(stage_map, c(list(cards = parts$tables$cards), parts$args))
}

recipe_code <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  lines <- code_map(parts)
  spans <- lapply(code_tokens(lines), function(line) {
    lapply(line, function(span) c(span, list(key = NA_character_)))
  })
  list(lines = lines, spans = spans)
}

recipe_args <- function(parts) {
  checkmate::assert_list(parts, names = "unique")
  names <- setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "..."))
  out <- data.frame(
    name = names,
    written = names %in% names(parts$args),
    value = "",
    kind = "kept",
    help = "",
    levels_only = names %in% c("target", "variant"),
    why = NA_character_,
    stringsAsFactors = FALSE
  )
  out$choices <- rep(list(character()), nrow(out))
  out
}

recipe_set_arg <- function(parts, name, value) {
  checkmate::assert_list(parts, names = "unique")
  checkmate::assert_string(name)
  parts$args[[name]] <- value
  parts
}

recipe_id_columns <- function() {
  data.frame(
    table = c("cards", "cards", "cards", "links", "links"),
    column = c("id", "stage", "lane", "from", "to"),
    refers = c("cards", "stages", "lanes", "cards", "cards"),
    stringsAsFactors = FALSE
  )
}
