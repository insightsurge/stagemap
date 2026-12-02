# The recipes app (inst/examples/recipes/app.R): the plain functions its server uses, and one server test for the order
# of events. app.R is run as the app runs it, from its own folder; shinyApp() at its end only makes the app object.

skip_if_not_installed("shiny")
skip_if_not_installed("withr")
app_dir <- system.file("examples", "recipes", package = "stagemap")
app <- new.env()
withr::with_dir(app_dir, sys.source("app.R", envir = app))
all_recipes <- app$recipes$recipes_all()
parts_of <- function(id) all_recipes[[id]]$parts

describe("rc_code_html()", {
  code <- list(
    lines = c("title = \"<b>&\"", ""),
    spans = list(
      list(
        list(text = "  title", class = "arg", key = "1:title"),
        list(text = " = ", class = "op", key = "1:title"),
        list(text = "\"<b>&\"", class = "str", key = "1:title"),
        list(text = ",", class = "op", key = NA_character_)
      ),
      list()
    )
  )

  it("escapes every text and keeps the leading spaces outside the button", {
    html <- as.character(app$rc_code_html(code))
    expect_false(grepl("<b>", html, fixed = TRUE))
    expect_match(html, "&lt;b&gt;&amp;", fixed = TRUE)
    expect_match(html, '<span class="tok-arg">  </span><button', fixed = TRUE)
  })

  it("wraps spans that share a key in one button and marks the selected key", {
    html <- as.character(app$rc_code_html(code, "1:title"))
    expect_equal(lengths(regmatches(html, gregexpr("<button", html, fixed = TRUE))), 1L)
    expect_match(html, 'data-key="1:title" aria-pressed="true"', fixed = TRUE)
    expect_match(as.character(app$rc_code_html(code, "1:legend")), 'aria-pressed="false"', fixed = TRUE)
    expect_match(html, '<span class="rc-line"></span>', fixed = TRUE)
  })

  it("keeps the text of every recipe's code once the tags are taken out", {
    for (recipe in all_recipes) {
      code <- app$recipes$recipe_code(recipe$parts)
      text <- gsub("<[^>]*>", "", as.character(app$rc_code_html(code, "1:cards")))
      text <- gsub("&amp;", "&", gsub("&quot;", "\"", gsub("&gt;", ">", gsub("&lt;", "<", text))))
      expect_equal(text, paste(code$lines, collapse = "\n"))
    }
  })
})

describe("rc_code_html() with the call list", {
  span <- function(text, key, class = "name") list(text = text, class = class, key = key)
  code <- list(
    lines = c("stage_map(cards, title = \"A\") |>", "  add_links(links)"),
    spans = list(
      list(
        span("stage_map", "1", "fn"),
        span("(", NA_character_),
        span("cards", "1:cards"),
        span(", ", NA_character_),
        span("title = \"A\"", "1:title"),
        span(") |>", NA_character_)
      ),
      list(span("  ", NA_character_), span("add_links", "2", "fn"), span("(links)", NA_character_))
    )
  )
  calls <- data.frame(
    fn = c("stage_map", "add_links", "add_zones"),
    present = c(TRUE, TRUE, FALSE),
    key = c("1", "2", NA),
    removable = c(FALSE, TRUE, TRUE),
    stringsAsFactors = FALSE
  )
  html <- function(...) as.character(app$rc_code_html(code, calls = calls, tables = "cards", ...))

  it("gives a call, a table and a value their kind classes", {
    html <- html()
    expect_match(html, 'class="rc-key rc-fn" data-key="1"', fixed = TRUE)
    expect_match(html, 'class="rc-key rc-tbl" data-key="1:cards"', fixed = TRUE)
    expect_match(html, 'class="rc-key rc-val" data-key="1:title"', fixed = TRUE)
  })

  it("puts a take out button at the end of the line of a call that can go, and only there", {
    html <- html()
    expect_equal(lengths(regmatches(html, gregexpr("rc-drop", html, fixed = TRUE))), 1L)
    lines <- strsplit(html, "\n", fixed = TRUE)[[1L]]
    line <- lines[grepl("add_links", lines, fixed = TRUE)]
    expect_match(line, "(links)</span><button type=\"button\" class=\"rc-drop\" data-drop=\"add_links\"", fixed = TRUE)
    expect_match(line, "&times; take out</button></span>(</pre>)?$")
    expect_match(html, 'aria-label="Take out add_links()"', fixed = TRUE)
    expect_no_match(html, "</button><button type=\"button\" class=\"rc-drop\"", fixed = TRUE)
    expect_no_match(as.character(app$rc_code_html(code)), "rc-drop", fixed = TRUE)
  })

  it("puts the take out button on the line that holds the name of a call written over several lines", {
    wrapped <- list(
      lines = c("add_links(", "  links", ")"),
      spans = list(
        list(span("add_links", "2", "fn"), span("(", NA_character_)),
        list(span("  ", NA_character_), span("links", "2:links")),
        list(span(")", NA_character_))
      )
    )
    html <- as.character(app$rc_code_html(wrapped, calls = calls))
    lines <- strsplit(html, "\n", fixed = TRUE)[[1L]]
    expect_equal(grep("rc-drop", lines), 1L)
    expect_match(lines[[1L]], "</button></span>(</pre>)?$")
  })

  it("puts the add chips on a line after the last line of their call, escaped", {
    html <- html(adds = list("1" = c("layout", "a<b"), "2" = "kinds"))
    lines <- strsplit(html, "\n", fixed = TRUE)[[1L]]
    chip_lines <- grep("rc-adds", lines)
    expect_length(chip_lines, 2L)
    expect_match(lines[[chip_lines[[1L]] - 1L]], "stage_map", fixed = TRUE)
    expect_match(lines[[chip_lines[[1L]]]], '>+ layout<', fixed = TRUE)
    expect_match(lines[[chip_lines[[1L]]]], "+ a&lt;b", fixed = TRUE)
    expect_match(lines[[chip_lines[[2L]]]], 'data-add="2:kinds"', fixed = TRUE)
    expect_equal(chip_lines[[2L]], length(lines))
  })

  it("draws the kept chip as one button with its own class and words", {
    html <- html(adds = list("1" = c("layout", "kept")))
    expect_match(html, 'class="rc-add rc-kept" data-add="1:kept"', fixed = TRUE)
    expect_match(html, ">kept as written</button>", fixed = TRUE)
    expect_match(html, 'class="rc-add" data-add="1:layout"', fixed = TRUE)
  })

  it("names each chip for a reader: what it adds and to which call, and what the kept chip shows", {
    html <- html(adds = list("1" = c("layout", "kept"), "2" = "kinds"))
    expect_match(html, 'data-add="1:layout" aria-label="Add layout to stage_map()"', fixed = TRUE)
    expect_match(html, 'data-add="2:kinds" aria-label="Add kinds to add_links()"', fixed = TRUE)
    expect_match(
      html,
      'aria-label="Show the arguments of stage_map() kept as written"',
      fixed = TRUE
    )
  })

  it("marks the kept chip pressed only while its key is selected", {
    adds <- list("1" = c("layout", "kept"))
    off <- html(selected = "1:layout", adds = adds)
    on <- html(selected = "1:kept", adds = adds)
    expect_match(
      off,
      'data-add="1:kept" aria-label="Show the arguments of stage_map() kept as written" aria-pressed="false"',
      fixed = TRUE
    )
    expect_match(
      on,
      'data-add="1:kept" aria-label="Show the arguments of stage_map() kept as written" aria-pressed="true"',
      fixed = TRUE
    )
    expect_equal(lengths(regmatches(on, gregexpr('rc-add" data-add="1:layout"[^>]*aria-pressed', on))), 0L)
  })

  it("leaves the text of the code as it was", {
    text <- gsub("<[^>]*>", "", as.character(app$rc_code_html(code, adds = list("1" = "layout"))))
    expect_match(text, "stage_map(cards, title = \"A\") |&gt;\n  + layout\n  add_links(links)", fixed = TRUE)
  })
})

describe("rc_addcalls_html(), rc_hint_html() and rc_tabs_html()", {
  calls <- data.frame(fn = c("stage_map", "add_zones"), present = c(TRUE, FALSE), stringsAsFactors = FALSE)

  it("makes a button for each call that is not in the chain, and nothing when all are", {
    html <- as.character(app$rc_addcalls_html(calls))
    expect_match(html, 'class="rc-addcall" data-addcall="add_zones">+ add_zones()</button>', fixed = TRUE)
    expect_no_match(html, "stage_map", fixed = TRUE)
    calls$present <- TRUE
    expect_equal(as.character(app$rc_addcalls_html(calls)), "")
  })

  it("says in one line what can be clicked", {
    html <- as.character(app$rc_hint_html())
    expect_match(html, 'class="rc-hint"', fixed = TRUE)
    expect_no_match(html, "\n", fixed = TRUE)
  })

  it("makes a tab for each table and presses the open one", {
    html <- as.character(app$rc_tabs_html(c("cards", "a<b"), "cards"))
    expect_match(html, 'data-table="cards" aria-pressed="true">cards<', fixed = TRUE)
    expect_match(html, 'data-table="a&lt;b" aria-pressed="false">a&lt;b<', fixed = TRUE)
  })
})

describe("rc_table_html()", {
  id_columns <- data.frame(table = "cards", column = "id", refers = "cards")

  it("escapes cells, marks id cells and shows NA", {
    table <- data.frame(id = c("a<b", NA), note = c("\"q\"", "x"))
    html <- as.character(app$rc_table_html(table, "cards", id_columns))
    expect_match(html, '<td data-id="cards:a&lt;b">a&lt;b</td>', fixed = TRUE)
    expect_match(html, '<td class="rc-na">NA</td>', fixed = TRUE)
    expect_match(html, 'data-table="cards"', fixed = TRUE)
    expect_equal(lengths(regmatches(html, gregexpr("data-id=", html, fixed = TRUE))), 1L)
  })

  it("draws a limited number of rows and says so", {
    table <- data.frame(id = as.character(seq_len(app$rc_max_rows + 5L)))
    html <- as.character(app$rc_table_html(table, "cards", id_columns))
    expect_match(html, sprintf("the first %d are shown", app$rc_max_rows), fixed = TRUE)
    expect_equal(lengths(regmatches(html, gregexpr("<tr>", html, fixed = TRUE))), app$rc_max_rows + 1L)
  })
})

describe("rc_resolve_key()", {
  resolve <- function(key, id = "submission") {
    parts <- parts_of(id)
    app$rc_resolve_key(key, parts, app$recipes$recipe_calls(parts), app$rc_args_of(parts))
  }

  it("tells an argument, a table, a call and a key that names nothing apart", {
    expect_equal(resolve("1:layout")$type, "arg")
    expect_equal(resolve("1:cards")$type, "table")
    expect_equal(resolve("2:zones")$type, "table")
    expect_equal(resolve("2")$type, "call")
    expect_equal(resolve("2:intro")$type, "other")
    expect_equal(resolve("1:nothing")$type, "other")
    expect_equal(resolve("9")$type, "other")
  })

  it("names the call and its function for a call key and for an argument of any call", {
    call <- resolve("2")
    expect_equal(call$fn, "add_zones")
    expect_true(call$removable)
    expect_false(resolve("1")$removable)
    expect_equal(resolve("2:zones")$call, "2")
    arg <- resolve("4:intro", "overnight")
    expect_equal(c(arg$type, arg$fn, arg$name), c("arg", "add_steps", "intro"))
  })

  it("opens the statuses table from the key of a kept argument that is a table", {
    statuses <- resolve("1:statuses", "qc")
    expect_equal(c(statuses$type, statuses$name, statuses$table), c("arg", "statuses", "statuses"))
    expect_null(resolve("1:statuses", "sample")$table)
  })

  it("names the list of kept arguments for the key of the kept chip", {
    kept <- resolve("1:kept")
    expect_equal(c(kept$type, kept$fn), c("kept", "stage_map"))
    expect_equal(resolve("2:kept")$type, "other")
  })

  it("answers none for a key that is missing or not text", {
    expect_equal(resolve(NULL)$type, "none")
    expect_equal(resolve(NA_character_)$type, "none")
    expect_equal(resolve("")$type, "none")
  })
})

describe("rc_value_from_input()", {
  args <- app$recipes$recipe_args(parts_of("submission"))
  row <- function(name) args[args$name == name, , drop = FALSE]

  it("takes a count from 1 to 6 and drops the rest", {
    value <- function(answer) app$rc_value_from_input(row("cell_columns"), answer)
    expect_true(value(1)$ok)
    expect_equal(value(6)$value, 6)
    for (answer in list(0, 7, 9, 2.5, NA_real_, Inf, "x", c(1, 2), NULL)) {
      expect_false(value(answer)$ok)
    }
  })

  it("makes a blank text NULL and refuses what is not text", {
    expect_null(app$rc_value_from_input(row("title"), "  ")$value)
    expect_true(app$rc_value_from_input(row("title"), "  ")$ok)
    expect_false(app$rc_value_from_input(row("title"), 3)$ok)
  })

  it("takes a choice from the list, and none only where the argument can be left out", {
    expect_true(app$rc_value_from_input(row("layout"), "levels")$ok)
    expect_false(app$rc_value_from_input(row("layout"), "diagonal")$ok)
    expect_false(app$rc_value_from_input(row("layout"), "")$ok)
    expect_true(app$rc_value_from_input(row("target"), "")$ok)
  })

  it("takes a flag only as TRUE or FALSE", {
    expect_true(app$rc_value_from_input(row("legend"), FALSE)$ok)
    expect_false(app$rc_value_from_input(row("legend"), NA)$ok)
    expect_false(app$rc_value_from_input(row("legend"), "yes")$ok)
  })
})

describe("rc_edit()", {
  parts <- parts_of("sample")

  it("changes nothing for the value the parts hold or a value the argument cannot take", {
    expect_null(app$rc_edit(parts, "title", parts$args$title))
    expect_null(app$rc_edit(parts, "layout", "grid"))
    expect_null(app$rc_edit(parts, "cell_columns", 9))
    expect_null(app$rc_edit(parts, "player", "x"))
  })

  it("sets a value and removes it again when it is the default", {
    levels <- app$rc_edit(parts, "layout", "levels")
    expect_equal(levels$args$layout, "levels")
    expect_null(app$rc_edit(levels, "layout", "levels"))
    expect_null(app$rc_edit(levels, "layout", "grid")$args$layout)
    expect_false(any(grepl("layout", app$recipes$recipe_code(app$rc_edit(levels, "layout", "grid"))$lines)))
  })

  it("leaves a title out when the text is blank", {
    expect_null(app$rc_edit(parts, "title", "")$args$title)
  })
})

describe("rc_hover_cards()", {
  tables <- parts_of("submission")$tables
  cards <- tables$cards

  it("gives the card, or every card of a stage or a lane", {
    expect_equal(app$rc_hover_cards(paste0("cards:", cards$id[[1L]]), tables), cards$id[[1L]])
    stage <- cards$stage[[3L]]
    expect_equal(app$rc_hover_cards(paste0("stages:", stage), tables), cards$id[cards$stage == stage])
    lane <- cards$lane[[3L]]
    expect_equal(app$rc_hover_cards(paste0("lanes:", lane), tables), cards$id[cards$lane == lane])
  })

  it("gives no card for another table, an unknown id or a value that is not a token", {
    expect_equal(app$rc_hover_cards("zones:signoff", tables), character())
    expect_equal(app$rc_hover_cards("cards:nothing", tables), character())
    expect_equal(app$rc_hover_cards(NULL, tables), character())
    expect_equal(app$rc_hover_cards(NA_character_, tables), character())
    expect_equal(app$rc_hover_cards("cards", tables), character())
  })
})

describe("rc_split_key()", {
  it("splits at the first colon only", {
    expect_equal(app$rc_split_key("2:links")$call, "2")
    expect_equal(app$rc_split_key("1:title:x")$arg, "title:x")
    expect_true(is.na(app$rc_split_key("3")$arg))
  })

  it("names the argument in the error for a key that is not one string", {
    expect_error(app$rc_split_key(NULL), "key")
    expect_error(app$rc_split_key(c("1", "2")), "key")
  })
})

describe("rc_control()", {
  args <- app$recipes$recipe_args(parts_of("submission"))
  row <- function(name) args[args$name == name, , drop = FALSE]
  html <- function(name, value, drawing = 7L) as.character(app$rc_control(row(name), value, drawing))

  it("puts the number of the drawing in the id of every control", {
    expect_match(html("title", "A"), 'id="arg_7_title"', fixed = TRUE)
    expect_match(html("layout", "grid"), 'id="arg_7_layout"', fixed = TRUE)
    expect_match(html("legend", TRUE), 'id="arg_7_legend"', fixed = TRUE)
    expect_match(html("cell_columns", 2), 'id="arg_7_cell_columns"', fixed = TRUE)
    expect_match(html("title", "A", 12L), 'id="arg_12_title"', fixed = TRUE)
  })

  it("offers none for an argument that can be left out, and draws a text it has no value for as blank", {
    expect_match(html("target", NULL), "(none)", fixed = TRUE)
    expect_match(html("title", NULL), 'value=""', fixed = TRUE)
  })

  it("gives no control for a table or a kept argument", {
    expect_null(app$rc_control(row("statuses"), NULL, 1L))
    expect_null(app$rc_control(row("width"), NULL, 1L))
  })

  it("fails with a clear message for a drawing that is not a positive count", {
    expect_error(app$rc_control(row("title"), "A", 0L), "drawing")
    expect_error(app$rc_control(row("title"), "A", "1"), "drawing")
  })
})

describe("rc_inspector_ui()", {
  ui <- function(key, id = "submission", edit = list(), drawing = 3L) {
    parts <- parts_of(id)
    for (name in names(edit)) {
      parts <- app$recipes$recipe_set_arg(parts, name, edit[[name]])
    }
    args_of <- app$rc_args_of(parts)
    view <- app$rc_resolve_key(key, parts, app$recipes$recipe_calls(parts), args_of)
    as.character(app$rc_inspector_ui(view, parts, args_of, drawing))
  }

  it("asks for a click when nothing is selected", {
    expect_match(ui(NULL), "Click an argument", fixed = TRUE)
  })

  it("says what a call does and offers to take out a call that can go", {
    expect_match(ui("1"), "stage_map()", fixed = TRUE)
    expect_match(ui("1"), "Click one of its arguments", fixed = TRUE)
    expect_no_match(ui("1"), "Take out", fixed = TRUE)
    zones <- ui("2", drawing = 5L)
    expect_match(zones, "add_zones()", fixed = TRUE)
    expect_match(zones, 'id="rc_dropbtn_5"', fixed = TRUE)
    expect_match(zones, 'data-drop="add_zones"', fixed = TRUE)
    expect_match(zones, "Take out add_zones()", fixed = TRUE)
  })

  it("shows a table's row count and a key that names nothing", {
    expect_match(ui("1:cards"), "11 rows", fixed = TRUE)
    expect_match(ui("2:zones"), "2 rows.", fixed = TRUE)
    expect_match(ui("1:nothing"), "Nothing to edit here", fixed = TRUE)
  })

  it("draws the control of an argument with the drawing number, its help and what it does to the map", {
    html <- ui("1:title", drawing = 9L)
    expect_match(html, 'id="arg_9_title"', fixed = TRUE)
    expect_match(html, "On the map: Writes or removes the heading", fixed = TRUE)
    expect_match(html, "An argument of stage_map().", fixed = TRUE)
    expect_match(ui("1:legend"), 'type="checkbox"', fixed = TRUE)
    expect_match(ui("1:cell_columns"), 'type="number"', fixed = TRUE)
    expect_match(ui("1:layout"), "<select", fixed = TRUE)
  })

  it("lists the kept arguments with their reasons", {
    html <- ui("1:kept")
    expect_match(html, "kept as written", fixed = TRUE)
    for (name in c("statuses", "motion", "dismiss", "player", "panels", "width", "height", "element_id")) {
      expect_match(html, sprintf("<code>%s</code>", name), fixed = TRUE)
    }
    expect_match(html, "so no width is written", fixed = TRUE)
    expect_no_match(html, "<input", fixed = TRUE)
  })

  it("draws the control of an argument of another call", {
    html <- ui("4:intro", "overnight", drawing = 4L)
    expect_match(html, 'id="arg_4_intro"', fixed = TRUE)
    expect_match(html, "An argument of add_steps().", fixed = TRUE)
  })

  it("gives the reason for a kept argument and no control", {
    html <- ui("1:width")
    expect_match(html, "so no width is written", fixed = TRUE)
    expect_no_match(html, "<input", fixed = TRUE)
  })

  it("says an argument is used only by the levels layout whenever the layout is not levels, naming the layout", {
    grid <- ui("1:target", "submission")
    expect_match(grid, "the layout is grid", fixed = TRUE)
    dates <- ui("1:target", "startup")
    expect_match(dates, "the layout is dates", fixed = TRUE)
    expect_match(ui("1:variant", "validation", list(layout = "dates")), "the layout is dates", fixed = TRUE)
    expect_no_match(ui("1:target", "validation"), "Only the levels layout uses this", fixed = TRUE)
    expect_no_match(ui("1:title", "submission"), "Only the levels layout uses this", fixed = TRUE)
  })

  it("fails with a clear message for a drawing that is not a positive count", {
    parts <- parts_of("submission")
    expect_error(app$rc_inspector_ui(list(type = "none"), parts, app$rc_args_of(parts), 0L), "drawing")
  })
})

describe("rc_add_chips()", {
  it("lists the arguments of each present call that are not written and have a control", {
    parts <- parts_of("submission")
    chips <- app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)
    expect_true(all(c("layout", "legend") %in% chips[["1"]]))
    expect_false(any(c("title", "width", "statuses") %in% chips[["1"]]))
    expect_true(all(names(chips) %in% c("1", "2")))
  })

  it("ends the list of a call that has kept arguments with the kept chip, and lists none of them as a + chip", {
    parts <- parts_of("submission")
    chips <- app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)
    expect_equal(utils::tail(chips[["1"]], 1L), "kept")
    expect_false(any(c("motion", "dismiss", "player", "panels", "statuses") %in% chips[["1"]]))
    expect_false("kept" %in% unlist(chips[names(chips) != "1"]))
  })

  it("lists an argument of another call", {
    parts <- parts_of("overnight")
    chips <- app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)
    expect_equal("intro" %in% chips[["4"]], is.null(parts$args$intro))
  })
})

describe("chips that can take no value", {
  chips_of <- function(parts) app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)

  it("leaves out target and variant while the layout is not levels, and variant while there are no variants", {
    sample <- parts_of("sample")
    expect_false(any(c("target", "variant") %in% chips_of(sample)[["1"]]))
    levels <- app$recipes$recipe_set_arg(sample, "layout", "levels", keep_default = TRUE)
    expect_true("target" %in% chips_of(levels)[["1"]])
    expect_false("variant" %in% chips_of(levels)[["1"]])
    with_variants <- app$recipes$recipe_add_call(levels, "add_variants")
    expect_true("variant" %in% chips_of(with_variants)[["1"]])
  })

  it("gives NULL for a click on such a chip", {
    sample <- parts_of("sample")
    calls <- app$recipes$recipe_calls(sample)
    args_of <- app$rc_args_of(sample)
    expect_null(app$rc_add_arg(sample, calls, "1:target", args_of))
    expect_null(app$rc_add_arg(sample, calls, "1:variant", args_of))
    levels <- app$recipes$recipe_set_arg(sample, "layout", "levels", keep_default = TRUE)
    expect_null(app$rc_add_arg(levels, calls, "1:variant", app$rc_args_of(levels)))
    expect_false(is.null(app$rc_add_arg(levels, calls, "1:target", app$rc_args_of(levels))))
  })
})

describe("the table chips", {
  chips_of <- function(parts) app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)

  it("offer stages and lanes when the recipe leaves them out, kinds with links and changes with steps", {
    sample <- parts_of("sample")
    expect_equal(app$rc_table_chips(sample, app$recipes$recipe_calls(sample))[["1"]], c("stages", "lanes"))
    expect_true(all(c("stages", "lanes") %in% chips_of(sample)[["1"]]))
    links <- app$recipes$recipe_add_call(sample, "add_links")
    expect_equal(app$rc_table_chips(links, app$recipes$recipe_calls(links))[["2"]], "kinds")
    steps <- app$recipes$recipe_add_call(sample, "add_steps")
    expect_equal(app$rc_table_chips(steps, app$recipes$recipe_calls(steps))[["2"]], "changes")
    expect_length(app$rc_table_chips(parts_of("overnight"), app$recipes$recipe_calls(parts_of("overnight"))), 0L)
  })

  it("adds the table a chip names, and gives NULL when the call has no such chip", {
    sample <- parts_of("sample")
    calls <- app$recipes$recipe_calls(sample)
    added <- app$rc_add_arg(sample, calls, "1:stages", app$rc_args_of(sample))
    expect_true("stages" %in% names(added$parts$tables))
    expect_equal(added$key, "1:stages")
    expect_null(app$rc_add_arg(added$parts, calls, "1:stages", app$rc_args_of(added$parts)))
    expect_null(app$rc_add_arg(sample, calls, "1:kinds", app$rc_args_of(sample)))
    expect_null(app$rc_add_arg(sample, calls, "2:kinds", app$rc_args_of(sample)))
  })

  it("takes an optional table out and keeps it aside, and refuses any other", {
    qc <- parts_of("qc")
    out <- app$rc_remove_table(qc, "kinds")
    expect_false("kinds" %in% names(out$tables))
    expect_identical(app$recipes$recipe_add_table(out, "kinds"), qc)
    expect_null(app$rc_remove_table(qc, "cards"))
    expect_null(app$rc_remove_table(qc, "changes"))
    expect_null(app$rc_remove_table(qc, NULL))
    expect_null(app$rc_remove_table(qc, NA_character_))
  })

  it("gives the Inspector of an optional table a Take out button, and no other table", {
    parts <- parts_of("qc")
    args_of <- app$rc_args_of(parts)
    calls <- app$recipes$recipe_calls(parts)
    ui <- function(key) {
      as.character(app$rc_inspector_ui(app$rc_resolve_key(key, parts, calls, args_of), parts, args_of, 6L))
    }
    expect_match(ui("1:stages"), 'id="rc_droptable_6"', fixed = TRUE)
    expect_match(ui("1:stages"), 'data-droptable="stages"', fixed = TRUE)
    expect_match(ui("2:kinds"), "Take out kinds", fixed = TRUE)
    expect_no_match(ui("1:cards"), "rc_droptable", fixed = TRUE)
    expect_no_match(ui("2:links"), "rc_droptable", fixed = TRUE)
  })

  it("says what a chip adds in the hint, with a character entity and not a typed sign", {
    expect_match(as.character(app$rc_hint_html()), "&times; take out", fixed = TRUE)
    expect_match(as.character(app$rc_hint_html()), "a table or a call", fixed = TRUE)
  })
})

describe("rc_add_arg()", {
  parts <- parts_of("submission")
  calls <- app$recipes$recipe_calls(parts)
  args_of <- app$rc_args_of(parts)

  it("opens an argument that is not written yet, with the key to select", {
    added <- app$rc_add_arg(parts, calls, "1:layout", args_of)
    expect_equal(added$key, "1:layout")
    expect_type(added$parts, "list")
  })

  it("writes the default, so the code shows the argument", {
    added <- app$rc_add_arg(parts, calls, "1:layout", args_of)
    expect_equal(added$parts$args$layout, "grid")
    expect_match(app$recipes$recipe_code(added$parts)$lines, "layout = \"grid\"", fixed = TRUE, all = FALSE)
    written <- app$recipes$recipe_args(added$parts)
    expect_true(written$written[written$name == "layout"])
  })

  it("opens the list of kept arguments and changes nothing", {
    added <- app$rc_add_arg(parts, calls, "1:kept", args_of)
    expect_identical(added$parts, parts)
    expect_equal(added$key, "1:kept")
  })

  it("gives NULL for an argument that is written, a table, a kept argument, a missing call or a token that is not text", {
    expect_null(app$rc_add_arg(parts, calls, "1:title", args_of))
    expect_null(app$rc_add_arg(parts, calls, "1:width", args_of))
    expect_null(app$rc_add_arg(parts, calls, "9:layout", args_of))
    expect_null(app$rc_add_arg(parts, calls, "1:nothing", args_of))
    expect_null(app$rc_add_arg(parts, calls, "layout", args_of))
    expect_null(app$rc_add_arg(parts, calls, NULL, args_of))
    expect_null(app$rc_add_arg(parts, calls, NA_character_, args_of))
  })
})

describe("rc_change_call()", {
  parts <- parts_of("submission")
  calls <- app$recipes$recipe_calls(parts)

  it("takes a call out and puts it back, and the map still builds", {
    out <- app$rc_change_call(parts, calls, "add_zones", "drop")
    expect_false("zones" %in% names(out$tables))
    expect_s3_class(app$recipes$recipe_build(out), "stagemap_widget")
    back <- app$rc_change_call(out, app$recipes$recipe_calls(out), "add_zones", "add")
    expect_true("zones" %in% names(back$tables))
    expect_s3_class(app$recipes$recipe_build(back), "stagemap_widget")
  })

  it("gives NULL for stage_map(), a call that is not in the chain, one that is already in it and a name that is no call", {
    expect_null(app$rc_change_call(parts, calls, "stage_map", "drop"))
    expect_null(app$rc_change_call(parts, calls, "add_links", "drop"))
    expect_null(app$rc_change_call(parts, calls, "add_zones", "add"))
    expect_null(app$rc_change_call(parts, calls, "add_nothing", "drop"))
    expect_null(app$rc_change_call(parts, calls, NULL, "drop"))
    expect_null(app$rc_change_call(parts, calls, NA_character_, "add"))
  })
})

describe("rc_count_note()", {
  args <- app$recipes$recipe_args(parts_of("submission"))
  row <- function(name) args[args$name == name, , drop = FALSE]
  cells <- row("cell_columns")

  it("says the rule and the value the map keeps for an answer it cannot take", {
    for (answer in list(0, 7, 2.5, -1, NA_real_)) {
      expect_match(app$rc_count_note(cells, answer), "Use a whole number from 1 to 6; the map keeps", fixed = TRUE)
    }
    expect_match(app$rc_count_note(cells, 7), sprintf("keeps %s.", cells$value), fixed = TRUE)
  })

  it("says nothing for a valid answer or an argument that is not a count", {
    expect_null(app$rc_count_note(cells, 3))
    expect_null(app$rc_count_note(row("title"), "x"))
    expect_null(app$rc_count_note(row("legend"), NA))
  })

  it("says nothing for the blank a box reports when it is drawn without a number", {
    blank <- cells
    blank$value <- "\"auto\""
    expect_null(app$rc_count_note(blank, NA_real_))
    expect_match(app$rc_count_note(blank, 9), "keeps \"auto\"", fixed = TRUE)
  })
})

describe("the page", {
  it("puts Copy before the map, so it comes in the tab order where it shows", {
    html <- as.character(app$ui)
    expect_lt(regexpr('id="rc-copy"', html, fixed = TRUE), regexpr('id="rc-map"', html, fixed = TRUE))
  })
})

describe("the server", {
  server_app <- shiny::shinyAppDir(app_dir)
  ids <- names(all_recipes)
  # Sets the control of argument `name` in the drawing `drawing`, as the page's input would.
  set_arg <- function(session, name, value, drawing, ...) {
    inputs <- c(stats::setNames(list(value), paste0("arg_", drawing, "_", name)), list(...))
    do.call(session$setInputs, inputs)
  }

  it("takes what a control just drew as no edit", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      before <- parts_rv()
      set_arg(session, "title", before$args$title, drawing())
      expect_identical(parts_rv(), before)
      set_arg(session, "title", "A new title", drawing())
      expect_equal(parts_rv()$args$title, "A new title")
      expect_match(output[["rc-copy-text"]], "A new title", fixed = TRUE)
    })
  })

  it("drops an answer from a control that is no longer the selected one", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      set_arg(session, "title", "Nothing selected", drawing())
      expect_false(identical(parts_rv()$args$title, "Nothing selected"))
      session$setInputs(rc_key = "1:legend")
      set_arg(session, "title", "Moved on", drawing())
      expect_false(identical(parts_rv()$args$title, "Moved on"))
    })
  })

  it("applies an answer that arrives with the click that moves the selection", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      set_arg(session, "title", "Typed", drawing(), rc_key = "1:legend")
      expect_equal(parts_rv()$args$title, "Typed")
      expect_equal(sel(), "1:legend")
    })
  })

  it("clears the selection and the edits when the recipe changes, and drops a late answer", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      old <- drawing()
      set_arg(session, "title", "Edited", old)
      session$setInputs(recipe = ids[[2L]])
      expect_null(sel())
      expect_identical(parts_rv(), all_recipes[[ids[[2L]]]]$parts)
      set_arg(session, "title", "Late", old)
      expect_identical(parts_rv(), all_recipes[[ids[[2L]]]]$parts)
    })
  })

  it("drops a late answer from an older drawing even when the same argument is selected again", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(rc_key = "1:title")
      sample_drawing <- drawing()
      session$setInputs(recipe = "validation")
      session$setInputs(rc_key = "1:title")
      expect_gt(drawing(), sample_drawing)
      set_arg(session, "title", "Late sample title", sample_drawing)
      expect_identical(parts_rv()$args$title, all_recipes$validation$parts$args$title)
      set_arg(session, "title", "Dinner title", drawing())
      expect_equal(parts_rv()$args$title, "Dinner title")
    })
  })

  it("draws the about text only when a recipe is chosen", {
    shiny::testServer(server_app, {
      expect_error(output$about, class = "shiny.silent.error")
      session$setInputs(recipe = "validation")
      expect_match(as.character(output$about$html), all_recipes$validation$title, fixed = TRUE)
      session$setInputs(recipe = NULL)
      expect_error(output$about, class = "shiny.silent.error")
    })
  })

  it("shows the table the selected key opens and keeps it for a key with no table", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(recipe = "submission")
      expect_match(as.character(output$data$html), 'data-table="cards"', fixed = TRUE)
      session$setInputs(rc_key = "2:zones")
      expect_equal(open(), "zones")
      expect_match(as.character(output$data$html), 'data-table="zones"', fixed = TRUE)
      session$setInputs(rc_key = "1:legend")
      expect_equal(open(), "zones")
      session$setInputs(rc_key = "1:cards")
      expect_match(as.character(output$data$html), 'data-table="cards"', fixed = TRUE)
    })
  })

  it("lights the cards a hovered cell stands for, and none when the pointer leaves", {
    shiny::testServer(server_app, {
      sent <- list()
      session$sendCustomMessage <- function(type, message) sent[[length(sent) + 1L]] <<- message[[1L]]
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(recipe = "submission")
      card <- all_recipes$submission$parts$tables$cards$id[[3L]]
      session$setInputs(rc_hover = paste0("cards:", card))
      session$setInputs(rc_hover = NULL)
      highlights <- Filter(function(message) identical(message$command, "highlight"), sent)
      data <- vapply(highlights, function(message) as.character(message$data), "")
      expect_true(any(grepl(card, data, fixed = TRUE)))
      expect_match(data[[length(data)]], "null", fixed = TRUE)
    })
  })

  it("applies an edit that arrives in the same flush as a Copy ping before it answers", {
    shiny::testServer(server_app, {
      sent <- list()
      session$sendCustomMessage <- function(type, message) sent[[length(sent) + 1L]] <<- list(type, message)
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      set_arg(session, "title", "Typed just before Copy", drawing(), rc_copy_ping = 4)
      session$flushReact()
      expect_match(output[["rc-copy-text"]], "Typed just before Copy", fixed = TRUE)
      answers <- Filter(function(message) identical(message[[1L]], "rc_copy_ready"), sent)
      expect_length(answers, 1L)
      expect_equal(answers[[1L]][[2L]]$n, 4)
    })
  })

  it("answers each Copy ping with its own number once the flush is out", {
    shiny::testServer(server_app, {
      sent <- list()
      session$sendCustomMessage <- function(type, message) sent[[length(sent) + 1L]] <<- list(type, message)
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_copy_ping = 1)
      session$flushReact()
      session$setInputs(rc_copy_ping = 2)
      session$flushReact()
      answers <- Filter(function(message) identical(message[[1L]], "rc_copy_ready"), sent)
      expect_length(answers, 2L)
      expect_equal(vapply(answers, function(message) message[[2L]]$n, numeric(1)), c(1, 2))
    })
  })
  it("opens an argument from its + chip", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      before <- drawing()
      session$setInputs(rc_add = "1:legend")
      expect_equal(sel(), "1:legend")
      expect_gt(drawing(), before)
      expect_match(as.character(output$inspector$html), sprintf('id="arg_%d_legend"', drawing()), fixed = TRUE)
      session$setInputs(rc_add = "1:title")
      expect_equal(sel(), "1:legend")
      session$setInputs(rc_add = "9:nothing")
      session$setInputs(rc_add = 3)
      expect_equal(sel(), "1:legend")
    })
  })

  it("edits an argument of a call other than stage_map()", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "overnight")
      session$setInputs(rc_key = "4:intro")
      set_arg(session, "intro", "Before the first step", drawing())
      expect_equal(parts_rv()$args$intro, "Before the first step")
      expect_match(output[["rc-copy-text"]], "Before the first step", fixed = TRUE)
    })
  })

  it("takes a call out and puts it back, and starts the selection again each time", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "submission")
      session$setInputs(rc_key = "2:zones")
      expect_equal(open(), "zones")
      before <- drawing()
      session$setInputs(rc_drop = "add_zones")
      expect_false("zones" %in% names(parts_rv()$tables))
      expect_false("zones" %in% names(tables_rv()))
      expect_null(sel())
      expect_gt(drawing(), before)
      expect_equal(open(), "cards")
      expect_no_match(as.character(output$data$html), 'data-table="zones"', fixed = TRUE)
      expect_no_match(as.character(output$code$html), 'data-drop="add_zones"', fixed = TRUE)
      expect_match(as.character(output$code$html), 'data-addcall="add_zones"', fixed = TRUE)
      expect_false(inherits(try(output$map, silent = TRUE), "try-error"))
      session$setInputs(rc_addcall = "add_zones")
      expect_true("zones" %in% names(tables_rv()))
      expect_match(as.character(output$data$html), 'class="rc-tab" data-table="zones"', fixed = TRUE)
      expect_equal(
        sub("\n+$", "", output[["rc-copy-text"]]),
        sub("\n+$", "", paste(app$recipes$recipe_copy_text(parts_rv()), collapse = "\n"))
      )
    })
  })

  it("keeps stage_map(), and ignores a call that is not in the chain or is already in it", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "submission")
      before <- parts_rv()
      session$setInputs(rc_drop = "stage_map")
      session$setInputs(rc_drop = "add_links")
      session$setInputs(rc_addcall = "add_zones")
      session$setInputs(rc_addcall = "add_nothing")
      session$setInputs(rc_drop = 7)
      expect_identical(parts_rv(), before)
    })
  })

  it("takes a call out with the Inspector's button, only once it is clicked, and only for the drawing it is in", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "submission")
      session$setInputs(rc_key = "2")
      old <- drawing()
      do.call(session$setInputs, stats::setNames(list(0), paste0("rc_dropbtn_", old)))
      expect_true("zones" %in% names(parts_rv()$tables))
      session$setInputs(rc_key = "1")
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_dropbtn_", old)))
      expect_true("zones" %in% names(parts_rv()$tables))
      session$setInputs(rc_key = "2")
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_dropbtn_", drawing())))
      expect_false("zones" %in% names(parts_rv()$tables))
    })
  })

  it("opens the table of a tab, and ignores a tab that names no table", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "submission")
      expect_match(
        as.character(output$data$html),
        'class="rc-tab" data-table="zones" aria-pressed="false"',
        fixed = TRUE
      )
      session$setInputs(rc_tab = "zones")
      expect_equal(open(), "zones")
      expect_match(
        as.character(output$data$html),
        'class="rc-tab" data-table="zones" aria-pressed="true"',
        fixed = TRUE
      )
      session$setInputs(rc_tab = "nothing")
      session$setInputs(rc_tab = 5)
      expect_equal(open(), "zones")
    })
  })
  it("opens the statuses table from its key and shows the kept argument's reason", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "qc")
      session$setInputs(rc_key = "1:statuses")
      expect_equal(open(), "statuses")
      expect_match(as.character(output$data$html), 'data-table="statuses"', fixed = TRUE)
      expect_match(as.character(output$inspector$html), "not edited here", fixed = TRUE)
    })
  })

  it("opens the kept list from its chip and writes the default of another chip", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      before <- parts_rv()
      session$setInputs(rc_add = "1:kept")
      expect_equal(sel(), "1:kept")
      expect_identical(parts_rv(), before)
      expect_match(as.character(output$inspector$html), "<code>motion</code>", fixed = TRUE)
      session$setInputs(rc_add = "1:layout")
      expect_equal(parts_rv()$args$layout, "grid")
      expect_equal(sel(), "1:layout")
      expect_match(paste(output[["rc-copy-text"]], collapse = "\n"), 'layout = "grid"', fixed = TRUE)
    })
  })
  it("applies an edit sent in the same flush as a drop, a call to add or a chip before it acts", {
    shiny::testServer(server_app, {
      # The action comes first in the message, so only the priority of the edit puts the edit first.
      act_and_edit <- function(action, value) {
        inputs <- c(action, stats::setNames(list(value), paste0("arg_", drawing(), "_title")))
        do.call(session$setInputs, inputs)
      }
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "submission")
      session$setInputs(rc_key = "1:title")
      act_and_edit(list(rc_drop = "add_zones"), "Before the drop")
      expect_equal(parts_rv()$args$title, "Before the drop")
      expect_false("zones" %in% names(parts_rv()$tables))
      session$setInputs(rc_key = "1:title")
      act_and_edit(list(rc_addcall = "add_zones"), "Before the add")
      expect_equal(parts_rv()$args$title, "Before the add")
      expect_true("zones" %in% names(parts_rv()$tables))
      session$setInputs(rc_key = "1:title")
      act_and_edit(list(rc_add = "1:legend"), "Before the chip")
      expect_equal(parts_rv()$args$title, "Before the chip")
      expect_equal(sel(), "1:legend")
    })
  })

  it("clears the lit cards when taking a call out or putting it back draws the tables again", {
    shiny::testServer(server_app, {
      sent <- list()
      session$sendCustomMessage <- function(type, message) sent[[length(sent) + 1L]] <<- message[[1L]]
      last_highlight <- function() {
        highlights <- Filter(function(message) identical(message$command, "highlight"), sent)
        as.character(highlights[[length(highlights)]]$data)
      }
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "submission")
      card <- all_recipes$submission$parts$tables$cards$id[[3L]]
      session$setInputs(rc_hover = paste0("cards:", card))
      expect_match(last_highlight(), card, fixed = TRUE)
      session$setInputs(rc_drop = "add_zones")
      expect_match(last_highlight(), "null", fixed = TRUE)
      session$setInputs(rc_hover = paste0("cards:", card))
      session$setInputs(rc_addcall = "add_zones")
      expect_match(last_highlight(), "null", fixed = TRUE)
    })
  })

  it("applies a flag, a count and a choice edit", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(rc_key = "1:legend")
      set_arg(session, "legend", FALSE, drawing())
      expect_false(parts_rv()$args$legend)
      expect_match(output[["rc-copy-text"]], "legend = FALSE", fixed = TRUE)
      session$setInputs(rc_key = "1:cell_columns")
      set_arg(session, "cell_columns", 3, drawing())
      expect_equal(parts_rv()$args$cell_columns, 3)
      set_arg(session, "cell_columns", 9, drawing())
      expect_equal(parts_rv()$args$cell_columns, 3)
      session$setInputs(rc_key = "1:layout")
      set_arg(session, "layout", "levels", drawing())
      expect_equal(parts_rv()$args$layout, "levels")
      expect_match(output[["rc-copy-text"]], 'layout = "levels"', fixed = TRUE)
    })
  })

  it("adds a table from its chip, opens it, takes it out with the Inspector button and brings it back", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      before <- parts_rv()
      expect_match(
        as.character(output$code$html),
        'data-add="1:stages" aria-label="Add stages to stage_map()">+ stages<',
        fixed = TRUE
      )
      session$setInputs(rc_add = "1:stages")
      expect_true("stages" %in% names(tables_rv()))
      expect_equal(open(), "stages")
      expect_equal(sel(), "1:stages")
      expect_match(
        as.character(output$data$html),
        'class="rc-tab" data-table="stages" aria-pressed="true"',
        fixed = TRUE
      )
      expect_match(as.character(output$inspector$html), "rc_droptable_", fixed = TRUE)
      expect_match(output[["rc-copy-text"]], "stages <- data.frame", fixed = TRUE)
      expect_no_match(as.character(output$code$html), 'data-add="1:stages"', fixed = TRUE)
      do.call(session$setInputs, stats::setNames(list(0), paste0("rc_droptable_", drawing())))
      expect_true("stages" %in% names(tables_rv()))
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_droptable_", drawing())))
      expect_false("stages" %in% names(tables_rv()))
      expect_null(sel())
      expect_equal(open(), "cards")
      session$setInputs(rc_add = "1:stages")
      session$setInputs(rc_add = "1:lanes")
      expect_true(all(c("stages", "lanes") %in% names(parts_rv()$tables)))
      session$setInputs(rc_key = "1:lanes")
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_droptable_", drawing())))
      session$setInputs(rc_key = "1:stages")
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_droptable_", drawing())))
      expect_identical(parts_rv()$tables, before$tables)
    })
  })

  it("ignores a table chip the call does not offer", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      before <- parts_rv()
      session$setInputs(rc_add = "1:kinds")
      session$setInputs(rc_add = "1:changes")
      session$setInputs(rc_add = "1:target")
      session$setInputs(rc_add = "1:variant")
      expect_identical(parts_rv(), before)
      expect_null(sel())
    })
  })

  it("tells a reader under the control when a count is not one the map can take, until a valid one comes", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(rc_key = "1:cell_columns")
      expect_null(count_note())
      for (bad in list(0, 7, 2.5, -1, NA_real_)) {
        set_arg(session, "cell_columns", bad, drawing())
        expect_match(count_note(), "Use a whole number from 1 to 6", fixed = TRUE)
        expect_match(as.character(output$count_note$html), "Use a whole number", fixed = TRUE)
        expect_null(parts_rv()$args$cell_columns)
      }
      set_arg(session, "cell_columns", 3, drawing())
      expect_null(count_note())
      expect_equal(parts_rv()$args$cell_columns, 3)
      set_arg(session, "cell_columns", 9, drawing())
      expect_match(count_note(), "keeps 3", fixed = TRUE)
      session$setInputs(rc_key = "1:title")
      expect_null(count_note())
    })
  })
})

describe("the recipe picker", {
  choices <- app$rc_recipe_choices()

  it("shows the recipes in groups, as optgroups of the picker", {
    expect_named(choices, c("Start here", "Real work", "Learn step by step", "Big maps"))
    expect_identical(unname(choices[["Start here"]]), "sample")
    expect_identical(unname(unlist(choices[["Learn step by step"]])), paste0("learn_", 1:11))
    html <- as.character(app$ui)
    expect_identical(lengths(gregexpr("<optgroup", html, fixed = TRUE)), 4L)
    expect_match(html, '<optgroup label="Learn step by step">', fixed = TRUE)
    expect_match(html, '<option value="sample" selected>', fixed = TRUE)
  })

  it("names each choice by the title of its recipe, and holds every recipe once", {
    expect_setequal(unlist(choices, use.names = FALSE), names(all_recipes))
    expect_identical(names(choices$`Start here`), all_recipes$sample$title)
    titles <- vapply(all_recipes, function(recipe) recipe$title, "")
    expect_setequal(unlist(lapply(choices, names)), unname(titles))
  })

  it("opens on the lab sample", {
    expect_identical(unlist(choices, use.names = FALSE)[[1L]], "sample")
    shiny::testServer(shiny::shinyAppDir(app_dir), {
      expect_identical(parts_rv()$args$title, all_recipes$sample$parts$args$title)
    })
  })
})
