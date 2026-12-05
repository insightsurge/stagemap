describe("abort_not_yet_available()", {
  it("stops with a class of its own, naming the feature and the function the user called", {
    asked <- function() abort_not_yet_available("A thing with {braces}", rlang::current_env())
    error <- expect_error(asked(), class = "stagemap_error_not_yet_available")
    expect_s3_class(error, "stagemap_error")
    expect_match(conditionMessage(error), "A thing with {braces} is not available yet.", fixed = TRUE)
    expect_identical(error$call[[1]], quote(asked))
  })

  it("adds the hint it is given", {
    error <- expect_error(abort_not_yet_available("X", hint = "Try {y}."), class = "stagemap_error_not_yet_available")
    expect_match(conditionMessage(error), "Try {y}.", fixed = TRUE)
  })

  it("checks its arguments", {
    expect_error(abort_not_yet_available(NULL), "feature")
    expect_error(abort_not_yet_available(""), "feature")
    expect_error(abort_not_yet_available("x", "call"), "call")
    expect_error(abort_not_yet_available("x", hint = 1), "hint")
  })
})
