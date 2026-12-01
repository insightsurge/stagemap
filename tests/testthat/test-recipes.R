# The recipes of the recipes app (inst/examples/recipes/recipes.R): each builds, its code runs and every argument of
# every call has a keyed span. The file is run as the app runs it, in an environment under the package's namespace.

recipes <- new.env(parent = asNamespace("stagemap"))
sys.source(system.file("examples", "recipes", "recipes.R", package = "stagemap"), envir = recipes)
all_recipes <- recipes$recipes_all()

# The calls of `parts` as code_map() lists them.
calls_of <- function(parts) {
  tables <- parts$tables
  tables$cards <- tables$cards %||% data.frame()
  code_map_calls(tables, parts$args)
}

# The keys a span of each call and argument must have: "<call>" and "<call>:<arg>", an argument written without its
# name being named after its table.
expected_keys <- function(parts) {
  unlist(lapply(seq_along(calls_of(parts)), function(i) {
    call <- calls_of(parts)[[i]]
    args <- vapply(
      seq_along(call$args),
      function(j) {
        name <- names(call$args)[[j]]
        if (nzchar(name)) {
          name
        } else if (is.list(call$args[[j]])) {
          call$args[[j]]$table
        } else {
          "ids"
        }
      },
      ""
    )
    c(as.character(i), paste0(i, ":", args))
  }))
}

# The keys of every span of `code`.
span_keys <- function(code) {
  unique(unlist(lapply(code$spans, function(line) lapply(line, function(span) span$key))))
}

# Parts with many rows, so that tables are written as variables.
long_parts <- function(n = 40L) {
  ids <- sprintf("c%02d", seq_len(n))
  list(
    tables = list(
      cards = data.frame(id = ids, label = paste("Card", seq_len(n)), stage = "s", lane = "l"),
      links = data.frame(from = ids[-n], to = ids[-1L], kind = "next"),
      kinds = data.frame(id = "next", label = "Next")
    ),
    args = list(title = "Long")
  )
}

describe("recipes_all()", {
  it("gives at least five recipes named by their ids, each with a title, one plain sentence and parts", {
    expect_gte(length(all_recipes), 5L)
    expect_identical(names(all_recipes), unname(vapply(all_recipes, function(recipe) recipe$id, "")))
    for (recipe in all_recipes) {
      expect_named(recipe, c("id", "title", "about", "parts"))
      checkmate::expect_string(recipe$title, min.chars = 1L)
      expect_match(recipe$about, "^[^.]+[.]$", info = recipe$id)
      expect_named(recipe$parts, c("tables", "args"))
    }
  })

  it("keeps to ASCII, so the file loads in any locale", {
    path <- system.file("examples", "recipes", "recipes.R", package = "stagemap")
    expect_false(anyNA(iconv(readLines(path, warn = FALSE), "UTF-8", "ASCII")))
  })

  it("shows each part of the chain in at least one recipe", {
    parts <- lapply(all_recipes, function(recipe) recipe$parts)
    has_table <- function(name) {
      any(vapply(parts, function(p) nrow(p$tables[[name]] %||% data.frame()) > 0L, logical(1)))
    }
    has_arg <- function(name, value = NULL) {
      any(vapply(
        parts,
        function(p) !is.null(p$args[[name]]) && (is.null(value) || identical(p$args[[name]], value)),
        logical(1)
      ))
    }
    expect_true(has_arg("layout", "levels") && has_arg("target"))
    expect_true(has_table("links") && has_table("kinds"))
    expect_true(has_table("zones"))
    expect_true(has_table("steps") && has_arg("intro"))
    expect_true(has_table("variants") && has_arg("variant"))
    expect_true(any(vapply(parts, function(p) identical(names(p$tables), "cards"), logical(1))))
  })

  it("holds no card id twice", {
    for (recipe in all_recipes) {
      expect_false(anyDuplicated(recipe$parts$tables$cards$id) > 0L, info = recipe$id)
    }
  })
})

describe("recipe_build()", {
  it("builds every recipe into a stage map with its tables", {
    for (recipe in all_recipes) {
      map <- recipes$recipe_build(recipe$parts)
      expect_s3_class(map, "stagemap_widget")
      tables <- stage_map_tables(map)
      expect_identical(tables$cards$id, recipe$parts$tables$cards$id, info = recipe$id)
      for (name in setdiff(names(recipe$parts$tables), "cards")) {
        expect_identical(nrow(tables[[name]]), nrow(recipe$parts$tables[[name]]), info = paste(recipe$id, name))
      }
      expect_identical(map_parts(map)$args$title, recipe$parts$args$title)
    }
  })

  it("passes the arguments on, with the intro to add_steps()", {
    map <- recipes$recipe_build(all_recipes$tomatoes$parts)
    expect_identical(sm_widget_data(map)$options$intro, all_recipes$tomatoes$parts$args$intro)
    map <- recipes$recipe_build(all_recipes$dinner$parts)
    expect_identical(sm_widget_data(map)$options$layout, "levels")
    expect_identical(sm_widget_data(map)$options$target, "serve")
  })

  it("takes the highlight of the parts", {
    parts <- all_recipes$bread$parts
    parts$args$highlight <- list(ids = "bake", links = NULL)
    expect_identical(map_parts(recipes$recipe_build(parts))$args$highlight$ids, "bake")
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_build("bread"), "parts")
    expect_error(recipes$recipe_build(list(tables = list(), args = list())), "cards")
    expect_error(recipes$recipe_build(list(tables = list(cards = "a"), args = list())), "tables")
    expect_error(recipes$recipe_build(list(tables = list(cards = data.frame()), args = 1)), "args")
  })

  it("lets an error in the data through, for the app to show", {
    parts <- all_recipes$bread$parts
    parts$args$layout <- "pie"
    expect_error(recipes$recipe_build(parts), "layout")
  })
})

describe("recipe_code()", {
  it("gives the lines of code_map(), parsing, and running them builds the same kind of map", {
    for (recipe in all_recipes) {
      code <- recipes$recipe_code(recipe$parts)
      expect_identical(code$lines, code_map(recipe$parts), info = recipe$id)
      expect_length(code$spans, length(code$lines))
      built <- run_code(code$lines)
      expect_s3_class(built, "stagemap_widget")
      expect_identical(class(built), class(recipes$recipe_build(recipe$parts)))
      expect_identical(stage_map_tables(built), stage_map_tables(recipes$recipe_build(recipe$parts)), info = recipe$id)
    }
  })

  it("pastes the spans of a line back into the line", {
    for (recipe in all_recipes) {
      code <- recipes$recipe_code(recipe$parts)
      pasted <- vapply(code$spans, function(line) paste0(vapply(line, function(span) span$text, ""), collapse = ""), "")
      expect_identical(pasted, code$lines, info = recipe$id)
    }
  })

  it("gives each span a text, a class of code_tokens() and a key", {
    classes <- c("str", "num", "fn", "arg", "op", "com", "name")
    for (recipe in all_recipes) {
      for (line in recipes$recipe_code(recipe$parts)$spans) {
        for (span in line) {
          expect_named(span, c("text", "class", "key"))
          expect_true(span$class %in% classes)
          expect_true(is.na(span$key) || grepl("^[0-9]+(:[a-z_]+)?$", span$key))
        }
      }
    }
  })

  it("keys every call and every argument of every call, including a table written as a variable", {
    for (recipe in all_recipes) {
      keys <- span_keys(recipes$recipe_code(recipe$parts))
      missing <- setdiff(expected_keys(recipe$parts), keys)
      expect_identical(missing, character(0), info = recipe$id)
      expect_identical(setdiff(keys, c(expected_keys(recipe$parts), NA)), character(0), info = recipe$id)
    }
  })

  it("keys the lines of a table written as a variable to the argument that takes it", {
    parts <- long_parts()
    code <- recipes$recipe_code(parts)
    expect_true(any(startsWith(code$lines, "cards <- data.frame(")))
    expect_true(any(startsWith(code$lines, "links <- data.frame(")))
    for (name in c("cards", "links")) {
      first <- which(startsWith(code$lines, paste0(name, " <- ")))
      call <- if (name == "cards") 1L else 2L
      expect_identical(code$spans[[first]][[1L]]$key, paste0(call, ":", name))
      # The whole block, to its closing bracket, has that key.
      last <- first + which(code$lines[-seq_len(first)] == ")")[[1L]]
      for (i in first:last) {
        keys <- unique(vapply(code$spans[[i]], function(span) span$key, ""))
        expect_true(all(is.na(keys) | keys == paste0(call, ":", name)), info = paste(name, i))
      }
    }
    expect_setequal(setdiff(span_keys(code), NA), expected_keys(parts))
  })

  it("keys a call that runs over several lines: its name, each argument on its lines, and no key for the rest", {
    parts <- long_parts()
    parts$args$title <- paste(rep("a long title", 8L), collapse = " ")
    parts$tables <- parts$tables["cards"]
    parts$tables$cards <- parts$tables$cards[1:2, ]
    code <- recipes$recipe_code(parts)
    first <- which(startsWith(code$lines, "stage_map("))
    expect_true(first > 0L)
    pipeline <- code$spans[first:length(code$spans)]
    keys <- lapply(pipeline, function(line) vapply(line, function(span) span$key, ""))
    expect_true(any(vapply(keys, function(k) any(k == "1", na.rm = TRUE), logical(1))))
    expect_true(any(vapply(keys, function(k) any(k == "1:title", na.rm = TRUE), logical(1))))
    expect_true(is.na(tail(unlist(keys), 1L)))
  })

  it("leaves the library line, the pipe, the brackets and commas of the pipeline and the blank lines without a key", {
    code <- recipes$recipe_code(all_recipes$fete$parts)
    expect_true(all(is.na(vapply(code$spans[[1L]], function(span) span$key, ""))))
    expect_identical(code$spans[[2L]], list())
    pipeline <- code$spans[seq(max(which(code$lines == "")) + 1L, length(code$lines))]
    for (line in pipeline) {
      for (span in line) {
        if (span$text %in% c(" |>", ",", "(", ")")) {
          expect_true(is.na(span$key), info = span$text)
        }
      }
    }
  })

  it("starts no run of one key with a space, so a button made of it does not", {
    for (recipe in all_recipes) {
      for (line in recipes$recipe_code(recipe$parts)$spans) {
        keys <- vapply(line, function(span) span$key, "")
        for (k in seq_along(line)) {
          starts_run <- k == 1L || !identical(keys[[k]], keys[[k - 1L]])
          if (!is.na(keys[[k]]) && starts_run) {
            expect_false(startsWith(line[[k]]$text, " "), info = recipe$id)
          }
        }
      }
    }
  })

  it("numbers the calls by the call list, so a call taken out moves the others up", {
    parts <- all_recipes$shed$parts
    expect_true("2:zones" %in% span_keys(recipes$recipe_code(parts)))
    parts$tables$links <- data.frame(from = "plan", to = "base")
    expect_true("2:links" %in% span_keys(recipes$recipe_code(parts)))
    expect_true("3:zones" %in% span_keys(recipes$recipe_code(parts)))
  })

  it("keys stages and lanes written as tables, and the ids of a highlight", {
    code <- recipes$recipe_code(all_recipes$library$parts)
    expect_true(all(c("1:cards", "1:stages", "1:lanes", "1:statuses", "1:layout", "1:title") %in% span_keys(code)))
    parts <- all_recipes$bread$parts
    parts$args$highlight <- list(ids = "bake", links = NULL)
    code <- recipes$recipe_code(parts)
    expect_true(all(c("2", "2:ids") %in% span_keys(code)))
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_code("bread"), "parts")
    expect_error(recipes$recipe_code(list(tables = list(1), args = list())), "tables")
  })
})

describe("recipe_args()", {
  it("has one row for each stage_map() argument but the tables and the dots, in the order of the function", {
    args <- recipes$recipe_args(all_recipes$bread$parts)
    expect_identical(args$name, setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "...")))
    expect_named(args, c("name", "written", "value", "kind", "choices", "help", "levels_only", "why"))
    expect_type(args$choices, "list")
    expect_type(args$written, "logical")
    expect_true(all(args$kind %in% c("text", "choice", "flag", "count", "table", "kept")))
  })

  it("gives each argument its kind", {
    args <- recipes$recipe_args(all_recipes$bread$parts)
    kind <- stats::setNames(args$kind, args$name)
    expect_identical(unname(kind[c("title")]), "text")
    expect_identical(unname(kind[c("layout", "target", "variant", "dismiss")]), rep("choice", 4L))
    expect_identical(unname(kind[c("legend", "motion", "bundle_links", "panels")]), rep("flag", 4L))
    expect_identical(unname(kind[["cell_columns"]]), "count")
    expect_identical(unname(kind[["statuses"]]), "table")
    expect_identical(unname(kind[c("player", "width", "height", "element_id")]), rep("kept", 4L))
  })

  it("marks target and variant as levels only, and explains every kept argument without naming the studio", {
    args <- recipes$recipe_args(all_recipes$bread$parts)
    expect_identical(args$name[args$levels_only], c("target", "variant"))
    kept <- args[args$kind == "kept", ]
    expect_true(all(!is.na(kept$why) & nzchar(kept$why)))
    expect_true(all(is.na(args$why[args$kind != "kept"])))
    expect_false(any(grepl("studio", c(args$help, args$why), ignore.case = TRUE)))
    expect_true(all(nzchar(args$help)))
  })

  it("gives the choices the function accepts and the recipe's own cards and variants", {
    args <- recipes$recipe_args(all_recipes$bike$parts)
    choices <- stats::setNames(args$choices, args$name)
    expect_identical(choices$layout, c("grid", "levels", "dates"))
    expect_identical(choices$dismiss, c("any", "no_outside"))
    expect_identical(choices$target, all_recipes$bike$parts$tables$cards$id)
    expect_identical(choices$variant, c("road", "trail"))
    expect_identical(choices$title, character(0))
    for (value in choices$layout) {
      expect_no_error(checkmate::assert_choice(value, sm_spec()$fields$options$fields$layout$values))
    }
    bread <- recipes$recipe_args(all_recipes$bread$parts)
    expect_identical(bread$choices[bread$name == "variant"][[1L]], character(0))
  })

  it("says what is written, with the text as the code writes it, and the default's text when it is not", {
    args <- recipes$recipe_args(all_recipes$dinner$parts)
    row <- function(name) args[args$name == name, ]
    expect_true(row("layout")$written)
    expect_identical(row("layout")$value, "\"levels\"")
    expect_identical(row("target")$value, "\"serve\"")
    expect_false(row("legend")$written)
    expect_identical(row("legend")$value, "TRUE")
    expect_identical(row("cell_columns")$value, "1")
    expect_identical(row("dismiss")$value, "\"no_outside\"")
    expect_identical(row("variant")$value, "NULL")
  })

  it("counts a value equal to its default as not written, as the code does", {
    parts <- all_recipes$bread$parts
    parts$args$legend <- TRUE
    parts$args$cell_columns <- 1L
    args <- recipes$recipe_args(parts)
    expect_false(args$written[args$name == "legend"])
    expect_false(args$written[args$name == "cell_columns"])
    expect_false(any(grepl("legend|cell_columns", recipes$recipe_code(parts)$lines)))
  })

  it("reads a statuses table as written: its variable's name when the code lifts it, else the table in place", {
    args <- recipes$recipe_args(all_recipes$library$parts)
    expect_true(args$written[args$name == "statuses"])
    bread <- recipes$recipe_args(all_recipes$bread$parts)
    expect_false(bread$written[bread$name == "statuses"])
    parts <- list(
      tables = list(
        cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "blocked"),
        statuses = data.frame(id = "blocked", label = "Blocked")
      ),
      args = list()
    )
    args <- recipes$recipe_args(parts)
    expect_true(args$written[args$name == "statuses"])
    expect_match(args$value[args$name == "statuses"], "^data[.]frame[(]id = \"blocked\"")
    expect_true(any(grepl("statuses = data.frame(", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    lifted <- recipes$recipe_args(all_recipes$library$parts)
    expect_identical(lifted$value[lifted$name == "statuses"], "statuses")
  })

  it("reads the short form of statuses, a named character vector, as written", {
    parts <- all_recipes$bread$parts
    parts$args$statuses <- c(done = "Finished")
    args <- recipes$recipe_args(parts)
    expect_true(args$written[args$name == "statuses"])
    expect_identical(args$value[args$name == "statuses"], "c(done = \"Finished\")")
    expect_true(any(grepl("statuses = c(done = \"Finished\")", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_args("bread"), "parts")
    expect_error(recipes$recipe_args(list(tables = list(), args = 1)), "args")
  })
})

describe("recipe_set_arg()", {
  it("sets an argument, so the code writes it", {
    parts <- recipes$recipe_set_arg(all_recipes$bread$parts, "legend", FALSE)
    expect_false(parts$args$legend)
    code <- recipes$recipe_code(parts)
    expect_true(any(grepl("legend = FALSE", code$lines, fixed = TRUE)))
    expect_true("1:legend" %in% span_keys(code))
    args <- recipes$recipe_args(parts)
    expect_identical(args$value[args$name == "legend"], "FALSE")
  })

  it("removes an argument that is set to its default, so the code stops writing it", {
    parts <- recipes$recipe_set_arg(all_recipes$bread$parts, "legend", FALSE)
    parts <- recipes$recipe_set_arg(parts, "legend", TRUE)
    expect_false("legend" %in% names(parts$args))
    expect_false(any(grepl("legend", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    parts <- recipes$recipe_set_arg(all_recipes$dinner$parts, "layout", "grid")
    expect_false("layout" %in% names(parts$args))
    expect_false("1:layout" %in% span_keys(recipes$recipe_code(parts)))
    parts <- recipes$recipe_set_arg(parts, "cell_columns", 3)
    parts <- recipes$recipe_set_arg(parts, "cell_columns", 1L)
    expect_false("cell_columns" %in% names(parts$args))
  })

  it("removes an argument that is set to NULL, and leaves the rest as it was", {
    parts <- recipes$recipe_set_arg(all_recipes$dinner$parts, "target", NULL)
    expect_false("target" %in% names(parts$args))
    expect_identical(parts$tables, all_recipes$dinner$parts$tables)
    expect_identical(parts$args$layout, "levels")
    parts <- recipes$recipe_set_arg(all_recipes$tomatoes$parts, "intro", NULL)
    expect_false("intro" %in% names(parts$args))
  })

  it("sets an argument that the recipe did not write, and still builds", {
    parts <- recipes$recipe_set_arg(all_recipes$bread$parts, "cell_columns", 2)
    expect_identical(parts$args$cell_columns, 2)
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    expect_true(any(grepl("cell_columns = 2", recipes$recipe_code(parts)$lines, fixed = TRUE)))
  })

  it("keeps a value for intro and for highlight on a recipe that has neither", {
    parts <- recipes$recipe_set_arg(all_recipes$bread$parts, "intro", "Hello")
    expect_identical(parts$args$intro, "Hello")
    highlight <- list(ids = "bake")
    parts <- recipes$recipe_set_arg(all_recipes$bread$parts, "highlight", highlight)
    expect_identical(parts$args$highlight, highlight)
    expect_identical(map_parts(recipes$recipe_build(parts))$args$highlight$ids, "bake")
  })

  it("carries the links of a highlight to the map and the code", {
    links <- data.frame(from = "hall", to = "stalls")
    parts <- recipes$recipe_set_arg(all_recipes$fete$parts, "highlight", list(ids = c("hall", "stalls"), links = links))
    built <- map_parts(recipes$recipe_build(parts))$args$highlight
    expect_identical(built$ids, c("hall", "stalls"))
    expect_identical(as.character(built$links$from), "hall")
    expect_identical(as.character(built$links$to), "stalls")
    code <- recipes$recipe_code(parts)
    expect_true(any(grepl("links = data.frame(", code$lines, fixed = TRUE)))
    expect_true(all(c("3", "3:ids", "3:links") %in% span_keys(code)))
    expect_setequal(setdiff(span_keys(code), NA), expected_keys(parts))
  })

  it("refuses statuses, which is a table of the parts, and a name that is not an argument", {
    expect_error(
      recipes$recipe_set_arg(all_recipes$bread$parts, "statuses", data.frame(id = "a")),
      "name"
    )
    expect_error(recipes$recipe_set_arg(all_recipes$bread$parts, "statuses", c(done = "Pass")), "name")
  })

  it("refuses a name that is not an argument, and parts that are not parts", {
    expect_error(recipes$recipe_set_arg(all_recipes$bread$parts, "colour", "red"), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$bread$parts, c("title", "legend"), "x"), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$bread$parts, "cards", data.frame()), "name")
    expect_error(recipes$recipe_set_arg("bread", "title", "x"), "parts")
    expect_error(recipes$recipe_set_arg(all_recipes$bread$parts, "title", sum), "value")
  })
})

describe("recipe_id_columns()", {
  it("lists the columns that hold an id, with the table each names", {
    columns <- recipes$recipe_id_columns()
    expect_named(columns, c("table", "column", "refers"))
    expect_type(columns$table, "character")
    expect_false(anyDuplicated(columns[c("table", "column")]) > 0L)
    pairs <- paste(columns$table, columns$column, sep = "$")
    expect_true(all(
      c("cards$id", "cards$stage", "cards$lane", "links$from", "links$to", "zones$id", "steps$id", "variants$id") %in%
        pairs
    ))
    expect_identical(columns$refers[pairs == "cards$stage"], "stages")
    expect_identical(columns$refers[pairs == "cards$lane"], "lanes")
    expect_identical(columns$refers[pairs == "links$from"], "cards")
    expect_identical(columns$refers[pairs == "changes$card"], "cards")
    expect_identical(columns$refers[pairs == "cards$zone"], "zones")
  })

  it("names only tables of the map and columns that the tables have", {
    columns <- recipes$recipe_id_columns()
    expect_true(all(columns$table %in% map_table_names))
    expect_true(all(columns$refers %in% map_table_names))
    fields <- sm_spec()$fields
    for (i in seq_len(nrow(columns))) {
      expect_true(
        columns$column[[i]] %in% names(fields[[columns$table[[i]]]]$fields),
        info = paste(columns$table[[i]], columns$column[[i]])
      )
    }
  })

  it("matches the ids the recipes hold: a cell that names a table's id is one of its ids", {
    columns <- recipes$recipe_id_columns()
    for (recipe in all_recipes) {
      tables <- recipe$parts$tables
      derived <- list(
        stages = unique(tables$cards$stage),
        lanes = unique(tables$cards$lane)
      )
      ids <- function(name) {
        if (is.data.frame(tables[[name]])) tables[[name]]$id else derived[[name]]
      }
      for (i in seq_len(nrow(columns))) {
        table <- tables[[columns$table[[i]]]]
        if (is.null(table) || !columns$column[[i]] %in% names(table)) {
          next
        }
        cells <- table[[columns$column[[i]]]]
        cells <- as.character(cells[!is.na(cells)])
        expect_true(
          all(cells %in% ids(columns$refers[[i]])),
          info = paste(recipe$id, columns$table[[i]], columns$column[[i]])
        )
      }
    }
  })
})
