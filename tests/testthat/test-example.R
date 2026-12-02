# stagemap_example() (R/example.R): the list of the example apps, the error for a name that is none, and the app object
# built without running it. A stand-in replaces example_run(), so no test starts a server.

# Building the app object reads the app's app.R, and an app attaches shiny: this puts the search path back as it was when
# the calling test ends.
local_shiny_search_path <- function(env = parent.frame()) {
  was_attached <- "package:shiny" %in% search()
  withr::defer(
    if (!was_attached && "package:shiny" %in% search()) detach("package:shiny", unload = FALSE),
    envir = env
  )
}

describe("stagemap_example() with no name", {
  it("returns the names of the apps invisibly and prints each with its line", {
    result <- withVisible(suppressMessages(stagemap_example()))
    expect_false(result$visible)
    expect_setequal(result$value, c("recipes", "shiny-demo"))
    expect_message(stagemap_example(), "recipes: Pick a recipe", class = "stagemap_message")
    expect_message(stagemap_example(), "shiny-demo: A garden shed", class = "stagemap_message")
  })

  it("lists every folder of inst/examples/ that holds an app, and gives each a line", {
    folders <- list.dirs(system.file("examples", package = "stagemap"), full.names = FALSE, recursive = FALSE)
    expect_gt(length(folders), 0L)
    expect_identical(example_names(), sort(folders))
    expect_setequal(names(example_about), example_names())
    expect_true(all(nzchar(example_about)))
  })

  it("does not need shiny, and does not run anything", {
    local_mocked_bindings(example_run = function(app, ...) stop("must not run"))
    expect_no_error(suppressMessages(stagemap_example()))
  })
})

describe("stagemap_example() with a name", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("withr")

  it("runs the app of that name with the options it was given, and gives back its value invisibly", {
    # Given a stand-in for shiny::runApp() that records what it was asked to run
    local_shiny_search_path()
    ran <- new.env()
    local_mocked_bindings(
      example_run = function(app, ...) {
        ran$app <- app
        ran$dots <- list(...)
        "the value of the app"
      }
    )
    # When an app is run with a port
    result <- suppressMessages(withVisible(stagemap_example("recipes", port = 4321L, launch.browser = FALSE)))
    # Then the stand-in got an app object and the options, and its value comes back invisibly
    expect_s3_class(ran$app, "shiny.appobj")
    expect_identical(ran$dots, list(port = 4321L, launch.browser = FALSE))
    expect_identical(result$value, "the value of the app")
    expect_false(result$visible)
  })

  it("builds the app object of every example without running it", {
    local_mocked_bindings(example_run = function(app, ...) stop("must not run"))
    local_shiny_search_path()
    for (name in example_names()) {
      expect_s3_class(suppressMessages(example_app(name)), "shiny.appobj")
    }
  })

  it("stops with stagemap_error_example for a name that is no app, and lists the apps", {
    local_mocked_bindings(example_run = function(app, ...) stop("must not run"))
    expect_error(stagemap_example("nothing"), "\"nothing\" is not one", class = "stagemap_error_example")
    expect_error(stagemap_example("nothing"), "\"recipes\" and \"shiny-demo\"", class = "stagemap_error_example")
    expect_error(stagemap_example("../examples"), class = "stagemap_error_example")
    expect_error(stagemap_example("Recipes"), class = "stagemap_error_example")
  })
})

describe("stagemap_example() argument checks", {
  it("accepts only one non-blank string, or NULL, as the name", {
    expect_error(stagemap_example(1), "name")
    expect_error(stagemap_example(""), "name")
    expect_error(stagemap_example(NA_character_), "name")
    expect_error(stagemap_example(c("recipes", "shiny-demo")), "name")
    expect_error(stagemap_example(TRUE), "name")
  })

  it("stops with stagemap_error_example when options are given without a name", {
    expect_error(stagemap_example(port = 8080), "needs `name`", class = "stagemap_error_example")
  })
})
