skip_unless_extended()

# Every verb the recipes app offers, sent to the map of every recipe: what one test of each verb cannot show.

skip_if_not_installed("shiny")
skip_if_not_installed("withr")
app_dir <- system.file("examples", "recipes", package = "stagemap")
app <- new.env()
withr::with_dir(app_dir, sys.source("app.R", envir = app))
all_recipes <- app$recipes$recipes_all()

describe("the Verbs tab of the recipes app", {
  it("sends every verb of every recipe to a map without an error", {
    for (id in names(all_recipes)) {
      parts <- all_recipes[[id]]$parts
      map <- app$recipes$recipe_build(parts)
      for (verb in app$rc_verbs(parts)) {
        # A verb on the widget is checked against the map's ids; hiding a card between a zone's cards is refused.
        if (!verb$fn %in% c("sm_hide", "sm_unfold")) {
          result <- tryCatch(do.call(verb$fn, c(list(map), verb$args)), error = function(error) conditionMessage(error))
          expect_s3_class(result, "stagemap_widget")
        }
      }
    }
  })
})
