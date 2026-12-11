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
    expect_true(near_name("snippet lines", "snippet_lines"))
    expect_true(near_name("variant", "variants"))
    expect_true(near_name("ID", "id"))
  })

  it("reads one letter missing, extra or swapped in a longer name, and no changed letter", {
    expect_true(near_name("lable", "label"))
    expect_true(near_name("hiden", "hidden"))
    expect_true(near_name("milestne", "milestone"))
    expect_true(near_name("statuss", "status"))
    # One letter missing from a short name is a word of its own too often, unless it was one of a pair
    expect_false(near_name("stats", "status"))
    expect_false(near_name("with", "width"))
    expect_false(near_name("quit", "quiet"))
    expect_false(near_name("eight", "height"))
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
    expect_error(swapped_neighbours(1, "a"), "a")
    expect_error(one_letter_extra("a", 1), "b")
    expect_null(one_letter_extra("abc", "abc"))
    expect_null(one_letter_extra("abcd", "xyz"))
    expect_error(plain_name(1), "x")
  })
})

# Column names a developer's own tables might hold, from clinical, shipping, software, school and office data.
ordinary_names <- strsplit(
  paste(
    "owner team region stats with quit eight season state folder note1 created updated priority assignee due count",
    "total score weight price qty cost amount unit site ward bed patient arrival discharge origin destination farm",
    "grade kg port vessel sponsor committee chamber vote bill schema database rows runtime module credits semester",
    "teacher room course level coder line test data day month year type form within wide high weigh hide hider sage",
    "stag panel lines_of_code table value_usd status_code label_en user comment colour size sort order index hash",
    "stats_url quiet_hours reasoning mile stone heights_cm folds title_en kicked dated linked staff started",
    "ended source_system target_system from_date to_date filed filer texture context sub_total tones_used",
    "milestone_date variant_count disabled_by hidden_by"
  ),
  " "
)[[1L]]

describe("near_name() on ordinary column names", {
  it("takes none of them for a column of any table", {
    for (table in map_table_names) {
      known <- used_columns(table)
      meant <- Filter(function(name) any(vapply(known, near_name, NA, name = name)), setdiff(ordinary_names, known))
      expect_identical(meant, character(), info = table)
    }
  })

  it("still takes real typos for the column meant", {
    typos <- list(
      label = c("lable", "Label", "labels", "labell", "llabel"),
      status = c("stauts", "Status", "statsu", "sttatus", "statuss"),
      hidden = c("hiden", "hiddden", "hidde_n", "hidedn"),
      width = c("widht", "widdth", "Width"),
      height = c("heigth", "hieght"),
      stage = c("satge", "stagge", "Stages"),
      milestone = c("milestne", "milstone", "mileston"),
      disabled = c("disabed", "disable", "diasbled"),
      variants = c("varants", "varaints", "variant"),
      colour_from = c("color_from", "colourfrom"),
      snippet_lines = c("snippet_lins", "Snippet Lines")
    )
    for (target in names(typos)) {
      for (name in typos[[target]]) {
        expect_true(near_name(name, target), info = paste(name, target))
      }
    }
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

  it("is still the data error when a column holds a brace, offered for a rename or not", {
    # Columns that the hint offers, braces and all
    cards <- data.frame(label = "A", lane = "l", check.names = FALSE, "{task_id" = "a", state = "done")
    expect_match(refusal(board_map(cards)), "{task_id", fixed = TRUE)
    cards <- data.frame(id = "a", label = "A", lane = "l", stage = "s")
    stages <- data.frame(label = "S", check.names = FALSE, "run}_id" = "s", day = "2026-03-02")
    expect_match(refusal(date_map(cards, stages)), "run}_id", fixed = TRUE)
    cards <- data.frame(label = "A", stage = "s", lane = "l", check.names = FALSE, "{task_id" = "a")
    expect_match(refusal(stage_map(cards)), "{task_id", fixed = TRUE)
    # And one it does not offer
    cards <- data.frame(id = "a", label = "A", lane = "l", check.names = FALSE, "status{" = "done")
    expect_match(refusal(board_map(cards)), "needs a status", fixed = TRUE)
  })

  it("names every required column a board or a dates map lacks that has a likely rename", {
    cards <- data.frame(key = "a", card_id = "a", Name = "A", team_lane = "l", Lane = "l", state = "done")
    code <- "list(cards = c(id = \"card_id\", label = \"Name\", lane = \"Lane\", status = \"state\"))"
    expect_match(refusal(board_map(cards)), code, fixed = TRUE)
    cards <- data.frame(id = "a", label = "A", lane = "l", stage = "s")
    stages <- data.frame(stage_id = "s", title = "S", Day = "2026-03-02")
    code <- "list(stages = c(id = \"stage_id\", label = \"title\", date = \"Day\"))"
    expect_match(refusal(date_map(cards, stages)), code, fixed = TRUE)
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
    out <- unsent(two(Status = "done", subtitle_ = "x"))
    expect_length(out$messages, 1L)
    expect_match(out$messages, "These columns of cards are not sent to the map: Status and subtitle_.", fixed = TRUE)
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

  it("is named with its new name when it is a card's old sub column", {
    out <- unsent(two(sub = "Ana"))
    expect_length(out$messages, 1L)
    expect_match(out$messages, "The map reads sub as subtitle now.", fixed = TRUE)
    expect_null(data_of(out$value)$cards[[1]]$subtitle)
  })

  it("is named whatever it is called in changes, which only changes cards", {
    map <- two()
    moments <- data.frame(id = "p", label = "P")
    changes <- data.frame(moment = "p", card = "a", sub = "Bo", note = "n")
    out <- unsent(add_moments(map, moments, changes = changes))
    expect_length(out$messages, 1L)
    expect_match(out$messages, "These columns of changes are not sent to the map: sub and note.", fixed = TRUE)
    expect_match(out$messages, "A moment changes a card through the columns moment, card, status", fixed = TRUE)
    expect_identical(names(data_of(out$value)$changes[[1]]), c("moment", "card"))
  })

  it("passes over the column focus_column asked for where it is sent, and nowhere else", {
    expect_length(unsent(two(Status = "x"))$messages, 1L)
    cards <- data.frame(id = "a", label = "A", stage = "s", lane = "l", Status = "x")
    expect_length(unsent(stage_map(cards, focus_column = "Status"))$messages, 0L)
    map <- stage_map(cards, focus_column = "Status")
    expect_length(unsent(add_links(map, data.frame(from = "a", to = "a", Status = "y")))$messages, 0L)
    # changes and zones are not sent the focus_column column, so it is mentioned there as any other
    moments <- data.frame(id = "p", label = "P")
    out <- unsent(add_moments(map, moments, changes = data.frame(moment = "p", card = "a", Status = "y")))
    expect_match(out$messages, "This column of changes is not sent to the map: Status.", fixed = TRUE)
    toned <- stage_map(
      data.frame(id = "a", label = "A", stage = "s", lane = "l", Tone = "x", zone = "z"),
      focus_column = "Tone"
    )
    out <- unsent(add_zones(toned, data.frame(id = "z", label = "Z", Tone = "y")))
    expect_match(out$messages, "of zones is not sent", fixed = TRUE)
  })

  it("leaves a reserved name to its own message, whatever table it is in", {
    # Given a registry that reserves a name of changes, where every unread column is otherwise mentioned
    local_mocked_bindings(reserved_in = function(table) if (identical(table, "changes")) "note" else character())
    changes <- data.frame(moment = "p", card = "a", note = "n", extra = "e")
    out <- suppressMessages(
      unsent(add_moments(two(), data.frame(id = "p", label = "P"), changes = changes)),
      classes = "stagemap_message_reserved_column"
    )
    expect_match(out$messages, "This column of changes is not sent to the map: extra.", fixed = TRUE)
  })

  it("is a message of the package's class", {
    expect_message(two(Status = "x"), class = "stagemap_message")
  })

  it("checks its arguments", {
    expect_error(inform_unsent_columns("cards"), "tables")
    expect_error(inform_unsent_columns(list(), focus_column = 1), "focus_column")
  })
})

describe("a column the map reads under a new name", {
  said <- function(expr) {
    seen <- character()
    withCallingHandlers(expr, stagemap_message_unsent_column = function(cnd) {
      seen <<- c(seen, cli::ansi_strip(conditionMessage(cnd)))
      rlang::cnd_muffle(cnd)
    })
    paste(seen, collapse = "\n")
  }
  cards <- data.frame(id = c("a", "b"), label = "A", stage = "s", lane = "l")

  it("names the new column for each old one, in every table that had it", {
    stages <- data.frame(id = "s", label = "S", kicker = "K", file = "f", code = "x", code_lines = "1")
    message <- said(stage_map(cards, stages = stages))
    for (pair in list(
      c("kicker", "overline"),
      c("file", "snippet_title"),
      c("code", "snippet"),
      c("code_lines", "snippet_lines")
    )) {
      expect_match(message, sprintf("The map reads %s as %s now", pair[[1]], pair[[2]]), fixed = TRUE)
    }
    map <- suppressMessages(stage_map(cards))
    expect_match(
      said(add_zones(map, data.frame(id = "z", label = "Z", note = "n"))),
      "reads note as text",
      fixed = TRUE
    )
    expect_match(
      said(add_links(map, data.frame(from = "a", to = "b", step = "m"))),
      "reads step as moment",
      fixed = TRUE
    )
    moments <- data.frame(id = "m", label = "M", kicker = "K")
    changes <- data.frame(step = "m", card = "a")
    expect_error(said(add_moments(map, moments, changes = changes)))
    expect_match(said(add_moments(map, moments)), "reads kicker as overline", fixed = TRUE)
  })

  it("says nothing of an old name when the table has the new column too", {
    stages <- data.frame(id = "s", label = "S", overline = "O", kicker = "K")
    expect_identical(said(stage_map(cards, stages = stages)), "")
  })
})
