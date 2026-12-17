# Snapshots of the messages a person reads when the stage map's statuses or an add_moments() change are wrong.
describe("stage_map() statuses", {
  it("names the tone it does not know and the ones it knows", {
    expect_snapshot(
      stage_map(
        cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "blocked"),
        stages = data.frame(id = "s", label = "S"),
        lanes = data.frame(id = "l", label = "L"),
        statuses = data.frame(id = "blocked", label = "Blocked", tone = "purple")
      ),
      error = TRUE
    )
  })

  it("names the status a card uses that the map does not know, and the fix", {
    expect_snapshot(
      stage_map(
        cards = data.frame(id = "a", label = "A", stage = "s", lane = "l", status = "blocked"),
        stages = data.frame(id = "s", label = "S"),
        lanes = data.frame(id = "l", label = "L")
      ),
      error = TRUE
    )
  })
})

describe("stage_map() arguments", {
  it("names a mistyped argument and lists the valid ones", {
    expect_snapshot(
      stage_map(
        data.frame(id = "a", label = "A", stage = "s", lane = "l"),
        data.frame(id = "s", label = "S"),
        data.frame(id = "l", label = "L"),
        dismis = "any"
      ),
      error = TRUE
    )
  })
})

describe("add_moments() changes", {
  it("names the moment and the card the data lacks, and the fix", {
    map <- stage_map(
      cards = data.frame(id = "a", label = "A", stage = "s", lane = "l"),
      stages = data.frame(id = "s", label = "S"),
      lanes = data.frame(id = "l", label = "L")
    )
    expect_snapshot(
      add_moments(
        map,
        data.frame(id = c("one", "two"), label = c("One", "Two")),
        changes = data.frame(moment = c("one", "three"), card = c("a", "ghost"), status = "done")
      ),
      error = TRUE
    )
  })
})

describe("stage_map(class = )", {
  it("says where a class holds no name", {
    expect_snapshot(
      stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"), class = c("a", " ", "\f")),
      error = TRUE
    )
  })
})
