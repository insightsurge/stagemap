skip_without_chrome()

describe("board_map() in a browser", {
  it("draws the status columns in order, with their words and each card in the column of its status", {
    cards <- data.frame(
      id = c("a", "b", "c"),
      label = c("Draft", "Review", "Publish"),
      lane = "docs",
      status = c("done", "running", "waiting")
    )
    map <- board_map(
      cards,
      columns = c("waiting", "running", "done", "failed"),
      statuses = c(done = "Over"),
      element_id = "map"
    )
    page <- open_widget(map)
    wait_for_page(page, "document.querySelectorAll('#map [data-card]').length === 3")
    heads <- page_js(page, "[...document.querySelectorAll('#map [data-stage]')].map((e) => e.dataset.stage).join(' ')")
    expect_identical(heads, "waiting running done failed")
    expect_match(
      page_js(page, "document.querySelector('#map [data-stage=\"done\"]').textContent"),
      "Over",
      fixed = TRUE
    )
    left <- function(id) {
      page_js(page, sprintf("document.querySelector('#map [data-card=\"%s\"]').getBoundingClientRect().left", id))
    }
    expect_lt(left("c"), left("b"))
    expect_lt(left("b"), left("a"))
    expect_identical(page$messages$seen, character())
  })
})
