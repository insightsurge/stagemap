describe("sm_dependencies()", {
  dependency <- function() sm_dependencies()[[1]]

  it("lists the files in the order the contract does, scripts and styles apart", {
    files <- kit_contract()$files
    files <- unlist(files)
    expect_identical(dependency()$script, files[endsWith(files, ".js")])
    expect_identical(dependency()$stylesheet, files[endsWith(files, ".css")])
    # d3 comes before the engine that draws with it
    expect_identical(dependency()$script, c("d3.min.js", "stage-map.js"))
    expect_identical(dependency()$stylesheet, "stage-map.css")
  })

  it("gives the dependency the engine's version, not the package's", {
    version <- as.character(dependency()$version)
    expect_identical(version, sm_kit_version())
    expect_false(identical(version, as.character(utils::packageVersion("stagemap"))))
  })

  it("ships every file it lists in the installed package, and copies only those", {
    directory <- dependency()$src$file
    expect_true(dir.exists(directory))
    expect_true(all(file.exists(file.path(directory, c(dependency()$script, dependency()$stylesheet)))))
    expect_false(dependency()$all_files)
  })

  it("is served by a Shiny app under relative addresses, so a sub-path or a proxy keeps them", {
    skip_if_not_installed("shiny")
    served <- lapply(sm_dependencies(), shiny::createWebDependency)
    html <- as.character(htmltools::renderDependencies(served, srcType = "href"))
    addresses <- regmatches(html, gregexpr('(src|href)="[^"]*"', html))[[1]]
    addresses <- sub('^(src|href)="(.*)"$', "\\2", addresses)
    expect_length(addresses, 3L)
    expect_false(any(grepl("^(/|[a-z]+:)", addresses)))
  })
})
