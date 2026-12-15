#' List and run the example apps
#'
#' The package ships example `shiny` apps in its `examples` folder. `stagemap_example()` lists them, or runs one by
#' name, so nobody needs to know where the package is installed.
#'
#' The apps are:
#' * `recipes`: pick a recipe and draw it as a stage map, a board, levels, dates or a relay, see its map and the code
#'   that builds it, change the code by clicking its arguments, and copy it as code or as an app with the map in a
#'   `shiny` module.
#' * `shiny-demo`: a garden shed built in four stages, to try the functions for `shiny` by hand.
#'
#' @param name The name of an example app, as the list shows it, or `NULL` (the default) to list the apps.
#' @param ... Passed to [shiny::runApp()], for example `port` or `launch.browser`. Only with a `name`: given
#'   without one, it is an error.
#' @returns With `name = NULL`, the names of the example apps, invisibly; the names and one line about each are printed.
#'   With a name, the value [shiny::runApp()] returns when the app stops, invisibly. An unknown `name` is an error
#'   of class `stagemap_error_example` that lists the apps.
#' @examples
#' stagemap_example()
#' @examplesIf interactive()
#' stagemap_example("recipes")
#' @export
stagemap_example <- function(name = NULL, ...) {
  call <- rlang::current_env()
  checkmate::assert_string(name, min.chars = 1L, null.ok = TRUE)
  if (is.null(name)) {
    if (...length() > 0L) {
      sm_abort(
        c(
          "{.arg ...} is used only to run an app, so it needs {.arg name}.",
          "i" = "Give the app's name, such as {.code stagemap_example(\"recipes\", ...)}."
        ),
        class = "stagemap_error_example",
        call = call
      )
    }
    return(invisible(example_list()))
  }
  rlang::check_installed("shiny", reason = "to run an example app.", version = "1.7.5")
  app <- example_app(name, call)
  invisible(example_run(app, ...))
}

# The example apps' one-line descriptions, by folder name. An app added under inst/examples/ needs a line here; a test
# fails until it has one.
example_about <- c(
  recipes = "Pick a recipe, draw it as any kind of map, edit its code and copy it, alone or as a Shiny module.",
  "shiny-demo" = "A garden shed built in four stages, in a Shiny app, to try the functions for Shiny by hand."
)

# The names of the example apps: the folders of inst/examples/ that hold an app.R, in alphabetical order.
example_names <- function() {
  root <- system.file("examples", package = "stagemap")
  folders <- list.dirs(root, full.names = FALSE, recursive = FALSE)
  sort(folders[file.exists(file.path(root, folders, "app.R"))])
}

# Prints the apps with one line each, and returns their names.
example_list <- function() {
  apps <- example_names()
  about <- unname(example_about[apps])
  about[is.na(about)] <- ""
  lines <- stats::setNames(paste0("{.field ", apps, "}: ", about), rep("*", length(apps)))
  cli::cli_inform(c("The example apps:", lines), class = "stagemap_message")
  apps
}

# The app object of the example `name`, built and not run, so a test can look at it. An unknown name stops at `call`
# and lists the apps.
example_app <- function(name, call = rlang::caller_env()) {
  checkmate::assert_string(name, min.chars = 1L)
  checkmate::assert_environment(call)
  apps <- example_names()
  if (!name %in% apps) {
    sm_abort(
      c(
        "{.arg name} must be the name of an example app.",
        "x" = "{.val {name}} is not one.",
        "i" = "The example apps are {.val {apps}}."
      ),
      class = "stagemap_error_example",
      call = call
    )
  }
  shiny::shinyAppDir(system.file("examples", name, package = "stagemap"))
}

# Runs `app` with the options in `...` and returns its value: a wrapper of shiny::runApp(), so a test can stand in for
# it. Not covered: it runs an app and waits for it to stop, which no test can do in its own session.
# nocov start
example_run <- function(app, ...) {
  checkmate::assert_class(app, "shiny.appobj")
  shiny::runApp(app, ...)
}
# nocov end
