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
      "no tab, comma or semicolon" = "id\ndraft",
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

  it("tells a first paste that lacks a needed column as that column's", {
    parts <- add(empty, "cards", "id,label\na,A")
    expect_identical(names(parts$tables$cards), c("id", "label"))
    expect_match(problems(parts)[[1]], "The cards table has no column \"stage\"", fixed = TRUE)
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
    expect_match(add(full, "cards", "id,label,stage,lane\nz,Z,s,l")$problem, "a table holds 1000", fixed = TRUE)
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
    expect_error(recipes$builder_row(list(id = "a"), 1), "needed")
    expect_error(recipes$builder_row_names("a"), "table")
  })
})

describe("builder_read() with quotation marks and blank lines", {
  it("keeps a mark in the middle of a cell as text, one or several, between tabs or commas", {
    for (sep in c("\t", ",")) {
      text <- function(...) paste(vapply(list(...), paste, "", collapse = sep), collapse = "\n")
      one <- rows_of(text(c("id", "label"), c("a", "12\" pipe"), c("b", "Valve")))
      expect_identical(one$label, c("12\" pipe", "Valve"))
      two <- rows_of(text(c("id", "label"), c("a", "12\" pipe"), c("b", "Valve"), c("c", "8\" pipe"), c("d", "Pump")))
      expect_identical(two$id, c("a", "b", "c", "d"))
      expect_identical(two$label, c("12\" pipe", "Valve", "8\" pipe", "Pump"))
    }
    path <- withr::local_tempfile(fileext = ".csv")
    writeLines("id,label\na,12\" pipe\nb,8\" pipe", path)
    expect_identical(recipes$builder_read_file(path, file.size(path))$label, c("12\" pipe", "8\" pipe"))
  })

  it("reads a cell that starts with a mark as quoted only when a mark closes it at its end", {
    rows <- rows_of("id,label\n\"Quoted\" word,\"x \"\"y\"\"\"\n\"a,8\" pipe\n\"\"\"z\", \" kept \" ")
    expect_identical(rows$id, c("\"Quoted\" word", "\"a", "\"z"))
    expect_identical(rows$label, c("x \"y\"", "8\" pipe", " kept "))
    for (text in c("id,label\n\"a,b", "id,label\n\"\"\"a,b", "id,label\na,\"b\"\"")) {
      expect_match(rows_of(text)$problem, "not closed", fixed = TRUE, info = text)
    }
  })

  it("leaves out lines that hold only separators, spaces or empty quotes, wherever they are", {
    rows <- rows_of(",\n \n\nid,label\na,A\n,\n   \n\"\",\"\"\nb,B\n,,,\n")
    expect_identical(rows$id, c("a", "b"))
    expect_identical(rows_of("id\tlabel\n\t\t\na\tA\n\t\n")$id, "a")
    expect_match(rows_of("id,label\n,\n")$problem, "no rows", fixed = TRUE)
  })

  it("reads a long paste and a very long cell quickly, and the code of that cell parses", {
    long <- add(empty, "cards", paste0("id,label,stage,lane\na,", strrep("y", 30000), ",s,l"))
    expect_length(parse(text = recipes$recipe_copy_text(long), keep.source = FALSE) |> as.list() |> utils::tail(1), 1L)
    many <- paste0("id,label\n", strrep("\"a,\"b\n", 100000))
    expect_lt(system.time(rows_of(many))[["elapsed"]], 10)
  })

  it("refuses a column name too long for R to read in code", {
    found <- rows_of(paste0("id,", strrep("c", 12000), "\na,b"))
    expect_match(found$problem, "longer than 200 characters", fixed = TRUE)
  })
})

describe("builder_read() with semicolons", {
  it("reads rows separated by semicolons when the first line has no tab or comma", {
    rows <- rows_of("id;label\na;\"A; once\"\nb;B, twice\n;\n")
    expect_identical(rows$label, c("A; once", "B, twice"))
    expect_identical(rows_of("id,label;x\na,b")$`label;x`, "b")
    expect_match(rows_of("id\na")$problem, "no tab, comma or semicolon", fixed = TRUE)
  })
})

describe("builder_problems() for a value a column cannot hold", {
  cards <- add(empty, "cards", "id,label,stage,lane\na,A,s,l\nb,B,t,l")
  raw <- "\u2716|\u2139|`|\\$|stage-map engine"

  it("names the table, the row, the value and a fix, in plain words", {
    found <- list(
      add(cards, "statuses", "id,tone\nx,purpel"),
      add(add(cards, "links", "from,to,kind\na,b,k"), "kinds", "id,label,line\nk,K,wavy"),
      add(cards, "stages", "id,label,date\ns,S,tomorrow\nt,T,2026-01-02"),
      add(cards, "lanes", "id,label,height\nl,L,Inf"),
      add(cards, "statuses", "id,label\nx,\" \""),
      add(cards, "statuses", "id,label\nx,X\nx,Y")
    )
    expected <- c(
      "Row 1 of statuses has \"purpel\" in the column tone, which is not one of teal",
      "Row 1 of kinds has \"wavy\" in the column line, which is not one of solid, dashed, dotted or dashdot.",
      "Row 1 of stages has \"tomorrow\" in the column date, which is not a date",
      "Row 1 of lanes has \"Inf\" in the column height, which is not a number",
      "Row 1 of statuses has a blank label.",
      "Rows 1 and 2 of statuses have the same id, \"x\"."
    )
    for (i in seq_along(found)) {
      expect_match(problems(found[[i]]), expected[[i]], fixed = TRUE, info = expected[[i]])
      expect_false(any(grepl(raw, c(problems(found[[i]]), fixes(found[[i]])))), info = expected[[i]])
    }
    expect_match(fixes(add(cards, "statuses", "id,tone\nx,tealish")), "Did you mean \"teal\"?", fixed = TRUE)
  })

  it("names a card changed twice at a step", {
    twice <- cards |>
      add("steps", "id,label\none,One") |>
      add("changes", "step,card\none,a\none,a")
    expect_match(problems(twice), "Rows 1 and 2 of changes change the card \"a\" twice", fixed = TRUE)
  })

  it("names an argument of the code that the data no longer fits", {
    stale <- cards
    stale$args$lens <- "owner"
    stale$args$target <- "zz"
    stale$args$highlight <- list(ids = "yy")
    found <- problems(stale)
    expect_true(any(grepl("lens lists the column \"owner\"", found, fixed = TRUE)))
    expect_true(any(grepl("target is \"zz\", which is no card", found, fixed = TRUE)))
    expect_true(any(grepl("lights the card \"yy\"", found, fixed = TRUE)))
  })

  it("says a message of the package without the marks of the console", {
    said <- recipes$builder_plain(
      "The data cannot be turned into what the stage-map engine reads.\n\u2716 `kinds$line[2]` must be `a$b`."
    )
    expect_identical(said, "Row 2 of kinds, column line, must be the column b of a.")
  })
})

describe("the builder keeps what goes with a table", {
  it("brings back the other tables, columns and arguments when a last row is removed and added again", {
    all <- recipes$recipes_all()
    for (name in c("links", "zones", "steps", "variants", "changes", "stages", "lanes")) {
      for (id in names(all)) {
        parts <- all[[id]]$parts
        table <- parts$tables[[name]]
        if (NROW(table) == 0L) {
          next
        }
        parts$tables[[name]] <- table[1L, , drop = FALSE]
        again <- recipes$builder_add(recipes$builder_remove(parts, name, 1), name, table[1L, , drop = FALSE])
        expect_equal(again, parts, info = paste(name, id))
        break
      }
    }
  })

  it("keeps the kind of every link when the kinds come back one at a time", {
    linked <- two |>
      add("links", "from,to,kind\ndraft,review,x\nreview,draft,y") |>
      add("kinds", "id,label\nx,X")
    again <- add(recipes$builder_remove(linked, "kinds", 1), "kinds", "id,label\ny,Y")
    expect_identical(again$tables$links$kind, c("x", "y"))
    expect_match(problems(again), "names \"x\" in the column kind", fixed = TRUE)
  })

  it("keeps the names a recipe gives statuses in an argument when a status is added", {
    named <- two
    named$args$statuses <- c(done = "Finished")
    more <- add(named, "statuses", "id,label\nblocked,Blocked")
    expect_identical(more$tables$statuses$id, c("done", "blocked"))
    expect_identical(more$tables$statuses$label, c("Finished", "Blocked"))
  })

  it("keeps an id such as 020 as text when added to ids that are numbers", {
    numbered <- two
    numbered$tables$cards$id <- c(1, 2)
    expect_identical(
      add(numbered, "cards", "id,label,stage,lane\n020,Z,write,docs")$tables$cards$id,
      c("1", "2", "020")
    )
    expect_identical(add(numbered, "cards", "id,label,stage,lane\n30,Z,write,docs")$tables$cards$id, c(1, 2, 30))
  })
})

describe("builder_add() and a first line that names the columns badly", {
  it("takes a field name in other capitals for the field", {
    shouted <- add(empty, "cards", "ID,Label,STAGE,lane\na,A,s,l")
    expect_identical(names(shouted$tables$cards), c("id", "label", "stage", "lane"))
    expect_length(problems(shouted), 0L)
  })

  it("names a misspelt column and the fix, not the rows", {
    first <- add(empty, "cards", "idd,label,stage,lane\na,A,s,l")
    expect_identical(problems(first), "The cards table has no column \"id\".")
    expect_match(fixes(first), "Rename \"idd\" to id", fixed = TRUE)
    more <- add(two, "cards", "id,labl,stage,lane\na,A,write,docs")
    expect_match(more$problem, "names no column \"label\"", fixed = TRUE)
    expect_match(more$fix, "Rename \"labl\" to label", fixed = TRUE)
    bare <- add(two, "cards", "id,stage,lane\na,write,docs")
    expect_match(bare$fix, "Add a column named label", fixed = TRUE)
  })

  it("trims the boxes of one row, and tells a needed blank one as that row's", {
    row <- recipes$builder_row(list(id = " a ", label = "", stage = "s", lane = "l"), c("id", "label"))
    expect_identical(row$id, "a")
    expect_identical(problems(recipes$builder_add(empty, "cards", row)), "Row 1 of cards has no label.")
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

  it("checks a step's stage against the cards when there is no stages table, and a change's status", {
    stepped <- add(two, "steps", "id,label,stage\none,Start,wrte")
    expect_match(problems(stepped), "of steps names \"wrte\" in the column stage", fixed = TRUE)
    expect_match(fixes(stepped), "Did you mean \"write\"?", fixed = TRUE)
    changed <- two |>
      add("steps", "id,label,stage\none,Start,write") |>
      add("changes", "step,card,status\none,draft,dne")
    expect_match(problems(changed), "of changes has the status \"dne\"", fixed = TRUE)
    expect_match(fixes(changed), "Did you mean \"done\"?", fixed = TRUE)
  })

  it("lists so many unknown ids and counts the rest", {
    rows <- sprintf("draft,ghost%02d", 1:30)
    found <- problems(add(two, "links", paste(c("from,to", rows), collapse = "\n")))
    expect_length(found, 21L)
    expect_match(found[[21L]], "10 more unknown ids", fixed = TRUE)
  })

  it("passes on the package's own message for a mistake it has no words for", {
    odd <- two
    odd$args$layout <- "heap"
    expect_match(problems(odd), "layout", fixed = TRUE)
    expect_false(any(grepl("\033", problems(odd), fixed = TRUE)))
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
    expect_error(recipes$builder_records("a", "|"), "sep")
    expect_error(recipes$builder_either(character()), "x")
    expect_error(recipes$builder_value_words("a", "b"), "spec")
    expect_error(recipes$builder_value_words(list(), 1), "value")
    expect_error(recipes$builder_value_problems("a"), "tables")
    expect_error(recipes$builder_twice_problems("a"), "tables")
    expect_error(recipes$builder_argument_problems("a"), "parts")
    expect_error(recipes$builder_plain(1), "text")
    expect_error(recipes$builder_records(1, ","), "text")
    expect_error(recipes$builder_unclosed("a", 0), "from")
    expect_error(recipes$builder_headers("a", "cards"), "rows")
    expect_error(recipes$builder_needed("other"), "name")
    expect_error(recipes$builder_misspelt(1, "a", "cards"), "needed")
    expect_error(recipes$builder_misspelt("id", 1, "cards"), "columns")
    expect_error(recipes$builder_column_fix(1, "a", "cards"), "needed")
    expect_error(recipes$builder_status_problems("a", "cards"), "tables")
    expect_error(recipes$builder_status_problems(list(), "links"), "name")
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
