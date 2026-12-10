describe("check_dots()", {
  caller <- function(a, ..., b = NULL) {
    check_dots(...)
    "fine"
  }

  it("lets a call with an empty dots through", {
    expect_identical(caller(1, b = 2), "fine")
  })

  it("names a typo and lists the valid argument names read from the caller's formals", {
    # Given a call with a misspelt option
    error <- expect_error(caller(1, c = 2), class = "stagemap_error_dots")
    # Then the condition holds the stray name and the valid ones
    expect_identical(error$names, "c")
    expect_identical(error$valid, c("a", "b"))
    expect_match(conditionMessage(error), "`c`", fixed = TRUE)
  })

  it("reports a value passed by position after the dots as unnamed", {
    error <- expect_error(caller(1, 2), class = "stagemap_error_dots")
    expect_match(conditionMessage(error), "1 unnamed value", fixed = TRUE)
    expect_s3_class(error, "stagemap_error")
  })
})

describe("sm_abort() and sm_warn()", {
  it("add the package class after the subclass", {
    error <- expect_error(sm_abort("Broken.", class = "stagemap_error_data"), class = "stagemap_error_data")
    expect_identical(class(error)[1:2], c("stagemap_error_data", "stagemap_error"))
    warning <- expect_warning(sm_warn("Odd.", class = "stagemap_warning_command"), class = "stagemap_warning_command")
    expect_s3_class(warning, "stagemap_warning")
  })

  it("carry extra fields on the condition", {
    error <- expect_error(sm_abort("Broken.", class = "stagemap_error_data", problems = "a"))
    expect_identical(error$problems, "a")
  })

  it("check their own arguments", {
    expect_error(sm_abort(1, class = "x"), "message")
    expect_error(sm_warn("Odd.", class = 1), "class")
  })
})

describe("assert_widget_args()", {
  it("accepts a CSS size, a number or NULL, and a string id", {
    expect_silent(assert_widget_args(NULL, NULL, NULL))
    expect_silent(assert_widget_args("50%", 300, "map"))
  })

  it("refuses NULL for a size when the sizes must be given, as an output's are", {
    expect_silent(assert_widget_args("100%", "auto", NULL, sizes_given = TRUE))
    expect_error(assert_widget_args(NULL, "auto", NULL, sizes_given = TRUE), "width")
    expect_error(assert_widget_args("100%", NULL, NULL, sizes_given = TRUE), "height")
    expect_error(assert_widget_args("100%", "auto", NULL, sizes_given = NA), "sizes_given")
  })

  it("refuses a bad width, height or id with checkmate's own message", {
    expect_error(assert_widget_args(c(1, 2), NULL, NULL), "width")
    expect_error(assert_widget_args(NULL, TRUE, NULL), "height")
    expect_error(assert_widget_args(NULL, NULL, 1), "element_id")
  })
})

describe("assert_outside_click()", {
  it("takes the values the engine's contract lists for the option", {
    expect_silent(assert_outside_click("keep"))
    expect_silent(assert_outside_click("drop"))
    expect_error(assert_outside_click("never"), "outside_click")
  })

  it("follows the contract, not a list of its own", {
    changed <- sm_spec()
    changed$fields$options$fields$outside_click$values <- c("never")
    local_spec(list(fields = changed$fields))
    expect_silent(assert_outside_click("never"))
    expect_error(assert_outside_click("drop"), "outside_click")
  })
})

describe("cli_escape()", {
  it("doubles braces so cli prints them as typed", {
    expect_identical(cli_escape("a {b} c"), "a {{b}} c")
  })
})

describe("bullets()", {
  it("gives every line the same bullet", {
    expect_identical(bullets(c("a", "b"), "x"), c(x = "a", x = "b"))
  })
})

describe("sm_inform()", {
  it("gives a message with its own class and the package's", {
    thing <- "a column"
    message <- expect_message(sm_inform("About {thing}.", class = "stagemap_message_test"), "About a column.")
    expect_s3_class(message, c("stagemap_message_test", "stagemap_message"), exact = FALSE)
  })

  it("checks its arguments", {
    expect_error(sm_inform(1, class = "x"), "message")
    expect_error(sm_inform("m", class = ""), "class")
    expect_error(sm_inform("m", class = "x", .envir = "e"), ".envir")
  })
})

describe("check_text() and assert_text()", {
  it("takes one string that is not blank, and NULL when asked", {
    expect_true(check_text("a"))
    expect_true(check_text(NULL, null_ok = TRUE))
    expect_match(check_text(" "), "blank", fixed = TRUE)
    expect_match(check_text(" "), "blank", fixed = TRUE)
    expect_match(check_text(NULL), "NULL", fixed = TRUE)
    expect_match(check_text(c("a", "b")), "length", fixed = TRUE)
  })

  it("names the argument, and the function the user called when given", {
    expect_error(assert_text(" ", "title"), "title")
    f <- function(x) assert_text(x, "x", call = rlang::current_env())
    error <- expect_error(f(" "), "x")
    expect_identical(error$call[[1]], quote(f))
    expect_identical(assert_text(NULL, "x", null_ok = TRUE), NULL)
  })
})
