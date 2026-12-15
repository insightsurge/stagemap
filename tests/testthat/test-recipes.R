# The recipes of the recipes app (inst/examples/recipes/recipes.R): each builds, its chain is keyed, its copy text runs,
# every call has its arguments, and a call taken out comes back as it was. The file is run as the app runs it, in an
# environment under the package's namespace.

recipes <- new.env(parent = asNamespace("stagemap"))
sys.source(system.file("examples", "recipes", "recipes.R", package = "stagemap"), envir = recipes)
all_recipes <- recipes$recipes_all()

# The calls of `parts` as the chain writes them (code_map_calls(), with the defaults that are held put back).
calls_of <- function(parts) {
  tables <- parts$tables
  tables$cards <- tables$cards %||% data.frame()
  recipes$recipe_chain_calls(tables, parts$args)
}

# The keys a span of each call and argument must have: "<call>" and "<call>:<arg>", an argument written without its
# name being named after its table.
expected_keys <- function(parts) {
  calls <- calls_of(parts)
  unlist(lapply(seq_along(calls), function(i) {
    call <- calls[[i]]
    args <- unlist(lapply(
      seq_along(call$args),
      function(j) {
        name <- names(call$args)[[j]]
        if (inherits(call$args[[j]], "stagemap_options")) {
          c(name, names(call$args[[j]]))
        } else if (nzchar(name)) {
          name
        } else if (is.list(call$args[[j]])) {
          call$args[[j]]$table
        } else {
          "ids"
        }
      }
    ))
    # sm_variant()'s variant is keyed to add_variants(), where the app sets it
    c(as.character(i), if (!is.null(call$arg_key)) call$arg_key else paste0(i, ":", args))
  }))
}

# The keys of every span of `code`.
span_keys <- function(code) {
  unique(unlist(lapply(code$spans, function(line) lapply(line, function(span) span$key))))
}

# The text of the spans of each line.
span_text <- function(code) {
  vapply(code$spans, function(line) paste0(vapply(line, function(span) span$text, ""), collapse = ""), "")
}

# The arguments of the map's call that the app sets itself and keeps as the recipe writes them.
kept_args <- c(
  "column_names",
  "statuses",
  "motion",
  "tone_labels",
  "outside_click",
  "player",
  "panels",
  "class",
  "width",
  "height",
  "element_id"
)

# The layers that are in the chain of `parts`.
layers_in <- function(parts) {
  calls <- recipes$recipe_calls(parts)
  calls$fn[calls$present & calls$fn != "stage_map"]
}

# Parts with many rows, so that a call runs over several lines.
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
  it("gives the recipes named by their ids, each with a title, one plain sentence and parts", {
    expect_identical(
      names(all_recipes),
      c(
        "sample",
        "lineage",
        "qc",
        "submission",
        "startup",
        "overnight",
        "trial",
        "logistics",
        "desk",
        "samples",
        "manufacturing",
        "validation",
        paste0("learn_", 1:11),
        "scheduler"
      )
    )
    expect_identical(names(all_recipes), unname(vapply(all_recipes, function(recipe) recipe$id, "")))
    for (recipe in all_recipes) {
      expect_named(recipe, c("id", "title", "about", "kinds", "parts"))
      expect_true(all(recipe$kinds %in% recipes$recipe_kinds$id), info = recipe$id)
      expect_identical(recipes$recipe_kind_of(recipe$parts), recipe$kinds[[1L]], info = recipe$id)
      checkmate::expect_string(recipe$title, min.chars = 1L)
      expect_match(recipe$about, "^[^.]+[.]$", info = recipe$id)
      # A recipe that opens as a board or a relay holds what that kind sets aside.
      expect_identical(setdiff(names(recipe$parts), "parked"), c("tables", "args"), info = recipe$id)
    }
  })

  it("keeps to ASCII, so the file loads in any locale", {
    path <- system.file("examples", "recipes", "recipes.R", package = "stagemap")
    expect_false(anyNA(iconv(readLines(path, warn = FALSE), "UTF-8", "ASCII")))
  })

  it("keeps the tables in the order of the map's tables", {
    for (recipe in all_recipes) {
      tables <- names(recipe$parts$tables)
      expect_identical(tables, intersect(map_table_names, tables), info = recipe$id)
    }
  })

  it("shows in each recipe what its about line claims", {
    layers <- function(id) layers_in(all_recipes[[id]]$parts)
    tables <- function(id) names(all_recipes[[id]]$parts$tables)
    args <- function(id) all_recipes[[id]]$parts$args
    # The smallest: one table, a grid, no layer.
    expect_identical(tables("sample"), "cards")
    expect_identical(layers("sample"), character(0))
    expect_null(args("sample")$layout)
    # Links of two kinds, from the source data to the outputs, in four stages and three lanes.
    expect_identical(layers("lineage"), "add_links")
    expect_true(all(c("stages", "lanes", "links", "kinds") %in% tables("lineage")))
    expect_identical(nrow(all_recipes$lineage$parts$tables$kinds), 2L)
    expect_setequal(all_recipes$lineage$parts$tables$links$kind, all_recipes$lineage$parts$tables$kinds$id)
    # Two lanes of programmers do the same job apart, a comparison joins them, a status of its own marks a mismatch.
    qc <- all_recipes$qc$parts$tables
    expect_identical(layers("qc"), "add_links")
    expect_true("statuses" %in% tables("qc"))
    expect_true(all(qc$statuses$id %in% qc$cards$status))
    expect_true(all(c("prod", "qc") %in% qc$cards$lane))
    expect_true(any(grepl("Compare", qc$cards$label)))
    # Zones outline documents under a note.
    expect_identical(layers("submission"), "add_zones")
    submission <- all_recipes$submission$parts$tables
    expect_true(all(submission$zones$id %in% submission$cards$zone))
    expect_true(all(nzchar(submission$zones$text)))
    # The dates layout, one stage a day.
    expect_identical(args("startup")$layout, "dates")
    expect_identical(layers("startup"), character(0))
    startup <- all_recipes$startup$parts$tables$stages
    expect_false(anyNA(startup$date))
    expect_identical(anyDuplicated(startup$date), 0L)
    # Moments that change the status of cards, with a caption before the first.
    expect_setequal(layers("overnight"), c("add_links", "add_zones", "add_moments"))
    expect_true(all(c("moments", "changes") %in% tables("overnight")))
    expect_true(is.character(args("overnight")$intro) && nzchar(args("overnight")$intro))
    overnight <- all_recipes$overnight$parts$tables
    expect_true(all(overnight$changes$moment %in% overnight$moments$id))
    expect_true(all(overnight$changes$card %in% overnight$cards$id))
    # The levels layout flows into one card, with every call of the chain in use.
    expect_identical(layers("validation"), setdiff(recipes$recipe_fns[-1L], "add_items"))
    expect_identical(args("validation")$layout, "levels")
    validation <- all_recipes$validation$parts$tables
    expect_true(args("validation")$into %in% validation$cards$id)
    expect_true(args("validation")$variant %in% validation$variants$id)
    expect_true(all(c("stages", "lanes", "kinds", "changes") %in% tables("validation")))
    expect_setequal(
      layers_in(all_recipes$validation$parts),
      layers_in(all_recipes$validation$parts)
    )
    other <- setdiff(names(all_recipes), "validation")
    expect_false(any(vapply(other, function(id) setequal(layers(id), recipes$recipe_fns[-1L]), logical(1))))
  })

  it("holds no card id twice", {
    for (recipe in all_recipes) {
      expect_false(anyDuplicated(recipe$parts$tables$cards$id) > 0L, info = recipe$id)
    }
  })
})

# The links of recipe `id` that go back to an earlier stage, with the stage order taken from the stages table.
back_links <- function(id) {
  tables <- all_recipes[[id]]$parts$tables
  cards <- tables$cards
  order <- tables$stages$id
  from <- match(cards$stage[match(tables$links$from, cards$id)], order)
  to <- match(cards$stage[match(tables$links$to, cards$id)], order)
  tables$links[to < from, , drop = FALSE]
}

# The parts of recipe `id` drawn as a stage map, whatever kind it opens on: a relay sets its lanes aside.
stage_parts <- function(id) recipes$recipe_set_kind(all_recipes[[id]]$parts, "stage")

# The stage of card `card` in recipe `id`.
stage_of <- function(id, card) {
  cards <- all_recipes[[id]]$parts$tables$cards
  cards$stage[match(card, cards$id)]
}

describe("the story recipes", {
  story <- c("overnight", "trial", "logistics", "manufacturing", "scheduler")
  builtin <- c("done", "active", "waiting", "failed", "skipped")

  it("have lanes, zones, link labels, mixed statuses and moments that change cards", {
    for (id in story) {
      tables <- stage_parts(id)$tables
      expect_gte(nrow(tables$lanes), 3L)
      expect_gte(nrow(tables$zones), 2L)
      expect_true(all(tables$cards$zone[!is.na(tables$cards$zone)] %in% tables$zones$id), info = id)
      expect_true(all(tables$zones$id %in% tables$cards$zone), info = id)
      expect_true(any(!is.na(tables$links$label)), info = id)
      expect_true(all(tables$links$kind[!is.na(tables$links$kind)] %in% tables$kinds$id), info = id)
      expect_gte(length(unique(tables$cards$status)), 3L)
      known <- c(builtin, tables$statuses$id)
      expect_true(all(tables$cards$status %in% known), info = id)
      expect_true(all(tables$changes$status[!is.na(tables$changes$status)] %in% known), info = id)
      expect_true(all(tables$changes$moment %in% tables$moments$id), info = id)
      expect_true(all(tables$changes$card %in% tables$cards$id), info = id)
      expect_true(all(tables$moments$stage %in% tables$stages$id), info = id)
      expect_true(all(tables$cards$stage %in% tables$stages$id), info = id)
      expect_true(all(tables$cards$lane %in% tables$lanes$id), info = id)
      expect_true(all(c(tables$links$from, tables$links$to) %in% tables$cards$id), info = id)
    }
  })

  it("have a link that goes back to an earlier stage, except the scheduler, which has none", {
    for (id in setdiff(story, "scheduler")) {
      expect_gte(nrow(back_links(id)), 1L)
    }
    expect_identical(nrow(back_links("scheduler")), 0L)
  })

  it("have a card that no link leaves out", {
    for (id in story) {
      map <- recipes$recipe_build(all_recipes[[id]]$parts)
      expect_identical(nrow(sm_unlinked(map)), 0L, info = id)
    }
  })

  it("name no product, company or person in the card text", {
    words <- "Opus|Sonnet|Haiku|Claude|Anthropic|GPT|Gemini|Fable|Codex|OpenAI"
    for (recipe in all_recipes) {
      text <- unlist(lapply(recipe$parts$tables, function(table) unlist(table[vapply(table, is.character, TRUE)])))
      expect_false(any(grepl(words, c(text, recipe$title, recipe$about))), info = recipe$id)
    }
  })

  it("tell the overnight run by who built, reviewed, checked and dropped", {
    tables <- all_recipes$overnight$parts$tables
    expect_setequal(tables$kinds$id, c("built", "reviewed", "checked", "dropped"))
    expect_setequal(tables$links$kind, tables$kinds$id)
    expect_setequal(tables$stages$label, c("Plan", "Build", "Gates and CI", "Review", "Fix round", "Merge"))
    reviews <- tables$cards[tables$cards$stage == "review", ]
    expect_gte(length(unique(sub(":.*$", "", reviews$label))), 3L)
    expect_true(
      any(grepl("bugs", reviews$label)) && any(grepl("API", reviews$label)) && any(grepl("docs", reviews$label))
    )
    # A review finding goes back to a card of the Build stage.
    back <- back_links("overnight")
    expect_true(any(stage_of("overnight", back$from) == "review" & stage_of("overnight", back$to) == "build"))
    # One item is dropped: its link and its end state say so.
    dropped <- tables$links[tables$links$kind == "dropped", ]
    expect_identical(nrow(dropped), 1L)
    last <- tables$changes[tables$changes$card == dropped$to, ]
    expect_identical(last$status[[nrow(last)]], "dropped")
    # The moments run through the night, an hour apart.
    expect_identical(tables$moments$overline, sprintf("%02d:00", 1:6))
  })

  it("send a trial dataset back for rework after a mismatch, and double-program every dataset", {
    tables <- all_recipes$trial$parts$tables
    mismatch <- tables$cards$id[tables$cards$status == "mismatch"]
    expect_length(mismatch, 1L)
    rework <- tables$links[tables$links$kind == "rework", ]
    expect_identical(rework$from, mismatch)
    expect_identical(stage_of("trial", rework$to), "adam")
    datasets <- tables$cards$id[tables$cards$stage == "adam"]
    again <- tables$cards$id[tables$cards$stage == "qc"]
    expect_identical(length(datasets), length(again))
    expect_setequal(tables$cards$lane[tables$cards$stage == "adam"], tables$cards$lane[tables$cards$stage == "qc"])
    expect_true(all(c("spec", "adam", "qc", "compare", "tfl", "review", "signoff") %in% tables$stages$id))
    # The first moment puts it right and the comparison then passes.
    changes <- tables$changes
    expect_identical(changes$status[changes$card == mismatch][[2L]], "done")
  })

  it("hold a parcel at customs and run a truck late", {
    tables <- stage_parts("logistics")$tables
    expect_true("late" %in% tables$cards$status)
    held <- tables$changes$card[tables$changes$status == "held"]
    expect_identical(held, "c_hold")
    expect_identical(stage_of("logistics", held), "border")
    expect_true(all(c("late", "problem") %in% tables$links$kind))
    # The exception sends the paperwork back to the order stage.
    expect_true("c_hold" %in% back_links("logistics")$from)
    expect_true(all(c("Customer", "East warehouse", "West warehouse", "Carrier") %in% tables$lanes$label))
  })

  it("open a corrective action that goes back from the field to design", {
    tables <- all_recipes$manufacturing$parts$tables
    back <- back_links("manufacturing")
    expect_true(any(stage_of("manufacturing", back$from) == "field" & stage_of("manufacturing", back$to) == "design"))
    expect_true(all(back$kind == "capa"))
    expect_true("action" %in% tables$changes$status)
    expect_identical(tables$stages$id[1:5], c("req", "design", "validate", "release", "build"))
  })

  it("make the starter five cards and nothing else", {
    sample <- all_recipes$sample$parts
    expect_identical(nrow(sample$tables$cards), 5L)
    expect_identical(names(sample$tables), "cards")
    expect_identical(names(sample$args), "title")
  })

  it("make the scheduler the sixty cards of the release, with no variants", {
    tables <- all_recipes$scheduler$parts$tables
    expect_identical(nrow(tables$cards), 60L)
    expect_identical(nrow(tables$stages), 8L)
    expect_identical(nrow(tables$lanes), 5L)
    expect_true(all(c("solid", "dashed", "dotted", "dashdot") %in% tables$kinds$line))
    expect_true(all(c("arrow", "ring", "none") %in% tables$kinds$end))
    expect_true(all(c("done", "active", "waiting", "failed", "skipped", "blocked") %in% tables$cards$status))
    expect_false(any(c("variants", "variant") %in% c(names(tables), names(tables$cards), names(tables$links))))
    expect_identical(all_recipes$scheduler$parts$args$bundle_links, "trunk")
  })
})

describe("the learn-moment-by-moment recipes", {
  gallery <- all_recipes[paste0("learn_", 1:11)]

  it("tells the story of the starter, with its stages", {
    starter <- all_recipes$sample$parts$tables$cards
    expect_true(all(gallery$learn_2$parts$tables$stages$label %in% starter$stage))
    expect_true(all(gallery$learn_2$parts$tables$lanes$label %in% c(starter$lane, "Office")))
  })

  it("has eleven recipes, each with a title and one sentence", {
    expect_length(gallery, 11L)
    expect_false(anyDuplicated(vapply(gallery, function(recipe) recipe$title, "")) > 0L)
    expect_true(all(startsWith(vapply(gallery, function(recipe) recipe$title, ""), "A lab sample")))
  })

  it("starts with the cards alone and reaches every layout and table", {
    expect_identical(names(gallery$learn_1$parts$tables), "cards")
    expect_identical(names(gallery$learn_1$parts$tables$cards), c("id", "label", "stage", "lane"))
    layouts <- vapply(gallery, function(recipe) recipe$parts$args$layout %||% "grid", "")
    expect_setequal(layouts, c("grid", "levels", "dates"))
    tables <- unique(unlist(lapply(gallery, function(recipe) names(recipe$parts$tables))))
    expect_true(all(c("links", "kinds", "zones", "moments", "changes", "variants", "statuses") %in% tables))
  })

  it("adds the input its title names to the moment before", {
    expect_true(all(c("overline", "text", "flag") %in% names(gallery$learn_2$parts$tables$stages)))
    expect_true(all(c("subtitle", "text", "tone", "milestone") %in% names(gallery$learn_3$parts$tables$cards)))
    expect_identical(gallery$learn_4$parts$tables$statuses$id, c("done", "blocked"))
    expect_true(all(c("links", "kinds") %in% names(gallery$learn_5$parts$tables)))
    expect_true("zones" %in% names(gallery$learn_6$parts$tables))
    expect_true(all(c("moments", "changes") %in% names(gallery$learn_7$parts$tables)))
    expect_false(is.na(gallery$learn_7$parts$tables$stages$snippet[[1L]]))
    expect_identical(gallery$learn_8$parts$args$layout, "levels")
    expect_identical(gallery$learn_9$parts$args$layout, "dates")
    expect_true(all(c("hidden", "disabled", "reason") %in% names(gallery$learn_10$parts$tables$cards)))
  })

  it("keeps whole-number ids and the short form of statuses in the last moment", {
    last <- gallery$learn_11$parts
    expect_true(is.numeric(last$tables$cards$id))
    expect_identical(last$args$statuses, c(done = "Finished"))
    expect_identical(sm_widget_data(recipes$recipe_build(last))$options$cell_columns, 2L)
    expect_true("statuses = c(done = \"Finished\")" %in% trimws(sub(",$", "", recipes$recipe_code(last)$lines)))
  })
})

describe("recipe_groups()", {
  it("puts every recipe in exactly one group, and the lab sample first", {
    groups <- recipes$recipe_groups()
    ids <- unlist(groups, use.names = FALSE)
    expect_setequal(ids, names(all_recipes))
    expect_false(anyDuplicated(ids) > 0L)
    expect_identical(names(groups), c("Start here", "Real work", "Learn step by step", "Big maps"))
    expect_identical(groups[["Start here"]], "sample")
    expect_identical(ids[[1L]], names(all_recipes)[[1L]])
  })

  it("holds the eleven learn moments in order, and the scheduler as the big map", {
    groups <- recipes$recipe_groups()
    expect_identical(groups[["Learn step by step"]], paste0("learn_", 1:11))
    expect_identical(groups[["Big maps"]], "scheduler")
    expect_true(all(c("overnight", "trial", "logistics", "manufacturing", "qc", "lineage") %in% groups[["Real work"]]))
  })

  it("keeps the recipes in the order of the groups", {
    expect_identical(unlist(recipes$recipe_groups(), use.names = FALSE), names(all_recipes))
  })
})

describe("recipe_build()", {
  it("builds every recipe into a stage map with its tables", {
    for (recipe in all_recipes) {
      map <- recipes$recipe_build(recipe$parts)
      expect_s3_class(map, "stagemap_widget")
      tables <- sm_tables(map)
      expect_identical(tables$cards$id, recipe$parts$tables$cards$id, info = recipe$id)
      for (name in setdiff(names(recipe$parts$tables), "cards")) {
        expect_identical(nrow(tables[[name]]), nrow(recipe$parts$tables[[name]]), info = paste(recipe$id, name))
      }
      expect_identical(map_parts(map)$args$title, recipe$parts$args$title)
    }
  })

  it("passes the arguments on, with the intro to add_moments()", {
    map <- recipes$recipe_build(all_recipes$overnight$parts)
    expect_identical(sm_widget_data(map)$options$intro, all_recipes$overnight$parts$args$intro)
    map <- recipes$recipe_build(all_recipes$validation$parts)
    expect_identical(sm_widget_data(map)$options$layout, "levels")
    expect_identical(sm_widget_data(map)$options$into, "release")
    expect_identical(sm_widget_data(map)$options$variant, "high")
    map <- recipes$recipe_build(all_recipes$learn_11$parts)
    expect_identical(sm_widget_data(map)$options$cell_columns, 2L)
    expect_identical(sm_widget_data(map)$options$bundle_links, "trunk")
  })

  it("takes the highlight of the parts", {
    parts <- all_recipes$sample$parts
    parts$args$highlight <- list(ids = "test", links = NULL)
    expect_identical(map_parts(recipes$recipe_build(parts))$args$highlight$ids, "test")
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_build("sample"), "parts")
    expect_error(recipes$recipe_build(list(tables = list(), args = list())), "cards")
    expect_error(recipes$recipe_build(list(tables = list(cards = "a"), args = list())), "tables")
    expect_error(recipes$recipe_build(list(tables = list(cards = data.frame()), args = 1)), "args")
  })

  it("lets an error in the data through, for the app to show", {
    parts <- all_recipes$sample$parts
    parts$args$layout <- "pie"
    expect_error(recipes$recipe_build(parts), "layout")
  })
})

describe("recipe_code()", {
  it("gives the chain only, with every table a variable", {
    for (recipe in all_recipes) {
      code <- recipes$recipe_code(recipe$parts)
      expect_true(startsWith(code$lines[[1L]], paste0(recipes$recipe_map_fn(recipe$parts), "(")), info = recipe$id)
      expect_false(any(grepl("data.frame", code$lines, fixed = TRUE)), info = recipe$id)
      expect_false(any(grepl("library", code$lines, fixed = TRUE)), info = recipe$id)
      expect_false("" %in% code$lines, info = recipe$id)
      expect_length(code$spans, length(code$lines))
    }
    code <- recipes$recipe_code(all_recipes$sample$parts)
    expect_identical(code$lines, "stage_map(cards, title = \"A lab sample's journey\")")
    code <- recipes$recipe_code(all_recipes$lineage$parts)
    expect_identical(code$lines[[1L]], "stage_map(cards, stages, lanes, title = \"Trial analysis lineage\") |>")
    expect_identical(code$lines[[2L]], "  add_links(links, kinds = kinds)")
  })

  it("pastes the spans of a line back into the line", {
    for (recipe in all_recipes) {
      code <- recipes$recipe_code(recipe$parts)
      expect_identical(span_text(code), code$lines, info = recipe$id)
    }
  })

  it("keeps lines of at most 80 characters", {
    for (recipe in all_recipes) {
      expect_true(all(nchar(recipes$recipe_code(recipe$parts)$lines) <= code_width), info = recipe$id)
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

  it("keys every call and every argument of every call, and nothing else", {
    for (recipe in all_recipes) {
      keys <- span_keys(recipes$recipe_code(recipe$parts))
      expect_identical(setdiff(expected_keys(recipe$parts), keys), character(0), info = recipe$id)
      expect_identical(setdiff(keys, c(expected_keys(recipe$parts), NA)), character(0), info = recipe$id)
    }
  })

  it("keys each table of the chain to the argument that takes it", {
    code <- recipes$recipe_code(all_recipes$validation$parts)
    expect_true(all(
      c("1:cards", "1:stages", "1:lanes", "2:links", "2:kinds", "3:zones", "4:moments", "4:changes", "4:intro") %in%
        span_keys(code)
    ))
    expect_true(all(c("1", "2", "3", "4", "5", "5:variants", "1:into", "5:variant") %in% span_keys(code)))
    # The kind's function sets its layout itself, so the layout is not written.
    expect_false("1:layout" %in% span_keys(code))
    expect_true("1:statuses" %in% span_keys(recipes$recipe_code(all_recipes$qc$parts)))
  })

  it("keys a call that runs over several lines: its name, each argument on its lines, and no key for the rest", {
    code <- recipes$recipe_code(all_recipes$validation$parts)
    expect_identical(code$lines[[1L]], "level_map(")
    keys <- lapply(code$spans, function(line) vapply(line, function(span) span$key, ""))
    expect_identical(keys[[1L]][!is.na(keys[[1L]])], "1")
    expect_true(all(is.na(keys[[1L]][-1L])))
    expect_identical(unique(keys[[2L]][!is.na(keys[[2L]])]), "1:cards")
    expect_true(all(is.na(keys[[which(code$lines == ") |>")]])))
  })

  it("leaves the pipe, the brackets and commas of the chain without a key", {
    code <- recipes$recipe_code(all_recipes$lineage$parts)
    for (line in code$spans) {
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
    parts <- all_recipes$validation$parts
    expect_true("3:zones" %in% span_keys(recipes$recipe_code(parts)))
    parts <- recipes$recipe_drop_call(parts, "add_links")
    code <- recipes$recipe_code(parts)
    expect_true("2:zones" %in% span_keys(code))
    expect_false(any(c("2:links", "2:kinds") %in% span_keys(code)))
  })

  it("keys the ids of a highlight", {
    parts <- all_recipes$sample$parts
    parts$args$highlight <- list(ids = "test", links = NULL)
    code <- recipes$recipe_code(parts)
    expect_true(all(c("2", "2:ids") %in% span_keys(code)))
  })

  it("keys a table that the call takes without a name and one it takes with a name", {
    parts <- long_parts()
    code <- recipes$recipe_code(parts)
    expect_setequal(setdiff(span_keys(code), NA), expected_keys(parts))
    expect_true(all(c("1:cards", "2:links", "2:kinds") %in% span_keys(code)))
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_code("sample"), "parts")
    expect_error(recipes$recipe_code(list(tables = list(1), args = list())), "tables")
  })
})

describe("recipe_copy_text()", {
  it("gives the library, every table the chain takes as a variable, and the chain", {
    for (recipe in all_recipes) {
      text <- recipes$recipe_copy_text(recipe$parts)
      expect_type(text, "character")
      expect_identical(text[[1L]], "library(stagemap)")
      expect_identical(text[[2L]], "")
      chain <- recipes$recipe_code(recipe$parts)$lines
      expect_identical(utils::tail(text, length(chain)), chain, info = recipe$id)
      expect_identical(text[[length(text) - length(chain)]], "", info = recipe$id)
      expect_true(any(startsWith(text, "cards <- data.frame(")), info = recipe$id)
    }
  })

  it("runs, and builds the same kind of map with the same tables", {
    for (recipe in all_recipes) {
      built <- recipes$recipe_build(recipe$parts)
      again <- run_code(recipes$recipe_copy_text(recipe$parts))
      expect_s3_class(again, "stagemap_widget")
      expect_identical(class(again), class(built))
      expect_identical(sm_tables(again), tables_written(built), info = recipe$id)
      expect_identical(
        sorted_names(canonical(data_of(again))),
        sorted_names(canonical(data_of(built))),
        info = recipe$id
      )
    }
  })

  it("writes a table the cards could give (stages and lanes) only when it is taken by the chain", {
    parts <- all_recipes$sample$parts
    text <- recipes$recipe_copy_text(parts)
    expect_false(any(grepl("stages <-", text, fixed = TRUE)))
    parts$tables$stages <- data.frame(id = unique(parts$tables$cards$stage), label = unique(parts$tables$cards$stage))
    text <- recipes$recipe_copy_text(parts)
    expect_false(any(grepl("stages <-", text, fixed = TRUE)))
  })

  it("follows a change of the parts", {
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "legend", FALSE)
    expect_true(any(grepl("legend = FALSE", recipes$recipe_copy_text(parts), fixed = TRUE)))
    parts <- recipes$recipe_drop_call(all_recipes$lineage$parts, "add_links")
    text <- recipes$recipe_copy_text(parts)
    expect_false(any(grepl("links", text, fixed = TRUE)))
    expect_s3_class(run_code(text), "stagemap_widget")
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_copy_text("sample"), "parts")
  })
})

describe("recipe_calls()", {
  it("has one row for each call the app knows, in chain order", {
    calls <- recipes$recipe_calls(all_recipes$validation$parts)
    expect_named(calls, c("fn", "present", "key", "tables", "about", "removable"))
    expect_identical(calls$fn, c("stage_map", "add_links", "add_zones", "add_moments", "add_variants", "add_items"))
    expect_identical(calls$present, c(rep(TRUE, 5L), FALSE))
    expect_identical(calls$key, c(as.character(1:5), NA))
    expect_identical(calls$removable, c(FALSE, rep(TRUE, 5L)))
    expect_identical(calls$tables[[which(calls$fn == "add_items")]], c("items", "stays"))
    expect_type(calls$tables, "list")
    expect_identical(calls$tables[[which(calls$fn == "add_links")]], c("links", "kinds"))
    expect_identical(calls$tables[[which(calls$fn == "add_moments")]], c("moments", "changes"))
    expect_true(all(nzchar(calls$about)))
    expect_false(any(grepl("studio", calls$about, ignore.case = TRUE)))
  })

  it("marks a call that is not in the chain, with no key, and numbers the others by the chain", {
    calls <- recipes$recipe_calls(all_recipes$submission$parts)
    expect_identical(calls$present, c(TRUE, FALSE, TRUE, FALSE, FALSE, FALSE))
    expect_identical(calls$key, c("1", NA, "2", NA, NA, NA))
    calls <- recipes$recipe_calls(all_recipes$sample$parts)
    expect_identical(calls$present, c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE))
    # The map's call is stage_map() to the app, whatever function the kind writes.
    calls <- recipes$recipe_calls(all_recipes$samples$parts)
    expect_identical(calls$present, c(TRUE, TRUE, FALSE, FALSE, FALSE, TRUE))
  })

  it("gives a key that is the number of the call in the keys of recipe_code()", {
    for (recipe in all_recipes) {
      calls <- recipes$recipe_calls(recipe$parts)
      keys <- span_keys(recipes$recipe_code(recipe$parts))
      expect_true(all(calls$key[calls$present] %in% keys), info = recipe$id)
      expect_true(all(is.na(calls$key[!calls$present])), info = recipe$id)
    }
  })

  it("refuses parts that are not parts", {
    expect_error(recipes$recipe_calls("sample"), "parts")
  })
})

describe("recipe_args()", {
  it("has one row for each stage_map() argument the kind draws, in the order of the function", {
    args <- recipes$recipe_args(all_recipes$sample$parts)
    expect_identical(args, recipes$recipe_args(all_recipes$sample$parts, "stage_map"))
    # stage_map()'s own arguments, with the switches of map_options() where it takes `options`, but the layout (the
    # kind sets it), `into` (the levels layout's alone) and the switches the grid does not draw
    own <- setdiff(names(formals(stage_map)), c("cards", "stages", "lanes", "..."))
    at <- match("options", own)
    all_names <- c(own[seq_len(at - 1L)], names(formals(map_options))[-1L], own[-seq_len(at)])
    drawn <- vapply(
      all_names,
      function(name) {
        !name %in% names(map_option_defaults) || !identical(sm_support("options", name, "grid"), "ignores")
      },
      logical(1)
    )
    expect_identical(args$name, setdiff(all_names[drawn], c("layout", "into")))
    # A relay offers its own switches and no lanes' ones; a board its columns; levels its card to flow into.
    relay <- recipes$recipe_args(all_recipes$samples$parts)$name
    expect_true(all(c("item_rows", "item_rows_max", "item_bands") %in% relay))
    expect_false(any(c("layout", "into", "cell_columns", "orientation") %in% relay))
    expect_true("columns" %in% recipes$recipe_args(all_recipes$desk$parts)$name)
    expect_true("into" %in% recipes$recipe_args(all_recipes$validation$parts)$name)
    expect_named(args, c("name", "written", "value", "kind", "choices", "help", "levels_only", "grid_only", "why"))
    expect_type(args$choices, "list")
    expect_type(args$written, "logical")
    expect_true(all(args$kind %in% c("text", "choice", "flag", "count", "table", "kept", "theme")))
    expect_identical(args$kind[args$name == "theme"], "theme")
  })

  it("has one row for each argument of every call but the map and the dots, written or not", {
    parts <- all_recipes$sample$parts
    for (fn in recipes$recipe_fns[-1L]) {
      args <- recipes$recipe_args(parts, fn)
      own <- setdiff(names(formals(match.fun(fn))), c("map", "...", "column_names"))
      expect_identical(args$name, c(own, if (fn == "add_variants") "variant"), info = fn)
      expect_named(args, c("name", "written", "value", "kind", "choices", "help", "levels_only", "grid_only", "why"))
      expect_false(any(args$written), info = fn)
      expect_true(all(args$value == "NULL"), info = fn)
      expect_true(all(nzchar(args$help)), info = fn)
      expect_false(any(grepl("studio", args$help, ignore.case = TRUE)), info = fn)
    }
    expect_identical(recipes$recipe_args(parts, "add_links")$name, c("links", "kinds"))
    expect_identical(recipes$recipe_args(parts, "add_moments")$name, c("moments", "changes", "intro"))
  })

  it("says what is written in a layer's arguments", {
    args <- recipes$recipe_args(all_recipes$overnight$parts, "add_moments")
    row <- function(name) args[args$name == name, ]
    expect_true(all(args$written))
    expect_identical(row("moments")$value, "moments")
    expect_identical(row("changes")$kind, "table")
    expect_identical(row("intro")$kind, "text")
    expect_identical(row("intro")$value, "\"Midnight to morning, hour by hour\"")
    args <- recipes$recipe_args(all_recipes$lineage$parts, "add_links")
    expect_true(all(args$written))
    args <- recipes$recipe_args(all_recipes$qc$parts, "add_moments")
    expect_false(any(args$written))
    args <- recipes$recipe_args(all_recipes$submission$parts, "add_links")
    expect_false(any(args$written))
  })

  it("gives each stage_map() argument its kind", {
    args <- recipes$recipe_args(all_recipes$sample$parts)
    kind <- stats::setNames(args$kind, args$name)
    expect_identical(unname(kind[c("title", "subtitle", "alt")]), rep("text", 3L))
    expect_identical(unname(kind[["orientation"]]), "choice")
    levels <- recipes$recipe_args(all_recipes$validation$parts)
    expect_identical(levels$kind[levels$name == "into"], "choice")
    variants <- recipes$recipe_args(all_recipes$sample$parts, "add_variants")
    expect_identical(variants$kind[variants$name == "variant"], "choice")
    expect_identical(unname(kind[c("legend", "full_screen")]), rep("flag", 2L))
    expect_identical(unname(kind[c("bundle_links", "flow", "focus_column", "density")]), rep("choice", 4L))
    expect_identical(unname(kind[["cell_columns"]]), "count")
    expect_identical(unname(kind[["card_order"]]), "choice")
    expect_identical(sort(names(kind)[kind == "kept"]), sort(kept_args))
  })

  it("keeps the arguments the app sets itself, each with a reason, and no layer takes them", {
    for (parts in list(all_recipes$sample$parts, all_recipes$validation$parts)) {
      args <- recipes$recipe_args(parts)
      kept <- args[args$name %in% kept_args, ]
      expect_identical(sort(kept$name), sort(kept_args))
      expect_true(all(kept$kind == "kept"))
      expect_true(all(!is.na(kept$why) & nzchar(kept$why)))
      expect_true(all(nzchar(kept$help)))
      expect_identical(kept$choices, rep(list(character()), nrow(kept)))
    }
    for (fn in recipes$recipe_fns[-1L]) {
      expect_false(any(recipes$recipe_args(all_recipes$sample$parts, fn)$name %in% kept_args), info = fn)
      expect_false(any(recipes$recipe_args(all_recipes$sample$parts, fn)$kind == "kept"), info = fn)
    }
  })

  it("marks into as levels only, and explains every kept argument without naming the studio", {
    expect_identical(
      recipes$recipe_args(all_recipes$validation$parts)$name[
        recipes$recipe_args(all_recipes$validation$parts)$levels_only
      ],
      "into"
    )
    args <- recipes$recipe_args(all_recipes$sample$parts)
    kept <- args[args$kind == "kept", ]
    expect_true(all(!is.na(kept$why) & nzchar(kept$why)))
    expect_true(all(is.na(args$why[args$kind != "kept"])))
    expect_false(any(grepl("studio", c(args$help, args$why), ignore.case = TRUE)))
    expect_true(all(nzchar(args$help)))
  })

  it("gives the choices the function accepts and the recipe's own cards and variants", {
    args <- recipes$recipe_args(all_recipes$validation$parts)
    choices <- stats::setNames(args$choices, args$name)
    # A levels recipe: what the levels layout does not draw is not offered at all
    expect_false(any(c("layout", "orientation", "density", "bundle_links", "flow") %in% names(choices)))
    expect_identical(choices$outside_click, character(0))
    # On a grid, only the values the map draws
    grid <- recipes$recipe_args(all_recipes$sample$parts)
    drawn <- stats::setNames(grid$choices, grid$name)
    expect_identical(drawn$density, c("auto", "compact", "comfortable", "fit"))
    expect_identical(drawn$bundle_links, c("none", "trunk"))
    expect_identical(drawn$flow, c("off", "on"))
    cards <- all_recipes$validation$parts$tables$cards
    expect_true(all(choices$focus_column %in% setdiff(names(cards), "id")))
    expect_true("lane" %in% choices$focus_column)
    expect_identical(choices$into, all_recipes$validation$parts$tables$cards$id)
    on_variants <- recipes$recipe_args(all_recipes$validation$parts, "add_variants")
    expect_identical(on_variants$choices[on_variants$name == "variant"][[1L]], c("low", "high"))
    expect_identical(choices$title, character(0))
    sample <- recipes$recipe_args(all_recipes$sample$parts, "add_variants")
    expect_identical(sample$choices[sample$name == "variant"][[1L]], character(0))
  })

  it("says what is written, with the text as the code writes it, and the default's text when it is not", {
    args <- recipes$recipe_args(all_recipes$validation$parts)
    row <- function(name) args[args$name == name, ]
    expect_identical(row("into")$value, "\"release\"")
    expect_false(row("legend")$written)
    expect_identical(row("legend")$value, "TRUE")
    expect_identical(row("outside_click")$value, "\"drop\"")
    grid <- recipes$recipe_args(all_recipes$sample$parts)
    expect_identical(grid$value[grid$name == "cell_columns"], "1")
    sample <- recipes$recipe_args(all_recipes$sample$parts, "add_variants")
    expect_identical(sample$value[sample$name == "variant"], "NULL")
    crowd <- recipes$recipe_args(all_recipes$learn_11$parts)
    expect_identical(crowd$value[crowd$name == "cell_columns"], "2")
    expect_true(crowd$written[crowd$name == "bundle_links"])
  })

  it("counts an argument as written when the parts hold it, even at its default", {
    parts <- all_recipes$sample$parts
    parts$args$legend <- TRUE
    args <- recipes$recipe_args(parts)
    expect_true(args$written[args$name == "legend"])
    expect_identical(args$value[args$name == "legend"], "TRUE")
    expect_true(any(grepl("legend = TRUE", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    args <- recipes$recipe_args(all_recipes$sample$parts)
    expect_false(args$written[args$name == "legend"])
  })

  it("reads a statuses table as written, and names it as the chain does", {
    args <- recipes$recipe_args(all_recipes$qc$parts)
    expect_true(args$written[args$name == "statuses"])
    expect_identical(args$value[args$name == "statuses"], "statuses")
    sample <- recipes$recipe_args(all_recipes$sample$parts)
    expect_false(sample$written[sample$name == "statuses"])
    expect_identical(sample$value[sample$name == "statuses"], "NULL")
  })

  it("reads the short form of statuses, a named character vector, as written", {
    parts <- all_recipes$sample$parts
    parts$args$statuses <- c(done = "Finished")
    args <- recipes$recipe_args(parts)
    expect_true(args$written[args$name == "statuses"])
    expect_identical(args$value[args$name == "statuses"], "c(done = \"Finished\")")
    expect_true(any(grepl("statuses = c(done = \"Finished\")", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
  })

  it("refuses parts that are not parts and a call that is not one", {
    expect_error(recipes$recipe_args("sample"), "parts")
    expect_error(recipes$recipe_args(list(tables = list(), args = 1)), "args")
    expect_error(recipes$recipe_args(all_recipes$sample$parts, "add_dots"), "fn")
    expect_error(recipes$recipe_args(all_recipes$sample$parts, c("stage_map", "add_links")), "fn")
  })
})

describe("recipe_focus_choices()", {
  it("offers the columns of text, factors and numbers, but for the id and the engine's own names", {
    cards <- data.frame(id = "a", label = "A", owner = factor("Ann"), cost = 2, done = TRUE, x = "left")
    cards$about <- list("b")
    cards$day <- as.Date("2026-03-02")
    expect_identical(recipes$recipe_focus_choices(cards), c("label", "owner", "cost"))
    expect_identical(recipes$recipe_focus_choices(NULL), character())
    expect_error(recipes$recipe_focus_choices("cards"), "cards")
  })
})

describe("recipe_set_arg()", {
  it("sets an argument, so the code writes it", {
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "legend", FALSE)
    expect_false(parts$args$legend)
    code <- recipes$recipe_code(parts)
    expect_true(any(grepl("legend = FALSE", code$lines, fixed = TRUE)))
    expect_true("1:legend" %in% span_keys(code))
    args <- recipes$recipe_args(parts)
    expect_identical(args$value[args$name == "legend"], "FALSE")
  })

  it("removes an argument that is set to its default, so the code stops writing it", {
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "legend", FALSE)
    parts <- recipes$recipe_set_arg(parts, "legend", TRUE)
    expect_false("legend" %in% names(parts$args))
    expect_false(any(grepl("legend", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    parts <- recipes$recipe_set_arg(all_recipes$validation$parts, "layout", "grid")
    expect_false("layout" %in% names(parts$args))
    expect_false("1:layout" %in% span_keys(recipes$recipe_code(parts)))
    parts <- recipes$recipe_set_arg(parts, "cell_columns", 3)
    parts <- recipes$recipe_set_arg(parts, "cell_columns", 1L)
    expect_false("cell_columns" %in% names(parts$args))
  })

  it("keeps an argument at its default with keep_default, so the code writes it", {
    parts <- all_recipes$sample$parts
    kept <- recipes$recipe_set_arg(parts, "legend", TRUE, keep_default = TRUE)
    expect_identical(kept$args$legend, TRUE)
    args <- recipes$recipe_args(kept)
    expect_true(args$written[args$name == "legend"])
    code <- recipes$recipe_code(kept)
    expect_identical(
      code$lines,
      c(
        "stage_map(",
        "  cards,",
        "  title = \"A lab sample's journey\",",
        "  options = map_options(legend = TRUE)",
        ")"
      )
    )
    expect_true("1:legend" %in% span_keys(code))
    expect_identical(span_text(code), code$lines)
    expect_true(any(grepl("legend = TRUE", recipes$recipe_copy_text(kept), fixed = TRUE)))
    expect_s3_class(recipes$recipe_build(kept), "stagemap_widget")
    expect_s3_class(run_code(recipes$recipe_copy_text(kept)), "stagemap_widget")
    # Without it a default is still removed, and setting it again at the default with keep_default FALSE takes it out.
    expect_false("legend" %in% names(recipes$recipe_set_arg(parts, "legend", TRUE)$args))
    expect_false("legend" %in% names(recipes$recipe_set_arg(kept, "legend", TRUE)$args))
    expect_identical(recipes$recipe_set_arg(kept, "legend", NULL), parts)
    # NULL is the argument without a value: keep_default does not keep it.
    expect_false("into" %in% names(recipes$recipe_set_arg(parts, "into", NULL, keep_default = TRUE)$args))
  })

  it("puts a held default among the options in the order of the function, for every argument that has one", {
    parts <- all_recipes$sample$parts
    parts <- recipes$recipe_set_arg(parts, "cell_columns", 1, keep_default = TRUE)
    parts <- recipes$recipe_set_arg(parts, "layout", "grid", keep_default = TRUE)
    parts <- recipes$recipe_set_arg(parts, "bundle_links", "none", keep_default = TRUE)
    code <- recipes$recipe_code(parts)
    expect_identical(
      code$lines,
      c(
        "stage_map(",
        "  cards,",
        "  title = \"A lab sample's journey\",",
        "  layout = \"grid\",",
        "  options = map_options(cell_columns = 1, bundle_links = \"none\")",
        ")"
      )
    )
    expect_setequal(setdiff(span_keys(code), NA), expected_keys(parts))
    # Every argument of stage_map() with a default other than NULL can be written at it.
    args <- recipes$recipe_args(all_recipes$sample$parts)
    for (name in args$name[!args$kind %in% c("table")]) {
      default <- eval(formals(stage_map)[[name]])
      if (is.null(default)) {
        next
      }
      one <- recipes$recipe_set_arg(all_recipes$sample$parts, name, default, keep_default = TRUE)
      expect_true(recipes$recipe_args(one)$written[args$name == name], info = name)
      expect_true(paste0("1:", name) %in% span_keys(recipes$recipe_code(one)), info = name)
      expect_s3_class(recipes$recipe_build(one), "stagemap_widget")
      expect_s3_class(run_code(recipes$recipe_copy_text(one)), "stagemap_widget")
    }
  })

  it("keeps a held default through a call taken out and put back", {
    parts <- recipes$recipe_set_arg(all_recipes$validation$parts, "legend", TRUE, keep_default = TRUE)
    expect_identical(recipes$recipe_add_call(recipes$recipe_drop_call(parts, "add_zones"), "add_zones"), parts)
  })

  it("removes an argument that is set to NULL, and leaves the rest as it was", {
    parts <- recipes$recipe_set_arg(all_recipes$validation$parts, "into", NULL)
    expect_false("into" %in% names(parts$args))
    expect_identical(parts$tables, all_recipes$validation$parts$tables)
    expect_identical(parts$args$layout, "levels")
    parts <- recipes$recipe_set_arg(all_recipes$overnight$parts, "intro", NULL)
    expect_false("intro" %in% names(parts$args))
  })

  it("sets an argument that the recipe did not write, and still builds", {
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "cell_columns", 2)
    expect_identical(parts$args$cell_columns, 2)
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    expect_true(any(grepl("cell_columns = 2", recipes$recipe_code(parts)$lines, fixed = TRUE)))
  })

  it("offers portrait on a grid only, and takes it out when the layout leaves the grid", {
    sample <- all_recipes$sample$parts
    choices <- function(parts) {
      args <- recipes$recipe_args(parts)
      args$choices[[which(args$name == "orientation")]]
    }
    expect_identical(choices(sample), c("landscape", "portrait"))
    expect_identical(
      recipes$recipe_args(sample)$name[recipes$recipe_args(sample)$grid_only],
      c("orientation", "cell_columns", "routing")
    )
    portrait <- recipes$recipe_set_arg(sample, "orientation", "portrait")
    for (layout in "levels") {
      other <- recipes$recipe_set_arg(portrait, "layout", layout)
      expect_false("orientation" %in% names(other$args), info = layout)
    }
    # The levels kind does not offer orientation at all
    expect_false("orientation" %in% recipes$recipe_args(all_recipes$validation$parts)$name)
    # A map that stays a grid keeps portrait, and a written landscape stays on any layout.
    expect_identical(
      recipes$recipe_set_arg(portrait, "layout", "grid", keep_default = TRUE)$args$orientation,
      "portrait"
    )
    written <- recipes$recipe_set_arg(sample, "orientation", "landscape", keep_default = TRUE)
    expect_identical(recipes$recipe_set_arg(written, "layout", "levels")$args$orientation, "landscape")
    # And the recipe on another layout still builds
    target <- as.character(sample$tables$cards$id[[1L]])
    levels <- recipes$recipe_set_arg(recipes$recipe_set_arg(portrait, "layout", "levels"), "into", target)
    expect_s3_class(recipes$recipe_build(levels), "stagemap_widget")
  })

  it("never writes a grid setting on another layout, and offers only its default there", {
    levels <- recipes$recipe_set_arg(all_recipes$sample$parts, "layout", "levels")
    for (given in list(list("cell_columns", 3), list("routing", "fast"), list("density", "compact"))) {
      parts <- recipes$recipe_set_arg(levels, given[[1L]], given[[2L]])
      expect_false(given[[1L]] %in% names(parts$args), info = given[[1L]])
      expect_no_warning(recipes$recipe_build(parts))
    }
    # The levels kind does not offer them
    levels <- recipes$recipe_set_kind(all_recipes$sample$parts, "levels")
    expect_false(any(c("bundle_links", "flow", "density", "routing") %in% recipes$recipe_args(levels)$name))
  })

  it("keeps a value for intro (with add_moments() in the chain) and for highlight", {
    parts <- recipes$recipe_set_arg(all_recipes$overnight$parts, "intro", "Hello")
    expect_identical(parts$args$intro, "Hello")
    parts <- recipes$recipe_set_arg(all_recipes$overnight$parts, "intro", "Hello", fn = "add_moments")
    expect_identical(parts$args$intro, "Hello")
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    highlight <- list(ids = "test")
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "highlight", highlight)
    expect_identical(parts$args$highlight, highlight)
    expect_identical(map_parts(recipes$recipe_build(parts))$args$highlight$ids, "test")
  })

  it("takes an empty title or intro for none, and removes it", {
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "title", "")
    expect_false("title" %in% names(parts$args))
    expect_false(any(grepl("title", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    expect_identical(map_parts(recipes$recipe_build(parts))$args$title, NULL)
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "title", "", keep_default = TRUE)
    expect_false("title" %in% names(parts$args))
    parts <- recipes$recipe_set_arg(all_recipes$overnight$parts, "intro", "", fn = "add_moments")
    expect_false("intro" %in% names(parts$args))
    expect_false(any(grepl("intro", recipes$recipe_code(parts)$lines, fixed = TRUE)))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    # An empty intro on a map with no moments is none too, and no error.
    expect_identical(recipes$recipe_set_arg(all_recipes$sample$parts, "intro", ""), all_recipes$sample$parts)
  })

  it("refuses an intro when there are no moments", {
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "intro", "Hello", fn = "add_moments"), "add_moments")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "intro", c("a", "b")), "value")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "title", c("a", "b")), "value")
  })

  it("carries the links of a highlight to the map and the code", {
    lineage <- all_recipes$lineage$parts
    link <- as.character(which(lineage$tables$links$from == "src_dm" & lineage$tables$links$to == "std_dm"))
    expect_length(link, 1L)
    parts <- recipes$recipe_set_arg(lineage, "highlight", list(ids = c("src_dm", "std_dm"), links = link))
    built <- map_parts(recipes$recipe_build(parts))$args$highlight
    expect_identical(built$ids, c("src_dm", "std_dm"))
    expect_identical(built$links, link)
    code <- recipes$recipe_code(parts)
    expect_true(all(c("3", "3:ids") %in% span_keys(code)))
    expect_setequal(setdiff(span_keys(code), NA), expected_keys(parts))
    expect_true(any(grepl(sprintf("links = \"%s\"", link), recipes$recipe_copy_text(parts), fixed = TRUE)))
  })

  it("sets a table argument in the tables, and takes it out with NULL", {
    parts <- recipes$recipe_set_arg(all_recipes$lineage$parts, "kinds", NULL, fn = "add_links")
    expect_false("kinds" %in% names(parts$tables))
    expect_false("kind" %in% names(parts$tables$links))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    code <- recipes$recipe_code(parts)
    expect_false("2:kinds" %in% span_keys(code))
    parts <- recipes$recipe_set_arg(parts, "kinds", data.frame(id = "flow", label = "Flows on"), fn = "add_links")
    expect_identical(names(parts$tables), c("cards", "stages", "lanes", "links", "kinds"))
    expect_true("2:kinds" %in% span_keys(recipes$recipe_code(parts)))
    parts <- recipes$recipe_set_arg(all_recipes$overnight$parts, "changes", NULL, fn = "add_moments")
    expect_false("changes" %in% names(parts$tables))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "changes", data.frame(), fn = "add_moments")
    expect_identical(parts, all_recipes$sample$parts)
  })

  it("parks the kind of each link with the kinds, and puts it back when kinds are set again", {
    parts <- all_recipes$validation$parts
    without <- recipes$recipe_set_arg(parts, "kinds", NULL, fn = "add_links")
    expect_false("kind" %in% names(without$tables$links))
    expect_true("kinds" %in% names(without$parked))
    expect_no_error(recipes$recipe_build(without))
    back <- recipes$recipe_set_arg(without, "kinds", parts$tables$kinds, fn = "add_links")
    expect_identical(back, parts)
    expect_false("parked" %in% names(back))
    # The kind of a link follows the link, not its place in the table.
    links <- without$tables$links
    links <- links[rev(seq_len(nrow(links))), ]
    rownames(links) <- NULL
    without$tables$links <- links
    back <- recipes$recipe_set_arg(without, "kinds", parts$tables$kinds, fn = "add_links")
    key <- function(table) paste(table$from, table$to)
    expect_identical(
      stats::setNames(back$tables$links$kind, key(back$tables$links)),
      stats::setNames(parts$tables$links$kind, key(parts$tables$links))[key(back$tables$links)]
    )
    expect_no_error(recipes$recipe_build(back))
  })

  it("keeps only the kinds that the new kinds have when it puts the kind of each link back", {
    parts <- all_recipes$validation$parts
    without <- recipes$recipe_set_arg(parts, "kinds", NULL, fn = "add_links")
    back <- recipes$recipe_set_arg(without, "kinds", data.frame(id = "needs", label = "Needs first"), fn = "add_links")
    expect_setequal(stats::na.omit(back$tables$links$kind), "needs")
    expect_true(anyNA(back$tables$links$kind))
    expect_no_error(recipes$recipe_build(back))
  })

  it("puts the kinds back after the links were taken out and put back too", {
    parts <- all_recipes$validation$parts
    out <- recipes$recipe_drop_call(recipes$recipe_set_arg(parts, "kinds", NULL, fn = "add_links"), "add_links")
    expect_no_error(recipes$recipe_build(out))
    back <- recipes$recipe_add_call(out, "add_links")
    back <- recipes$recipe_set_arg(back, "kinds", parts$tables$kinds, fn = "add_links")
    expect_identical(back, parts)
  })

  it("takes the call out when the table that makes it is set to NULL or to no rows", {
    parts <- recipes$recipe_set_arg(all_recipes$submission$parts, "zones", NULL, fn = "add_zones")
    expect_identical(parts, recipes$recipe_drop_call(all_recipes$submission$parts, "add_zones"))
    expect_false("zones" %in% names(parts$tables))
    parts <- recipes$recipe_set_arg(all_recipes$validation$parts, "variants", data.frame(), fn = "add_variants")
    expect_false("variants" %in% names(parts$tables))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
  })

  it("sets the table that makes a call, which puts the call in the chain", {
    zones <- data.frame(id = "z", label = "Zone")
    parts <- all_recipes$sample$parts
    parts$tables$cards$zone <- c("z", rep(NA, nrow(parts$tables$cards) - 1L))
    parts <- recipes$recipe_set_arg(parts, "zones", zones, fn = "add_zones")
    expect_true(recipes$recipe_calls(parts)$present[3L])
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
  })

  it("sets statuses as a table or as the short form, in the right place", {
    parts <- recipes$recipe_set_arg(all_recipes$sample$parts, "statuses", data.frame(id = "late", label = "Late"))
    expect_identical(names(parts$tables), c("cards", "statuses"))
    expect_true("1:statuses" %in% span_keys(recipes$recipe_code(parts)))
    parts <- recipes$recipe_set_arg(parts, "statuses", c(done = "Finished"))
    expect_false("statuses" %in% names(parts$tables))
    expect_identical(parts$args$statuses, c(done = "Finished"))
    parts <- recipes$recipe_set_arg(parts, "statuses", NULL)
    expect_false("statuses" %in% names(parts$tables))
    expect_false("statuses" %in% names(parts$args))
    expect_identical(parts, all_recipes$sample$parts)
  })

  it("refuses a table argument of a call that is not in the chain, other than the table that makes it", {
    expect_error(
      recipes$recipe_set_arg(all_recipes$sample$parts, "kinds", data.frame(id = "a", label = "A"), fn = "add_links"),
      "add_links"
    )
  })

  it("refuses a name that is not an argument of the call, and parts that are not parts", {
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "colour", "red"), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, c("title", "legend"), "x"), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "cards", data.frame()), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "title", "x", fn = "add_links"), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "kinds", NULL), "name")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "title", "x", fn = "add_dots"), "fn")
    expect_error(recipes$recipe_set_arg("sample", "title", "x"), "parts")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "title", "x", keep_default = "yes"), "keep_default")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "title", sum), "value")
    expect_error(recipes$recipe_set_arg(all_recipes$sample$parts, "statuses", 1), "value")
    expect_error(recipes$recipe_set_arg(all_recipes$lineage$parts, "kinds", "a", fn = "add_links"), "value")
  })
})

describe("recipe_drop_call() and recipe_add_call()", {
  it("never leaves a map that errors, for any layer of any recipe taken out, alone or after another", {
    for (recipe in all_recipes) {
      parts <- recipe$parts
      for (fn in layers_in(parts)) {
        dropped <- recipes$recipe_drop_call(parts, fn)
        expect_no_error(recipes$recipe_build(dropped))
        expect_false(recipes$recipe_calls(dropped)$present[recipes$recipe_calls(dropped)$fn == fn], info = fn)
        expect_no_error(recipes$recipe_code(dropped))
        expect_s3_class(run_code(recipes$recipe_copy_text(dropped)), "stagemap_widget")
      }
      bare <- Reduce(recipes$recipe_drop_call, layers_in(parts), parts)
      expect_no_error(recipes$recipe_build(bare))
      expect_identical(layers_in(bare), character(0))
      expect_no_error(recipes$recipe_code(bare))
    }
  })

  it("takes the zone and variants columns of the cards with add_zones() and add_variants()", {
    parts <- recipes$recipe_drop_call(all_recipes$submission$parts, "add_zones")
    expect_false("zone" %in% names(parts$tables$cards))
    expect_false("zones" %in% names(parts$tables))
    expect_identical(names(parts$parked), "add_zones")
    parts <- recipes$recipe_drop_call(all_recipes$validation$parts, "add_variants")
    expect_false("variants" %in% names(parts$tables$cards))
    expect_false("variants" %in% names(parts$tables))
    expect_false("variant" %in% names(parts$args))
    expect_false(any(grepl("variant", recipes$recipe_code(parts)$lines)))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
  })

  it("takes the moment column of the links and the intro with add_moments()", {
    parts <- all_recipes$validation$parts
    parts$tables$links$moment <- c("v2", rep(NA, nrow(parts$tables$links) - 1L))
    dropped <- recipes$recipe_drop_call(parts, "add_moments")
    expect_false("moment" %in% names(dropped$tables$links))
    expect_false(any(c("moments", "changes") %in% names(dropped$tables)))
    expect_false("intro" %in% names(dropped$args))
    expect_no_error(recipes$recipe_build(dropped))
    expect_identical(recipes$recipe_add_call(dropped, "add_moments"), parts)
  })

  it("parks the tables of a call with it, and the kinds with add_links()", {
    parts <- recipes$recipe_drop_call(all_recipes$lineage$parts, "add_links")
    expect_false(any(c("links", "kinds") %in% names(parts$tables)))
    expect_identical(names(parts$parked$add_links$tables), c("links", "kinds"))
    expect_false(recipes$recipe_calls(parts)$present[[2L]])
  })

  it("returns the same parts when a call is taken out and put back, for every layer of every recipe", {
    for (recipe in all_recipes) {
      for (fn in layers_in(recipe$parts)) {
        again <- recipes$recipe_add_call(recipes$recipe_drop_call(recipe$parts, fn), fn)
        expect_identical(again, recipe$parts, info = paste(recipe$id, fn))
      }
      # All of them, out and back in another order.
      layers <- layers_in(recipe$parts)
      bare <- Reduce(recipes$recipe_drop_call, layers, recipe$parts)
      back <- Reduce(recipes$recipe_add_call, rev(layers), bare)
      expect_identical(back, recipe$parts, info = recipe$id)
    }
  })

  it("puts a parked column back on the row it came from, by card id, however the cards changed", {
    submission <- all_recipes$submission$parts
    original <- stats::setNames(submission$tables$cards$zone, submission$tables$cards$id)
    dropped <- recipes$recipe_drop_call(submission, "add_zones")
    cards <- dropped$tables$cards
    # The first card goes, a new one comes in first, and two of the others change places.
    cards <- cards[-which(cards$id == "csr"), ]
    new_card <- cards[1L, ]
    new_card$id <- "extra"
    new_card$label <- "An extra document"
    cards <- rbind(new_card, cards)
    cards <- cards[c(1L, 3L, 2L, seq_len(nrow(cards))[-(1:3)]), ]
    rownames(cards) <- NULL
    dropped$tables$cards <- cards
    again <- recipes$recipe_add_call(dropped, "add_zones")
    expect_identical(again$tables$cards$id, cards$id)
    zones <- stats::setNames(again$tables$cards$zone, again$tables$cards$id)
    expect_identical(zones[["extra"]], NA_character_)
    kept <- setdiff(names(zones), "extra")
    expect_identical(zones[kept], original[kept])
    expect_false("csr" %in% names(zones))
    expect_no_error(recipes$recipe_build(again))
  })

  it("puts a parked column of the links back by the cards they join", {
    parts <- all_recipes$validation$parts
    parts$tables$links$moment <- c("v2", "v3", rep(NA, nrow(parts$tables$links) - 2L))
    dropped <- recipes$recipe_drop_call(parts, "add_moments")
    links <- dropped$tables$links
    links <- links[c(2L, 1L, seq_len(nrow(links))[-(1:2)]), ]
    links <- links[-nrow(links), ]
    rownames(links) <- NULL
    dropped$tables$links <- links
    again <- recipes$recipe_add_call(dropped, "add_moments")
    key <- function(table) paste(table$from, table$to)
    expect_identical(
      stats::setNames(again$tables$links$moment, key(again$tables$links)),
      stats::setNames(parts$tables$links$moment, key(parts$tables$links))[key(again$tables$links)]
    )
    expect_no_error(recipes$recipe_build(again))
  })

  it("leaves a column out when its table has nothing to tell the rows apart by", {
    parts <- recipes$recipe_drop_call(all_recipes$submission$parts, "add_zones")
    parts$tables$cards$id <- NULL
    again <- recipes$recipe_add_call(parts, "add_zones")
    expect_false("zone" %in% names(again$tables$cards))
  })

  it("gives a row that was not there NA, and keeps the type of the column", {
    parts <- all_recipes$validation$parts
    dropped <- recipes$recipe_drop_call(parts, "add_variants")
    cards <- dropped$tables$cards
    cards$id[[1L]] <- "renamed"
    dropped$tables$cards <- cards
    again <- recipes$recipe_add_call(dropped, "add_variants")
    expect_identical(again$tables$cards$variants[[1L]], NA_character_)
    expect_identical(again$tables$cards$variants[-1L], parts$tables$cards$variants[-1L])
  })

  it("puts everything back in the recipe's own order, whatever the order of taking out and putting back", {
    parts <- all_recipes$validation$parts
    # Columns in odd places, so that the order is not the one a table would be written in.
    parts$tables$cards <- parts$tables$cards[c("variants", "id", "label", "zone", "stage", "lane", "status")]
    parts$tables$links$moment <- c("v2", rep(NA, nrow(parts$tables$links) - 1L))
    parts$tables$links$variants <- c(rep(NA, nrow(parts$tables$links) - 1L), "high")
    parts$tables$links <- parts$tables$links[c("variants", "from", "moment", "to", "kind")]
    layers <- layers_in(parts)
    permutations <- function(x) {
      if (length(x) <= 1L) {
        return(list(x))
      }
      unlist(
        lapply(seq_along(x), function(i) lapply(permutations(x[-i]), function(rest) c(x[[i]], rest))),
        recursive = FALSE
      )
    }
    orders <- permutations(layers)
    expect_length(orders, 24L)
    for (out in orders) {
      bare <- Reduce(recipes$recipe_drop_call, out, parts)
      expect_identical(layers_in(bare), character(0))
      for (back in list(out, rev(out), c(out[-1L], out[[1L]]))) {
        again <- Reduce(recipes$recipe_add_call, back, bare)
        expect_identical(again, parts, info = paste(out, collapse = ", "))
      }
    }
    # Taking out one, putting back another in between.
    partly <- recipes$recipe_add_call(
      recipes$recipe_drop_call(recipes$recipe_drop_call(parts, "add_zones"), "add_variants"),
      "add_zones"
    )
    expect_identical(recipes$recipe_add_call(partly, "add_variants"), parts)
  })

  it("keeps the order of the arguments when one is set while a call is out", {
    parts <- all_recipes$validation$parts
    dropped <- recipes$recipe_drop_call(parts, "add_variants")
    dropped <- recipes$recipe_set_arg(dropped, "legend", FALSE)
    again <- recipes$recipe_add_call(dropped, "add_variants")
    expect_identical(names(again$args), c(names(parts$args), "legend"))
    expect_identical(again$args[names(parts$args)], parts$args)
  })

  it("leaves no parked entry behind once the call is back", {
    parts <- recipes$recipe_add_call(recipes$recipe_drop_call(all_recipes$validation$parts, "add_zones"), "add_zones")
    expect_false("parked" %in% names(parts))
  })

  it("keeps a value set while the call was out", {
    dropped <- recipes$recipe_drop_call(all_recipes$validation$parts, "add_zones")
    dropped <- recipes$recipe_set_arg(dropped, "title", "Changed")
    again <- recipes$recipe_add_call(dropped, "add_zones")
    expect_identical(again$args$title, "Changed")
    expect_identical(again$tables$zones, all_recipes$validation$parts$tables$zones)
  })

  it("does nothing to a call that is already out or already in", {
    parts <- all_recipes$sample$parts
    expect_identical(recipes$recipe_drop_call(parts, "add_zones"), parts)
    expect_identical(recipes$recipe_add_call(all_recipes$lineage$parts, "add_links"), all_recipes$lineage$parts)
  })

  it("makes a starter table from the cards for a call that was never there", {
    parts <- all_recipes$sample$parts
    ids <- parts$tables$cards$id
    for (fn in recipes$recipe_fns[-1L]) {
      added <- recipes$recipe_add_call(parts, fn)
      expect_true(recipes$recipe_calls(added)$present[recipes$recipe_fns == fn], info = fn)
      expect_no_error(recipes$recipe_build(added))
      expect_identical(layers_in(added), fn)
      expect_identical(names(added$tables), intersect(map_table_names, names(added$tables)), info = fn)
      calls <- recipes$recipe_calls(added)
      expect_true(calls$key[calls$fn == fn] %in% span_keys(recipes$recipe_code(added)), info = fn)
    }
    links <- recipes$recipe_add_call(parts, "add_links")$tables$links
    expect_true(all(c(links$from, links$to) %in% ids))
    zoned <- recipes$recipe_add_call(parts, "add_zones")
    expect_true(all(zoned$tables$cards$zone[!is.na(zoned$tables$cards$zone)] %in% zoned$tables$zones$id))
    expect_true(any(!is.na(zoned$tables$cards$zone)))
    moments <- recipes$recipe_add_call(parts, "add_moments")$tables$moments
    expect_true(all(moments$stage %in% parts$tables$cards$stage))
    variants <- recipes$recipe_add_call(parts, "add_variants")
    expect_true(all(stats::na.omit(variants$tables$cards$variants) %in% variants$tables$variants$id))
    added <- Reduce(recipes$recipe_add_call, recipes$recipe_fns[-1L], parts)
    expect_setequal(layers_in(added), recipes$recipe_fns[-1L])
    expect_no_error(recipes$recipe_build(added))
  })

  it("makes a starter from the stages table when there is one, and drops it again", {
    added <- recipes$recipe_add_call(all_recipes$qc$parts, "add_moments")
    expect_identical(added$tables$moments$stage, all_recipes$qc$parts$tables$stages$id)
    expect_identical(added$tables$moments$label, all_recipes$qc$parts$tables$stages$label)
    expect_identical(recipes$recipe_drop_call(added, "add_moments")$tables, all_recipes$qc$parts$tables)
  })

  it("will not put add_links() on a map of one card, and will not take out stage_map()", {
    one <- list(tables = list(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l")), args = list())
    expect_error(recipes$recipe_add_call(one, "add_links"), "two cards")
    expect_error(recipes$recipe_drop_call(all_recipes$sample$parts, "stage_map"), "cannot be taken out")
    expect_identical(recipes$recipe_add_call(all_recipes$sample$parts, "stage_map"), all_recipes$sample$parts)
  })

  it("refuses parts that are not parts and a call that is not one", {
    expect_error(recipes$recipe_drop_call("sample", "add_zones"), "parts")
    expect_error(recipes$recipe_drop_call(all_recipes$sample$parts, "add_dots"), "fn")
    expect_error(recipes$recipe_drop_call(all_recipes$sample$parts, c("add_zones", "add_links")), "fn")
    expect_error(recipes$recipe_add_call("sample", "add_zones"), "parts")
    expect_error(recipes$recipe_add_call(all_recipes$sample$parts, "add_dots"), "fn")
    expect_error(recipes$recipe_add_call(list(tables = list(), args = list()), "add_zones"), "cards")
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
      c("cards$id", "cards$stage", "cards$lane", "links$from", "links$to", "zones$id", "moments$id", "variants$id") %in%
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

describe("recipe_add_table()", {
  it("adds stages and lanes that the code writes and the map still builds from", {
    sample <- all_recipes$sample$parts
    for (name in c("stages", "lanes")) {
      added <- recipes$recipe_add_table(sample, name)
      expect_true(name %in% names(added$tables))
      expect_equal(added$tables[[name]]$id, unique(sample$tables$cards[[sub("s$", "", name)]]))
      expect_match(paste(recipes$recipe_code(added)$lines, collapse = " "), name, fixed = TRUE)
      expect_s3_class(recipes$recipe_build(added), "stagemap_widget")
    }
  })

  it("adds kinds from the kinds the links name, or one kind that every link takes", {
    lineage <- all_recipes$lineage$parts
    without <- recipes$recipe_set_arg(lineage, "kinds", NULL, "add_links")
    expect_false("kinds" %in% names(without$tables))
    expect_equal(recipes$recipe_add_table(without, "kinds")$tables$kinds$id, lineage$tables$kinds$id)
    plain <- recipes$recipe_add_call(all_recipes$sample$parts, "add_links")
    added <- recipes$recipe_add_table(plain, "kinds")
    expect_equal(added$tables$kinds$id, "next")
    expect_true(all(added$tables$links$kind == "next"))
    expect_s3_class(recipes$recipe_build(added), "stagemap_widget")
  })

  it("adds one change at the first moment", {
    moments <- recipes$recipe_add_call(all_recipes$sample$parts, "add_moments")
    added <- recipes$recipe_add_table(moments, "changes")
    expect_equal(nrow(added$tables$changes), 1L)
    expect_equal(added$tables$changes$moment, moments$tables$moments$id[[1L]])
    expect_true(added$tables$changes$card %in% moments$tables$cards$id)
    expect_s3_class(recipes$recipe_build(added), "stagemap_widget")
  })

  it("takes a table out and brings the same parts back, for every optional table", {
    cases <- list(
      list(recipe = "lineage", name = "kinds", fn = "add_links"),
      list(recipe = "overnight", name = "changes", fn = "add_moments"),
      list(recipe = "qc", name = "stages", fn = "stage_map"),
      list(recipe = "qc", name = "lanes", fn = "stage_map")
    )
    for (case in cases) {
      parts <- all_recipes[[case$recipe]]$parts
      out <- recipes$recipe_set_arg(parts, case$name, NULL, case$fn)
      expect_false(case$name %in% names(out$tables), info = case$name)
      expect_s3_class(recipes$recipe_build(out), "stagemap_widget")
      expect_identical(recipes$recipe_add_table(out, case$name), parts, info = case$name)
    }
  })

  it("leaves a table that is there as it is, and names what a table needs", {
    lineage <- all_recipes$lineage$parts
    expect_identical(recipes$recipe_add_table(lineage, "kinds"), lineage)
    expect_error(recipes$recipe_add_table(all_recipes$sample$parts, "kinds"), "links", class = "stagemap_error")
    expect_error(recipes$recipe_add_table(all_recipes$sample$parts, "changes"), "moments", class = "stagemap_error")
    expect_error(recipes$recipe_add_table(lineage, "zones"), "name")
  })
})

describe("recipe_set_kind()", {
  it("draws every recipe in every kind it lists, with no error or warning", {
    for (recipe in all_recipes) {
      for (kind in recipe$kinds) {
        parts <- recipes$recipe_set_kind(recipe$parts, kind)
        expect_null(recipes$recipe_kind_problem(recipe$parts, kind), info = paste(recipe$id, kind))
        expect_identical(recipes$recipe_kind_of(parts), kind, info = paste(recipe$id, kind))
        map <- recipes$recipe_build(parts)
        expect_identical(map_maker(map), recipes$recipe_map_fn(parts), info = paste(recipe$id, kind))
      }
    }
  })

  it("gives the same parts back when the reader switches to another kind and back", {
    for (recipe in all_recipes) {
      for (kind in recipe$kinds) {
        there <- recipes$recipe_set_kind(recipe$parts, kind)
        back <- recipes$recipe_set_kind(there, recipe$kinds[[1L]])
        expect_identical(back, recipe$parts, info = paste(recipe$id, kind))
      }
    }
  })

  it("writes the kind's own function, without the layout it sets", {
    sample <- all_recipes$sample$parts
    expect_true(startsWith(recipes$recipe_code(recipes$recipe_set_kind(sample, "relay"))$lines[[1L]], "relay_map("))
    levels <- recipes$recipe_code(recipes$recipe_set_kind(sample, "levels"))$lines
    expect_match(levels[[1L]], "^level_map\\(")
    expect_false(any(grepl("layout =", levels, fixed = TRUE)))
    copied <- recipes$recipe_copy_text(recipes$recipe_set_kind(sample, "board"))
    expect_true(any(startsWith(copied, "board_map(")))
    expect_s3_class(eval(parse(text = copied), envir = new.env(parent = asNamespace("stagemap"))), "stagemap_widget")
  })

  it("sets aside what a kind does not take, and says what", {
    relay <- recipes$recipe_set_kind(stage_parts("overnight"), "relay")
    expect_false("lanes" %in% names(relay$tables))
    expect_false("lane" %in% names(relay$tables$cards))
    expect_identical(recipes$recipe_set_aside(relay), c("lanes", "cards$lane"))
    moved <- recipes$recipe_set_kind(stage_parts("scheduler"), "relay")
    expect_true("changes$stage" %in% recipes$recipe_set_aside(moved))
    board <- recipes$recipe_set_kind(stage_parts("overnight"), "board")
    expect_false("stages" %in% names(board$tables))
    expect_false("stage" %in% names(board$tables$cards))
    expect_identical(recipes$recipe_set_aside(stage_parts("overnight")), character())
    # Settings the layout does not draw go aside too, and come back.
    crowd <- all_recipes$learn_11$parts
    levels <- recipes$recipe_set_kind(crowd, "levels")
    expect_false("cell_columns" %in% names(levels$args))
    expect_identical(recipes$recipe_set_kind(levels, "stage")$args$cell_columns, crowd$args$cell_columns)
  })

  it("names a column for every status a board's moments give, and the card a levels map flows into", {
    board <- recipes$recipe_set_kind(stage_parts("overnight"), "board")
    tables <- stage_parts("overnight")$tables
    columns <- recipes$recipe_with_columns(board$tables, board$args)$columns
    expect_true(all(unique(c(tables$cards$status, tables$changes$status)) %in% columns))
    expect_null(board$args$columns)
    expect_true(any(grepl("columns = c(", recipes$recipe_code(board)$lines, fixed = TRUE)))
    expect_null(recipes$recipe_board_columns(list(cards = data.frame(id = "a", status = "done"))))
    # A factor keeps its levels first; other kinds get no columns.
    factored <- list(
      cards = data.frame(id = c("a", "b"), status = factor(c("waiting", "active"), levels = c("waiting", "active"))),
      changes = data.frame(moment = "m", card = "a", status = "done")
    )
    expect_identical(recipes$recipe_board_columns(factored), c("waiting", "active", "done"))
    expect_null(recipes$recipe_with_columns(tables, list())$columns)
    levels <- recipes$recipe_set_kind(all_recipes$sample$parts, "levels")
    expect_identical(levels$args$into, recipes$recipe_default_into(all_recipes$sample$parts))
  })

  it("says in the package's own words why a recipe cannot be drawn as a kind", {
    why <- recipes$recipe_kind_problem(all_recipes$lineage$parts, "dates")
    expect_match(why, "date", fixed = TRUE)
    expect_false(grepl("\n", why, fixed = TRUE))
    expect_null(recipes$recipe_kind_problem(all_recipes$lineage$parts, "relay"))
    expect_match(recipes$recipe_kind_problem(all_recipes$learn_1$parts, "board"), "status")
    expect_identical(
      recipes$recipe_reason("A first line.\n✖ What is\n  wrong.\nℹ A hint."),
      "A first line. What is wrong."
    )
  })

  it("checks its arguments", {
    expect_error(recipes$recipe_set_kind(all_recipes$sample$parts, "pie"), "kind")
    expect_error(recipes$recipe_set_kind("parts", "stage"), "parts")
    expect_error(recipes$recipe_kind_problem(all_recipes$sample$parts, "pie"), "kind")
    expect_error(recipes$recipe_kind_of("parts"), "parts")
    expect_error(recipes$recipe_map_fn("parts"), "parts")
    expect_error(recipes$recipe_reason(1), "text")
    expect_error(recipes$recipe_board_columns("tables"), "tables")
    expect_error(recipes$recipe_default_into("parts"), "parts")
    expect_error(
      recipes$recipe_make("x", "X", "One line.", list(cards = data.frame(id = "a")), list(), kinds = "pie"),
      "kinds"
    )
  })
})

describe("recipe_column_marks()", {
  it("says per kind which columns are needed, drawn, in details, not drawn or the recipe's own", {
    sample <- all_recipes$sample$parts
    marks <- recipes$recipe_column_marks(sample, "cards")
    expect_identical(unname(marks[c("id", "label", "stage", "lane")]), rep("needed", 4L))
    expect_identical(unname(marks[["status"]]), "drawn")
    board <- recipes$recipe_column_marks(recipes$recipe_set_kind(sample, "board"), "cards")
    expect_identical(unname(board[["status"]]), "needed")
    stays <- recipes$recipe_column_marks(all_recipes$samples$parts, "stays")
    expect_identical(unname(stays[["start"]]), "details")
    own <- sample
    own$tables$cards$owner <- "Ann"
    expect_identical(unname(recipes$recipe_column_marks(own, "cards")[["owner"]]), "own")
    levels <- recipes$recipe_set_kind(all_recipes$startup$parts, "levels")
    expect_identical(unname(recipes$recipe_column_marks(levels, "stages")[["date"]]), "ignored")
    expect_identical(recipes$recipe_column_marks(sample, "links"), character())
    expect_error(recipes$recipe_column_marks(sample, ""), "name")
    expect_error(recipes$recipe_set_aside("parts"), "parts")
  })
})

describe("recipe_set_look()", {
  it("writes the look's theme into the code, and finds the look of the parts", {
    sample <- all_recipes$sample$parts
    expect_identical(recipes$recipe_look_of(sample), "plain")
    violet <- recipes$recipe_set_look(sample, "violet")
    expect_identical(recipes$recipe_look_of(violet), "violet")
    expect_true(any(grepl("map_theme(accent = \"#6d28d9\")", recipes$recipe_copy_text(violet), fixed = TRUE)))
    expect_identical(recipes$recipe_set_look(violet, "plain"), sample)
    own <- sample
    own$args$theme <- map_theme(accent = "#123456")
    expect_identical(recipes$recipe_look_of(own), NA_character_)
    expect_error(recipes$recipe_set_look(sample, "neon"), "look")
    expect_error(recipes$recipe_look_of("parts"), "parts")
  })
})

describe("add_items() in the chain", {
  it("adds a starter item that travels along every link, and takes the item column with the call", {
    lineage <- all_recipes$lineage$parts
    with_items <- recipes$recipe_add_call(lineage, "add_items")
    expect_identical(with_items$tables$items$id, "work")
    expect_true(all(with_items$tables$links$item == "work"))
    expect_s3_class(recipes$recipe_build(with_items), "stagemap_widget")
    expect_identical(recipes$recipe_drop_call(with_items, "add_items")$tables, lineage$tables)
  })
})

describe("edits made on a board or a relay", {
  it("adds starter moments on a board, which has set its stages aside, and keeps a column for every new status", {
    for (id in c("sample", "qc", "samples")) {
      board <- recipes$recipe_set_kind(all_recipes[[id]]$parts, "board")
      with_moments <- recipes$recipe_add_call(board, "add_moments")
      expect_true(recipes$recipe_calls(with_moments)$present[recipes$recipe_fns == "add_moments"], info = id)
      expect_false("stage" %in% names(with_moments$tables$moments), info = id)
      expect_s3_class(recipes$recipe_build(with_moments), "stagemap_widget")
    }
    # A call taken out on a stage map and put back on a board still finds a column for each status.
    for (id in c("overnight", "manufacturing", "desk")) {
      out <- recipes$recipe_drop_call(stage_parts(id), "add_moments")
      back <- recipes$recipe_add_call(recipes$recipe_set_kind(out, "board"), "add_moments")
      expect_s3_class(recipes$recipe_build(back), "stagemap_widget")
    }
  })

  it("adds a starter stays table for the first item, at a card a link takes it to", {
    lineage <- recipes$recipe_add_call(all_recipes$lineage$parts, "add_items")
    with_stays <- recipes$recipe_add_table(lineage, "stays")
    expect_identical(with_stays$tables$stays$item, "work")
    expect_true(with_stays$tables$stays$card %in% lineage$tables$links$to)
    expect_s3_class(recipes$recipe_build(with_stays), "stagemap_widget")
  })

  it("writes code that builds the map again for every kind every recipe lists", {
    for (recipe in all_recipes) {
      for (kind in recipe$kinds) {
        parts <- recipes$recipe_set_kind(recipe$parts, kind)
        map <- eval(
          parse(text = recipes$recipe_copy_text(parts)),
          envir = new.env(parent = asNamespace("stagemap"))
        )
        expect_identical(map_maker(map), recipes$recipe_map_fn(parts), info = paste(recipe$id, kind))
      }
    }
  })

  it("links the ids of items and stays across the tables", {
    ids <- recipes$recipe_id_columns()
    expect_identical(ids$refers[ids$table == "links" & ids$column == "item"], "items")
    expect_identical(ids$refers[ids$table == "stays" & ids$column == "card"], "cards")
    expect_identical(ids$refers[ids$table == "items" & ids$column == "id"], "items")
  })

  it("marks a dates map's days, a portrait grid's widths and the column the reader picks by", {
    dates <- recipes$recipe_column_marks(all_recipes$startup$parts, "stages")
    expect_identical(unname(dates[["date"]]), "needed")
    portrait <- stage_parts("scheduler")
    portrait$args$orientation <- "portrait"
    portrait$tables$stages$width <- 2
    expect_identical(unname(recipes$recipe_column_marks(portrait, "stages")[["width"]]), "ignored")
    picked <- all_recipes$sample$parts
    picked$tables$cards$owner <- "Ann"
    picked$args$focus_column <- "owner"
    expect_identical(unname(recipes$recipe_column_marks(picked, "cards")[["owner"]]), "drawn")
  })

  it("gives no card to flow into for no cards, and an empty reason for an empty message", {
    empty <- list(tables = list(cards = data.frame(id = character())), args = list())
    expect_null(recipes$recipe_default_into(empty))
    expect_identical(recipes$recipe_reason(""), "")
    expect_error(recipes$recipe_board_columns(list(cards = data.frame(id = "a")), statuses = 1), "statuses")
    expect_error(recipes$recipe_with_columns("tables", list()), "tables")
  })
})

describe("the recipes that open as a board or a relay", {
  it("open the help desk as a board whose moments move tickets, and the lab samples as a relay with stays", {
    expect_identical(all_recipes$desk$kinds[[1L]], "board")
    desk <- stage_parts("desk")$tables
    expect_true(all(desk$changes$card %in% desk$cards$id))
    expect_true(any(desk$changes$status != desk$cards$status[match(desk$changes$card, desk$cards$id)]))
    expect_false(anyNA(desk$stages$date))
    expect_identical(all_recipes$samples$kinds[[1L]], "relay")
    samples <- all_recipes$samples$parts
    expect_true(all(samples$tables$stays$item %in% samples$tables$items$id))
    expect_true(isTRUE(samples$args$item_rows))
    expect_identical(all_recipes$logistics$kinds[[1L]], "relay")
    expect_true(all(c("east", "west", "parcels", "invoice") %in% all_recipes$logistics$parts$tables$items$id))
    expect_true(isTRUE(all_recipes$logistics$parts$args$item_rows))
  })
})
