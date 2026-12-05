reserved <- c("parent", "gate", "item", "group", "order", "actor", "planned_stage", "state", "effect", "need")

# The messages of reserved columns that `expr` gives, and its value.
reserved_messages <- function(expr) {
  seen <- character()
  value <- withCallingHandlers(expr, stagemap_message_reserved_column = function(cnd) {
    seen <<- c(seen, conditionMessage(cnd))
    rlang::cnd_muffle(cnd)
  })
  list(value = value, messages = seen)
}

describe("the reserved column names", {
  it("are these ten", {
    expect_identical(reserved_columns, reserved)
  })

  it("says so once for each table and name, and keeps the column in R without sending it", {
    # Given cards with two reserved names and a lane table with one of them
    cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", order = 1:2, actor = "x", owner = "y")
    lanes <- data.frame(id = "l", label = "L", parent = "p")
    out <- reserved_messages(stage_map(cards, lanes = lanes))
    # Then there is one message for each, however many rows
    expect_length(out$messages, 3L)
    expect_match(out$messages[[1]], "cards$order", fixed = TRUE)
    expect_match(out$messages[[2]], "cards$actor", fixed = TRUE)
    expect_match(out$messages[[3]], "lanes$parent", fixed = TRUE)
    # And none of them is sent, while the R data keeps them; another unknown column says nothing
    expect_identical(names(data_of(out$value)$cards[[1]]), c("id", "label", "stage", "lane"))
    expect_identical(names(data_of(out$value)$lanes[[1]]), c("id", "label"))
    expect_identical(sm_tables(out$value)$cards$actor, c("x", "x"))
  })

  it("says how to send the column where lens can name it, and only there", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", state = "x")
    expect_match(reserved_messages(slim(cards = cards))$messages, "in `lens` to send it")
    lanes <- data.frame(id = "l", label = "L", parent = "p")
    expect_no_match(reserved_messages(slim(lanes = lanes))$messages, "lens")
  })

  it("is a message of the package's class", {
    expect_message(
      slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", state = "x")),
      class = "stagemap_message_reserved_column"
    )
    expect_message(
      slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", state = "x")),
      class = "stagemap_message"
    )
  })

  it("speaks of a layer's tables in the call that adds them, and of the cards no more", {
    map <- suppressMessages(
      slim(cards = data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l", group = "g"))
    )
    links <- reserved_messages(add_links(map, data.frame(from = "a", to = "b", need = "n")))
    expect_length(links$messages, 1L)
    expect_match(links$messages, "links$need", fixed = TRUE)
    expect_identical(names(data_of(links$value)$links[[1]]), c("from", "to"))
    steps <- reserved_messages(add_steps(links$value, data.frame(id = "p", label = "P", effect = "e")))
    expect_length(steps$messages, 1L)
    expect_match(steps$messages, "steps$effect", fixed = TRUE)
    expect_length(reserved_messages(sm_highlight(steps$value, "a"))$messages, 0L)
  })

  it("keeps a reserved column out even when a later copy of the engine lists it", {
    fields <- sm_spec()$fields
    fields$cards$fields$gate <- list(type = "string", required = FALSE)
    local_spec(list(fields = fields))
    out <- reserved_messages(slim(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", gate = "g")))
    expect_null(data_of(out$value)$cards[[1]]$gate)
  })

  it("sends the column that lens names, whatever its name, without a message", {
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", group = "g")
    out <- reserved_messages(slim(cards = cards, lens = "group"))
    expect_length(out$messages, 0L)
    expect_identical(data_of(out$value)$cards[[1]]$group, "g")
  })

  it("says nothing of a column renamed away with column_names", {
    cards <- data.frame(id = "a", state = "A", stage = "s", lane = "l")
    expect_length(reserved_messages(slim(cards = cards, column_names = list(cards = c(label = "state"))))$messages, 0L)
  })

  it("checks the arguments of its helpers", {
    expect_error(inform_reserved_columns("cards"), "tables")
    expect_error(inform_reserved_columns(list(), lens = 1), "lens")
    expect_error(sm_unreserved_fields("cards"), "fields")
  })
})
