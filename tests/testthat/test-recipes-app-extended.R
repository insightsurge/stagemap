skip_unless_extended()

# Every verb the recipes app offers, sent to the map of every recipe: what one test of each verb cannot show.

skip_if_not_installed("shiny")
skip_if_not_installed("withr")
app_dir <- system.file("examples", "recipes", package = "stagemap")
app <- new.env()
withr::with_dir(app_dir, sys.source("app.R", envir = app))
all_recipes <- app$recipes$recipes_all()

describe("the Verbs tab of the recipes app", {
  it("sends every verb of every recipe, in every kind it lists, to a map without an error", {
    for (id in names(all_recipes)) {
      for (kind in all_recipes[[id]]$kinds) {
        parts <- app$recipes$recipe_set_kind(all_recipes[[id]]$parts, kind)
        map <- app$recipes$recipe_build(parts)
        for (verb in app$rc_verbs(parts)) {
          result <- tryCatch(do.call(verb$fn, c(list(map), verb$args)), error = function(error) conditionMessage(error))
          expect_s3_class(result, "stagemap_widget")
        }
      }
    }
  })
})
