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

  it("says on an indented line how far, for a wrapped line to hang under", {
    indented <- function(n) {
      line <- paste0(strrep(" ", n), "x")
      as.character(app$rc_code_html(list(
        lines = line,
        spans = list(list(list(text = line, class = "name", key = NA_character_)))
      )))
    }
    expect_match(indented(0L), '<span class="rc-line"><span', fixed = TRUE)
    expect_match(indented(2L), 'data-indent="2"', fixed = TRUE)
    expect_match(indented(3L), 'data-indent="4"', fixed = TRUE)
    expect_match(indented(12L), 'data-indent="8"', fixed = TRUE)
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

  it("draws a comma or closing bracket after a key inside its button", {
    html <- html()
    closing <- function(text) sprintf('<span class="tok-name">%s</span></button>', text)
    # The comma stays with the table and the space after it stays outside; the bracket stays with the title.
    expect_match(html, paste0("cards</span>", closing(","), '<span class="tok-name"> </span>'), fixed = TRUE)
    expect_match(
      html,
      paste0('title = "A"</span>', closing(")"), '<span class="tok-name"> |&gt;</span>'),
      fixed = TRUE
    )
    # The bracket that opens a call stays outside its name.
    expect_match(html, 'stage_map</span></button><span class="tok-name">(</span>', fixed = TRUE)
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
    expect_equal(resolve("1:title")$type, "arg")
    # The kind sets the layout, so the code never writes one to select.
    expect_equal(resolve("1:layout")$type, "other")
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
    expect_equal(c(arg$type, arg$fn, arg$name), c("arg", "add_moments", "intro"))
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
    expect_true(app$rc_value_from_input(row("orientation"), "portrait")$ok)
    expect_false(app$rc_value_from_input(row("orientation"), "diagonal")$ok)
    expect_false(app$rc_value_from_input(row("orientation"), "")$ok)
    expect_true(app$rc_value_from_input(row("focus_column"), "")$ok)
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
    expect_null(app$rc_edit(parts, "orientation", "landscape"))
    expect_null(app$rc_edit(parts, "cell_columns", 9))
    expect_null(app$rc_edit(parts, "player", "x"))
  })

  it("sets a value and removes it again when it is the default", {
    portrait <- app$rc_edit(parts, "orientation", "portrait")
    expect_equal(portrait$args$orientation, "portrait")
    expect_null(app$rc_edit(portrait, "orientation", "portrait"))
    expect_null(app$rc_edit(portrait, "orientation", "landscape")$args$orientation)
    landscape <- app$rc_edit(portrait, "orientation", "landscape")
    expect_false(any(grepl("orientation", app$recipes$recipe_code(landscape)$lines)))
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
})

describe("rc_control()", {
  args <- app$recipes$recipe_args(parts_of("submission"))
  row <- function(name) args[args$name == name, , drop = FALSE]
  html <- function(name, value, drawing = 7L) as.character(app$rc_control(row(name), value, drawing))

  it("puts the number of the drawing in the id of every control", {
    expect_match(html("title", "A"), 'id="arg_7_title"', fixed = TRUE)
    expect_match(html("orientation", "landscape"), 'id="arg_7_orientation"', fixed = TRUE)
    expect_match(html("legend", TRUE), 'id="arg_7_legend"', fixed = TRUE)
    expect_match(html("cell_columns", 2), 'id="arg_7_cell_columns"', fixed = TRUE)
    expect_match(html("title", "A", 12L), 'id="arg_12_title"', fixed = TRUE)
  })

  it("offers none for an argument that can be left out, and draws a text it has no value for as blank", {
    expect_match(html("focus_column", NULL), "(none)", fixed = TRUE)
    expect_match(html("title", NULL), 'value=""', fixed = TRUE)
  })

  it("gives no control for a table or a kept argument", {
    expect_null(app$rc_control(row("statuses"), NULL, 1L))
    expect_null(app$rc_control(row("width"), NULL, 1L))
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
    expect_match(ui("1:orientation"), "<select", fixed = TRUE)
    # The map's call is named by the function of the kind on show.
    expect_match(ui("1:title", "samples"), "An argument of relay_map().", fixed = TRUE)
    expect_match(ui("1", "desk"), "date_map()", fixed = TRUE)
  })

  it("lists the kept arguments with their reasons", {
    html <- ui("1:kept")
    expect_match(html, "kept as written", fixed = TRUE)
    kept <- c(
      "column_names",
      "statuses",
      "motion",
      "outside_click",
      "player",
      "panels",
      "width",
      "height",
      "element_id"
    )
    for (name in kept) {
      expect_match(html, sprintf("<code>%s</code>", name), fixed = TRUE)
    }
    expect_match(html, "so no width is written", fixed = TRUE)
    expect_no_match(html, "<input", fixed = TRUE)
  })

  it("draws the control of an argument of another call", {
    html <- ui("4:intro", "overnight", drawing = 4L)
    expect_match(html, 'id="arg_4_intro"', fixed = TRUE)
    expect_match(html, "An argument of add_moments().", fixed = TRUE)
  })

  it("gives the reason for a kept argument and no control", {
    html <- ui("1:width")
    expect_match(html, "so no width is written", fixed = TRUE)
    expect_no_match(html, "<input", fixed = TRUE)
  })

  it("offers no argument the kind on show does not draw", {
    # stage_map() takes no `into`, and the relay layout draws no routing and no portrait.
    expect_match(ui("1:into", "submission"), "Nothing to edit here", fixed = TRUE)
    expect_match(ui("1:routing", "samples"), "Nothing to edit here", fixed = TRUE)
    expect_match(ui("1:orientation", "samples"), "Nothing to edit here", fixed = TRUE)
    expect_match(ui("1:orientation", "submission"), 'value="portrait"', fixed = TRUE)
  })
})

describe("rc_add_chips()", {
  it("lists the arguments of each present call that are not written and have a control", {
    parts <- parts_of("submission")
    chips <- app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)
    expect_true(all(c("orientation", "legend") %in% chips[["1"]]))
    expect_false(any(c("layout", "into", "item_rows") %in% chips[["1"]]))
    expect_false(any(c("title", "width", "statuses") %in% chips[["1"]]))
    expect_true(all(names(chips) %in% c("1", "2")))
  })

  it("ends the list of a call that has kept arguments with the kept chip, and lists none of them as a + chip", {
    parts <- parts_of("submission")
    chips <- app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)
    expect_equal(utils::tail(chips[["1"]], 1L), "kept")
    expect_false(any(c("motion", "outside_click", "player", "panels", "statuses") %in% chips[["1"]]))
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

  it("leaves out variant while there are no variants, and on the map's call", {
    sample <- parts_of("sample")
    expect_false(any(c("into", "variant") %in% chips_of(sample)[["1"]]))
    with_variants <- app$recipes$recipe_add_call(sample, "add_variants")
    calls <- app$recipes$recipe_calls(with_variants)
    expect_false("variant" %in% chips_of(with_variants)[["1"]])
    expect_true("variant" %in% chips_of(with_variants)[[calls$key[calls$fn == "add_variants"]]])
  })

  it("gives NULL for a click on such a chip", {
    sample <- parts_of("sample")
    calls <- app$recipes$recipe_calls(sample)
    args_of <- app$rc_args_of(sample)
    expect_null(app$rc_add_arg(sample, calls, "1:into", args_of))
    expect_null(app$rc_add_arg(sample, calls, "1:variant", args_of))
    relay <- app$recipes$recipe_set_kind(sample, "relay")
    expect_null(app$rc_add_arg(relay, calls, "1:variant", app$rc_args_of(relay)))
  })
})

describe("the orientation of a recipe", {
  chips_of <- function(parts) app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)

  it("has a chip on a grid only", {
    sample <- parts_of("sample")
    expect_true("orientation" %in% chips_of(sample)[["1"]])
    relay <- app$recipes$recipe_set_kind(sample, "relay")
    expect_false("orientation" %in% chips_of(relay)[["1"]])
    calls <- app$recipes$recipe_calls(relay)
    expect_null(app$rc_add_arg(relay, calls, "1:orientation", app$rc_args_of(relay)))
  })

  it("takes portrait on a grid, drops it when the layout leaves the grid and refuses it there", {
    sample <- parts_of("sample")
    portrait <- app$rc_edit(sample, "orientation", "portrait")
    expect_identical(portrait$args$orientation, "portrait")
    relay <- app$recipes$recipe_set_kind(portrait, "relay")
    expect_false("orientation" %in% names(relay$args))
    expect_null(app$rc_edit(relay, "orientation", "portrait"))
    # Back on a stage map, portrait comes back.
    expect_identical(app$recipes$recipe_set_kind(relay, "stage")$args$orientation, "portrait")
  })
})

describe("the layout of a recipe", {
  it("is the kind's, not an argument set on its own, and dates needs a day for each stage", {
    sample <- parts_of("sample")
    expect_error(app$recipes$recipe_set_arg(sample, "layout", "dates"), "name")
    expect_match(app$recipes$recipe_kind_problem(sample, "dates"), "stages", fixed = TRUE)
    expect_null(app$recipes$recipe_kind_problem(parts_of("startup"), "dates"))
  })
})

describe("the table chips", {
  chips_of <- function(parts) app$rc_add_chips(app$recipes$recipe_calls(parts), app$rc_args_of(parts), parts)

  it("offer stages and lanes when the recipe leaves them out, kinds with links and changes with moments", {
    sample <- parts_of("sample")
    expect_equal(app$rc_table_chips(sample, app$recipes$recipe_calls(sample))[["1"]], c("stages", "lanes"))
    expect_true(all(c("stages", "lanes") %in% chips_of(sample)[["1"]]))
    links <- app$recipes$recipe_add_call(sample, "add_links")
    expect_equal(app$rc_table_chips(links, app$recipes$recipe_calls(links))[["2"]], "kinds")
    moments <- app$recipes$recipe_add_call(sample, "add_moments")
    expect_equal(app$rc_table_chips(moments, app$recipes$recipe_calls(moments))[["2"]], "changes")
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

  it("writes the default, so the code shows the argument", {
    added <- app$rc_add_arg(parts, calls, "1:orientation", args_of)
    expect_equal(added$key, "1:orientation")
    expect_equal(added$parts$args$orientation, "landscape")
    expect_match(
      app$recipes$recipe_code(added$parts)$lines,
      "orientation = \"landscape\"",
      fixed = TRUE,
      all = FALSE
    )
    written <- app$recipes$recipe_args(added$parts)
    expect_true(written$written[written$name == "orientation"])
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
      expect_match(as.character(output$about$html), all_recipes$validation$about, fixed = TRUE)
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
      session$sendCustomMessage <- function(type, message) {
        if (!startsWith(type, "rc_")) {
          sent[[length(sent) + 1L]] <<- message[[1L]]
        }
      }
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
      set_arg(session, "intro", "Before the first moment", drawing())
      expect_equal(parts_rv()$args$intro, "Before the first moment")
      expect_match(output[["rc-copy-text"]], "Before the first moment", fixed = TRUE)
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
      session$setInputs(rc_add = "1:orientation")
      expect_equal(parts_rv()$args$orientation, "landscape")
      expect_equal(sel(), "1:orientation")
      expect_match(paste(output[["rc-copy-text"]], collapse = "\n"), 'orientation = "landscape"', fixed = TRUE)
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
      session$sendCustomMessage <- function(type, message) {
        if (!startsWith(type, "rc_")) {
          sent[[length(sent) + 1L]] <<- message[[1L]]
        }
      }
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
      session$setInputs(rc_key = "1:orientation")
      set_arg(session, "orientation", "portrait", drawing())
      expect_equal(parts_rv()$args$orientation, "portrait")
      expect_match(output[["rc-copy-text"]], 'orientation = "portrait"', fixed = TRUE)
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
      session$setInputs(rc_add = "1:into")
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

  it("names each choice by the title of its recipe and the kinds it draws as, and holds every recipe once", {
    expect_setequal(unlist(choices, use.names = FALSE), names(all_recipes))
    expect_identical(names(choices$`Start here`), "A lab sample's journey \u2014 stage map, relay")
    labels <- stats::setNames(unlist(lapply(choices, names)), unlist(choices, use.names = FALSE))
    for (recipe in all_recipes) {
      expect_true(startsWith(labels[[recipe$id]], recipe$title), info = recipe$id)
    }
    # Typing a kind in the picker finds the recipes that draw as it.
    expect_match(labels[["samples"]], "relay", fixed = TRUE)
  })
})

# A recipe with links, three of its cards in a row, and the same recipe without its links.
linked <- parts_of("validation")
unlinked <- linked
unlinked$tables$links <- NULL
unlinked$tables$kinds <- NULL

describe("rc_proxy_call() and rc_event()", {
  it("write the call on the map's proxy, with its arguments as R text", {
    expect_identical(
      app$rc_proxy_call("sm_select", list(c("a", "b"))),
      "sm_proxy(\"map\") |> sm_select(c(\"a\", \"b\"))"
    )
    expect_identical(
      app$rc_proxy_call("sm_fold", list(stages = "w")),
      "sm_proxy(\"map\") |> sm_fold(stages = \"w\")"
    )
    expect_identical(app$rc_proxy_call("sm_focus"), "sm_proxy(\"map\") |> sm_focus()")
    expect_identical(app$rc_event("input$x", "1"), list(input = "input$x", value = "1", drive = NULL))
  })
})

describe("rc_pick_event()", {
  it("gives the pick as the app receives it and the call that picks the same", {
    entry <- app$rc_pick_event(list(kind = "card", ids = list("a"), by = "reader"))
    expect_identical(entry$input, "input$map_pick")
    expect_identical(entry$value, "kind = \"card\", ids = \"a\", by = \"reader\"")
    expect_match(entry$drive, "sm_select(\"a\")", fixed = TRUE)
  })

  it("picks a stage by the verb that takes one, lets go for neither, and says nothing for no pick", {
    expect_identical(
      app$rc_pick_event(list(kind = "stage", stage = "t", by = "reader"))$value,
      "kind = \"stage\", stage = \"t\", by = \"reader\""
    )
    expect_match(
      app$rc_pick_event(list(kind = "all", ids = list()))$drive,
      "sm_select(NULL)",
      fixed = TRUE
    )
    for (kind in c("card", "all")) {
      let_go <- app$rc_pick_event(list(kind = kind, ids = list()))
      expect_match(let_go$drive, "sm_select(NULL)", fixed = TRUE)
    }
    expect_match(
      app$rc_pick_event(list(kind = "stage", stage = "t"))$drive,
      'sm_select(stage = "t")',
      fixed = TRUE
    )
    expect_null(app$rc_pick_event("card"))
    expect_null(app$rc_pick_event(list(kind = 1)))
  })

  it("picks a link by its id, an item by the pick's own record and a bundle by its cards", {
    link <- app$rc_pick_event(list(kind = "link", links = list("2"), ids = list("a", "b")))
    expect_match(link$value, "links = \"2\"", fixed = TRUE)
    expect_match(link$drive, "sm_select(link = \"2\")", fixed = TRUE)
    item <- app$rc_pick_event(list(kind = "item", items = list("box"), ids = list("a")))
    expect_match(item$value, "items = \"box\"", fixed = TRUE)
    expect_match(item$drive, "sm_select(list(kind = \"item\", ids = \"a\", items = \"box\"))", fixed = TRUE)
    bundle <- app$rc_pick_event(list(kind = "bundle", links = list("1", "2"), ids = list("a", "b")))
    expect_match(bundle$drive, "sm_select(list(kind = \"bundle\", ids = c(\"a\", \"b\")))", fixed = TRUE)
  })

  it("lets go with sm_select(NULL) after a stage, link or item pick that was let go", {
    for (kind in c("stage", "link", "item", "bundle", "all")) {
      let_go <- app$rc_pick_event(list(kind = kind, ids = list(), cleared = TRUE))
      expect_match(let_go$drive, "sm_select(NULL)", fixed = TRUE)
    }
  })
})

describe("rc_followed_state() and rc_state_events()", {
  none <- list(kinds = list(), statuses = list(), values = list(), column = list())
  state <- function(focus = none, folded = list(stages = list(), lanes = list()), full = FALSE) {
    app$rc_followed_state(list(focus = focus, folded = folded, full_screen = full, highlight = list(ids = "a")))
  }

  it("follows the focus, the folds, full screen, the moment, the variant and the cards put away, and no lit card", {
    expect_named(state(), c("focus", "folded", "full_screen", "paused", "moment", "variant", "hidden", "disabled"))
    expect_identical(app$rc_state_events(state(), state()), list())
    expect_identical(app$rc_followed_state(NULL)$full_screen, FALSE)
  })

  it("writes the call that focuses the same, and the one that lets go", {
    kept <- state(focus = list(kinds = list(), statuses = list("done"), values = list(), column = list()))
    entry <- app$rc_state_events(state(), kept)[[1]]
    expect_identical(entry$input, "input$map_state$focus")
    expect_identical(entry$value, "statuses = \"done\"")
    expect_match(entry$drive, "sm_focus(statuses = \"done\")", fixed = TRUE)
    entry <- app$rc_state_events(kept, state())[[1]]
    expect_identical(entry$value, "nothing focused on")
    expect_match(entry$drive, "sm_focus()", fixed = TRUE)
  })

  it("writes fold and unfold for what changed, and full screen with no call", {
    one <- state(folded = list(stages = list("w"), lanes = list()))
    two <- state(folded = list(stages = list(), lanes = list("l")))
    entry <- app$rc_state_events(one, two)[[1]]
    expect_identical(entry$value, "lanes = \"l\"")
    expect_match(entry$drive, "sm_fold(lanes = \"l\")", fixed = TRUE)
    expect_match(entry$drive, "sm_unfold(stages = \"w\")", fixed = TRUE)
    expect_identical(app$rc_state_events(one, state())[[1]]$value, "nothing folded")
    full <- app$rc_state_events(state(), state(full = TRUE))[[1]]
    expect_identical(full$value, "TRUE")
    expect_null(full$drive)
  })

  it("writes the moment and variant verbs, and hide, show, disable and enable for the cards put away", {
    base <- state()
    put_away <- utils::modifyList(base, list(variant = "v2", hidden = "a", disabled = "b"))
    now <- utils::modifyList(put_away, list(moment = "m1"))
    # The moment on its own: what a moment hides is not listed beside it.
    why <- c(b = "Broken")
    entries <- c(app$rc_state_events(put_away, now), app$rc_state_events(base, put_away, reasons = why))
    expect_identical(
      vapply(entries, function(entry) entry$input, ""),
      paste0("input$map_state$", c("moment", "variant", "hidden", "disabled"))
    )
    drives <- vapply(entries, function(entry) entry$drive, "")
    expect_match(drives[[1L]], "sm_moment(\"m1\")", fixed = TRUE)
    expect_match(drives[[2L]], "sm_variant(\"v2\")", fixed = TRUE)
    expect_match(drives[[3L]], "sm_hide(\"a\")", fixed = TRUE)
    expect_match(drives[[4L]], "sm_disable(\"b\", reason = \"Broken\")", fixed = TRUE)
    # A card disabled for a reason the app does not know gets no call: sm_disable() needs one.
    expect_null(app$rc_state_events(base, utils::modifyList(base, list(disabled = "c")))[[1L]]$drive)
    back <- c(app$rc_state_events(now, put_away), app$rc_state_events(put_away, base, reasons = why))
    expect_identical(back[[1L]]$value, "none")
    expect_match(back[[1L]]$drive, "sm_moment(NULL)", fixed = TRUE)
    expect_match(back[[3L]]$drive, "sm_show(\"a\")", fixed = TRUE)
    expect_match(back[[4L]]$drive, "sm_enable(\"b\")", fixed = TRUE)
  })

  it("lists a moment alone when it hides or shows cards with it", {
    base <- state()
    moved <- utils::modifyList(base, list(moment = "m1", hidden = "a"))
    entries <- app$rc_state_events(base, moved)
    expect_identical(vapply(entries, function(entry) entry$input, ""), "input$map_state$moment")
  })

  it("says nothing of a state that only comes to what a map just drawn starts with", {
    for (id in c("validation", "submission", "manufacturing", "learn_10")) {
      parts <- parts_of(id)
      start <- app$rc_start_state(parts)
      held <- utils::modifyList(state(), list(hidden = "elsewhere", variant = "other"))
      expect_identical(app$rc_state_events(held, start, start), list(), info = id)
    }
    expect_identical(app$rc_start_state(parts_of("submission"))$folded$lanes, "reg")
    expect_identical(app$rc_start_state(parts_of("manufacturing"))$folded$stages, "req")
    expect_gt(length(app$rc_start_state(parts_of("learn_10"))$hidden), 0L)
    expect_gt(length(app$rc_start_state(parts_of("learn_10"))$disabled), 0L)
    # A grid's folds are not there on a relay
    relay <- app$recipes$recipe_set_kind(parts_of("manufacturing"), "relay")
    expect_identical(app$rc_start_state(relay)$folded$stages, character())
  })

  it("lists what the reader changes from that start, also a start fold opened", {
    start <- app$rc_start_state(parts_of("manufacturing"))
    opened <- utils::modifyList(start, list(folded = list(stages = character())))
    entries <- app$rc_state_events(start, opened, start)
    expect_identical(vapply(entries, function(entry) entry$input, ""), "input$map_state$folded")
    expect_match(entries[[1L]]$drive, "sm_unfold(stages = \"req\")", fixed = TRUE)
  })

  it("lists the dots paused, with no call", {
    entry <- app$rc_state_events(state(), utils::modifyList(state(), list(paused = TRUE)))[[1L]]
    expect_identical(entry$input, "input$map_state$paused")
    expect_null(entry$drive)
  })

  it("says why the data and the Disable verb disable a card", {
    parts <- parts_of("learn_10")
    why <- app$rc_reasons(parts, app$rc_verbs(parts))
    expect_true("Waiting for the system" %in% why)
    expect_true("Waits for a signature" %in% why)
  })

  it("clears the focus and the folds of a followed state, and keeps full screen", {
    held <- state(
      focus = list(kinds = list(), statuses = list("done"), values = list(), column = list()),
      folded = list(stages = list("w"), lanes = list()),
      full = TRUE
    )
    cleared <- app$rc_cleared_state(held)
    expect_identical(cleared, state(full = TRUE))
  })
})

describe("rc_map_tip()", {
  it("speaks of stage names only for the recipes whose map makes them buttons", {
    named <- vapply(names(all_recipes), function(id) app$rc_map_tip(parts_of(id)), "")
    expect_setequal(
      names(named)[named == "Click a card or a stage name."],
      # The border order opens as a relay, and the help desk by day, which has no stage buttons.
      c("overnight", "trial", "manufacturing", "validation", "learn_2", "learn_7", "scheduler")
    )
    expect_setequal(unname(named), c("Click a card or a stage name.", "Click a card."))
  })
})

describe("rc_events_html()", {
  it("lists the entries with their calls, escaped, and says what to do when there are none", {
    expect_match(as.character(app$rc_events_html(list())), "Click a card", fixed = TRUE)
    entry <- c(app$rc_event("input$map_pick", "<b>", "sm_proxy()"), list(time = "10:00:00"))
    html <- as.character(app$rc_events_html(list(entry, utils::modifyList(entry, list(drive = NULL)))))
    expect_match(html, "&lt;b&gt;", fixed = TRUE)
    expect_equal(lengths(regmatches(html, gregexpr("Drives the map back", html, fixed = TRUE))), 1L)
    expect_match(html, "No proxy call does this.", fixed = TRUE)
  })
})

describe("rc_check_sections()", {
  it("says what was checked, lists the cards with no link, then each stage's cards with no link to the next", {
    sections <- app$rc_check_sections(linked)
    map <- app$recipes$recipe_build(linked)
    calls <- vapply(sections, function(section) section$call %||% "", "")
    section <- function(call) sections[[match(call, calls)]]
    expect_match(sections[[1]]$note, "sm_check()", fixed = TRUE)
    expect_identical(sections[[2]]$call, "summary(map)")
    expect_match(sections[[2]]$note, "cards 11", fixed = TRUE)
    expect_identical(section("sm_unlinked(map)")$cards$id, sm_unlinked(map)$id)
    spec <- section('sm_unlinked(map, stages = "spec", linked_to = "build")')
    expect_identical(spec$cards$id, sm_unlinked(map, stages = "spec", linked_to = "build")$id)
    expect_identical(spec$title, "Specify: cards with no link to Build")
    expect_identical(sum(grepl("linked_to", calls, fixed = TRUE)), nrow(sm_tables(map)$stages) - 1L)
    # The gaps sm_check() finds, one section for each kind found
    gaps <- suppressMessages(sm_check(map))
    for (check in unique(gaps$check)) {
      found <- section(sprintf("sm_check(map, checks = \"%s\")", check))
      expect_identical(found$cards$id, as.character(gaps$id[gaps$check == check]))
      expect_identical(found$title, app$rc_gap_titles[[check]])
    }
    # The cards one variant adds to the other, and the shortest path from the first card to the last
    compared <- section('sm_compare(map, "low", "high")')
    expect_identical(
      compared$cards$id,
      sm_compare(map, "low", "high")$cards$id[sm_compare(map, "low", "high")$cards$change == "added"]
    )
    path <- sections[[which(startsWith(calls, "sm_path("))]]
    expect_identical(path$cards$id, sm_path(map, "req_in", "release")$id)
  })

  it("says what was checked also when nothing is found", {
    full <- linked
    full$tables$cards <- data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s", "t"), lane = "l")
    full$tables$stages <- data.frame(id = c("s", "t"), label = c("S", "T"))
    full$tables$lanes <- data.frame(id = "l", label = "L")
    full$tables[c("links", "kinds", "zones", "moments", "changes", "variants")] <- NULL
    full$tables$links <- data.frame(from = "a", to = "b")
    full$args <- list()
    sections <- app$rc_check_sections(full)
    calls <- vapply(sections, function(section) section$call %||% "", "")
    expect_identical(nrow(sections[[match("sm_unlinked(map)", calls)]]$cards), 0L)
    expect_identical(sections[[match("sm_check(map)", calls)]]$title, "sm_check() finds no gap")
    html <- as.character(app$rc_checks_html(list(sections = sections, stamp = 1)))
    expect_match(html, "No gap of any kind.", fixed = TRUE)
    expect_equal(lengths(regmatches(html, gregexpr("None.", html, fixed = TRUE))), 2L)
    # One stage has no next one, so only the cards with no link are looked for.
    full$tables$cards$stage <- "s"
    full$tables$stages <- full$tables$stages[1, ]
    sections <- app$rc_check_sections(full)
    calls <- vapply(sections, function(section) section$call %||% "", "")
    expect_match(sections[[1]]$note, "the map has one stage", fixed = TRUE)
    expect_false(any(grepl("linked_to", calls, fixed = TRUE)))
  })

  it("checks the arrows of the after column when add_links() is taken out", {
    after <- app$recipes$recipe_drop_call(app$recipes$recipes_all()$after$parts, "add_links")
    expect_null(after$tables$links)
    sections <- app$rc_check_sections(after)
    calls <- vapply(sections, function(section) section$call %||% "", "")
    expect_identical(calls[[2L]], "summary(map)")
    expect_match(sections[[2L]]$note, "links 5", fixed = TRUE)
    expect_true(all(c("sm_unlinked(map)", 'sm_path(map, "book", "collect")') %in% calls))
    expect_identical(sum(grepl("linked_to", calls, fixed = TRUE)), 4L)
  })

  it("says in one line that a map with no links has nothing to check, and why a map cannot be checked", {
    sections <- app$rc_check_sections(unlinked)
    expect_length(sections, 1L)
    expect_identical(sections[[1]]$note, "The map has no links, so there is nothing to check.")
    expect_null(sections[[1]]$cards)
    broken <- linked
    broken$tables$links$from[[1L]] <- "nowhere"
    expect_identical(app$rc_check_sections(broken)[[1]]$title, "The map cannot be checked")
  })
})

describe("rc_trace_result()", {
  it("lists the cards a trace reaches, without the start, and lights them all", {
    result <- app$rc_trace_result(linked, "code_fn", "downstream")
    traced <- sm_trace(app$recipes$recipe_build(linked), "code_fn", direction = "downstream")
    expect_identical(result$ids, traced$id)
    expect_identical(result$sections[[1]]$cards$id, setdiff(traced$id, "code_fn"))
    expect_match(result$sections[[1]]$title, "Downstream of", fixed = TRUE)
    expect_match(result$sections[[1]]$call, "direction = \"downstream\"", fixed = TRUE)
  })

  it("says when no card is linked that way, or the card cannot be traced", {
    none <- app$rc_trace_result(unlinked, "code_fn", "upstream")
    expect_identical(none$sections[[1]]$note, "No card is linked that way.")
    gone <- app$rc_trace_result(linked, "nobody", "upstream")
    expect_identical(gone$ids, character())
    expect_identical(gone$sections[[1]]$title, "The card cannot be traced")
  })
})

describe("rc_section(), rc_result_cards() and rc_checks_html()", {
  cards <- data.frame(id = c("a", "b"), label = c("<A>", "B"))

  it("show each section's title, call, count and cards as buttons, stamped with the request", {
    sections <- list(app$rc_section("Found", "f(x)", app$rc_result_cards(cards, "a")))
    html <- as.character(app$rc_checks_html(list(sections = sections, stamp = 3)))
    expect_match(html, 'data-answered="3"', fixed = TRUE)
    expect_match(html, 'data-light="a"', fixed = TRUE)
    expect_match(html, "&lt;A&gt;", fixed = TRUE)
    expect_match(as.character(app$rc_checks_html(NULL)), "Press Check", fixed = TRUE)
  })

  it("say None for an empty list, and count what they do not list", {
    empty <- app$rc_section("Found", cards = app$rc_result_cards(cards, character()))
    expect_match(as.character(app$rc_checks_html(list(sections = list(empty), stamp = 1))), "None.", fixed = TRUE)
    many <- data.frame(id = as.character(seq_len(103)), label = "x")
    long <- app$rc_section("Found", cards = many)
    expect_match(as.character(app$rc_checks_html(list(sections = list(long), stamp = 1))), "3 more", fixed = TRUE)
  })
})

describe("a card in the Inspector", {
  resolve <- function(key) {
    app$rc_resolve_key(key, linked, app$recipes$recipe_calls(linked), app$rc_args_of(linked))
  }

  it("opens for a card of the recipe, and for nothing else", {
    expect_identical(resolve("card:code_fn"), list(type = "card", id = "code_fn"))
    expect_identical(resolve("card:nobody"), list(type = "none"))
    expect_identical(resolve("card:"), list(type = "none"))
  })

  it("shows what the card holds and the two trace buttons of this drawing", {
    html <- as.character(app$rc_inspector_ui(resolve("card:code_fn"), linked, app$rc_args_of(linked), 4))
    expect_match(html, "Write the function", fixed = TRUE)
    expect_match(html, "<dt>Stage</dt>", fixed = TRUE)
    expect_match(html, "<dd>Build</dd>", fixed = TRUE)
    expect_match(html, 'id="rc_up_4"', fixed = TRUE)
    expect_match(html, 'id="rc_down_4"', fixed = TRUE)
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = NA, subtitle = "Ann")
    bare <- list(tables = list(cards = cards), args = list())
    html <- as.character(app$rc_card_ui("a", bare, 1))
    expect_match(html, "<dd>Ann</dd>", fixed = TRUE)
    expect_false(grepl("<dt>Lane</dt>", html, fixed = TRUE))
  })
})

describe("the server's results and events", {
  server_app <- shiny::shinyAppDir(app_dir)
  # The server takes the first value of the recipe picker as the one it already shows.
  start <- function(session) {
    session$setInputs(recipe = ids[[1L]])
    session$setInputs(recipe = "validation")
  }
  ids <- names(all_recipes)

  it("keeps a result lit, restores it when a pointer leaves the data, and lets go on Clear highlight", {
    shiny::testServer(server_app, {
      start(session)
      session$setInputs(rc_check = 1)
      expect_identical(checked()$stamp, 1)
      session$setInputs(rc_light = "req_in")
      expect_identical(lit(), "req_in")
      session$setInputs(rc_hover = "cards:code_fn")
      session$setInputs(rc_hover = NULL)
      expect_identical(lit(), "req_in")
      session$setInputs(rc_light = "nobody")
      expect_identical(lit(), "req_in")
      session$setInputs(rc_clear = 1)
      expect_identical(lit(), character())
    })
  })

  it("marks the results old when the map changes, and answers a check sent with the change for the new map", {
    shiny::testServer(server_app, {
      start(session)
      session$setInputs(rc_check = 1)
      session$setInputs(rc_drop = "add_links")
      expect_identical(checked()$sections[[1]]$title, "The map changed")
      session$setInputs(rc_addcall = "add_links")
      session$setInputs(rc_drop = "add_links", rc_check = 2)
      expect_identical(checked()$stamp, 2)
      expect_identical(checked()$sections[[1]]$title, "Nothing to check")
    })
  })

  it("opens a picked card in the Inspector, traces it, and closes it when the reader lets go", {
    shiny::testServer(server_app, {
      start(session)
      session$setInputs(map_pick = list(kind = "card", id = "code_fn", ids = "code_fn", by = "reader"))
      expect_identical(sel(), "card:code_fn")
      number <- drawing()
      do.call(session$setInputs, stats::setNames(list(0), paste0("rc_down_", number)))
      expect_null(checked())
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_down_", number)))
      expect_match(checked()$sections[[1]]$title, "Downstream of", fixed = TRUE)
      expect_true("code_fn" %in% lit())
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_up_", number)))
      expect_match(checked()$sections[[1]]$title, "Upstream of", fixed = TRUE)
      # Letting go of the card (a second click, Escape) is a pick of a card with no id.
      session$setInputs(map_pick = list(kind = "card", ids = list(), by = "reader"))
      expect_null(sel())
      session$setInputs(map_pick = list(kind = "card", id = "code_fn", ids = "code_fn", by = "reader"))
      session$setInputs(map_pick = list(kind = "all", ids = list(), by = "reader"))
      expect_null(sel())
    })
  })

  it("takes what the page last sent as seen when another recipe is chosen, with nothing focused on or folded", {
    shiny::testServer(server_app, {
      start(session)
      state <- function(statuses) {
        none <- list()
        list(
          focus = list(kinds = none, statuses = statuses, values = none, column = none),
          folded = list(stages = none, lanes = none),
          full_screen = FALSE
        )
      }
      session$setInputs(map_state = state(list("done")))
      session$setInputs(recipe = "sample")
      expect_identical(seen_state()$focus$statuses, character())
      session$setInputs(map_state = state(list("active")))
      expect_length(events(), 1L)
    })
  })

  it("logs picks and changes of the state, newest first and no more than it keeps, and starts again with a recipe", {
    shiny::testServer(server_app, {
      start(session)
      state <- function(full) list(focus = list(), folded = list(), full_screen = full)
      session$setInputs(map_state = state(FALSE))
      expect_length(events(), 0L)
      session$setInputs(map_state = state(TRUE))
      expect_identical(events()[[1]]$input, "input$map_state$full_screen")
      session$setInputs(map_pick = list(kind = "card", ids = "code_fn", by = "reader"))
      expect_identical(events()[[1]]$input, "input$map_pick")
      session$setInputs(map_pick = "nonsense")
      # What a map drawn again says it keeps or let go of is nothing the reader did: no entry.
      session$setInputs(map_pick = list(kind = "card", ids = "test_fn", by = "data"))
      session$setInputs(map_pick = list(kind = "card", ids = list(), by = "data"))
      expect_length(events(), 2L)
      for (i in seq_len(60)) {
        session$setInputs(map_state = state(i %% 2 == 0))
      }
      expect_length(events(), 50L)
      expect_match(output$events$html, "input$map_state$full_screen", fixed = TRUE)
      session$setInputs(recipe = "sample")
      expect_length(events(), 0L)
      expect_null(checked())
    })
  })
})

describe("a chip's call in another chain, and the question before a reset", {
  it("finds a chip by its call in another chain", {
    from <- data.frame(fn = c("stage_map", "add_zones"), key = c("1", "2"))
    to <- data.frame(fn = c("stage_map", "add_links", "add_zones"), key = c("1", "2", "3"))
    expect_identical(app$rc_token_in("2:note", from, to), "3:note")
    expect_null(app$rc_token_in("2:note", to, from[1L, ]))
    expect_null(app$rc_token_in("x", from, to))
  })

  it("asks only when asked to, with buttons the server hears", {
    html <- as.character(app$rc_confirm_ui(TRUE))
    expect_match(html, "Your changes to this recipe will be lost.", fixed = TRUE)
    expect_match(html, 'id="rc_yes" type="button" class="rc-btn action-button"', fixed = TRUE)
    expect_match(html, "Keep my changes", fixed = TRUE)
    expect_null(app$rc_confirm_ui(FALSE))
  })
})

describe("the server's edits of a recipe, and its reset", {
  server_app <- shiny::shinyAppDir(app_dir)
  ids <- names(all_recipes)
  start <- function(session) {
    session$setInputs(recipe = ids[[2L]])
    session$setInputs(recipe = ids[[1L]])
  }

  it("keeps every edit of the code while another recipe is shown", {
    shiny::testServer(server_app, {
      start(session)
      away_and_back <- function(id) {
        session$setInputs(recipe = ids[[2L]])
        session$setInputs(recipe = id)
      }
      session$setInputs(recipe = "validation")
      session$setInputs(rc_add = "1:legend")
      edited <- parts_rv()
      away_and_back("validation")
      expect_identical(parts_rv(), edited)
      expect_identical(tables_rv(), edited$tables)
      expect_match(output$about$html, all_recipes$validation$about, fixed = TRUE)
      # A call taken out, put back, and an optional table taken out.
      session$setInputs(rc_drop = "add_zones")
      dropped <- parts_rv()
      away_and_back("validation")
      expect_identical(parts_rv(), dropped)
      session$setInputs(rc_addcall = "add_zones")
      back <- parts_rv()
      expect_false(identical(back, dropped))
      away_and_back("validation")
      expect_identical(parts_rv(), back)
      session$setInputs(rc_key = "1:lanes")
      do.call(session$setInputs, stats::setNames(list(1), paste0("rc_droptable_", drawing())))
      without <- parts_rv()
      expect_null(without$tables$lanes)
      away_and_back("validation")
      expect_identical(parts_rv(), without)
      expect_identical(tables_rv(), without$tables)
    })
  })

  it("asks before Reset drops an edit, and not when there is none", {
    shiny::testServer(server_app, {
      start(session)
      own <- all_recipes[[ids[[1L]]]]$parts
      session$setInputs(rc_reset = 1)
      expect_false(asked())
      session$setInputs(rc_add = "1:legend")
      edited <- parts_rv()
      session$setInputs(rc_reset = 2)
      expect_true(asked())
      expect_identical(parts_rv(), edited)
      expect_match(output$rc_confirm$html, "will be lost", fixed = TRUE)
      session$setInputs(rc_no = 1)
      expect_false(asked())
      expect_identical(parts_rv(), edited)
      # A yes with no question changes nothing.
      session$setInputs(rc_yes = 1)
      expect_identical(parts_rv(), edited)
      session$setInputs(rc_reset = 3)
      session$setInputs(rc_yes = 2)
      expect_false(asked())
      expect_identical(parts_rv(), own)
      expect_identical(tables_rv(), own$tables)
      # What was reset does not come back from the recipes left.
      session$setInputs(recipe = ids[[2L]])
      session$setInputs(recipe = ids[[1L]])
      expect_identical(parts_rv(), own)
    })
  })

  it("tells the page while any recipe is edited", {
    shiny::testServer(server_app, {
      sent <- list()
      session$sendCustomMessage <- function(type, message) sent[[length(sent) + 1L]] <<- list(type, message)
      unsaved <- function() {
        found <- Filter(function(one) identical(one[[1L]], "rc_unsaved"), sent)
        found[[length(found)]][[2L]]
      }
      start(session)
      expect_false(unsaved())
      session$setInputs(rc_add = "1:legend")
      expect_true(unsaved())
      session$setInputs(recipe = ids[[2L]])
      expect_true(unsaved())
      session$setInputs(recipe = ids[[1L]])
      session$setInputs(rc_reset = 1)
      session$setInputs(rc_yes = 1)
      expect_false(unsaved())
    })
  })
})

# The copied module script `parts` give, run as pasted in an environment of its own: its app object and what it made.
run_module <- function(parts) {
  env <- new.env(parent = globalenv())
  path <- withr::local_tempfile(fileext = ".R")
  writeLines(app$recipes$recipe_module_text(parts), path, useBytes = TRUE)
  made <- source(path, local = env, encoding = "UTF-8")$value
  list(app = made, env = env)
}

# The arguments the copied module's server takes, each table as a reactive, from what the script declared.
module_args <- function(env) {
  given <- setdiff(names(formals(env$my_map_module_server)), "id")
  stats::setNames(
    lapply(given, function(name) shiny::reactiveVal(get(sub("_data$", "", name), envir = env))),
    given
  )
}

describe("recipe_module_text()", {
  it("gives a script for every recipe that parses and builds a Shiny app", {
    for (recipe in all_recipes) {
      text <- app$recipes$recipe_module_text(recipe$parts)
      expect_no_error(parse(text = text, encoding = "UTF-8"))
      expect_s3_class(run_module(recipe$parts)$app, "shiny.appobj")
      expect_identical(grep("^library", text, value = TRUE), c("library(shiny)", "library(stagemap)"))
    }
  })

  it("gives a module that draws the app's own map from reactives, follows them and returns the pick", {
    parts <- all_recipes$validation$parts
    made <- run_module(parts)
    args <- module_args(made$env)
    own <- NULL
    shiny::testServer(shiny::shinyAppDir(app_dir), {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "validation")
      own <<- jsonlite::fromJSON(output$map, simplifyVector = FALSE)$x$data
    })
    shiny::testServer(made$env$my_map_module_server, args = args, {
      drawn <- function() jsonlite::fromJSON(output$map, simplifyVector = FALSE)$x$data
      # The namespace is the module's own.
      expect_identical(session$ns("map"), paste0(session$ns(""), "map"))
      expect_identical(drawn(), own)
      # New data through the reactive draws the map again.
      cards <- args$cards_data()
      cards$label[[1L]] <- "Changed through the reactive"
      args$cards_data(cards)
      session$flushReact()
      expect_match(output$map, "Changed through the reactive", fixed = TRUE)
      expect_null(session$returned())
      session$setInputs(map_pick = list(kind = "card", id = "req_in"))
      expect_identical(session$returned()$id, "req_in")
    })
  })

  it("keeps the reader's edits: arguments, calls added and taken out, and awkward text", {
    parts <- all_recipes$validation$parts
    parts <- app$recipes$recipe_set_arg(parts, "title", "A \"quoted\" title\nwith a break and \\ a slash")
    parts <- app$recipes$recipe_drop_call(parts, "add_zones")
    parts <- app$recipes$recipe_set_arg(parts, "full_screen", TRUE)
    text <- app$recipes$recipe_module_text(parts)
    expect_false(any(grepl("add_zones", text, fixed = TRUE)))
    expect_false(any(grepl("zones_data", text, fixed = TRUE)))
    expect_true(any(grepl("full_screen = TRUE", text, fixed = TRUE)))
    made <- run_module(parts)
    shiny::testServer(made$env$my_map_module_server, args = module_args(made$env), {
      expect_match(output$map, "A \\\"quoted\\\" title\\nwith a break", fixed = TRUE)
    })
    back <- app$recipes$recipe_add_call(parts, "add_zones")
    expect_true(any(grepl("add_zones(zones)", app$recipes$recipe_module_text(back), fixed = TRUE)))
  })

  it("writes a long signature one argument to a line", {
    expect_identical(app$recipes$recipe_wrap("f(", c("a", "b"), ")"), "f(a, b)")
    long <- app$recipes$recipe_wrap("f(", rep(strrep("x", 30L), 3L), ")", 2L)
    expect_identical(long[c(1L, 5L)], c("  f(", "  )"))
  })
})

describe("the bar's copy buttons", {
  it("name the hidden element each copies from", {
    html <- as.character(app$rc_copy_button("rc-copy", "Copy code", "rc-copy-text"))
    expect_match(html, 'data-copy="rc-copy-text">Copy code</button>', fixed = TRUE)
    expect_match(as.character(app$rc_copy_source("rc-module-text")), 'class="rc-copytext', fixed = TRUE)
  })

  it("holds the module script in the server, with every edit", {
    shiny::testServer(shiny::shinyAppDir(app_dir), {
      session$setInputs(recipe = "validation")
      session$setInputs(rc_drop = "add_zones")
      expect_identical(output[["rc-module-text"]], paste(app$recipes$recipe_module_text(parts_rv()), collapse = "\n"))
      expect_false(grepl("add_zones", output[["rc-module-text"]], fixed = TRUE))
    })
  })
})

describe("the start variant of a recipe", {
  it("is edited on add_variants() and starts the built map on that variant", {
    parts <- parts_of("validation")
    edited <- app$rc_edit(parts, "variant", "low", "add_variants")
    expect_identical(edited$args$variant, "low")
    built <- app$recipes$recipe_build(edited)
    expect_identical(sm_widget_data(built)$options$variant, "low")
    code <- app$recipes$recipe_copy_text(edited)
    expect_true(any(grepl('sm_variant("low")', code, fixed = TRUE)))
  })
})

describe("the kinds of map in the server", {
  server_app <- shiny::shinyAppDir(app_dir)

  it("redraws the recipe as a kind it lists, and says why it does not draw one it does not", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      expect_match(as.character(output$kinds$html), 'data-kind="relay"', fixed = TRUE)
      session$setInputs(rc_kind = "relay")
      expect_identical(kind_rv(), "relay")
      expect_match(output[["rc-copy-text"]], "relay_map(", fixed = TRUE)
      expect_match(as.character(output$kinds$html), 'data-kind="relay" aria-pressed="true"', fixed = TRUE)
      session$setInputs(rc_kind = "dates")
      expect_identical(kind_rv(), "relay")
      expect_match(as.character(output$kind_note$html), "Dates is not offered for this recipe.", fixed = TRUE)
      # A kind from another recipe's edits is kept with that recipe.
      session$setInputs(recipe = "qc")
      expect_identical(kind_rv(), "stage")
      session$setInputs(recipe = "sample")
      expect_identical(kind_rv(), "relay")
      session$setInputs(rc_kind = "pie")
      expect_identical(kind_rv(), "relay")
    })
  })

  it("draws a second kind beside the map while Compare is on, the one the reader chose", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "startup")
      expect_false(compare())
      session$setInputs(rc_compare = "toggle")
      expect_true(compare())
      expect_identical(beside(), "stage")
      expect_match(as.character(output$kinds$html), 'data-beside="relay"', fixed = TRUE)
      session$setInputs(rc_beside = "relay")
      expect_identical(beside(), "relay")
      drawn <- jsonlite::fromJSON(output$map2, simplifyVector = FALSE)
      expect_identical(drawn$x$data$options$layout, "relay")
      session$setInputs(rc_beside = "pie")
      expect_identical(beside(), "relay")
      session$setInputs(rc_compare = "toggle")
      expect_false(compare())
    })
  })

  it("writes the look's theme into the code", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(rc_look = "violet")
      expect_match(output[["rc-copy-text"]], 'map_theme(accent = "#6d28d9")', fixed = TRUE)
      expect_match(as.character(output$theme_panel$html), 'data-look="violet" aria-pressed="true"', fixed = TRUE)
      session$setInputs(rc_look = "neon")
      expect_match(output[["rc-copy-text"]], "#6d28d9", fixed = TRUE)
      session$setInputs(rc_look = "plain")
      expect_no_match(output[["rc-copy-text"]], "map_theme", fixed = TRUE)
    })
  })

  it("sends a verb to the map and shows the call it sent", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      expect_match(as.character(output$verbs$html), 'data-verb="hide"', fixed = TRUE)
      session$setInputs(rc_verb = "hide")
      expect_identical(ran(), 'sm_proxy("map") |> sm_hide("report")')
      expect_match(as.character(output$verbs$html), "Sent:", fixed = TRUE)
      session$setInputs(rc_verb = "nothing")
      expect_identical(ran(), 'sm_proxy("map") |> sm_hide("report")')
      # An edit of the recipe clears the call shown, which no longer matches the map.
      session$setInputs(rc_look = "violet")
      expect_null(ran())
    })
  })

  it("marks in the Data view what the kind does with each column, and what it set aside", {
    shiny::testServer(server_app, {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "samples")
      html <- as.character(output$data$html)
      expect_match(html, "Set aside, as relay_map() does not take them: lanes, cards$lane.", fixed = TRUE)
      expect_match(html, 'class="rc-mark rc-mark-needed"', fixed = TRUE)
    })
  })
})

describe("rc_kinds_html(), rc_looks_html() and rc_verbs()", {
  kinds <- app$recipes$recipe_kinds

  it("presses the kind on show, dims the kinds the recipe does not list with their reason, and offers Compare", {
    html <- as.character(app$rc_kinds_html(kinds, "stage", "stage", c(dates = "Needs a day."), FALSE, NULL))
    expect_match(html, 'data-kind="stage" aria-pressed="true"', fixed = TRUE)
    expect_match(html, 'data-kind="dates" aria-pressed="false" aria-disabled="true" title="Needs a day."', fixed = TRUE)
    expect_match(html, "This recipe is not written for it.", fixed = TRUE)
    expect_no_match(html, "data-compare", fixed = TRUE)
    expect_no_match(html, "data-beside", fixed = TRUE)
    on <- as.character(app$rc_kinds_html(kinds, c("stage", "relay"), "stage", character(), TRUE, "relay"))
    expect_match(on, 'data-beside="relay" aria-pressed="true"', fixed = TRUE)
    # Compare sits in the map's head, apart from the kinds, and only for a recipe of two kinds or more.
    expect_match(
      as.character(app$rc_compare_html(c("stage", "relay"), FALSE)),
      'data-compare="toggle" aria-pressed="false"',
      fixed = TRUE
    )
    expect_match(as.character(app$rc_compare_html(c("stage", "relay"), TRUE)), 'aria-pressed="true"', fixed = TRUE)
    expect_null(app$rc_compare_html("stage", FALSE))
  })

  it("presses the look on show, and none for a theme of the recipe's own", {
    looks <- app$recipes$recipe_looks
    expect_match(as.character(app$rc_looks_html(looks, "plain")), 'data-look="plain" aria-pressed="true"', fixed = TRUE)
    expect_no_match(as.character(app$rc_looks_html(looks, NA_character_)), 'aria-pressed="true"', fixed = TRUE)
  })

  it("offers the verbs the recipe has something for", {
    ids <- function(id) vapply(app$rc_verbs(parts_of(id)), function(verb) verb$id, "")
    expect_true(all(c("highlight", "select", "hide", "show", "disable", "enable", "focus", "fold") %in% ids("sample")))
    expect_false(any(c("moment", "variant") %in% ids("sample")))
    expect_true(all(c("moment", "variant") %in% ids("validation")))
    # The other variant than the one the map starts on
    variant <- Filter(function(verb) verb$id == "variant", app$rc_verbs(parts_of("validation")))[[1L]]
    expect_identical(variant$args[[1L]], "low")
    expect_false("fold" %in% ids("desk"))
    expect_false("focus" %in% ids("learn_1"))
    html <- as.character(app$rc_verbs_html(
      app$rc_verbs(parts_of("sample")),
      "sm_proxy(\"map\") |> sm_hide(\"report\")"
    ))
    expect_match(
      html,
      'sm_proxy("map") |&gt; sm_disable("draw", reason = "Waits for a signature")',
      fixed = TRUE
    )
  })

  it("marks the head of each column with what the map does with it", {
    table <- data.frame(id = "a", own = "x")
    html <- as.character(app$rc_table_html(
      table,
      "cards",
      app$recipes$recipe_id_columns(),
      c(id = "needed", own = "own")
    ))
    expect_match(html, 'id <small class="rc-mark rc-mark-needed">needed</small>', fixed = TRUE)
    expect_match(html, '<small class="rc-mark rc-mark-own">yours</small>', fixed = TRUE)
    expect_no_match(
      as.character(app$rc_table_html(table, "cards", app$recipes$recipe_id_columns())),
      "rc-mark",
      fixed = TRUE
    )
  })

  it("finds a path, and the cards one variant adds to another", {
    map <- app$recipes$recipe_build(parts_of("validation"))
    tables <- sm_tables(map)
    compared <- app$rc_compare_sections(map, tables)
    expect_length(compared, 3L)
    expect_match(compared[[3L]]$call, "sm_check(map, variant = ", fixed = TRUE)
    opens <- parts_of("validation")$args$variant
    other <- app$rc_compare_sections(map, tables, opens)[[3L]]
    expect_no_match(other$call, paste0('"', opens, '"'), fixed = TRUE)
    expect_length(
      app$rc_compare_sections(
        app$recipes$recipe_build(parts_of("sample")),
        sm_tables(app$recipes$recipe_build(parts_of("sample")))
      ),
      0L
    )
    one <- stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"))
    expect_length(app$rc_path_sections(one, sm_tables(one)), 0L)
    apart <- stage_map(data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l"))
    expect_length(app$rc_path_sections(apart, sm_tables(apart)), 0L)
  })
})

describe("the relay kind in the app", {
  it("offers no + chip for a table the kind does not take, and offers stays once items are in", {
    chips <- function(parts) app$rc_table_chips(parts, app$recipes$recipe_calls(parts))
    expect_false("lanes" %in% unlist(chips(parts_of("samples"))))
    with_items <- app$recipes$recipe_add_call(parts_of("lineage"), "add_items")
    expect_true("stays" %in% unlist(chips(with_items)))
  })

  it("offers (none) for an argument of stage_map() whose default is NULL, and for no other name", {
    expect_false(app$rc_nullable("into"))
    expect_false(app$rc_nullable("legend"))
    expect_true(app$rc_nullable("focus_column"))
  })
})

describe("the + theme chip", {
  it("is offered while the recipe has no theme, and writes map_theme()", {
    parts <- parts_of("sample")
    calls <- app$recipes$recipe_calls(parts)
    expect_true("theme" %in% app$rc_add_chips(calls, app$rc_args_of(parts), parts)[["1"]])
    added <- app$rc_add_arg(parts, calls, "1:theme", app$rc_args_of(parts))
    expect_identical(added$key, "1:theme")
    expect_identical(added$parts$args$theme, map_theme())
    expect_true(any(grepl("theme = map_theme()", app$recipes$recipe_copy_text(added$parts), fixed = TRUE)))
    again <- app$recipes$recipe_calls(added$parts)
    expect_false("theme" %in% app$rc_add_chips(again, app$rc_args_of(added$parts), added$parts)[["1"]])
  })
})

describe("the Theme panel", {
  it("draws every part of the theme: looks, colours, fonts, radius, mode and the roles in folded groups", {
    theme <- map_theme(accent = "#6d28d9", heading_font = "Georgia, serif", radius = 6, roles = list(good = "#116611"))
    html <- as.character(app$rc_theme_panel_html(theme, 4L, app$recipes$recipe_looks, NA_character_))
    expect_match(html, 'data-drawing="4"', fixed = TRUE)
    expect_match(html, 'data-look="violet"', fixed = TRUE)
    expect_match(html, 'class="rc-th-hex" data-part="accent" value="#6d28d9"', fixed = TRUE)
    expect_match(html, 'class="rc-th-hex" data-part="bg" value=""', fixed = TRUE)
    expect_match(html, '<option value="Georgia, serif" selected>Serif</option>', fixed = TRUE)
    expect_match(html, 'data-part="radius"', fixed = TRUE)
    expect_match(html, 'data-part="roles.card_fill"', fixed = TRUE)
    # The group that holds a set role is open, with its count; the others are folded.
    expect_match(html, '<details class="rc-th-group" open>\\s*<summary>\\s*Statuses', perl = TRUE)
    # The tones are named by their word, and the roles no map uses are not offered.
    expect_no_match(html, '<details class="rc-th-group" open>\\s*<summary>\\s*Tones', perl = TRUE)
    expect_match(html, '>orange (cat_2)</label>', fixed = TRUE)
    expect_match(html, 'data-part="roles.cat_8"', fixed = TRUE)
    expect_no_match(html, 'roles.cat_7|roles.seq_|roles.div_', perl = TRUE)
    # A part the theme leaves to the page has no x to take it out.
    expect_match(html, 'data-part="bg" aria-label="Take out bg" disabled', fixed = TRUE)
    # A font of the recipe's own is offered too.
    own <- as.character(app$rc_theme_panel_html(map_theme(font = "Inter"), 1L, app$recipes$recipe_looks, NA_character_))
    expect_match(own, '<option value="Inter" selected>Inter</option>', fixed = TRUE)
  })

  it("sets one part a change names, drops a change from an older panel, and says why a colour is refused", {
    shiny::testServer(shiny::shinyAppDir(app_dir), {
      session$setInputs(recipe = "sample")
      session$setInputs(recipe = "qc")
      d <- theme_drawing()
      session$setInputs(rc_theme = list(drawing = d, part = "accent", value = "firebrick"))
      expect_match(output[["rc-copy-text"]], 'map_theme(accent = "#b22222")', fixed = TRUE)
      session$setInputs(rc_theme = list(drawing = d, part = "roles.card_fill", value = "#fafafa"))
      expect_match(output[["rc-copy-text"]], 'roles = list(card_fill = "#fafafa")', fixed = TRUE)
      session$setInputs(rc_theme = list(drawing = d, part = "radius", value = "8"))
      expect_match(output[["rc-copy-text"]], "radius = 8", fixed = TRUE)
      # A colour map_theme() cannot take changes nothing, in its own words.
      session$setInputs(rc_theme = list(drawing = d, part = "bg", value = "nocolour"))
      expect_match(as.character(output$theme_note$html), "Not changed.", fixed = TRUE)
      expect_no_match(output[["rc-copy-text"]], "nocolour", fixed = TRUE)
      # A role that stands out too little says so.
      session$setInputs(rc_theme = list(drawing = d, part = "roles.good", value = "#f0f0f0"))
      expect_match(as.character(output$theme_note$html), "good", fixed = TRUE)
      # A change from a panel drawn before a look is dropped.
      session$setInputs(rc_look = "violet")
      session$setInputs(rc_theme = list(drawing = d, part = "accent", value = "#000000"))
      expect_match(output[["rc-copy-text"]], 'map_theme(accent = "#6d28d9")', fixed = TRUE)
      # Taking a part out
      session$setInputs(rc_theme = list(drawing = theme_drawing(), part = "accent", value = ""))
      expect_match(output[["rc-copy-text"]], "theme = map_theme()", fixed = TRUE)
    })
  })

  it("opens from the + theme chip and from the theme key, drawn again for the new theme", {
    shiny::testServer(shiny::shinyAppDir(app_dir), {
      session$setInputs(recipe = "sample")
      before <- theme_drawing()
      session$setInputs(rc_add = "1:theme")
      expect_gt(theme_drawing(), before)
      expect_identical(sel(), "1:theme")
      expect_match(as.character(output$inspector$html), "data-open-theme", fixed = TRUE)
    })
  })
})

describe("recipe_theme_set() and recipe_theme_contrast()", {
  it("sets a part, takes one out, and refuses what map_theme() refuses", {
    recipes <- app$recipes
    theme <- recipes$recipe_theme_set(NULL, "accent", "firebrick")
    expect_identical(theme, map_theme(accent = "#b22222"))
    theme <- recipes$recipe_theme_set(theme, "roles.cat_2", "#123456")
    expect_identical(theme$roles, list(cat_2 = "#123456"))
    expect_identical(recipes$recipe_theme_set(theme, "roles.cat_2", "")$roles, NULL)
    expect_identical(recipes$recipe_theme_set(theme, "mode", "page")$mode, NULL)
    expect_identical(recipes$recipe_theme_set(theme, "mode", "dark")$mode, "dark")
    expect_identical(recipes$recipe_theme_set(theme, "radius", "12")$radius, 12)
    expect_null(recipes$recipe_theme_set(theme, "accent", NULL)$accent)
    expect_error(recipes$recipe_theme_set(theme, "bg", "nocolour"), "colour")
  })

  it("names the roles that stand out too little from the page", {
    recipes <- app$recipes
    weak <- recipes$recipe_theme_contrast(map_theme(
      roles = list(good = "#eeeeee", ink = "#111111", good_soft = "#fafafa")
    ))
    expect_identical(weak$role, "good")
    expect_identical(weak$floor, 3)
    expect_identical(nrow(recipes$recipe_theme_contrast(NULL)), 0L)
    tone <- recipes$recipe_theme_contrast(map_theme(roles = list(cat_2 = "#fff4ee", cat_7 = "#ffffff")))
    expect_identical(tone$role, "cat_2")
    dark <- recipes$recipe_theme_contrast(map_theme(mode = "dark", roles = list(ink = "#111111")))
    expect_identical(dark$role, "ink")
    expect_equal(recipes$recipe_contrast("#000000", "#ffffff"), 21)
  })
})

describe("what the app shows of the package", {
  verb_calls <- function(id) {
    verbs <- app$rc_verbs(parts_of(id))
    vapply(verbs, function(verb) app$rc_proxy_call(verb$fn, verb$args), "")
  }

  it("offers the verbs that pick a stage, a link, a kind, a value and a lane where the recipe has them", {
    calls <- paste(verb_calls("manufacturing"), collapse = "\n")
    # The first stage is folded at the start, so the verbs act on what follows it.
    expect_match(calls, 'sm_select(stage = "design")', fixed = TRUE)
    expect_match(calls, 'sm_select(link = "4")', fixed = TRUE)
    expect_match(calls, 'sm_highlight(c("d_case", "v_drop"), links = "4")', fixed = TRUE)
    expect_match(calls, 'sm_focus(kinds = "tested")', fixed = TRUE)
    expect_match(calls, 'sm_focus(values = "Engineering")', fixed = TRUE)
    expect_match(calls, 'sm_fold(lanes = "mech")', fixed = TRUE)
    plain <- paste(verb_calls("sample"), collapse = "\n")
    # No links, kinds or focus column, and no stage the map can pick.
    expect_no_match(plain, "link|kinds|values|stage = ")
  })

  it("reads the map back and follows one kind of link in the checks", {
    sections <- app$rc_check_sections(parts_of("manufacturing"))
    calls <- vapply(sections, function(section) section$call %||% "", "")
    expect_true(all(c("sm_tables(map)", "sm_code(map)", 'sm_unlinked(map, kinds = "flows")') %in% calls))
    expect_match(sections[[match("sm_tables(map)", calls)]]$note, "cards: 19 rows", fixed = TRUE)
    expect_match(paste(sections[[match("sm_code(map)", calls)]]$code, collapse = "\n"), "stage_map(", fixed = TRUE)
    expect_match(as.character(app$rc_checks_html(list(sections = sections, stamp = 1))), "rc-result-code")
  })

  it("adds the cards one link away, either way, to a trace", {
    result <- app$rc_trace_result(linked, "code_fn", "upstream")
    expect_length(result$sections, 2L)
    expect_match(result$sections[[2L]]$call, 'direction = "both", max_distance = 1', fixed = TRUE)
  })

  it("shows the selected and hovered cards as the map reports them now", {
    html <- as.character(app$rc_reports_html("a", character()))
    expect_match(html, "input$map_selected", fixed = TRUE)
    expect_match(html, "input$map_hovered", fixed = TRUE)
    expect_match(html, "&quot;a&quot;|\"a\"")
  })

  it("names beside a column's mark what the map reads it as", {
    parts <- parts_of("columns")
    html <- as.character(app$rc_table_html(
      parts$tables$cards,
      "cards",
      app$recipes$recipe_id_columns(),
      app$recipes$recipe_column_marks(parts, "cards"),
      app$recipes$recipe_read_names(parts, "cards")
    ))
    expect_match(html, "needed, as label", fixed = TRUE)
    expect_match(html, 'data-id="stages:plan"', fixed = TRUE)
  })
})
