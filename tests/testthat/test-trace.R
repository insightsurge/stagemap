# Shared synthetic requirements, tests and results, with one isolated requirement.
trace_map <- function() {
  stage_map(
    cards = data.frame(
      id = c("R1", "R2", "T1", "T2", "X1", "R3"),
      label = c("First requirement", "Second requirement", "First test", "Second test", "Result", "Isolated"),
      stage = c("Requirement", "Requirement", "Test", "Test", "Result", "Requirement"),
      lane = c("L1", "L2", "L1", "L2", "L1", "L2"),
      extra = seq_len(6L)
    )
  ) |>
    add_links(
      data.frame(
        from = c("R1", "R2", "T1", "T2"),
        to = c("T1", "T2", "X1", "X1"),
        kind = c("verifies", "verifies", "produces", "produces")
      ),
      kinds = data.frame(
        id = c("verifies", "produces"),
        label = c("Verifies", "Produces")
      )
    )
}

describe("sm_trace()", {
  it("follows downstream and upstream walks and orders rows by distance then card order", {
    map <- trace_map()
    down <- sm_trace(map, "R1")
    expect_identical(down$id, c("R1", "T1", "X1"))
    expect_identical(down$label, c("First requirement", "First test", "Result"))
    expect_identical(down$stage, c("Requirement", "Test", "Result"))
    expect_identical(down$lane, c("L1", "L1", "L1"))
    expect_identical(down$direction, c("start", "downstream", "downstream"))
    expect_identical(down$distance, 0:2)
    expect_identical(down$through, c(NA_character_, "R1", "T1"))
    expect_identical(down$kind, c(NA_character_, "verifies", "produces"))
    expect_identical(sm_trace(map, "R1", direction = "downstream"), down)
    expect_identical(sm_trace(map, "R1", direction = c("downstream", "upstream", "both")), down)

    up <- sm_trace(map, "X1", direction = "upstream")
    expect_identical(up$id, c("X1", "T1", "T2", "R1", "R2"))
    expect_identical(up$direction, c("start", "upstream", "upstream", "upstream", "upstream"))
    expect_identical(up$distance, c(0L, 1L, 1L, 2L, 2L))
    expect_identical(up$through, c(NA_character_, "X1", "X1", "T1", "T2"))
    expect_identical(up$kind, c(NA_character_, "produces", "produces", "verifies", "verifies"))
    expect_identical(
      names(up),
      c("id", "label", "stage", "lane", "direction", "distance", "through", "kind")
    )
    expect_identical(class(up), "data.frame")
    expect_identical(rownames(up), as.character(seq_len(5L)))
  })

  it("runs upstream and downstream walks apart for direction = 'both' without zigzagging", {
    map <- trace_map()
    both <- sm_trace(map, "T1", direction = "both")
    expect_identical(both$id, c("T1", "R1", "X1"))
    expect_identical(both$direction, c("start", "upstream", "downstream"))
    expect_identical(both$distance, c(0L, 1L, 1L))
    expect_identical(both$through, c(NA_character_, "T1", "T1"))
    expect_identical(both$kind, c(NA_character_, "verifies", "produces"))
  })

  it("handles several start ids, keeping card order at distance 0 and preferring start over link distance", {
    map <- trace_map()
    multi <- sm_trace(map, c("X1", "R1"))
    expect_identical(multi$id, c("R1", "X1", "T1"))
    expect_identical(multi$direction, c("start", "start", "downstream"))
    expect_identical(multi$distance, c(0L, 0L, 1L))
    expect_identical(multi$through, c(NA_character_, NA_character_, "R1"))
    expect_identical(sm_trace(map, c("R1", "R1")), sm_trace(map, "R1"))

    # A card between two start cards gets both walks: tie on distance favours downstream.
    between <- sm_trace(map, c("R1", "X1"), direction = "both")
    expect_identical(between$id, c("R1", "X1", "T1", "T2", "R2"))
    expect_identical(between$direction, c("start", "start", "both", "upstream", "upstream"))
    expect_identical(between$distance, c(0L, 0L, 1L, 1L, 2L))
    expect_identical(between$through, c(NA_character_, NA_character_, "R1", "X1", "T2"))
    expect_identical(between$kind, c(NA_character_, NA_character_, "verifies", "produces", "verifies"))

    # Asymmetric distance between two start cards picks the shorter walk for through and kind.
    chain <- stage_map(
      cards = data.frame(
        id = c("S1", "M1", "M2", "S2"),
        label = c("S1", "M1", "M2", "S2"),
        stage = "S",
        lane = "L"
      )
    ) |>
      add_links(
        data.frame(
          from = c("S1", "M1", "M2"),
          to = c("M1", "M2", "S2"),
          kind = c("k1", "k2", "k3")
        ),
        kinds = data.frame(id = c("k1", "k2", "k3"), label = c("K1", "K2", "K3"))
      )
    asym <- sm_trace(chain, c("S1", "S2"), direction = "both")
    expect_identical(asym$id, c("S1", "S2", "M1", "M2"))
    expect_identical(asym$direction, c("start", "start", "both", "both"))
    expect_identical(asym$distance, c(0L, 0L, 1L, 1L))
    expect_identical(asym$through, c(NA_character_, NA_character_, "S1", "S2"))
    expect_identical(asym$kind, c(NA_character_, NA_character_, "k1", "k3"))
  })

  it("handles loops in single-direction and both-direction walks", {
    loop <- stage_map(
      cards = data.frame(
        id = c("A", "B", "C"),
        label = c("A", "B", "C"),
        stage = c("S1", "S2", "S3"),
        lane = "L"
      )
    ) |>
      add_links(
        data.frame(
          from = c("A", "B", "C"),
          to = c("B", "C", "A"),
          kind = c("ab", "bc", "ca")
        ),
        kinds = data.frame(id = c("ab", "bc", "ca"), label = c("AB", "BC", "CA"))
      )
    expect_identical(sm_trace(loop, "A", max_distance = 1)$id, c("A", "B"))
    expect_identical(sm_trace(loop, "A")$id, c("A", "B", "C"))
    expect_identical(sm_trace(loop, "A")$direction, c("start", "downstream", "downstream"))
    expect_identical(sm_trace(loop, "A")$distance, 0:2)

    both <- sm_trace(loop, "A", direction = "both")
    expect_identical(both$id, c("A", "B", "C"))
    expect_identical(both$direction, c("start", "both", "both"))
    expect_identical(both$distance, c(0L, 1L, 1L))
    expect_identical(both$through, c(NA_character_, "A", "A"))
    expect_identical(both$kind, c(NA_character_, "ab", "ca"))

    # Max distance 1 stops each walk before it reaches the other card.
    near <- sm_trace(loop, "A", direction = "both", max_distance = 1)
    expect_identical(near$direction, c("start", "downstream", "upstream"))

    # Two-node loop and side branch.
    two_loop <- stage_map(
      cards = data.frame(id = c("A", "B", "C"), label = c("A", "B", "C"), stage = "S", lane = "L")
    ) |>
      add_links(data.frame(from = c("A", "B", "C"), to = c("B", "A", "B")))
    expect_identical(sm_trace(two_loop, "A")$id, c("A", "B"))
    expect_identical(sm_trace(two_loop, "C")$id, c("C", "B", "A"))
    expect_identical(sm_trace(two_loop, "A", direction = "upstream")$id, c("A", "B", "C"))
    both_two <- sm_trace(two_loop, "A", direction = "both")
    expect_identical(both_two$id, c("A", "B", "C"))
    expect_identical(both_two$direction, c("start", "both", "upstream"))
  })

  it("limits link kinds and max_distance, handles empty ids and maps without links", {
    map <- trace_map()
    expect_identical(sm_trace(map, "R1", kinds = "verifies")$id, c("R1", "T1"))
    expect_identical(sm_trace(map, "R1", kinds = "produces")$id, "R1")
    expect_identical(sm_trace(map, "R1", kinds = c("verifies", "produces")), sm_trace(map, "R1"))
    expect_identical(sm_trace(map, "R1", kinds = character())$id, "R1")
    expect_identical(sm_trace(map, "R1", max_distance = 1)$id, c("R1", "T1"))
    expect_identical(sm_trace(map, "R1", max_distance = 2), sm_trace(map, "R1"))

    start <- sm_trace(map, "R1", max_distance = 0)
    expect_identical(start$id, "R1")
    expect_identical(start$direction, "start")
    expect_identical(start$distance, 0L)
    expect_identical(start$through, NA_character_)
    expect_identical(start$kind, NA_character_)

    expect_identical(sm_trace(map, "R3")$id, "R3")

    unlinked <- stage_map(cards = sm_widget_data(map)$cards)
    expect_identical(sm_trace(unlinked, "R1")$id, "R1")
    expect_identical(sm_trace(unlinked, c("R1", "R2"))$id, c("R1", "R2"))

    with_unused <- stage_map(cards = sm_widget_data(map)$cards) |>
      add_links(
        data.frame(from = c("R1", "T1"), to = c("T1", "X1"), kind = c("only", NA)),
        kinds = data.frame(id = c("only", "unused"), label = c("Only", "Unused"))
      )
    expect_identical(sm_trace(with_unused, "R1", kinds = "unused")$id, "R1")
    expect_identical(sm_trace(with_unused, "R1", kinds = "only")$id, c("R1", "T1"))
    expect_identical(sm_trace(with_unused, "R1")$kind, c(NA_character_, "only", NA_character_))

    empty_map <- stage_map(
      cards = data.frame(id = character(), label = character(), stage = character(), lane = character())
    )
    expect_identical(nrow(sm_trace(empty_map, NULL)), 0L)
    expect_identical(nrow(sm_unlinked(empty_map)), 0L)

    # NULL and zero-length ids return an empty result with the same columns and types.
    empty_null <- sm_trace(map, NULL)
    empty_char <- sm_trace(map, character(0))
    expect_identical(nrow(empty_null), 0L)
    expect_identical(empty_null, empty_char)
    expect_identical(sm_trace(map, integer(0)), empty_null)
    expect_identical(
      names(empty_null),
      c("id", "label", "stage", "lane", "direction", "distance", "through", "kind")
    )
    expect_type(empty_null$distance, "integer")
    expect_type(empty_null$through, "character")
    expect_identical(rownames(empty_null), character(0))
  })

  it("uses the first link in links order for ties regardless of card order", {
    map <- stage_map(
      cards = data.frame(id = c("A", "B", "C", "D"), label = c("A", "B", "C", "D"), stage = "S", lane = "L")
    ) |>
      add_links(
        data.frame(
          from = c("A", "A", "C", "B", "A"),
          to = c("B", "C", "D", "D", "B"),
          kind = c("first", "first", "winner", "later", "later")
        ),
        kinds = data.frame(id = c("first", "winner", "later"), label = c("First", "Winner", "Later"))
      )
    result <- sm_trace(map, "A")
    expect_identical(result$id, c("A", "B", "C", "D"))
    expect_identical(result$distance, c(0L, 1L, 1L, 2L))
    expect_identical(result$through, c(NA_character_, "A", "A", "C"))
    expect_identical(result$kind, c(NA_character_, "first", "first", "winner"))
    up <- sm_trace(map, "D", direction = "upstream")
    expect_identical(up$through, c(NA_character_, "D", "D", "B"))
    expect_identical(up$kind, c(NA_character_, "later", "winner", "first"))
    expect_identical(sm_trace(map, "A", direction = "both")$kind, result$kind)
  })

  it("orders rows at the same distance by card order, not by the order of links", {
    map <- stage_map(
      cards = data.frame(id = c("A", "B", "C"), label = c("A", "B", "C"), stage = "S", lane = "L")
    ) |>
      add_links(data.frame(from = c("A", "A"), to = c("C", "B")))
    expect_identical(sm_trace(map, "A")$id, c("A", "B", "C"))
    expect_identical(sm_trace(map, "A")$through, c(NA_character_, "A", "A"))
    expect_identical(sm_trace(map, "A")$distance, c(0L, 1L, 1L))
  })

  it("gives a 'both' card one row, so through does not say which way its link runs", {
    cards <- data.frame(id = c("s", "x", "b", "d"), label = c("S", "X", "B", "D"), stage = "st", lane = "l")
    map <- add_links(
      stage_map(cards = cards),
      data.frame(from = c("s", "x", "b", "b"), to = c("x", "b", "s", "d"))
    )
    both <- sm_trace(map, "s", direction = "both")
    expect_identical(both$id, c("s", "x", "b", "d"))
    expect_identical(both$direction, c("start", "both", "both", "downstream"))
    # x is reached by the link s -> x and b by the link b -> s: both rows read "through s, distance 1".
    expect_identical(both$through, c(NA_character_, "s", "s", "b"))
    expect_identical(both$distance, c(0L, 1L, 1L, 3L))
    # d is 3 links from s (s -> x -> b -> d), though b is 1 link from s in its own row.
    expect_identical(sm_trace(map, "s")$distance, c(0L, 1L, 2L, 3L))
    expect_identical(sm_trace(map, "s")$through, c(NA_character_, "s", "x", "b"))
  })

  it("accepts numeric ids and compares them as text", {
    map <- stage_map(
      cards = data.frame(id = c(1, 2, 100000), label = c(10, 20, 30), stage = c(1, 2, 2), lane = c(1, 1, 2))
    ) |>
      add_links(
        data.frame(from = c(1, 2), to = c(2, 100000), kind = c(7, 8)),
        kinds = data.frame(id = c(7, 8), label = c("Seven", "Eight"))
      )
    res_num <- sm_trace(map, 1, kinds = c(7, 8))
    res_txt <- sm_trace(map, "1", kinds = c("7", "8"))
    expect_identical(res_num, res_txt)
    expect_identical(res_num$id, c("1", "2", "100000"))
    expect_identical(res_num$label, c("10", "20", "30"))
    expect_identical(res_num$stage, c("1", "2", "2"))
    expect_identical(res_num$lane, c("1", "1", "2"))
    expect_identical(res_num$through, c(NA_character_, "1", "2"))
    expect_identical(res_num$kind, c(NA_character_, "7", "8"))
  })

  it("rejects invalid maps, ids, directions, kinds and max_distance", {
    map <- trace_map()
    expect_error(sm_trace(), "map", class = "stagemap_error_widget")
    expect_error(sm_trace(ids = "R1"), "map", class = "stagemap_error_widget")
    expect_error(sm_trace(NULL, "R1"), "map", class = "stagemap_error_widget")
    expect_error(sm_trace(list(), "R1"), "map", class = "stagemap_error_widget")
    expect_error(sm_trace(map), "ids.*is missing", class = "stagemap_error_arg")

    for (bad in list(NA, NA_character_, NA_integer_, "", c("R1", NA), c("R1", ""), 1.5, Inf, TRUE, list("R1"))) {
      expect_error(sm_trace(map, bad), "ids")
    }
    err_id <- expect_error(sm_trace(map, "unknown-card"), "unknown-card", class = "stagemap_error_id")
    expect_match(conditionMessage(err_id), "Known card ids")

    empty_map <- stage_map(
      cards = data.frame(id = character(), label = character(), stage = character(), lane = character())
    )
    err_empty <- expect_error(sm_trace(empty_map, "R1"), "R1", class = "stagemap_error_id")
    expect_match(conditionMessage(err_empty), "The map has no cards.", fixed = TRUE)

    for (bad in list(NULL, 1, NA_character_, "", c("downstream", "upstream"))) {
      expect_error(sm_trace(map, "R1", direction = bad), "direction")
    }
    expect_error(sm_trace(map, "R1", direction = "sideways"), "direction")

    for (bad in list(NA, NA_character_, "", c("verifies", NA_character_), 1.5, TRUE)) {
      expect_error(sm_trace(map, "R1", kinds = bad), "kinds")
    }
    err_kind <- expect_error(sm_trace(map, "R1", kinds = "unknown-kind"), "unknown-kind", class = "stagemap_error_id")
    expect_match(conditionMessage(err_kind), "Known link kinds")
    expect_match(conditionMessage(err_kind), "verifies")
    expect_match(conditionMessage(err_kind), "produces")
    # Empty ids still validates kinds.
    expect_error(sm_trace(map, NULL, kinds = "unknown-kind"), "unknown-kind", class = "stagemap_error_id")

    for (bad in list(NULL, NA_real_, NaN, "one", c(1, 2), -1, -Inf)) {
      expect_error(sm_trace(map, "R1", max_distance = bad), "max_distance")
    }
    expect_error(sm_trace(map, "R1", max_distance = 1.5), "1.5", class = "stagemap_error")
    expect_error(sm_trace(map, "R1", extra = TRUE), "extra", class = "stagemap_error_dots")
    expect_error(sm_trace(map, "R1", "downstream"), "unnamed value", class = "stagemap_error_dots")
  })

  it("accepts factor ids and kinds as text", {
    map <- trace_map()
    expect_identical(sm_trace(map, factor("R1")), sm_trace(map, "R1"))
    expect_identical(
      sm_trace(map, factor("R1"), kinds = factor("verifies")),
      sm_trace(map, "R1", kinds = "verifies")
    )
    expect_error(sm_trace(map, factor(NA)), "ids")
    expect_error(sm_trace(map, factor("unknown-card")), "unknown-card", class = "stagemap_error_id")
  })

  it("names the function the user called in argument errors, with the label once", {
    map <- trace_map()
    call_name <- function(err) rlang::call_name(err$call)

    err <- expect_error(sm_trace(map, TRUE), "ids", class = "simpleError")
    expect_identical(call_name(err), "sm_trace")
    expect_no_match(conditionMessage(err), "ids (", fixed = TRUE)
    err <- expect_error(sm_trace(map, "R1", kinds = TRUE), "kinds", class = "simpleError")
    expect_identical(call_name(err), "sm_trace")
    expect_no_match(conditionMessage(err), "kinds (", fixed = TRUE)
    err <- expect_error(sm_trace(map, "R1", max_distance = "x"), "max_distance", class = "simpleError")
    expect_identical(call_name(err), "sm_trace")
    err <- expect_error(sm_trace(map, "R1", direction = "sideways"), "direction", class = "simpleError")
    expect_identical(call_name(err), "sm_trace")

    err <- expect_error(sm_trace(map), "ids.*is missing", class = "stagemap_error_arg")
    expect_s3_class(err, "stagemap_error")
    expect_identical(call_name(err), "sm_trace")
    err <- expect_error(sm_trace(map, "R1", max_distance = 1.5), "1.5", class = "stagemap_error_arg")
    expect_s3_class(err, "stagemap_error")
    expect_identical(call_name(err), "sm_trace")

    err <- expect_error(sm_unlinked(map, stages = TRUE, linked_to = "Test"), "stage", class = "simpleError")
    expect_identical(call_name(err), "sm_unlinked")
    expect_no_match(conditionMessage(err), "stage (", fixed = TRUE)
    err <- expect_error(sm_unlinked(map, stages = "Requirement", linked_to = TRUE), "linked_to", class = "simpleError")
    expect_identical(call_name(err), "sm_unlinked")
    err <- expect_error(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = TRUE),
      "kinds",
      class = "simpleError"
    )
    expect_identical(call_name(err), "sm_unlinked")

    err <- expect_error(sm_unlinked(), "map", class = "stagemap_error_widget")
    expect_identical(call_name(err), "sm_unlinked")
  })

  it("explains when a map has no known link kinds", {
    map <- stage_map(cards = sm_widget_data(trace_map())$cards)
    err <- expect_error(sm_trace(map, "R1", kinds = "unknown-kind"), "unknown-kind", class = "stagemap_error_id")
    expect_match(conditionMessage(err), "The map has no link kinds.", fixed = TRUE)
  })
})

describe("sm_unlinked() with no linked_to", {
  it("returns only cards at neither end of any link in card order", {
    map <- trace_map()
    orphans <- sm_unlinked(map)
    expect_identical(
      orphans,
      data.frame(id = "R3", label = "Isolated", stage = "Requirement", lane = "L2")
    )

    unlinked <- stage_map(cards = sm_widget_data(map)$cards)
    expect_identical(
      sm_unlinked(unlinked),
      data.frame(
        id = c("R1", "R2", "T1", "T2", "X1", "R3"),
        label = c("First requirement", "Second requirement", "First test", "Second test", "Result", "Isolated"),
        stage = c("Requirement", "Requirement", "Test", "Test", "Result", "Requirement"),
        lane = c("L1", "L2", "L1", "L2", "L1", "L2")
      )
    )

    self_loop <- stage_map(
      cards = data.frame(id = c(1, 2), label = c("One", "Two"), stage = "S", lane = "L")
    ) |>
      add_links(data.frame(from = 1, to = 1))
    expect_identical(sm_unlinked(self_loop), data.frame(id = "2", label = "Two", stage = "S", lane = "L"))
  })

  it("checks the map and rejects extra arguments", {
    expect_error(sm_unlinked(), "map", class = "stagemap_error_widget")
    expect_error(sm_unlinked(NULL), "map", class = "stagemap_error_widget")
    expect_error(sm_unlinked(list()), "map", class = "stagemap_error_widget")
    expect_error(sm_unlinked(trace_map(), extra = TRUE), "extra")
    expect_error(sm_unlinked(trace_map(), TRUE), class = "stagemap_error_dots")
  })
})

describe("sm_unlinked() with linked_to", {
  it("counts direct links in either direction and filters by kinds", {
    map <- trace_map()
    expect_identical(sm_unlinked(map, stages = "Requirement", linked_to = "Test")$id, "R3")
    expect_identical(sm_unlinked(map, stages = "Test", linked_to = "Requirement")$id, character())
    expect_identical(sm_unlinked(map, stages = "Requirement", linked_to = "Result")$id, c("R1", "R2", "R3"))
    expect_identical(sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = "verifies")$id, "R3")
    expect_identical(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = "produces")$id,
      c("R1", "R2", "R3")
    )
    expect_identical(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = c("verifies", "produces"))$id,
      "R3"
    )
    expect_identical(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = character())$id,
      c("R1", "R2", "R3")
    )
    expect_identical(sm_unlinked(map, stages = "Test", linked_to = "Requirement", kinds = "verifies")$id, character())

    with_unused <- stage_map(cards = sm_widget_data(map)$cards) |>
      add_links(
        data.frame(from = c("R1", "R2"), to = c("T1", "T2"), kind = c("verifies", NA)),
        kinds = data.frame(id = c("verifies", "unused"), label = c("Verifies", "Unused"))
      )
    expect_identical(
      sm_unlinked(with_unused, stages = "Requirement", linked_to = "Test", kinds = "unused")$id,
      c("R1", "R2", "R3")
    )
    expect_identical(
      sm_unlinked(with_unused, stages = "Requirement", linked_to = "Test", kinds = "verifies")$id,
      c("R2", "R3")
    )
    expect_identical(sm_unlinked(with_unused, stages = "Requirement", linked_to = "Test")$id, "R3")
  })

  it("accepts the same stage, numeric stages, empty stages and maps without links", {
    map <- stage_map(
      cards = data.frame(id = c(1, 2, 3), label = c("A", "B", "C"), stage = 10, lane = 1),
      stages = data.frame(id = c(10, 20), label = c("Ten", "Twenty"))
    ) |>
      add_links(data.frame(from = 2, to = 1))
    expect_identical(sm_unlinked(map, stages = 10, linked_to = 10)$id, "3")
    expect_identical(sm_unlinked(map, stages = "10", linked_to = "10")$id, "3")
    expect_identical(sm_unlinked(map, stages = 20, linked_to = 10)$id, character())
    expect_identical(sm_unlinked(map, stages = 10, linked_to = 20)$id, c("1", "2", "3"))

    # Empty stage from factor levels when `stages` is omitted.
    factor_map <- stage_map(
      cards = data.frame(
        id = c("A", "B"),
        label = c("A", "B"),
        stage = factor("Requirement", levels = c("Requirement", "Empty")),
        lane = "L"
      )
    )
    expect_identical(sm_unlinked(factor_map, stages = "Empty", linked_to = "Requirement")$id, character())
    expect_identical(sm_unlinked(factor_map, stages = "Requirement", linked_to = "Empty")$id, c("A", "B"))

    # Empty `kinds` ignores links even when `links` has no `kind` column.
    no_kind <- stage_map(
      cards = data.frame(id = c("A", "B"), label = c("A", "B"), stage = c("S1", "S2"), lane = "L")
    ) |>
      add_links(data.frame(from = "A", to = "B"))
    expect_identical(sm_unlinked(no_kind, stages = "S1", linked_to = "S2", kinds = character())$id, "A")
    expect_identical(sm_trace(no_kind, "A", kinds = character())$id, "A")
  })

  it("accepts factor stages, counts a self-link as linked and gives zero rows for an empty stage", {
    map <- trace_map()
    expect_identical(sm_unlinked(map, stages = factor("Requirement"), linked_to = factor("Test"))$id, "R3")

    self <- stage_map(
      cards = data.frame(id = c("a", "b"), label = c("A", "B"), stage = c("s1", "s1"), lane = "l")
    ) |>
      add_links(data.frame(from = "a", to = "a"))
    expect_identical(sm_unlinked(self, stages = "s1", linked_to = "s1")$id, "b")

    empty <- stage_map(
      cards = data.frame(
        id = "a",
        label = "A",
        stage = factor("s1", levels = c("s1", "none", "also-none")),
        lane = "l"
      )
    )
    expect_identical(nrow(sm_unlinked(empty, stages = "none", linked_to = "s1")), 0L)
    expect_identical(nrow(sm_unlinked(empty, stages = "none", linked_to = "also-none")), 0L)
    expect_identical(sm_unlinked(empty, stages = "s1", linked_to = "none")$id, "a")
  })

  it("rejects invalid maps, stages, kinds and extra arguments", {
    map <- trace_map()
    expect_error(sm_unlinked(), "map", class = "stagemap_error_widget")
    expect_error(sm_unlinked(stages = "Requirement", linked_to = "Test"), "map", class = "stagemap_error_widget")
    expect_error(sm_unlinked(NULL, stages = "Requirement", linked_to = "Test"), "map", class = "stagemap_error_widget")
    expect_error(sm_unlinked(map, "Requirement"), class = "stagemap_error_dots")

    for (bad in list(1.5, NA, NA_character_, "", TRUE)) {
      expect_error(sm_unlinked(map, stages = bad, linked_to = "Test"), "stage")
      expect_error(sm_unlinked(map, stages = "Requirement", linked_to = bad), "linked_to")
    }
    expect_error(
      sm_unlinked(map, stages = "unknown-from", linked_to = "Test"),
      "unknown-from",
      class = "stagemap_error_id"
    )
    expect_error(
      sm_unlinked(map, stages = "Requirement", linked_to = "unknown-to"),
      "unknown-to",
      class = "stagemap_error_id"
    )

    empty_map <- stage_map(
      cards = data.frame(id = character(), label = character(), stage = character(), lane = character())
    )
    err_empty <- expect_error(
      sm_unlinked(empty_map, stages = "Req", linked_to = "Test"),
      "Req",
      class = "stagemap_error_id"
    )
    expect_match(conditionMessage(err_empty), "The map has no stages.", fixed = TRUE)

    for (bad in list(NA, NA_character_, "", 1.5, TRUE, c("verifies", NA_character_))) {
      expect_error(sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = bad), "kinds")
    }
    err_kind <- expect_error(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = "unknown-kind"),
      "unknown-kind",
      class = "stagemap_error_id"
    )
    expect_match(conditionMessage(err_kind), "Known link kinds")
    expect_match(conditionMessage(err_kind), "verifies")
    expect_match(conditionMessage(err_kind), "produces")
    expect_error(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", extra = TRUE),
      "extra",
      class = "stagemap_error_dots"
    )
    expect_error(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", "verifies"),
      "unnamed value",
      class = "stagemap_error_dots"
    )
  })

  it("explains when a map has no known link kinds", {
    map <- stage_map(cards = sm_widget_data(trace_map())$cards)
    err <- expect_error(
      sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = "unknown-kind"),
      "unknown-kind",
      class = "stagemap_error_id"
    )
    expect_match(conditionMessage(err), "The map has no link kinds.", fixed = TRUE)
  })
})

describe("trace result types", {
  it("returns plain data frames with character columns, integer distance, 1..n row names and no extra columns", {
    cards <- data.frame(
      id = c("A", "B", "C"),
      label = factor(c("Requirement", "Test", "Other requirement")),
      stage = factor(c("Requirement", "Test", "Requirement"), levels = c("Requirement", "Test", "Empty")),
      lane = factor("L1"),
      extra = c("x", "y", "z")
    )
    map <- stage_map(cards = cards) |>
      add_links(data.frame(from = "A", to = "B"))

    trace_res <- sm_trace(map, "A")
    orphans_res <- sm_unlinked(map)
    missing_res <- sm_unlinked(map, stages = "Requirement", linked_to = "Test")
    for (result in list(trace_res, orphans_res, missing_res)) {
      expect_identical(class(result), "data.frame")
      expect_type(result$id, "character")
      expect_type(result$label, "character")
      expect_type(result$stage, "character")
      expect_type(result$lane, "character")
      expect_identical(rownames(result), as.character(seq_len(nrow(result))))
    }
    expect_identical(names(orphans_res), c("id", "label", "stage", "lane"))
    expect_identical(names(missing_res), c("id", "label", "stage", "lane"))
    expect_identical(
      names(trace_res),
      c("id", "label", "stage", "lane", "direction", "distance", "through", "kind")
    )
    expect_type(trace_res$direction, "character")
    expect_type(trace_res$distance, "integer")
    expect_type(trace_res$through, "character")
    expect_type(trace_res$kind, "character")

    # Zero-row results retain exact column names and types.
    empty_trace <- sm_trace(map, character(0))
    empty_missing <- sm_unlinked(map, stages = "Empty", linked_to = "Test")
    connected <- stage_map(cards = cards) |>
      add_links(data.frame(from = c("A", "C"), to = c("B", "B")))
    empty_orphans <- sm_unlinked(connected)
    for (empty in list(empty_trace, empty_missing, empty_orphans)) {
      expect_identical(class(empty), "data.frame")
      expect_identical(nrow(empty), 0L)
      expect_identical(rownames(empty), character(0))
      expect_type(empty$id, "character")
      expect_type(empty$label, "character")
      expect_type(empty$stage, "character")
      expect_type(empty$lane, "character")
    }
    expect_type(empty_trace$direction, "character")
    expect_type(empty_trace$distance, "integer")
    expect_type(empty_trace$through, "character")
    expect_type(empty_trace$kind, "character")
  })
})

describe("the id rule of the trace functions", {
  big_map <- function() {
    stage_map(
      cards = data.frame(
        id = c(3e9, 1e12, 7),
        label = c("A", "B", "C"),
        stage = c(3e9, 3e9, 1e12),
        lane = "l"
      ),
      stages = data.frame(id = c(3e9, 1e12), label = c("S1", "S2"))
    ) |>
      add_links(
        data.frame(from = c(3e9, 1e12), to = c(1e12, 7), kind = c(1e12, 1e12)),
        kinds = data.frame(id = 1e12, label = "Big")
      )
  }

  it("takes whole numbers beyond the largest integer as card, stage and kind ids, as stage_map() does", {
    map <- big_map()
    traced <- sm_trace(map, 3e9, kinds = 1e12)
    expect_identical(traced$id, c("3000000000", "1000000000000", "7"))
    expect_identical(traced$kind, c(NA, "1000000000000", "1000000000000"))
    expect_identical(sm_trace(map, "3000000000", max_distance = 1)$id, c("3000000000", "1000000000000"))
    expect_identical(sm_unlinked(map, stages = 3e9, linked_to = 1e12)$id, "3000000000")
    expect_identical(sm_unlinked(map, stages = 3e9, linked_to = 1e12, kinds = 1e12)$id, "3000000000")
  })

  it("refuses an empty or blank id in ids, kinds, stage and linked_to, naming the argument", {
    map <- trace_map()
    expect_error(sm_trace(map, ""), "ids")
    expect_error(sm_trace(map, c("R1", "  ")), "ids")
    expect_error(sm_trace(map, "R1", kinds = ""), "kinds")
    expect_error(sm_unlinked(map, stages = "", linked_to = "Test"), "stage")
    expect_error(sm_unlinked(map, stages = "Requirement", linked_to = " "), "linked_to")
    expect_error(sm_unlinked(map, stages = "Requirement", linked_to = "Test", kinds = "\t"), "kinds")
    expect_error(sm_trace(map, 1.5), "ids")
    expect_error(sm_trace(map, NA_character_), "ids")
    expect_identical(sm_unlinked(map, stages = c("Requirement", "Test"), linked_to = "Result")$id, c("R1", "R2", "R3"))
  })

  it("names the function the user called in these errors", {
    error <- expect_error(sm_trace(trace_map(), ""), "ids")
    expect_identical(error$call[[1]], quote(sm_trace))
    error <- expect_error(sm_unlinked(trace_map(), stage = "", linked_to = "Test"), "stage")
    expect_identical(error$call[[1]], quote(sm_unlinked))
  })
})

describe("sm_trace() on special maps", {
  cards <- data.frame(
    id = c("a", "b", "c"),
    label = c("A", "B", "C"),
    stage = c("s", "s", "t"),
    lane = "l"
  )

  it("returns a card with a link to itself once, at distance 0, and does not loop", {
    map <- stage_map(cards[1, ]) |> add_links(data.frame(from = "a", to = "a"))
    for (direction in c("downstream", "upstream", "both")) {
      traced <- sm_trace(map, "a", direction = direction)
      expect_identical(traced$id, "a")
      expect_identical(traced$direction, "start")
      expect_identical(traced$distance, 0L)
    }
  })

  it("follows past a card with a self-link", {
    map <- stage_map(cards) |>
      add_links(data.frame(from = c("a", "a", "b"), to = c("a", "b", "c")))
    traced <- sm_trace(map, "a")
    expect_identical(traced$id, c("a", "b", "c"))
    expect_identical(traced$distance, 0:2)
    expect_identical(traced$through, c(NA, "a", "b"))
  })

  it("counts hidden cards and their links", {
    hidden <- cards
    hidden$hidden <- c(FALSE, TRUE, FALSE)
    map <- stage_map(hidden) |> add_links(data.frame(from = c("a", "b"), to = c("b", "c")))
    expect_identical(sm_trace(map, "a")$id, c("a", "b", "c"))
    expect_identical(sm_unlinked(map, stages = "t", linked_to = "s")$id, character())
    expect_identical(sm_unlinked(map)$id, character())
  })

  it("counts links that belong to a variant and cards that belong to variants", {
    varied <- cards
    varied$variants <- c("v1", "v2", "v1,v2")
    map <- stage_map(varied) |>
      add_variants(data.frame(id = c("v1", "v2"), label = c("One", "Two"))) |>
      add_links(data.frame(from = c("a", "b"), to = c("b", "c"), variants = c("v1", "v2")))
    # The first variant, v1, by default: card b is in v2 only, so the link a to b is not in v1
    expect_identical(sm_trace(map, "a")$id, "a")
    expect_identical(sm_trace(map, "c", direction = "upstream", variant = "v2")$id, c("c", "b"))
    # The map's own variant wins over the first one
    own <- stage_map(varied) |>
      add_variants(data.frame(id = c("v1", "v2"), label = c("One", "Two"))) |>
      add_links(data.frame(from = c("a", "b"), to = c("b", "c"), variants = c("v1", "v2"))) |>
      sm_variant("v2")
    expect_identical(sm_trace(own, "b")$id, c("b", "c"))
    expect_identical(first_variant(sm_widget_data(own)), "v2")
    expect_null(first_variant(sm_widget_data(stage_map(cards))))
  })
})

# A map of a parcel's way, with statuses and two variants: the van round is in "road" only, the drone in "air" only.
route_map <- function() {
  stage_map(
    cards = data.frame(
      id = c("depot", "hub", "van", "drone", "door", "shelf"),
      label = c("Depot", "Hub", "Van", "Drone", "Door", "Shelf"),
      stage = c("in", "sort", "out", "out", "end", "end"),
      lane = "parcels",
      status = c("done", "done", "active", "waiting", NA, "done"),
      variants = c(NA, NA, "road", "air", NA, " ")
    )
  ) |>
    add_links(
      data.frame(
        id = c("d-h", "h-v", "h-d", "v-door", "dr-door", "d-v"),
        from = c("depot", "hub", "hub", "van", "drone", "depot"),
        to = c("hub", "van", "drone", "door", "door", "van"),
        kind = c("move", "move", "move", "drop", "drop", NA),
        variants = c(NA, NA, NA, NA, NA, "road")
      ),
      kinds = data.frame(id = c("move", "drop"), label = c("Moves", "Drops off"))
    ) |>
    add_variants(data.frame(id = c("road", "air"), label = c("By road", "By air")))
}

describe("sm_trace(statuses = )", {
  it("keeps the start cards and the cards of those statuses, with the walk as it is without it", {
    map <- route_map()
    all <- sm_trace(map, "depot", variant = "air")
    some <- sm_trace(map, "depot", statuses = c("active", "waiting"), variant = "air")
    expect_identical(some$id, c("depot", "drone"))
    expect_identical(some[-1, ], all[all$id %in% "drone", ], ignore_attr = TRUE)
    expect_identical(sm_trace(map, "depot", statuses = "skipped")$id, "depot")
    # By default the first variant, "road", which has the van and not the drone
    expect_identical(sm_trace(map, "depot", statuses = factor("active"))$id, c("depot", "van"))
    expect_identical(sm_trace(map, "depot", statuses = factor("waiting"))$id, "depot")
  })

  it("keeps only the start cards on a map without a status column", {
    expect_identical(sm_trace(trace_map(), "R1", statuses = "done")$id, "R1")
  })

  it("refuses a status the map does not know, and a status that is not an id", {
    expect_error(sm_trace(route_map(), "depot", statuses = "lost"), "lost", class = "stagemap_error_id")
    expect_error(sm_trace(route_map(), "depot", statuses = ""), "statuses")
    expect_error(sm_trace(route_map(), "depot", statuses = NA), "statuses")
  })
})

describe("the variant of the trace functions", {
  it("counts only the cards and links of the variant, and a blank variants cell as every variant", {
    map <- route_map()
    expect_identical(sm_trace(map, "depot", variant = "road")$id, c("depot", "hub", "van", "door"))
    expect_identical(sm_trace(map, "depot", variant = "air")$id, c("depot", "hub", "drone", "door"))
    expect_identical(sm_trace(map, "depot", variant = "air", direction = "both")$id, c("depot", "hub", "drone", "door"))
    expect_identical(sm_unlinked(map, variant = "air")$id, "shelf")
    expect_identical(sm_unlinked(map)$id, "shelf")
    # The link depot to van is in the road only, so by road the van is one link from the depot
    expect_identical(sm_path(map, "depot", "van", variant = "road")$distance, c(0L, 1L))
  })

  it("refuses a start card outside the variant, an unknown variant, and a variant on a map without variants", {
    map <- route_map()
    error <- expect_error(sm_trace(map, "van", variant = "air"), class = "stagemap_error_id")
    expect_match(conditionMessage(error), "not in the variant", fixed = TRUE)
    expect_error(sm_path(map, "depot", "van", variant = "air"), "to", class = "stagemap_error_id")
    expect_error(sm_path(map, "van", "door", variant = "air"), "from", class = "stagemap_error_id")
    expect_error(sm_unlinked(map, variant = "sea"), "sea", class = "stagemap_error_id")
    error <- expect_error(sm_unlinked(trace_map(), variant = "road"), class = "stagemap_error_id")
    expect_match(conditionMessage(error), "no variants", fixed = TRUE)
    expect_error(sm_unlinked(map, variant = c("road", "air")), "variant")
    expect_error(sm_unlinked(map, variant = ""), "variant")
  })

  it("says which rows a variant holds", {
    rows <- data.frame(variants = c(NA, "", "a", "a, b", "b", " , "))
    expect_identical(in_variant(rows, "a"), c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE))
    expect_identical(in_variant(data.frame(id = 1:2), "a"), c(TRUE, TRUE))
    expect_error(in_variant("a", "a"), "rows")
  })
})

describe("sm_unlinked() with stage alone, and with linked_to alone", {
  it("lists the cards of the stage with no link, and every card with no link to the stage", {
    map <- trace_map()
    expect_identical(sm_unlinked(map, stages = "Requirement")$id, "R3")
    expect_identical(sm_unlinked(map, stages = "Test")$id, character())
    # A test card links to requirements and results, not to another test card
    # The cards of the linked_to stage are left out when no stages are given
    expect_identical(sm_unlinked(map, linked_to = "Test")$id, "R3")
    expect_identical(sm_unlinked(map, stages = "Test", linked_to = "Test")$id, c("T1", "T2"))
    expect_identical(sm_unlinked(map, linked_to = "Result")$id, c("R1", "R2", "R3"))
    expect_identical(sm_unlinked(map, linked_to = c("Test", "Result"))$id, "R3")
    expect_error(sm_unlinked(map, stages = "Nowhere"), "Nowhere", class = "stagemap_error_id")
  })
})

describe("sm_path()", {
  it("gives the cards of the fewest links from one card to another, in order", {
    map <- route_map()
    path <- sm_path(map, "depot", "door")
    expect_identical(path$id, c("depot", "van", "door"))
    expect_identical(path$direction, c("start", "downstream", "downstream"))
    expect_identical(path$distance, c(0L, 1L, 2L))
    expect_identical(path$through, c(NA, "depot", "van"))
    expect_identical(path$kind, c(NA, NA, "drop"))
    expect_identical(sm_path(map, "depot", "door", kinds = c("move", "drop"))$id, c("depot", "hub", "van", "door"))
  })

  it("takes the path whose links come first when two are as short", {
    map <- route_map()
    expect_identical(sm_path(map, "hub", "door")$id, c("hub", "van", "door"))
  })

  it("gives one row from a card to itself, and no rows when no path leads there", {
    map <- route_map()
    self <- sm_path(map, "hub", "hub")
    expect_identical(self$id, "hub")
    expect_identical(self$distance, 0L)
    none <- sm_path(map, "door", "depot")
    expect_identical(nrow(none), 0L)
    expect_identical(names(none), names(sm_trace(map, "depot")))
    expect_identical(sapply(none, class), sapply(sm_trace(map, "depot"), class))
  })

  it("takes ids as numbers or factors", {
    map <- stage_map(data.frame(id = 1:3, label = c("A", "B", "C"), stage = "s", lane = "l")) |>
      add_links(data.frame(from = c(1, 2), to = c(2, 3)))
    expect_identical(sm_path(map, 1, factor("3"))$id, c("1", "2", "3"))
  })

  it("checks its arguments, naming itself", {
    map <- route_map()
    error <- expect_error(sm_path(map, "depot"), "to.*is missing", class = "stagemap_error_arg")
    expect_identical(error$call[[1]], quote(sm_path))
    expect_error(sm_path(map), "from.*is missing", class = "stagemap_error_arg")
    expect_error(sm_path(map, "ghost", "door"), "ghost", class = "stagemap_error_id")
    expect_error(sm_path(map, "depot", "ghost"), "ghost", class = "stagemap_error_id")
    expect_error(sm_path(map, c("depot", "hub"), "door"), "from")
    expect_error(sm_path(map, "depot", ""), "to")
    expect_error(sm_path(map, "depot", "door", kinds = "fly"), "fly", class = "stagemap_error_id")
    expect_error(sm_path(map, "depot", "door", "move"), class = "stagemap_error_dots")
    expect_error(sm_path(list(), "a", "b"), class = "stagemap_error_widget")
  })
})

describe("the read functions on a relay map, which has no lanes", {
  # A bakery: dough passes from the mixer to the oven to the shop
  bakery <- relay_map(
    data.frame(id = c("mix", "oven", "shop"), label = c("Mixer", "Oven", "Shop"), stage = c("a", "b", "c"))
  ) |>
    add_links(data.frame(from = c("mix", "oven"), to = c("oven", "shop"), item = "dough"))

  it("give the cards with an NA lane", {
    traced <- sm_trace(bakery, "mix")
    expect_identical(traced$id, c("mix", "oven", "shop"))
    expect_identical(traced$lane, rep(NA_character_, 3L))
    expect_identical(sm_path(bakery, "mix", "shop")$lane, rep(NA_character_, 3L))
    expect_identical(sm_unlinked(bakery)$lane, character())
    expect_identical(sm_unlinked(bakery, stages = "c", linked_to = "a")$lane, NA_character_)
  })
})
