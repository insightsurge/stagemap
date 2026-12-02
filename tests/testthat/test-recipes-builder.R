# The recipe builder's plain functions (inst/examples/recipes/builder.R): reading rows, editing the tables, what is
# wrong in a reader's words, and the code the edited parts give.

skip_if_not_installed("withr")

recipes <- new.env(parent = asNamespace("stagemap"))
for (file in c("recipes.R", "builder.R")) {
  sys.source(system.file("examples", "recipes", file, package = "stagemap"), envir = recipes)
}
empty <- recipes$builder_empty()
rows_of <- function(text) recipes$builder_read(text)
add <- function(parts, name, text, replace = FALSE) recipes$builder_add(parts, name, rows_of(text), replace)
# Two cards, ready for links.
two <- add(empty, "cards", "id,label,stage,lane\ndraft,Draft,write,docs\nreview,Review,check,docs")
problems <- function(parts) vapply(recipes$builder_problems(parts), function(x) x$problem, "")
fixes <- function(parts) vapply(recipes$builder_problems(parts), function(x) x$fix, "")

describe("builder_read()", {
  it("reads rows separated by tabs or commas, every cell as text, an empty one as NA", {
    rows <- rows_of("id\tlabel\tsub\n007\tDraft, once\t\nNA\t7\tx")
    expect_identical(rows$id, c("007", "NA"))
    expect_identical(rows$label, c("Draft, once", "7"))
    expect_identical(rows$sub, c(NA, "x"))
    rows <- rows_of("\ufeffid,label\r\na, B\r\n\r\n\"c,d\",\"two\nlines \"\"quoted\"\"\"\r\n")
    expect_identical(rows$id, c("a", "c,d"))
    expect_identical(rows$label, c("B", "two\nlines \"quoted\""))
  })

  it("says in plain words what it cannot read, with a fix", {
    cases <- list(
      "no rows" = "id,label",
      "no rows" = "  \n ",
      "no tab or comma" = "id\ndraft",
      "not closed" = "id,label\n\"a,b",
      "Row 2 has 1 cell, and the first line names 2" = "id,label\na,b\nc",
      "has no name" = "id,\na,b",
      "names the column \"id\" twice" = "id,id\na,b"
    )
    for (i in seq_along(cases)) {
      found <- rows_of(cases[[i]])
      expect_true(recipes$builder_failed(found), info = names(cases)[[i]])
      expect_match(found$problem, names(cases)[[i]], fixed = TRUE)
      expect_true(nzchar(found$fix))
    }
  })

  it("refuses text that is not UTF-8, too long or of too many rows", {
    latin <- "id,label\na,caf\xe9"
    expect_match(rows_of(latin)$problem, "not UTF-8", fixed = TRUE)
    long <- paste0("id,label\n", strrep("a", recipes$builder_max_bytes))
    expect_match(rows_of(long)$problem, "1 MB", fixed = TRUE)
    many <- paste(c("id,label", sprintf("a%d,b", seq_len(recipes$builder_max_rows + 1L))), collapse = "\n")
    expect_match(rows_of(many)$problem, "a table holds 1000", fixed = TRUE)
    expect_error(recipes$builder_read(1), "text")
    expect_error(recipes$builder_read(NA_character_), "text")
  })
})

describe("builder_read_file()", {
  write <- function(bytes, env = parent.frame()) {
    path <- withr::local_tempfile(.local_envir = env, fileext = ".csv")
    writeBin(bytes, path)
    path
  }

  it("reads a UTF-8 file", {
    path <- write(charToRaw(enc2utf8("id,label\na,Caf\u00e9\n")))
    rows <- recipes$builder_read_file(path, file.size(path))
    expect_identical(rows$label, "Caf\u00e9")
  })

  it("says why a file cannot be read", {
    expect_match(recipes$builder_read_file(write(as.raw(c(1, 0, 2))), 3)$problem, "cannot be read", fixed = TRUE)
    expect_match(recipes$builder_read_file(write(as.raw(c(0x69, 0xe9))), 2)$problem, "cannot be read", fixed = TRUE)
    expect_match(recipes$builder_read_file(tempfile(), 1)$problem, "cannot be read", fixed = TRUE)
    expect_match(recipes$builder_read_file(tempfile(), 2e6)$problem, "larger than 1 MB", fixed = TRUE)
    expect_error(recipes$builder_read_file(1, 1), "path")
    expect_error(recipes$builder_read_file("a", -1), "size")
  })
})

describe("builder_type()", {
  it("makes TRUE and FALSE and numbers of the columns the engine reads so, and nothing else", {
    typed <- recipes$builder_type(rows_of("id,width,folded,extra\n007,180,yes,12\n7,,FALSE,x"), "stages")
    expect_identical(typed$id, c("007", "7"))
    expect_identical(typed$width, c(180, NA))
    expect_identical(typed$folded, c(TRUE, FALSE))
    expect_identical(typed$extra, c("12", "x"))
  })

  it("names the row and column of a cell that is neither", {
    expect_match(
      recipes$builder_type(rows_of("id,folded\na,maybe"), "stages")$problem,
      "folded, which is not TRUE or FALSE"
    )
    expect_match(recipes$builder_type(rows_of("id,width\na,wide"), "stages")$problem, "width, which is not a number")
    expect_error(recipes$builder_type("a", "stages"), "rows")
    expect_error(recipes$builder_type(data.frame(), "other"), "name")
  })
})

describe("builder_bind()", {
  it("keeps the kind of a column the new cells fit, and makes text of both when they do not", {
    old <- data.frame(id = "a", n = 1, day = as.Date("2026-03-02"), flag = TRUE, f = factor("x"))
    fits <- recipes$builder_bind(old, data.frame(id = "b", n = "2", day = "2026-03-03", f = "y"))
    expect_identical(fits$n, c(1, 2))
    expect_identical(fits$day, as.Date(c("2026-03-02", "2026-03-03")))
    expect_identical(fits$flag, c(TRUE, NA))
    expect_identical(as.character(fits$f), c("x", "y"))
    not <- recipes$builder_bind(old, data.frame(id = "b", n = "two", day = "soon"))
    expect_identical(not$n, c("1", "two"))
    expect_identical(not$day, c("2026-03-02", "soon"))
    expect_identical(rownames(not), c("1", "2"))
    expect_identical(recipes$builder_bind(data.frame(id = "a", n = NA), data.frame(id = "b", n = "x"))$n, c(NA, "x"))
    lists <- structure(list(id = "a", about = I(list("x"))), class = "data.frame", row.names = 1L)
    expect_length(recipes$builder_bind(lists, data.frame(id = "b"))$about, 2L)
    expect_error(recipes$builder_bind("a", old), "old")
    expect_error(recipes$builder_bind(old, "b"), "new")
  })
})

describe("builder_add(), builder_remove() and builder_set()", {
  it("start from empty tables and add rows to any table the chain takes, which brings its call", {
    expect_identical(recipes$builder_problems(empty), list())
    parts <- two |>
      add("links", "from,to,kind\ndraft,review,hand") |>
      add("kinds", "id,label\nhand,Handed over") |>
      add("zones", "id,label\nsign,Sign-off") |>
      add("steps", "id,label\none,Start") |>
      add("changes", "step,card,status\none,draft,done") |>
      add("variants", "id,label\nfull,Full") |>
      add("stages", "id,label\nwrite,Write\ncheck,Check") |>
      add("lanes", "id,label\ndocs,Docs") |>
      add("statuses", "id,label\nblocked,Blocked")
    expect_identical(recipes$builder_problems(parts), list())
    calls <- recipes$recipe_calls(parts)
    expect_true(all(calls$present))
    expect_s3_class(recipes$recipe_build(parts), "stagemap_widget")
  })

  it("add after the rows there are, or replace the table", {
    more <- add(two, "cards", "id,label,stage,lane\nship,Ship,out,docs")
    expect_identical(more$tables$cards$id, c("draft", "review", "ship"))
    swapped <- add(more, "cards", "id,label,stage,lane\nonly,Only,s,l", replace = TRUE)
    expect_identical(swapped$tables$cards$id, "only")
  })

  it("keep the empty table's columns for a first row that lacks one, so it is told apart", {
    parts <- add(empty, "cards", "id,label\na,A")
    expect_identical(names(parts$tables$cards), c("id", "label", "stage", "lane"))
    expect_match(problems(parts)[[1]], "Row 1 of cards has no stage", fixed = TRUE)
  })

  it("remove a row by its number, and the call goes with its last row", {
    linked <- add(two, "links", "from,to\ndraft,review")
    gone <- recipes$builder_remove(linked, "links", 1)
    expect_false(recipes$recipe_calls(gone)$present[[2]])
    expect_identical(recipes$builder_remove(two, "cards", 2)$tables$cards$id, "draft")
    expect_match(recipes$builder_remove(two, "cards", 9)$problem, "no such row", fixed = TRUE)
    expect_match(recipes$builder_remove(two, "links", 1)$problem, "no such row", fixed = TRUE)
    expect_match(recipes$builder_remove(two, "cards", NA)$problem, "no such row", fixed = TRUE)
  })

  it("say which table has to come first, and refuse too many rows", {
    expect_match(add(two, "kinds", "id,label\na,A")$problem, "needs links first", fixed = TRUE)
    expect_match(add(two, "changes", "step,card\na,draft")$problem, "needs steps first", fixed = TRUE)
    expect_identical(recipes$builder_set(two, "links", data.frame()), two)
    full <- two
    full$tables$cards <- two$tables$cards[rep(1L, recipes$builder_max_rows), ]
    expect_match(add(full, "cards", "id,label\nz,Z")$problem, "a table holds 1000", fixed = TRUE)
    expect_match(add(two, "stages", "id,label,folded\nwrite,W,perhaps")$problem, "TRUE or FALSE", fixed = TRUE)
  })

  it("check their arguments", {
    expect_error(recipes$builder_add("parts", "cards", data.frame(id = 1)), "parts")
    expect_error(recipes$builder_add(two, "other", data.frame(id = 1)), "name")
    expect_error(recipes$builder_add(two, "cards", data.frame()), "rows")
    expect_error(recipes$builder_add(two, "cards", data.frame(id = 1), replace = 1), "replace")
    expect_error(recipes$builder_remove("parts", "cards", 1), "parts")
    expect_error(recipes$builder_remove(two, "other", 1), "name")
    expect_error(recipes$builder_set("parts", "cards", data.frame()), "parts")
    expect_error(recipes$builder_set(two, "other", data.frame()), "name")
    expect_error(recipes$builder_set(two, "cards", "x"), "table")
    expect_error(recipes$builder_call_of("other"), "name")
    expect_error(recipes$builder_one("other"), "name")
    expect_error(recipes$builder_fields("other"), "name")
    expect_error(recipes$builder_columns("other"), "name")
    expect_error(recipes$builder_columns("cards", "x"), "table")
  })
})

describe("builder_row(), builder_row_names() and builder_columns()", {
  it("make one row of the boxes filled in, and name the rows to choose from", {
    row <- recipes$builder_row(list(id = "a", label = "A b", sub = "  ", status = NULL))
    expect_identical(row, data.frame(id = "a", label = "A b"))
    expect_match(recipes$builder_row(list(id = ""))$problem, "empty", fixed = TRUE)
    expect_identical(recipes$builder_row_names(data.frame(id = c("a", NA))), c("1: a", "2: (empty)"))
    expect_identical(recipes$builder_row_names(data.frame(from = "a")), "1: a")
    expect_identical(recipes$builder_row_names(NULL), character())
    expect_identical(recipes$builder_columns("cards")[1:4], c("id", "label", "stage", "lane"))
    expect_true("extra" %in% recipes$builder_columns("cards", data.frame(extra = 1)))
    expect_error(recipes$builder_row("a"), "values")
    expect_error(recipes$builder_row_names("a"), "table")
  })
})

describe("builder_problems()", {
  it("finds nothing exactly when the map builds", {
    for (id in names(recipes$recipes_all())) {
      expect_identical(recipes$builder_problems(recipes$recipes_all()[[id]]$parts), list(), info = id)
    }
    expect_error(recipes$builder_problems("parts"), "parts")
  })

  it("names a blank id, an id given twice and a missing column, with a fix", {
    blank <- add(two, "cards", "id,label,stage,lane\n,Nameless,write,docs")
    expect_match(problems(blank), "Row 3 of cards has no id", fixed = TRUE)
    twice <- add(two, "cards", "id,label,stage,lane\ndraft,Again,write,docs")
    expect_match(problems(twice), "Rows 1 and 3 of cards have the same id, \"draft\"", fixed = TRUE)
    expect_match(fixes(twice), "its own id", fixed = TRUE)
    short <- add(two, "links", "from,kind\ndraft,x")
    expect_true(any(grepl("links table has no column \"to\"", problems(short), fixed = TRUE)))
  })

  it("names a link to a missing card and the id that was likely meant", {
    wrong <- add(two, "links", "from,to\ndraft,reveiw")
    expect_match(
      problems(wrong),
      "Row 1 of links names \"reveiw\" in the column to, and no card has that id.",
      fixed = TRUE
    )
    expect_match(fixes(wrong), "Did you mean \"review\"?", fixed = TRUE)
    swapped <- add(two, "links", "from,to\ndraft,darft")
    expect_match(fixes(swapped), "Did you mean \"draft\"?", fixed = TRUE)
    far <- add(two, "links", "from,to\ndraft,zzzzzz")
    expect_match(fixes(far), "Add a card with the id \"zzzzzz\"", fixed = TRUE)
  })

  it("names a stage or a lane no table has, and a status that is not one", {
    staged <- add(two, "stages", "id,label\nwrite,Write")
    expect_match(problems(staged), "Row 2 of cards names \"check\" in the column stage", fixed = TRUE)
    laned <- add(two, "lanes", "id,label\nother,Other")
    expect_match(problems(laned), "Rows 1 and 2 of cards name \"docs\" in the column lane", fixed = TRUE)
    odd <- add(two, "cards", "id,label,stage,lane,status\nx,X,write,docs,runing")
    expect_match(problems(odd), "status \"runing\", which is not a status", fixed = TRUE)
    expect_match(fixes(odd), "Did you mean \"running\"?", fixed = TRUE)
    far <- add(two, "cards", "id,label,stage,lane,status\nx,X,write,docs,blocked")
    expect_match(fixes(far), "add \"blocked\" to the statuses table", fixed = TRUE)
  })

  it("names a change's card that is not there, and many rows briefly", {
    stepped <- two |>
      add("steps", "id,label\none,Start") |>
      add("changes", "step,card\none,ghost")
    expect_match(problems(stepped), "of changes names \"ghost\" in the column card", fixed = TRUE)
    many <- add(two, "links", paste(c("from,to", rep("nobody,draft", 8)), collapse = "\n"))
    expect_match(problems(many), "Rows 1, 2, 3, 4, 5 and others of links name", fixed = TRUE)
  })

  it("passes on the package's own message for a mistake it has no words for", {
    blank <- add(two, "statuses", "id,label\nx,\" \"")
    expect_match(problems(blank), "label", ignore.case = TRUE)
    expect_false(any(grepl("\033", problems(blank), fixed = TRUE)))
  })

  it("has helpers that check their arguments", {
    expect_error(recipes$builder_missing_problems("a"), "tables")
    expect_error(recipes$builder_duplicate_problems("a"), "tables")
    expect_error(recipes$builder_join_problems("a"), "tables")
    expect_error(recipes$builder_nearest(1, "a"), "value")
    expect_error(recipes$builder_nearest("a", 1), "candidates")
    expect_null(recipes$builder_nearest("abc", character()))
    expect_null(recipes$builder_nearest("ab", "ac"))
    expect_error(recipes$builder_rows_words(character()), "rows")
    expect_error(recipes$builder_problem("", "a"), "problem")
    expect_error(recipes$builder_problem("a", ""), "fix")
    expect_error(recipes$builder_quote(1), "x")
    expect_error(recipes$builder_list(character()), "x")
    expect_identical(recipes$builder_list(c("a", "b", "c")), "a, b and c")
    expect_error(recipes$builder_check_rows("a"), "rows")
    expect_error(recipes$builder_count("a", ";"), "sep")
    expect_error(recipes$builder_match(list(), 1), "old")
  })
})

describe("the code of built tables", {
  # Typed text of every awkward kind, in cells and in column names.
  hostile <- c(
    "say \"hi\"",
    "back\\slash \\n",
    "two\nlines",
    "=SUM(A1)",
    "</script><b>",
    "caf\u00e9 \u4e2d \u202e",
    "NA",
    "`tick`",
    "system('x')"
  )

  it("builds the same map again, every typed value staying text", {
    quoted <- paste0("\"", gsub("\"", "\"\"", hostile), "\"")
    text <- paste(
      c(
        "id,label,stage,lane,a b,if,row.names,`",
        paste0("c", seq_along(hostile), ",", quoted, ",s,l,", quoted, ",x,y,z")
      ),
      collapse = "\n"
    )
    parts <- add(empty, "cards", text)
    expect_identical(parts$tables$cards$label, hostile)
    expect_identical(names(parts$tables$cards)[5:8], c("a b", "if", "row.names", "`"))
    code <- recipes$recipe_copy_text(parts)
    env <- new.env(parent = asNamespace("stagemap"))
    built <- NULL
    for (expr in parse(text = code, encoding = "UTF-8")[-1L]) {
      built <- eval(expr, env)
    }
    expect_identical(built$x$data, recipes$recipe_build(parts)$x$data)
    expect_identical(env$cards$label %||% stage_map_tables(built)$cards$label, hostile)
  })

  it("is code that runs for empty tables too", {
    code <- recipes$recipe_copy_text(empty)
    expect_true(any(grepl("character()", code, fixed = TRUE)))
    expect_silent(parse(text = code))
  })
})
