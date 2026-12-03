skip_unless_extended()

describe("stage_map() with large data", {
  it("builds a map of 10,000 cards and links in R well within a minute", {
    ids <- sprintf("c%05d", 1:10000)
    cards <- data.frame(id = ids, label = ids, stage = rep(sprintf("s%d", 1:5), 2000), lane = "l")
    links <- data.frame(from = ids[-10000], to = ids[-1])
    time <- system.time(map <- add_links(stage_map(cards), links))[["elapsed"]]
    expect_length(data_of(map)$cards, 10000L)
    expect_length(data_of(map)$links, 9999L)
    expect_lt(time, 60)
  })
})
