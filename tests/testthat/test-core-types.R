# The contract's id, markdown, scalar, ids and icon types, tested through the converter with made-up specs
# (helper-spec.R).
types <- list(
  rows = field(
    "list",
    TRUE,
    fields = list(
      id = field("id", TRUE),
      text = field("markdown"),
      label = field("scalar"),
      ref = field("id"),
      icon = field("icon"),
      refs = field("ids")
    )
  )
)

describe("the id type", {
  it("accepts text, a factor and whole numbers, and writes them all as text", {
    rows <- data.frame(id = c(7, 100000), ref = factor(c("a", "b")))
    expect_identical(convert_problems(list(rows = rows), types), character())
    sent <- as_list(convert_json(list(rows = rows), types))
    expect_identical(sent$rows[[1]]$id, "7")
    expect_identical(sent$rows[[2]]$id, "100000")
    expect_identical(sent$rows[[2]]$ref, "b")
  })

  it("refuses a number that is not whole, and one that is not finite, naming the row", {
    problems <- convert_problems(list(rows = data.frame(id = c(1, 1.5, Inf))), types)
    expect_length(problems, 1L)
    expect_match(
      problems,
      "`rows$id[2, 3]` must be an id (text that is not blank, or a whole number), not \"1.5\".",
      fixed = TRUE
    )
  })

  it("refuses empty and blank text, naming the rows, and takes large whole numbers", {
    problems <- convert_problems(list(rows = data.frame(id = c("a", "", "  ", "\t"))), types)
    expect_length(problems, 1L)
    expect_match(problems, "`rows$id[2, 3, 4]` must be an id (text that is not blank", fixed = TRUE)
    expect_match(problems, "not \"\".", fixed = TRUE)
    problems <- convert_problems(list(rows = data.frame(id = "a", refs = I(list(c("x", " "))))), types)
    expect_match(problems, "must be ids", fixed = TRUE)
    expect_match(convert_problems(list(rows = data.frame(id = factor(c("a", "")))), types), "rows$id[2]", fixed = TRUE)

    rows <- data.frame(id = c(3e9, 1e12, 2^53 - 1))
    expect_identical(convert_problems(list(rows = rows), types), character())
    sent <- as_list(convert_json(list(rows = rows), types))
    expect_identical(sent$rows[[1]]$id, "3000000000")
    expect_identical(sent$rows[[2]]$id, "1000000000000")
  })

  it("refuses a number from 2^53 on, in a table and in an argument, and says to give the ids as text", {
    problems <- convert_problems(list(rows = data.frame(id = c(1, 2^53))), types)
    expect_match(problems, "`rows$id[2]` must be an id", fixed = TRUE)
    expect_match(problems, "not exact in R: give the ids as text.", fixed = TRUE)
    expect_match(convert_problems(list(rows = data.frame(id = -2^53)), types), "give the ids as text", fixed = TRUE)
    refs <- convert_problems(list(rows = data.frame(id = "a", refs = I(list(c(1, 2^60))))), types)
    expect_match(refs, "give the ids as text", fixed = TRUE)

    expect_match(check_id_values(c(1, 2^53)), "Element 2 is not an id", fixed = TRUE)
    expect_match(check_id_values(2^53), "give the ids as text", fixed = TRUE)
    expect_no_match(check_id_values(1.5), "as text")
    expect_true(check_id_values("9223372036854770001"))
  })

  it("leaves NA to the required check, not the blank check", {
    problems <- convert_problems(list(rows = data.frame(id = c("a", NA))), types)
    expect_match(problems, "is required but has NA", fixed = TRUE)
    expect_false(any(grepl("not blank", problems, fixed = TRUE)))
  })

  it("refuses a logical column that holds values, and counts one of NA as left out", {
    expect_match(
      convert_problems(list(rows = data.frame(id = c("a", "b"), ref = c(TRUE, FALSE))), types),
      "`rows$ref` must be an id",
      fixed = TRUE
    )
    expect_identical(convert_problems(list(rows = data.frame(id = "a", ref = NA)), types), character())
  })
})

describe("the markdown type", {
  it("accepts text and a factor, writes them as text, and refuses a number", {
    rows <- data.frame(id = c("a", "b"), text = factor(c("*one*", "two")))
    expect_identical(convert_problems(list(rows = rows), types), character())
    expect_identical(as_list(convert_json(list(rows = rows), types))$rows[[1]]$text, "*one*")
    expect_match(
      convert_problems(list(rows = data.frame(id = "a", text = 5)), types),
      "`rows$text` must be text (a character vector or a factor), not numeric.",
      fixed = TRUE
    )
  })
})

describe("the scalar type", {
  it("accepts text and finite numbers, and writes both as text, so a join on it holds", {
    rows <- data.frame(id = c("a", "b"), label = c(2024, 2025))
    expect_identical(convert_problems(list(rows = rows), types), character())
    sent <- as_list(convert_json(list(rows = rows), types))
    expect_identical(c(sent$rows[[1]]$label, sent$rows[[2]]$label), c("2024", "2025"))
    expect_identical(convert_problems(list(rows = data.frame(id = "a", label = "full")), types), character())
  })

  it("accepts a Date and a date-time, and writes each as ISO text", {
    rows <- data.frame(id = c("a", "b"), label = as.Date(c("2026-03-02", NA)))
    expect_identical(convert_problems(list(rows = rows), types), character())
    sent <- as_list(convert_json(list(rows = rows), types))
    expect_identical(sent$rows[[1]]$label, "2026-03-02")
    times <- data.frame(id = "a", label = as.POSIXct("2026-03-02 09:30:05", tz = "UTC"))
    expect_identical(as_list(convert_json(list(rows = times), types))$rows[[1]]$label, "2026-03-02T09:30:05")
  })

  it("refuses a number that is not finite, and a logical value", {
    expect_match(
      convert_problems(list(rows = data.frame(id = c("a", "b"), label = c(1, Inf))), types),
      "`rows$label[2]` must be text, a finite number or a date",
      fixed = TRUE
    )
    expect_match(
      convert_problems(list(rows = data.frame(id = "a", label = TRUE)), types),
      "must be text, a finite number or a date, not logical",
      fixed = TRUE
    )
  })
})

describe("the number type", {
  it("writes a number as a number, and refuses text and a number that is not finite", {
    spec <- list(rows = field("list", fields = list(width = field("number"))))
    rows <- data.frame(width = c(180, NA))
    expect_identical(convert_problems(list(rows = rows), spec), character())
    expect_identical(as_list(convert_json(list(rows = rows), spec))$rows[[1]]$width, 180L)
    expect_match(
      convert_problems(list(rows = data.frame(width = "180")), spec),
      "must be a finite number",
      fixed = TRUE
    )
    expect_match(convert_problems(list(rows = data.frame(width = Inf)), spec), "must be a finite number", fixed = TRUE)
  })
})

describe("the icon and ids types", {
  it("write an icon name as text, and ids as an array even with one id", {
    data <- list(rows = data.frame(id = "a", icon = "check"))
    data$rows$refs <- list(7)
    expect_identical(convert_problems(data, types), character())
    sent <- as_list(convert_json(data, types))
    expect_identical(sent$rows[[1]]$icon, "check")
    expect_identical(sent$rows[[1]]$refs, list("7"))
  })

  it("refuse ids that are not whole numbers or text", {
    data <- list(rows = data.frame(id = "a"))
    data$rows$refs <- list(c(1, 1.5))
    expect_match(convert_problems(data, types), "`rows$refs[1][2]` must be ids", fixed = TRUE)
  })
})

describe("the words and date types", {
  it("write a Date as text and refuse a date in another form", {
    spec <- list(day = field("date"))
    expect_identical(as_list(convert_json(list(day = as.Date("2026-03-02")), spec))$day, "2026-03-02")
    expect_match(convert_problems(list(day = "3 March"), spec), "`day` must be a Date, or text like", fixed = TRUE)
    expect_match(convert_problems(list(day = 5), spec), "not numeric", fixed = TRUE)
  })
})

describe("the contract's own types", {
  it("have a rule for every type the data, the options and the commands use", {
    used <- function(fields) {
      unlist(lapply(fields, function(field) c(field$type, used(field$fields))))
    }
    contract <- kit_contract()
    commands <- unlist(lapply(contract$command_data, function(command) used(list(command$data))))
    needed <- unique(c(used(contract$data), used(list(contract$options)), commands))
    # `none` is a command that takes no data; `json` becomes `any`, and object and list are the converter's own.
    known <- c(names(type_rules), "object", "list", "json", "none")
    expect_true(length(needed) > 5L)
    expect_identical(setdiff(needed, known), character())
  })

  it("read a `json` field as any JSON", {
    expect_identical(normalise_field(list(type = "json"))$type, "any")
    expect_identical(
      convert_problems(list(free = list(a = 1)), list(free = normalise_field(list(type = "json")))),
      character()
    )
  })
})

describe("the id check of an argument", {
  it("takes text, a factor and large whole numbers, as one value or many", {
    expect_true(check_id_values("a"))
    expect_true(check_id_values(factor(c("a", "b"))))
    expect_true(check_id_values(c(7L, 3e9, 1e12)))
    expect_true(check_id_values(character()))
    expect_true(check_id_values(1e12, len = 1L))
    expect_no_error(assert_id_values(NULL, "x", null_ok = TRUE))
    expect_identical(assert_id_values("a", "x", len = 1L), "a")
  })

  it("refuses NA, empty and blank text, fractions, other types and the wrong length, naming the argument", {
    refused <- list(
      NA_character_,
      NA_real_,
      c("a", NA),
      "",
      c("a", "   "),
      1.5,
      Inf,
      TRUE,
      list("a"),
      NULL
    )
    for (value in refused) {
      expect_false(isTRUE(check_id_values(value)), info = deparse(value))
      expect_error(assert_id_values(value, "my_id"), "my_id")
    }
    expect_error(assert_id_values(c("a", "b"), "my_id", len = 1L), "length 1")
    expect_error(assert_id_values(NULL, "my_id"), "my_id")
  })

  it("names the function the user called when it is given the call", {
    caller <- function() assert_id_values("", "my_id", call = rlang::current_env())
    error <- expect_error(caller(), "my_id")
    expect_identical(as.character(error$call[[1]]), "caller")
  })
})

describe("the blank rule", {
  blanks <- list(
    rows = field(
      "list",
      TRUE,
      fields = list(
        id = field("id", TRUE),
        ref = field("id"),
        kind = field("enum", values = c("a", "b")),
        day = field("date"),
        text = field("markdown"),
        label = field("string")
      )
    )
  )

  it("reads blank text in an optional id, enum or date as left out, and writes it as null", {
    data <- list(rows = data.frame(id = c("x", "y"), ref = c("", "r"), kind = c(" ", "a"), day = c("\t", NA)))
    expect_identical(convert_problems(data, blanks), character())
    sent <- as_list(convert_json(data, blanks))
    expect_null(sent$rows[[1]]$ref)
    expect_null(sent$rows[[1]]$kind)
    expect_null(sent$rows[[1]]$day)
    expect_identical(sent$rows[[2]]$ref, "r")
    expect_identical(sent$rows[[2]]$kind, "a")
  })

  it("takes a blank factor level as left out too", {
    data <- list(rows = data.frame(id = "x", kind = factor("")))
    expect_identical(convert_problems(data, blanks), character())
    expect_null(as_list(convert_json(data, blanks))$rows[[1]]$kind)
  })

  it("keeps a blank in text and Markdown as it is, for the engine to read", {
    sent <- as_list(convert_json(list(rows = data.frame(id = "x", text = "", label = " ")), blanks))
    expect_identical(sent$rows[[1]]$text, "")
    expect_identical(sent$rows[[1]]$label, " ")
  })

  it("leaves a blank value of a record out of what is written", {
    sent <- as_list(convert_json(list(rows = list(list(id = "x", kind = ""), list(id = "y", kind = "b"))), blanks))
    expect_identical(names(sent$rows[[1]]), "id")
    expect_identical(sent$rows[[2]]$kind, "b")
  })

  it("reads Unicode spaces as blank, as the engine's trim() does", {
    data <- list(rows = data.frame(id = c("x", "y"), ref = c("\u00a0", "\u2003\ufeff")))
    expect_identical(convert_problems(data, blanks), character())
    sent <- as_list(convert_json(data, blanks))
    expect_null(sent$rows[[1]]$ref)
    expect_null(sent$rows[[2]]$ref)
    expect_match(convert_problems(list(rows = data.frame(id = "\u00a0")), blanks), "rows$id[1]", fixed = TRUE)
    expect_identical(is_blank_text(c("", " ", "\u00a0", "a", NA, "\u00a0a")), c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE))
    expect_identical(is_blank_text(factor(" ")), TRUE)
  })

  it("says which values are blanks, and gives them as NA", {
    expect_identical(blank_cells(c("", " ", "a", NA), field("id")), c(TRUE, TRUE, FALSE, FALSE))
    expect_identical(blank_cells(c("", "a"), field("id", TRUE)), c(FALSE, FALSE))
    expect_identical(blank_cells(c("", "a"), field("string")), c(FALSE, FALSE))
    expect_identical(blank_cells(1:2, field("id")), c(FALSE, FALSE))
    expect_identical(blank_as_na(c("", "a"), field("id")), c(NA, "a"))
    expect_identical(blank_as_na(factor("a"), field("id")), factor("a"))
  })
})

describe("an enum whose values hold TRUE and FALSE beside words", {
  mixed <- list(
    rows = field(
      "list",
      TRUE,
      fields = list(
        id = field("id", TRUE),
        shown = normalise_field(list(type = "enum", values = list("aligned", TRUE, FALSE)))
      )
    )
  )

  it("takes logical values, the text TRUE and FALSE and the words, and writes booleans as booleans", {
    for (shown in list(c(TRUE, NA, FALSE), c("TRUE", "aligned", "FALSE"), factor(c("aligned", "FALSE", NA)))) {
      data <- list(rows = data.frame(id = c("x", "y", "z"), shown = shown))
      expect_identical(convert_problems(data, mixed), character())
    }
    sent <- as_list(convert_json(list(rows = data.frame(id = 1:4, shown = c("TRUE", "aligned", NA, "FALSE"))), mixed))
    expect_identical(lapply(sent$rows, function(row) row$shown), list(TRUE, "aligned", NULL, FALSE))
    sent <- as_list(convert_json(list(rows = data.frame(id = 1:2, shown = c(FALSE, TRUE))), mixed))
    expect_identical(lapply(sent$rows, function(row) row$shown), list(FALSE, TRUE))
  })

  it("writes a record's value the same way, and leaves a blank out", {
    sent <- as_list(convert_json(list(rows = list(list(id = "a", shown = TRUE), list(id = "b", shown = ""))), mixed))
    expect_identical(sent$rows[[1]]$shown, TRUE)
    expect_identical(names(sent$rows[[2]]), "id")
  })

  it("refuses another word, naming the booleans without quotes", {
    problems <- convert_problems(list(rows = data.frame(id = "x", shown = "yes")), mixed)
    expect_identical(problems, "`rows$shown[1]` must be one of \"aligned\", TRUE, FALSE, not \"yes\".")
  })

  it("refuses a logical column where the values are words only", {
    words <- list(rows = field("list", TRUE, fields = list(id = field("id", TRUE), kind = field("enum", values = "a"))))
    expect_match(convert_problems(list(rows = data.frame(id = "x", kind = TRUE)), words), "not logical", fixed = TRUE)
  })
})

describe("the integer type", {
  counts <- list(rows = field("list", TRUE, fields = list(id = field("id", TRUE), most = field("integer"))))

  it("takes whole numbers and writes them as numbers", {
    data <- list(rows = data.frame(id = c("a", "b"), most = c(4, NA)))
    expect_identical(convert_problems(data, counts), character())
    sent <- as_list(convert_json(data, counts))
    expect_identical(sent$rows[[1]]$most, 4L)
  })

  it("refuses a fraction, a number that is not finite, and text", {
    expect_match(
      convert_problems(list(rows = data.frame(id = "a", most = 1.5)), counts),
      "a whole number",
      fixed = TRUE
    )
    expect_match(
      convert_problems(list(rows = data.frame(id = "a", most = Inf)), counts),
      "a whole number",
      fixed = TRUE
    )
    expect_match(convert_problems(list(rows = data.frame(id = "a", most = "4")), counts), "not character", fixed = TRUE)
  })
})
