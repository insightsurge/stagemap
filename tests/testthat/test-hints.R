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
  })

  it("finds no extra letter in the same word or an unrelated one", {
    expect_null(one_letter_extra("abc", "abc"))
    expect_null(one_letter_extra("abcd", "xyz"))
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
})

describe("an error about a missing column", {
  it("gives the column_names that renames the likely columns, and the call it gives works", {
    # `title` is a word the hint suggests for `label`, but the map never takes on its own
    cards <- data.frame(task_id = "a", title = "A", stage_id = "s", lane = "l")
    message <- refusal(stage_map(cards))
    code <- "column_names = list(cards = c(id = \"task_id\", label = \"title\", stage = \"stage_id\"))"
    expect_match(message, code, fixed = TRUE)
    fixed <- list(cards = c(id = "task_id", label = "title", stage = "stage_id"))
    expect_s3_class(stage_map(cards, column_names = fixed), "stagemap_widget")
  })

  it("does the same for a layer's tables", {
    message <- refusal(add_links(two(), data.frame(source_id = "a", target_id = "b")))
    expect_match(message, "column_names = list(links = c(from = \"source_id\", to = \"target_id\"))", fixed = TRUE)
  })

  it("is still the data error when a column holds a brace, offered for a rename or not", {
    # Columns that the hint offers, braces and all
    cards <- data.frame(id = "a", label = "A", lane = "l", stage = "s")
    stages <- data.frame(label = "S", check.names = FALSE, "run}_id" = "s", day = "2026-03-02")
    expect_match(refusal(date_map(cards, stages)), "run}_id", fixed = TRUE)
    cards <- data.frame(label = "A", stage = "s", lane = "l", check.names = FALSE, "{task_id" = "a")
    expect_match(refusal(stage_map(cards)), "{task_id", fixed = TRUE)
  })

  it("names every required column a dates map lacks that has a likely rename", {
    cards <- data.frame(id = "a", label = "A", lane = "l", stage = "s")
    stages <- data.frame(stage_id = "s", title = "S", Day = "2026-03-02")
    code <- "list(stages = c(id = \"stage_id\", label = \"title\", date = \"Day\"))"
    expect_match(refusal(date_map(cards, stages)), code, fixed = TRUE)
  })

  it("says nothing of renaming when no column is likely", {
    message <- refusal(stage_map(data.frame(id = "a", stage = "s", lane = "l")))
    expect_no_match(message, "column_names", fixed = TRUE)
    expect_null(column_rename_hint(list(options = list()), sm_spec()$fields))
    # A table that is no data frame, and one the fields say nothing of, are passed over
    expect_null(column_rename_hint(list(cards = "none"), sm_spec()$fields))
    expect_null(column_rename_hint(list(cards = data.frame(task_id = "a")), list(cards = list())))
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

# The value of `expr` and the messages that name columns picked up by their own names, each on one line.
picked <- function(expr) {
  seen <- character()
  value <- withCallingHandlers(expr, stagemap_message_used_column = function(cnd) {
    seen <<- c(seen, cli::ansi_strip(conditionMessage(cnd)))
    rlang::cnd_muffle(cnd)
  })
  list(value = value, messages = gsub("\\s+", " ", seen))
}

describe("a column picked up by its own name", {
  own <- data.frame(id = c("a", "b"), name = c("Draw", "Check"), phase = c("Collect", "Test"), team = "Lab")

  it("draws a map from name, phase and team, and says once which columns it used", {
    # Given cards with none of label, stage and lane
    out <- picked(stage_map(own))
    # Then one message names all three, and the map holds them under its own names
    expect_length(out$messages, 1L)
    for (part in c("name as label", "phase as stage", "team as lane", "cards", "column_names")) {
      expect_match(out$messages, part, fixed = TRUE)
    }
    expect_identical(sm_tables(out$value)$cards$label, c("Draw", "Check"))
    expect_identical(sm_tables(out$value)$stages$id, c("Collect", "Test"))
    expect_identical(sm_tables(out$value)$lanes$id, "Lab")
  })

  it("gives the column_names that chooses the same columns, which draws the same map without a word", {
    out <- picked(stage_map(own))
    code <- "column_names = list(cards = c(label = \"name\", stage = \"phase\", lane = \"team\"))"
    expect_match(out$messages, code, fixed = TRUE)
    again <- picked(stage_map(own, column_names = list(cards = c(label = "name", stage = "phase", lane = "team"))))
    expect_length(again$messages, 0L)
    expect_identical(again$value$x$data, out$value$x$data)
  })

  it("takes the columns of a table with no rows too, without a word, so a filtered pipeline still draws", {
    out <- picked(stage_map(own[0L, ]))
    expect_length(out$messages, 0L)
    expect_identical(names(sm_tables(out$value)$cards), c("id", "label", "stage", "lane"))
  })

  it("reads the word in any capitals and with separators", {
    cards <- data.frame(id = "a", Name = "A", PHASE = "s", te_am = "l")
    expect_identical(names(sm_tables(picked(stage_map(cards))$value)$cards), c("id", "label", "stage", "lane"))
  })

  it("never replaces a column the table has", {
    cards <- data.frame(id = "a", label = "A", name = "other", stage = "s", phase = "p", lane = "l")
    out <- picked(stage_map(cards))
    expect_length(out$messages, 0L)
    expect_identical(sm_tables(out$value)$cards$name, "other")
    expect_identical(sm_tables(out$value)$cards$label, "A")
  })

  it("lets the user's column_names win", {
    cards <- data.frame(id = "a", name = "picked", heading = "chosen", stage = "s", lane = "l")
    out <- picked(stage_map(cards, column_names = list(cards = c(label = "heading"))))
    expect_length(out$messages, 0L)
    expect_identical(sm_tables(out$value)$cards$label, "chosen")
    expect_identical(sm_tables(out$value)$cards$name, "picked")
  })

  it("does not take the column focus_column names", {
    cards <- data.frame(id = "a", label = "A", stage = "s", team = "Lab")
    expect_match(refusal(stage_map(cards, focus_column = "team")), "lane", fixed = TRUE)
  })

  it("leaves a relay's team column alone, since a relay needs no lane", {
    cards <- data.frame(id = "a", name = "A", phase = "s", team = "Lab")
    out <- picked(relay_map(cards, data.frame(id = "s", name = "S")))
    expect_length(out$messages, 1L)
    expect_no_match(out$messages, "lane", fixed = TRUE)
    expect_identical(sm_tables(out$value)$cards$team, "Lab")
    expect_identical(sm_tables(out$value)$stages$label, "S")
  })

  it("works the same through date_map(), for the cards and the stages", {
    stages <- data.frame(id = c("Collect", "Test"), name = c("C", "T"), date = c("2026-03-02", "2026-03-03"))
    out <- picked(date_map(own, stages))
    expect_length(out$messages, 1L)
    expect_identical(sm_tables(out$value)$stages$label, c("C", "T"))
    expect_identical(sm_tables(out$value)$cards$lane, c("Lab", "Lab"))
  })

  it("names each table it renamed, in the one message", {
    out <- picked(stage_map(own, data.frame(id = c("Collect", "Test"), name = c("C", "T"))))
    expect_length(out$messages, 1L)
    expect_match(out$messages, "stages", fixed = TRUE)
    expect_match(out$messages, "cards", fixed = TRUE)
  })

  it("leaves a word that two columns hold, a word it only suggests and a close spelling to the error", {
    two_names <- data.frame(id = "a", name = "A", NAME = "B", stage = "s", lane = "l")
    expect_match(refusal(stage_map(two_names)), "label", fixed = TRUE)
    titled <- data.frame(id = "a", title = "A", stage = "s", lane = "l")
    expect_match(refusal(stage_map(titled)), "label = \"title\"", fixed = TRUE)
    near <- data.frame(id = "a", label = "A", Stage = "s", lane = "l")
    expect_match(refusal(stage_map(near)), "stage = \"Stage\"", fixed = TRUE)
  })

  it("leaves the word alone where the hint ranks another column first, and the error offers that column", {
    # A near spelling or <column>_id comes before a word, in the hint and here alike
    cases <- list(
      list(data.frame(id = "a", label = "L", stage_id = "S1", phase = "P1", lane = "l"), "stage = \"stage_id\""),
      list(data.frame(id = "a", Label = "L", name = "N", stage = "s", lane = "l"), "label = \"Label\""),
      list(data.frame(id = "a", label = "L", Stage = "S", phase = "P", lane = "l"), "stage = \"Stage\""),
      list(data.frame(id = "a", label = "L", stage = "s", Lane = "L", team = "T"), "lane = \"Lane\""),
      list(data.frame(id = "a", label = "L", stage = "s", lane_id = "L", team = "T"), "lane = \"lane_id\"")
    )
    for (case in cases) {
      expect_match(refusal(stage_map(case[[1L]])), case[[2L]], fixed = TRUE)
    }
    map <- stage_map(data.frame(id = c("a", "b"), label = "L", stage = "s", lane = "l"))
    links <- data.frame(from_id = "a", source = "b", to = "a")
    expect_match(refusal(add_links(map, links)), "from = \"from_id\"", fixed = TRUE)
  })

  it("still needs an id column", {
    cards <- data.frame(name = "A", phase = "s", team = "l")
    picked(expect_match(refusal(stage_map(cards)), "`cards` needs a column `id`", fixed = TRUE))
  })

  it("picks up source and target for add_links(), and name for every other layer's table", {
    map <- picked(stage_map(own))$value
    links <- picked(add_links(map, data.frame(source = "a", target = "b"), kinds = NULL))
    expect_match(links$messages, "source as from", fixed = TRUE)
    expect_identical(sm_tables(links$value)$links$to, "b")
    kinded <- picked(add_links(
      map,
      data.frame(from = "a", to = "b", kind = "k"),
      kinds = data.frame(id = "k", name = "Next")
    ))
    expect_identical(sm_tables(kinded$value)$kinds$label, "Next")
    zoned <- picked(add_zones(map, data.frame(id = "z", name = "Zone")))
    expect_identical(sm_tables(zoned$value)$zones$label, "Zone")
    played <- picked(add_moments(map, data.frame(id = "one", name = "One")))
    expect_identical(sm_tables(played$value)$moments$label, "One")
    varied <- picked(add_variants(map, data.frame(id = "v", name = "V")))
    expect_identical(sm_tables(varied$value)$variants$label, "V")
  })

  it("says nothing for a layer's table with no rows", {
    map <- picked(stage_map(own))$value
    out <- picked(add_links(map, data.frame(source = character(), target = character())))
    expect_length(out$messages, 0L)
  })

  it("does not take a links column focus_column names", {
    map <- picked(stage_map(cbind(own, source = "x"), focus_column = "source"))$value
    expect_match(refusal(add_links(map, data.frame(source = "a", to = "b"))), "from", fixed = TRUE)
  })

  it("writes code with the map's names, which says nothing when it runs", {
    map <- picked(stage_map(own))$value
    again <- picked(run_code(sm_code(map)))
    expect_length(again$messages, 0L)
    expect_identical(again$value$x$data, map$x$data)
  })
})

describe("used_column_words_help()", {
  it("lists the words the map takes, and none it only suggests", {
    help <- used_column_words_help()
    for (pair in c("`name` for `label`", "`phase` for `stage`", "`team` for `lane`", "`source` for `from`")) {
      expect_match(help, pair, fixed = TRUE)
    }
    expect_match(help, " and `target` for `to`$")
    expect_no_match(help, "title|state|day")
  })
})
