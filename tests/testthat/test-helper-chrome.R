describe("app_driver()", {
  it("checks its arguments", {
    expect_error(app_driver(env = "x"), "env")
    expect_error(app_driver(load_timeout = 0), "load_timeout")
    expect_error(app_start_state("x"), "app")
    expect_error(app_logs_text("x"), "app")
  })
})

describe("local_chrome_session()", {
  it("checks its arguments", {
    expect_error(local_chrome_session(env = "x"), "env")
  })
})

describe("chrome_close()", {
  it("checks its argument", {
    expect_error(chrome_close("x"), "browser")
  })
})

describe("click_now()", {
  it("checks its arguments", {
    expect_error(click_now("x", "#go"), "app")
    app <- structure(new.env(), class = c("AppDriver", "R6"))
    expect_error(click_now(app, ""), "selector")
  })
})
