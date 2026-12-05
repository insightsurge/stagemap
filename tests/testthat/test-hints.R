# The messages of columns not sent that `expr` gives, and its value.
unsent <- function(expr) {
  seen <- character()
  value <- withCallingHandlers(expr, stagemap_message_unsent_column = function(cnd) {
    seen <<- c(seen, cli::ansi_strip(conditionMessage(cnd)))
    rlang::cnd_muffle(cnd)
  })
  list(value = value, messages = gsub("\\s+", " ", seen))
}

# The message of the error `expr` stops with, on one line.
refusal <- function(expr, class = "stagemap_error_data") {
  error <- expect_error(expr, class = class)
  gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
}

two <- function(...) {
  stage_map(data.frame(id = c("a", "b"), label = c("A", "B"), stage = "s", lane = "l", ...))
}

describe("near_name()", {
  it("reads a name that differs in case or separators, or by a plural s, as the column", {
    for (name in c("Status", "STATUS", "sta_tus", "sta-tus", "sta.tus", "statuses")) {
      expect_identical(near_name(name, "status"), name != "statuses", info = name)
    }
    expect_true(near_name("labels", "label"))
    expect_true(near_name("code lines", "code_lines"))
    expect_true(near_name("variant", "variants"))
    expect_true(near_name("ID", "id"))
  })

  it("reads one letter missing, extra or swapped in a longer name, and no changed letter", {
    expect_true(near_name("lable", "label"))
    expect_true(near_name("statu", "status"))
    expect_true(near_name("statuss", "status"))
    expect_false(near_name("season", "reason"))
    expect_false(near_name("state", "stage"))
    expect_false(near_name("ton", "tone"))
    expect_false(near_name("owner", "label"))
    expect_false(near_name("___", "label"))
  })

  it("gives the known name with the fewest letters to change", {
    expect_identical(nearest_name("lok", c("lock", "map", "x")), "lock")
    expect_identical(nearest_name("MAP", c("lock", "map")), "map")
    expect_error(nearest_name(1, "a"), "name")
    expect_error(nearest_name("a", character()), "known")
  })

  it("checks its arguments", {
    expect_error(near_name(1, "a"), "name")
    expect_error(near_name("a", ""), "target")
    expect_error(one_letter_off(1, "a"), "a")
    expect_error(plain_name(1), "x")
  })
})

describe("column_candidate()", {
  it("takes a near name first, then <column>_id, the table's own id, and other words", {
    expect_identical(column_candidate("cards", "stage", c("stage_id", "Stage")), "Stage")
    expect_identical(column_candidate("cards", "stage", c("owner", "stage_id")), "stage_id")
    expect_identical(column_candidate("cards", "id", c("stage_id", "card_id")), "card_id")
    expect_identical(column_candidate("cards", "id", c("task_id", "stage_id", "paid")), "task_id")
    expect_identical(column_candidate("statuses", "id", c("statusId")), "statusId")
    expect_identical(column_candidate("cards", "label", c("title", "owner")), "title")
    expect_identical(column_candidate("links", "from", c("source", "target")), "source")
  })

  it("gives NULL when nothing is likely, or two ids are", {
    expect_null(column_candidate("cards", "id", c("task_id", "run_id")))
    expect_null(column_candidate("cards", "label", c("owner", "paid")))
    expect_null(column_candidate("cards", "lane", character()))
  })

  it("checks its arguments", {
    expect_error(column_candidate("", "id", "a"), "table")
    expect_error(column_candidate("cards", "", "a"), "target")
    expect_error(column_candidate("cards", "id", 1), "columns")
    expect_error(column_names_code(list()), "pairs")
  })
})

describe("an error about a missing column", {
  it("gives the column_names that renames the likely columns, and the call it gives works", {
    cards <- data.frame(task_id = "a", Name = "A", stage_id = "s", lane = "l")
    message <- refusal(stage_map(cards))
    code <- "column_names = list(cards = c(id = \"task_id\", label = \"Name\", stage = \"stage_id\"))"
    expect_match(message, code, fixed = TRUE)
    fixed <- list(cards = c(id = "task_id", label = "Name", stage = "stage_id"))
    expect_s3_class(stage_map(cards, column_names = fixed), "stagemap_widget")
  })

  it("does the same for a layer's tables", {
    message <- refusal(add_links(two(), data.frame(source = "a", target = "b")))
    expect_match(message, "column_names = list(links = c(from = \"source\", to = \"target\"))", fixed = TRUE)
  })

  it("does the same for the status of a board and the date of a dates map", {
    cards <- data.frame(id = "a", label = "A", lane = "l", state = "done")
    expect_match(refusal(board_map(cards)), "list(cards = c(status = \"state\"))", fixed = TRUE)
    cards <- data.frame(id = "a", label = "A", lane = "l", stage = "s")
    stages <- data.frame(id = "s", label = "S", day = "2026-03-02")
    expect_match(refusal(date_map(cards, stages)), "list(stages = c(date = \"day\"))", fixed = TRUE)
  })

  it("says nothing of renaming when no column is likely", {
    message <- refusal(stage_map(data.frame(id = "a", stage = "s", lane = "l")))
    expect_no_match(message, "column_names", fixed = TRUE)
    expect_no_match(refusal(board_map(data.frame(id = "a", label = "A", lane = "l"))), "column_names", fixed = TRUE)
    expect_null(column_rename_hint(list(options = list()), sm_spec()$fields))
    # A table that is no data frame, and one the fields say nothing of, are passed over
    expect_null(column_rename_hint(list(cards = "none"), sm_spec()$fields))
    expect_null(column_rename_hint(list(cards = data.frame(task_id = "a")), list(cards = list())))
  })

  it("checks its arguments", {
    expect_error(column_rename_hint("a", list()), "data")
    expect_error(column_rename_hint(list(a = 1), "b"), "fields")
  })
})

describe("a column that is not sent", {
  it("is kept without a word when it is the developer's own, in a wide table", {
    wide <- data.frame(owner = "x", season = "w", state = "y", folder = "f", n = 1, notes = "n", created = "d")
    out <- unsent(do.call(two, as.list(wide)))
    expect_length(out$messages, 0L)
    expect_identical(sm_tables(out$value)$cards$season, c("w", "w"))
  })

  it("is named, with the column_names that sends it, when it is nearly a column the table lacks", {
    out <- unsent(two(Status = "done", sub_ = "x"))
    expect_length(out$messages, 1L)
    expect_match(out$messages, "These columns of cards are not sent to the map: Status and sub_.", fixed = TRUE)
    expect_match(out$messages, "Did you mean status? Rename Status", fixed = TRUE)
    expect_match(out$messages, "column_names = list(cards = c(status = \"Status\"))", fixed = TRUE)
  })

  it("is not named when the table has the column it is near to", {
    expect_length(unsent(two(status = "done", Status = "old"))$messages, 0L)
  })

  it("is named once for each table of a call, and in the call that gives the table", {
    map <- two()
    out <- unsent(add_links(
      map,
      data.frame(from = "a", to = "b", Label = "x", weight = 2),
      kinds = data.frame(id = "k", label = "K", Line = "dashed")
    ))
    expect_length(out$messages, 2L)
    expect_match(out$messages[[1]], "This column of links is not sent to the map: Label.", fixed = TRUE)
    expect_match(out$messages[[2]], "of kinds is not sent", fixed = TRUE)
    expect_length(unsent(add_zones(out$value, data.frame(id = "z", label = "Z", owner = "x")))$messages, 0L)
  })

  it("is named whatever it is called in changes, which only changes cards", {
    map <- two()
    steps <- data.frame(id = "p", label = "P")
    changes <- data.frame(step = "p", card = "a", sub = "Bo", note = "n")
    out <- unsent(add_steps(map, steps, changes = changes))
    expect_length(out$messages, 1L)
    expect_match(out$messages, "These columns of changes are not sent to the map: sub and note.", fixed = TRUE)
    expect_match(out$messages, "A step changes a card through the columns step, card, status", fixed = TRUE)
    expect_identical(names(data_of(out$value)$changes[[1]]), c("step", "card"))
  })

  it("is never the column lens asked for, and a reserved name keeps its own message", {
    expect_length(unsent(two(Status = "x"))$messages, 1L)
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", Status = "x")
    expect_length(unsent(stage_map(cards, lens = "Status"))$messages, 0L)
    map <- stage_map(cards, lens = "Status")
    steps <- data.frame(id = "p", label = "P")
    expect_length(
      unsent(add_steps(map, steps, changes = data.frame(step = "p", card = "a", Status = "y")))$messages,
      0L
    )
    reserved <- data.frame(id = "a", label = "A", stage = "s", lane = "l", values = 1)
    expect_length(unsent(stage_map(reserved))$messages, 0L)
  })

  it("is a message of the package's class", {
    expect_message(two(Status = "x"), class = "stagemap_message")
  })

  it("checks its arguments", {
    expect_error(inform_unsent_columns("cards"), "tables")
    expect_error(inform_unsent_columns(list(), lens = 1), "lens")
  })
})
