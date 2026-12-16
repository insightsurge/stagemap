describe("sm_spec()", {
  it("reads the engine's contract: the names, the fields, the commands and the events", {
    spec <- sm_spec()
    contract <- kit_contract()
    expect_identical(spec$name, contract$visual)
    expect_identical(spec$global, contract$global)
    expect_identical(spec$prefix, contract$prefix)
    expect_identical(spec$version, contract$version)
    expect_identical(spec$commands, as.character(unlist(contract$commands)))
    expect_identical(spec$events, as.character(unlist(contract$events)))
    expect_identical(spec$files, as.character(unlist(contract$files)))
  })
})

describe("sm_read()", {
  it("says which file is missing from the package", {
    expect_error(sm_read("no-such-file.json"), "no-such-file.json", fixed = TRUE)
  })
})

describe("normalise_field()", {
  it("keeps the type, the requirement, the allowed values, the default and the nested fields", {
    field <- normalise_field(list(
      type = "list",
      required = TRUE,
      fields = list(kind = list(type = "enum", values = list("a", "b"), default = "a"))
    ))
    expect_true(field$required)
    expect_identical(field$fields$kind$values, c("a", "b"))
    expect_identical(field$fields$kind$default, "a")
    expect_false(field$fields$kind$required)
    expect_null(field$fields$kind$fields)
  })
})

describe("normalise_field() on the contract's conditions and mixed values", {
  it("keeps required_unless, and the TRUE and FALSE of a set of values apart as flags", {
    field <- normalise_field(list(
      type = "enum",
      required = TRUE,
      required_unless = list(layout = "relay"),
      values = list("aligned", TRUE, FALSE)
    ))
    expect_identical(field$required_unless, list(layout = "relay"))
    expect_identical(field$values, c("aligned", "TRUE", "FALSE"))
    expect_identical(field$flags, c(TRUE, FALSE))
    expect_length(normalise_field(list(type = "enum", values = list("a")))$flags, 0L)
    expect_null(normalise_field(list(type = "id"))$values)
  })
})

describe("sm_required_for()", {
  fields <- list(
    lanes = list(type = "list", required = TRUE, required_unless = list(layout = "relay"), fields = NULL),
    cards = list(
      type = "list",
      required = FALSE,
      fields = list(
        lane = list(type = "id", required = TRUE, required_unless = list(layout = "relay")),
        id = list(type = "id", required = TRUE)
      )
    )
  )

  it("makes a field optional, at any depth, where the options match its condition", {
    out <- sm_required_for(fields, list(layout = "relay"))
    expect_false(out$lanes$required)
    expect_false(out$cards$fields$lane$required)
    expect_true(out$cards$fields$id$required)
  })

  it("leaves it required where they do not, or say nothing", {
    for (options in list(list(layout = "grid"), list(), NULL)) {
      out <- sm_required_for(fields, options)
      expect_true(out$lanes$required)
      expect_true(out$cards$fields$lane$required)
    }
  })

  it("does so for every condition of the engine's contract", {
    out <- sm_required_for(sm_spec()$fields, list(layout = "relay"))
    expect_false(out$lanes$required)
    expect_false(out$cards$fields$lane$required)
    expect_true(sm_required_for(sm_spec()$fields, list(layout = "grid"))$lanes$required)
  })

  it("checks its arguments", {
    expect_error(sm_required_for("x", NULL), "fields")
    expect_error(sm_required_for(fields, "relay"), "options")
  })
})

describe("local_spec()", {
  it("changes the spec for one test and puts it back", {
    before <- sm_spec()$commands
    local({
      local_spec(list(commands = "select"))
      expect_identical(sm_spec()$commands, "select")
    })
    expect_identical(sm_spec()$commands, before)
  })
})

describe("sm_icon_names()", {
  it("reads the names of the engine's icons from its script, each once", {
    names <- sm_icon_names()
    expect_gt(length(names), 20L)
    expect_identical(anyDuplicated(names), 0L)
    expect_true(all(c("lock", "check", "x", "file-text", "triangle-alert") %in% names))
    expect_true(all(grepl("^[a-z0-9-]+$", names)))
  })
})
