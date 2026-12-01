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
  parts <- parts_of("shed")
  args <- app$recipes$recipe_args(parts)
  type <- function(key) app$rc_resolve_key(key, parts, args)$type

  it("tells an argument, a table, a call and an argument of another call apart", {
    expect_equal(type("1:layout"), "arg")
    expect_equal(type("1:cards"), "table")
    expect_equal(type("2:zones"), "table")
    expect_equal(type("2"), "call")
    expect_equal(type("2:intro"), "call_arg")
    expect_equal(type("1:nothing"), "other")
  })

  it("answers none for a key that is missing or not text", {
    expect_equal(type(NULL), "none")
    expect_equal(type(NA_character_), "none")
    expect_equal(type(""), "none")
  })
})

describe("rc_value_from_input()", {
  args <- app$recipes$recipe_args(parts_of("shed"))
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
  parts <- parts_of("bread")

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
  tables <- parts_of("shed")$tables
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

describe("rc_call_names()", {
  it("names each call by its number from the keys of the code", {
    names <- app$rc_call_names(app$recipes$recipe_code(parts_of("shed")))
    expect_equal(unname(names[c("1", "2")]), c("stage_map", "add_zones"))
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
  args <- app$recipes$recipe_args(parts_of("shed"))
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
  ui <- function(key, id = "shed", edit = list(), drawing = 3L) {
    parts <- parts_of(id)
    for (name in names(edit)) {
      parts <- app$recipes$recipe_set_arg(parts, name, edit[[name]])
    }
    args <- app$recipes$recipe_args(parts)
    code <- app$recipes$recipe_code(parts)
    view <- app$rc_resolve_key(key, parts, args)
    as.character(app$rc_inspector_ui(view, parts, args, app$rc_call_names(code), drawing))
  }

  it("asks for a click when nothing is selected", {
    expect_match(ui(NULL), "Click an argument", fixed = TRUE)
  })

  it("says what a call does and whether its arguments can be edited", {
    expect_match(ui("1"), "stage_map()", fixed = TRUE)
    expect_match(ui("1"), "Click one of its arguments", fixed = TRUE)
    expect_match(ui("2"), "add_zones()", fixed = TRUE)
    expect_match(ui("2"), "not editable here", fixed = TRUE)
  })

  it("shows a table's row count, an argument of another call and a key that names nothing", {
    expect_match(ui("1:cards"), "6 rows", fixed = TRUE)
    expect_match(ui("2:zones"), "1 row.", fixed = TRUE)
    expect_match(ui("2:intro"), "another call", fixed = TRUE)
    expect_match(ui("1:nothing"), "Nothing to edit here", fixed = TRUE)
  })

  it("draws the control of an argument with the drawing number, its help and what it does to the map", {
    html <- ui("1:title", drawing = 9L)
    expect_match(html, 'id="arg_9_title"', fixed = TRUE)
    expect_match(html, "On the map: Writes or removes the heading", fixed = TRUE)
    expect_match(ui("1:legend"), 'type="checkbox"', fixed = TRUE)
    expect_match(ui("1:cell_columns"), 'type="number"', fixed = TRUE)
    expect_match(ui("1:layout"), "<select", fixed = TRUE)
  })

  it("gives the reason for a kept argument and no control", {
    html <- ui("1:width")
    expect_match(html, "so no width is written", fixed = TRUE)
    expect_no_match(html, "<input", fixed = TRUE)
  })

  it("says an argument is used only by the levels layout whenever the layout is not levels, naming the layout", {
    grid <- ui("1:target", "shed")
    expect_match(grid, "the layout is grid", fixed = TRUE)
    dates <- ui("1:target", "library")
    expect_match(dates, "the layout is dates", fixed = TRUE)
    expect_match(ui("1:variant", "bike", list(layout = "dates")), "the layout is dates", fixed = TRUE)
    expect_no_match(ui("1:target", "dinner"), "Only the levels layout uses this", fixed = TRUE)
    expect_no_match(ui("1:title", "shed"), "Only the levels layout uses this", fixed = TRUE)
  })

  it("fails with a clear message for a drawing that is not a positive count", {
    parts <- parts_of("shed")
    args <- app$recipes$recipe_args(parts)
    expect_error(app$rc_inspector_ui(list(type = "none"), parts, args, character(), 0L), "drawing")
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
      session$setInputs(recipe = "bread")
      session$setInputs(rc_key = "1:title")
      bread_drawing <- drawing()
      session$setInputs(recipe = "dinner")
      session$setInputs(rc_key = "1:title")
      expect_gt(drawing(), bread_drawing)
      set_arg(session, "title", "Late bread title", bread_drawing)
      expect_identical(parts_rv()$args$title, all_recipes$dinner$parts$args$title)
      set_arg(session, "title", "Dinner title", drawing())
      expect_equal(parts_rv()$args$title, "Dinner title")
    })
  })

  it("draws the about text only when a recipe is chosen", {
    shiny::testServer(server_app, {
      expect_error(output$about, class = "shiny.silent.error")
      session$setInputs(recipe = "dinner")
      expect_match(as.character(output$about$html), all_recipes$dinner$title, fixed = TRUE)
      session$setInputs(recipe = NULL)
      expect_error(output$about, class = "shiny.silent.error")
    })
  })

  it("shows the table the selected key opens and keeps it for a key with no table", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(recipe = "shed")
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
      session$setInputs(recipe = "shed")
      session$setInputs(rc_hover = "cards:frame")
      session$setInputs(rc_hover = NULL)
      highlights <- Filter(function(message) identical(message$command, "highlight"), sent)
      data <- vapply(highlights, function(message) as.character(message$data), "")
      expect_true(any(grepl("frame", data, fixed = TRUE)))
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
})
