skip_without_chrome()

# The structure of every kind of map as it draws today, compared with the files in _structure/ (helper-structure.R).
# To record them again, run this file with STAGEMAP_RECORD_STRUCTURE=true; each test then writes its file and skips.
local_structure_chrome()

stages <- data.frame(
  id = c("s1", "s2", "s3"),
  label = c("Plan", "Make", "Ship"),
  date = c("2026-03-02", "2026-03-03", "2026-03-05")
)
lanes <- data.frame(id = c("docs", "code", "ops"), label = c("Docs", "Code", "Operations"))

cases <- list(
  "grid-lanes" = function() full_map(element_id = "map"),
  # A folded stage and a folded lane, and links that share a source and a target, bundled.
  "grid-folds-bundled" = function() {
    cards <- data.frame(
      id = c("a", "b", "c", "d", "e", "f", "g", "h"),
      label = c("Draft", "Review", "Publish", "Archive", "Plan", "Build", "Ship", "Watch"),
      stage = c("s1", "s2", "s2", "s3", "s1", "s2", "s3", "s2"),
      lane = c("docs", "docs", "docs", "docs", "code", "code", "code", "ops"),
      status = c("done", "running", "waiting", "waiting", "done", "failed", "waiting", "done")
    )
    folded <- stages[c("id", "label")]
    folded$folded <- c(FALSE, FALSE, TRUE)
    rows <- lanes
    rows$folded <- c(FALSE, FALSE, TRUE)
    stage_map(cards, folded, rows, bundle_links = TRUE, element_id = "map") |>
      add_links(data.frame(from = c("a", "a", "a", "e", "b", "f"), to = c("b", "c", "f", "f", "d", "h")))
  },
  "board" = function() {
    cards <- data.frame(
      id = c("a", "b", "c", "d", "e"),
      label = c("Draft", "Review", "Publish", "Release", "Announce"),
      lane = c("docs", "code", "docs", "code", "docs"),
      status = c("done", "running", "waiting", "waiting", "failed")
    )
    board_map(cards, lanes = lanes[1:2, ], element_id = "map") |>
      add_links(data.frame(from = c("a", "b"), to = c("b", "c")))
  },
  "levels" = function() {
    cards <- data.frame(
      id = c("a", "b", "c", "d", "e"),
      label = c("Parser", "Checks", "Layout", "Engine", "Release"),
      stage = c("s1", "s1", "s2", "s2", "s3"),
      lane = c("docs", "code", "docs", "code", "code"),
      status = c("done", "running", "waiting", "waiting", "waiting")
    )
    level_map(cards, stages[c("id", "label")], lanes[1:2, ], target = "e", element_id = "map") |>
      add_links(data.frame(from = c("a", "b", "c", "d"), to = c("c", "d", "e", "e")))
  },
  "dates" = function() {
    cards <- data.frame(
      id = c("a", "b", "c", "d", "e"),
      label = c("Draft", "Review", "Publish", "Release", "Notes"),
      stage = c("s1", "s1", "s2", "s3", "s1"),
      lane = c("docs", "code", "docs", "code", "docs"),
      status = c("done", "running", "waiting", "waiting", "done")
    )
    date_map(cards, stages, lanes[1:2, ], element_id = "map") |>
      add_links(data.frame(from = c("a", "b"), to = c("c", "d")))
  }
)
widths <- c(1200L, 390L)
baseline_names <- as.vector(t(outer(names(cases), widths, function(name, width) paste0(name, "-", width, ".json"))))

describe("the structure of a drawn map", {
  record <- identical(Sys.getenv("STAGEMAP_RECORD_STRUCTURE"), "true")

  for (name in names(cases)) {
    for (width in widths) {
      it(sprintf("is as recorded for the %s map at %d px", name, width), {
        # Given a fresh page with the map, its window `width` px wide
        page <- open_widget(cases[[name]](), viewport = c(width, 900L))

        # When it has drawn and holds still
        json <- read_structure_json(page)
        now <- parse_structure(json)

        # Then every link joins two cards, nothing is said on the console, and the structure is the recorded one
        expect_identical(grep("(no card)", unlist(now$links), fixed = TRUE, value = TRUE), character())
        expect_identical(page$messages$seen, character())
        file <- test_path("_structure", sprintf("%s-%d.json", name, width))
        if (record) {
          dir.create(dirname(file), showWarnings = FALSE)
          writeLines(jsonlite::prettify(json, indent = 2), file, useBytes = TRUE)
          skip(sprintf("recorded %s", basename(file)))
        }
        if (!file.exists(file)) {
          fail(sprintf("No baseline %s: record it with STAGEMAP_RECORD_STRUCTURE=true.", basename(file)))
        } else {
          was <- parse_structure(paste(readLines(file, encoding = "UTF-8"), collapse = "\n"))
          changes <- structure_changes(was, now)
          if (length(changes) > 0L) {
            # TEMPORARY: what this system reads, as it is and with the website's fonts loaded.
            # nolint start
            fonts <- vapply(
              c("hanken-grotesk-latin", "jetbrains-mono-latin"),
              function(font) {
                path <- test_path("..", "..", "pkgdown", "assets", "fonts", paste0(font, ".woff2"))
                if (file.exists(path)) jsonlite::base64_enc(readBin(path, "raw", file.size(path))) else ""
              },
              ""
            )
            probe <- "JSON.stringify({dpr: devicePixelRatio, fonts: [...document.querySelectorAll('#map [data-card], #map [data-stage]')].slice(0, 8).map((n) => { const t = n.querySelector('text') || n; const f = getComputedStyle(t).font; const c = document.createElement('canvas').getContext('2d'); c.font = f; return [f, Math.round(c.measureText('Publish Review 0123').width * 100) / 100]; })})"
            changes <- c(changes, paste("DIAG", Sys.info()[["sysname"]], name, width, "plain", gsub("\n", " ", json)))
            changes <- c(changes, paste("DIAG probe", page_js(page, probe)))
            if (all(nzchar(fonts))) {
              loaded <- page_js(
                page,
                sprintf(
                  "(async () => { for (const [name, data] of [['Hanken Grotesk', '%s'], ['JetBrains Mono', '%s']]) { const f = new FontFace(name, `url(data:font/woff2;base64,${data})`, { weight: '100 900' }); await f.load(); document.fonts.add(f); } return true; })()",
                  gsub("\\s", "", fonts[[1]]),
                  gsub("\\s", "", fonts[[2]])
                )
              )
              changes <- c(changes, paste("DIAG fonts loaded", format(loaded)))
              changes <- c(
                changes,
                paste("DIAG", Sys.info()[["sysname"]], name, width, "font", gsub("\n", " ", read_structure_json(page)))
              )
              changes <- c(changes, paste("DIAG probe font", page_js(page, probe)))
            }
            # nolint end
            fail(paste(c(sprintf("The %s map at %d px changed:", name, width), paste("-", changes)), collapse = "\n"))
          } else {
            succeed()
          }
        }
      })
    }
  }

  it("has no baseline for a map it no longer draws", {
    expect_identical(setdiff(list.files(test_path("_structure")), baseline_names), character())
  })
})
