skip_without_chrome()

local_structure_chrome()

describe("the picture gallery from R/registry.R", {
  cases <- gallery_cases()
  out_dir <- withr::local_tempdir("stagemap-gallery-")

  it("covers every draw-changing argument and value list in the registry", {
    expect_identical(gallery_missing(cases), character())
  })

  it("renders every registry value into tempdir() with valid structure and pictures", {
    failures <- gallery_run(cases, out_dir)
    expect_identical(failures, character())
    pngs <- file.path(out_dir, paste0(vapply(cases, function(c) c$id, ""), ".png"))
    expect_true(all(file.exists(pngs)))
    expect_true(all(file.info(pngs)$size > 0))
  })
})
