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

describe("the server", {
  server_app <- shiny::shinyAppDir(app_dir)
  ids <- names(all_recipes)

  it("takes what a control just drew as no edit", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      before <- parts_rv()
      session$setInputs(arg_title = before$args$title)
      expect_identical(parts_rv(), before)
      session$setInputs(arg_title = "A new title")
      expect_equal(parts_rv()$args$title, "A new title")
      expect_match(output[["rc-copy-text"]], "A new title", fixed = TRUE)
    })
  })

  it("drops an answer from a control that is no longer the selected one", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(arg_title = "Nothing selected")
      expect_false(identical(parts_rv()$args$title, "Nothing selected"))
      session$setInputs(rc_key = "1:legend")
      session$setInputs(arg_title = "Moved on")
      expect_false(identical(parts_rv()$args$title, "Moved on"))
    })
  })

  it("applies an answer that arrives with the click that moves the selection", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      session$setInputs(arg_title = "Typed", rc_key = "1:legend")
      expect_equal(parts_rv()$args$title, "Typed")
      expect_equal(sel(), "1:legend")
    })
  })

  it("clears the selection and the edits when the recipe changes, and drops a late answer", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_key = "1:title")
      session$setInputs(arg_title = "Edited")
      session$setInputs(recipe = ids[[2L]])
      expect_null(sel())
      expect_identical(parts_rv(), all_recipes[[ids[[2L]]]]$parts)
      session$setInputs(arg_title = "Late")
      expect_identical(parts_rv(), all_recipes[[ids[[2L]]]]$parts)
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
      expect_length(sent, 2L)
      expect_identical(sent[[1L]][[1L]], "rc_copy_ready")
      expect_equal(vapply(sent, function(message) message[[2L]]$n, numeric(1)), c(1, 2))
    })
  })
})
