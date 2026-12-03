skip_without_chrome()

# The recipes app in a real browser (inst/examples/recipes/): its areas (how they fold, resize and stack), the Events
# and Checks sidebar, and in the code panel the room above the chosen argument's outline and where each call's
# "x take out" sits and when it shows. The recipe "overnight" has four calls: stage_map(), which cannot be taken out,
# then add_links(), add_zones() and add_links(), each line ending with its button; add_links() fits on one line.

app_dir <- system.file("examples", "recipes", package = "stagemap")

# The title of the recipe `id`, as its code writes it.
parts_title <- function(id) {
  recipes <- new.env(parent = asNamespace("stagemap"))
  sys.source(file.path(app_dir, "recipes.R"), envir = recipes)
  recipes$recipes_all()[[id]]$parts$args$title
}

# The app on the recipe `recipe`, once its code is drawn. The app's own file names the package by asNamespace(), which
# the test driver's local-package loading does not cover, so a small app of its own attaches the package first and then
# runs the example's folder.
open_recipes <- function(recipe = "overnight", env = parent.frame(), width = 1440, height = 900) {
  wrapper <- withr::local_tempdir(.local_envir = env)
  writeLines(
    c("library(stagemap)", sprintf("shiny::shinyAppDir(%s)", deparse(normalizePath(app_dir)))),
    file.path(wrapper, "app.R")
  )
  app <- app_driver(wrapper, env = env, width = width, height = height)
  app$set_inputs(recipe = recipe, wait_ = FALSE)
  app$wait_for_js("document.querySelector('#rc-code button.rc-key[data-key=\"2\"]') !== null")
  app
}

# The space between the top of the outline of the chosen argument `key` and the line above it, in em of the key's own
# font size, and the top of the code box above the outline. The outline is the widest of the 1px edge of the chosen key
# and the focus ring (its width and offset), both of which reach beyond the key's own box.
room_js <- function(key) {
  sprintf(
    "(() => {
      const key = document.querySelector('#rc-code button.rc-key[data-key=\"%s\"]');
      const line = key.closest('.rc-line');
      const style = getComputedStyle(key);
      const ring = style.outlineStyle === 'none' ? 0 : parseFloat(style.outlineWidth) + parseFloat(style.outlineOffset);
      const edge = (style.boxShadow.match(/(-?[0-9.]+)px/g) ?? []).map(parseFloat)[3] ?? 0;
      const reach = Math.max(ring, edge);
      const outlineTop = key.getBoundingClientRect().top - reach;
      const above = line.previousElementSibling;
      return JSON.stringify({
        pressed: key.getAttribute('aria-pressed'),
        reach,
        em: parseFloat(style.fontSize),
        gap: above ? outlineTop - above.getBoundingClientRect().bottom : null,
        fromTop: outlineTop - key.closest('pre.rc-code').getBoundingClientRect().top
      });
    })()",
    key
  )
}

# What the "x take out" button of the call `fn` looks like now: how see-through it is, whether it takes clicks, whether
# it is the last thing on its line and to the right of everything else there, and whether it shows the focus ring.
drop_js <- function(fn) {
  sprintf(
    "(() => {
      const drop = document.querySelector('#rc-code button.rc-drop[data-drop=\"%s\"]');
      const line = drop.closest('.rc-line');
      const style = getComputedStyle(drop);
      const left = drop.getBoundingClientRect().left;
      return JSON.stringify({
        opacity: Number(style.opacity),
        pointer: style.pointerEvents,
        last: line.lastElementChild === drop,
        right: Array.from(line.children).filter((node) => node !== drop)
          .every((node) => node.getBoundingClientRect().right <= left),
        focused: document.activeElement === drop,
        ring: drop.matches(':focus-visible')
      });
    })()",
    fn
  )
}

read_json <- function(app, js) jsonlite::fromJSON(app$get_js(js), simplifyVector = FALSE)

# Moves the mouse onto the name of the call `fn`, on its line and away from its take out button, once the name has come
# to rest (wait_spot()).
point_at_line <- function(app, fn) {
  spot <- wait_spot(app, sprintf(".rc-line:has(button.rc-drop[data-drop=\"%s\"]) .rc-key", fn))
  app$get_chromote_session()$Input$dispatchMouseEvent(type = "mouseMoved", x = spot[[1L]], y = spot[[2L]])
  invisible(app)
}

describe("the chosen argument in the code panel", {
  it("keeps 0.4em between its outline and the line above, with the focus ring too", {
    app <- open_recipes()
    click_now(app, "#rc-code button.rc-key[data-key=\"2:kinds\"]")
    app$wait_for_js(
      "document.querySelector('#rc-code button.rc-key[data-key=\"2:kinds\"]').getAttribute('aria-pressed') === 'true'"
    )
    # The page gives the key focus once the code is drawn again; a keyboard user has the ring.
    app$run_js("document.querySelector('#rc-code button.rc-key[data-key=\"2:kinds\"]').focus({ focusVisible: true })")
    room <- read_json(app, room_js("2:kinds"))
    expect_equal(room$pressed, "true")
    expect_gte(room$reach, 3)
    expect_gte(room$gap, 0.4 * room$em)
  })

  it("is not clipped at the top of the code box when it is on the first line", {
    app <- open_recipes()
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js(
      "document.querySelector('#rc-code button.rc-key[data-key=\"1:title\"]').getAttribute('aria-pressed') === 'true'"
    )
    app$run_js("document.querySelector('#rc-code button.rc-key[data-key=\"1:title\"]').focus({ focusVisible: true })")
    room <- read_json(app, room_js("1:title"))
    expect_equal(room$pressed, "true")
    expect_gte(room$fromTop, 0.4 * room$em)
  })
})

describe("the take out button of a call", {
  it("is the last thing on the call's line, after its closing bracket, and not beside the name", {
    app <- open_recipes()
    state <- read_json(app, drop_js("add_links"))
    expect_true(state$last)
    expect_true(state$right)
    # Nothing but the call name sits between the name and the brackets.
    expect_equal(
      app$get_js("document.querySelector('#rc-code button.rc-key.rc-fn[data-key=\"2\"]').nextElementSibling.tagName"),
      "SPAN"
    )
    expect_equal(app$get_js("document.querySelectorAll('#rc-code button.rc-drop').length"), 3L)
  })

  it("is out of sight and takes no clicks until the line is pointed at", {
    app <- open_recipes()
    app$get_chromote_session()$Input$dispatchMouseEvent(type = "mouseMoved", x = 2, y = 2)
    resting <- read_json(app, drop_js("add_links"))
    expect_equal(resting$opacity, 0)
    expect_equal(resting$pointer, "none")
    point_at_line(app, "add_links")
    app$wait_for_js(sprintf(
      "(%s).opacity === 1",
      sub("JSON.stringify", "(x => x)", drop_js("add_links"), fixed = TRUE)
    ))
    shown <- read_json(app, drop_js("add_links"))
    expect_equal(shown$opacity, 1)
    expect_equal(shown$pointer, "auto")
  })

  it("is reached with the Tab key, shows with its ring and goes again when focus moves on", {
    app <- open_recipes()
    app$get_chromote_session()$Input$dispatchMouseEvent(type = "mouseMoved", x = 2, y = 2)
    # The last key of the call's line: the button is the next stop.
    app$run_js("document.querySelector('#rc-code button.rc-key[data-key=\"2:kinds\"]').focus({ focusVisible: true })")
    expect_equal(read_json(app, drop_js("add_links"))$opacity, 1)
    press_key(app, "Tab")
    app$wait_for_js("document.activeElement.classList.contains('rc-drop')")
    reached <- read_json(app, drop_js("add_links"))
    expect_true(reached$focused)
    expect_true(reached$ring)
    expect_equal(reached$opacity, 1)
    expect_equal(reached$pointer, "auto")
    press_key(app, "Tab")
    app$wait_for_js("!document.activeElement.classList.contains('rc-drop')")
    expect_equal(read_json(app, drop_js("add_links"))$opacity, 0)
  })

  it("takes the call out when pressed with Enter, and puts focus on its + chip", {
    app <- open_recipes()
    app$run_js(
      "document.querySelector('#rc-code button.rc-drop[data-drop=\"add_links\"]').focus({ focusVisible: true })"
    )
    press_key(app, "Enter")
    app$wait_for_js("document.querySelectorAll('#rc-code button.rc-drop').length === 2")
    app$wait_for_js("document.activeElement?.dataset?.addcall === 'add_links'")
    expect_equal(app$get_js("document.activeElement.dataset.addcall"), "add_links")
  })
})

# The box of the element `selector` names: left, top, width and height, rounded.
box <- function(app, selector) {
  read_json(
    app,
    sprintf(
      "(() => { const r = document.querySelector('%s').getBoundingClientRect();
      return JSON.stringify({ left: Math.round(r.left), top: Math.round(r.top), width: Math.round(r.width),
        height: Math.round(r.height), bottom: Math.round(r.bottom), right: Math.round(r.right) }); })()",
      selector
    )
  )
}

shown_now <- function(app, selector) {
  app$get_js(sprintf(
    "(() => { const e = document.querySelector('%s'); return e !== null && e.getClientRects().length > 0; })()",
    selector
  ))
}

focused <- function(app) app$get_js("document.activeElement.id || document.activeElement.textContent.trim()")

# A click as a person's click is, on the element `selector` names.
tap <- function(app, selector) {
  app$run_js(sprintf(
    "(() => { const e = document.querySelector('%s'); e.focus(); e.dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 })); })()",
    selector
  ))
}

# The recipe "validation" once its map is drawn.
open_validation <- function(env = parent.frame(), ...) {
  app <- open_recipes("validation", env = env, ...)
  app$wait_for_js("document.querySelector('#map [data-card=\\\"code_fn\\\"]') !== null")
  page_settle(app)
  app
}

faded_cards <- function(app) app$get_js("document.querySelectorAll('#map [data-card].v-sm-dim').length")

describe("the areas of the recipes app", {
  it("puts the code on the left at full height, the map top right, Data under it and the sidebar closed", {
    app <- open_validation()
    side <- box(app, "#rc-side")
    map <- box(app, "#rc-map")
    data <- box(app, "#rc-bottom")
    expect_equal(side$left, 0)
    expect_equal(side$bottom, 900)
    expect_gt(map$left, side$right - 1)
    expect_gt(data$top, map$bottom - 1)
    expect_gt(data$left, side$right - 1)
    expect_gt(map$height, 300)
    expect_false(shown_now(app, "#rc-sidebar-body"))
    expect_true(shown_now(app, "#rc-sidebar-open"))
  })

  it("folds the left panel to a rail, gives the map its room, keeps it folded through a redraw and opens it again", {
    app <- open_validation()
    wide <- box(app, "#rc-map")$width
    tap(app, "#rc-side-fold")
    page_settle(app)
    expect_false(shown_now(app, "#rc-side"))
    expect_gt(box(app, "#rc-map")$width, wide + 200)
    wait_page(app, "document.querySelector('#map svg').getBoundingClientRect().width > 0")
    expect_identical(focused(app), "Code")
    app$set_inputs(recipe = "sample", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.length > 0")
    page_settle(app)
    expect_false(shown_now(app, "#rc-side"))
    tap(app, "#rc-rail button[data-open=inspector]")
    expect_true(shown_now(app, "#rc-inspector"))
    expect_identical(focused(app), "Inspector")
  })

  it("folds the Code and the Inspector sections apart", {
    app <- open_validation()
    tap(app, "#rc-sec-code .rc-sechead")
    expect_false(shown_now(app, "#rc-code"))
    expect_true(shown_now(app, "#rc-inspector"))
    expect_identical(
      app$get_js("document.querySelector('#rc-sec-code .rc-sechead').getAttribute('aria-expanded')"),
      "false"
    )
    tap(app, "#rc-sec-inspector .rc-sechead")
    expect_false(shown_now(app, "#rc-inspector"))
    tap(app, "#rc-sec-code .rc-sechead")
    expect_true(shown_now(app, "#rc-code pre"))
  })

  it("folds the Data panel and shows the table of the recipe chosen meanwhile when it opens", {
    app <- open_validation()
    tall <- box(app, "#rc-map")$height
    tap(app, "#rc-bottom-fold")
    page_settle(app)
    expect_false(shown_now(app, "#rc-data"))
    expect_gt(box(app, "#rc-map")$height, tall + 100)
    app$set_inputs(recipe = "sample", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.includes('five cards')")
    tap(app, "#rc-bottom-fold")
    wait_page(app, "document.querySelectorAll('#rc-data table.rc-table tbody tr').length === 5")
    expect_true(shown_now(app, "#rc-data table"))
  })

  it("resizes the panels from the keyboard, within limits that leave the map its room", {
    app <- open_validation()
    for (grip in list(
      list(id = "rc-vgrip", area = "#rc-side", size = "width", grow = "ArrowRight", shrink = "ArrowLeft"),
      list(id = "rc-hgrip", area = "#rc-bottom", size = "height", grow = "ArrowUp", shrink = "ArrowDown")
    )) {
      app$run_js(sprintf("document.getElementById('%s').focus()", grip$id))
      first <- box(app, grip$area)[[grip$size]]
      press_key(app, grip$grow)
      expect_equal(box(app, grip$area)[[grip$size]], first + 16, info = grip$id)
      press_key(app, grip$shrink)
      expect_equal(box(app, grip$area)[[grip$size]], first, info = grip$id)
      press_key(app, "End")
      largest <- box(app, grip$area)[[grip$size]]
      now <- function() {
        as.numeric(app$get_js(sprintf("document.getElementById('%s').getAttribute('aria-valuenow')", grip$id)))
      }
      expect_equal(now(), largest, info = grip$id)
      expect_gt(box(app, "#rc-map")$width, 200)
      expect_gt(box(app, "#rc-map")$height, 150)
      press_key(app, "Home")
      expect_lt(box(app, grip$area)[[grip$size]], first)
    }
  })

  it("resizes the left panel by dragging its handle", {
    app <- open_validation()
    grip <- box(app, "#rc-vgrip")
    mouse <- function(type, x, buttons) {
      app$get_chromote_session()$Input$dispatchMouseEvent(
        type = type,
        x = x,
        y = grip$top + 100,
        button = "left",
        buttons = buttons,
        clickCount = 1
      )
    }
    mouse("mouseMoved", grip$left + 3, 0)
    mouse("mousePressed", grip$left + 3, 1)
    mouse("mouseMoved", grip$left + 90, 1)
    mouse("mouseReleased", grip$left + 90, 0)
    wait_page(
      app,
      sprintf("Math.abs(document.querySelector('#rc-side').getBoundingClientRect().width - %d) < 4", grip$left + 90)
    )
    succeed()
  })

  it("keeps the map in view while an argument is edited, at 1440 and at 1024", {
    for (width in c(1440, 1024)) {
      app <- open_validation(width = width, height = 768)
      tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
      app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
      app$run_js(
        "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Seen while typed'; i.dispatchEvent(new Event('input', { bubbles: true })); i.dispatchEvent(new Event('change', { bubbles: true }));"
      )
      wait_page(app, "document.querySelector('#map').textContent.includes('Seen while typed')")
      map <- box(app, "#rc-map")
      expect_gte(map$top, 0)
      expect_lte(map$bottom, 768)
      expect_gt(map$height, 200)
      expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
      expect_true(app$get_js("document.documentElement.scrollHeight <= window.innerHeight"))
    }
  })

  it("stacks at 390 in the order it reads, with nothing scrolling sideways and the sidebar closed under Data", {
    app <- open_validation(width = 390, height = 844)
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    order <- app$get_js(
      "['rc-mapblock', 'rc-side', 'rc-bottom', 'rc-sidebar'].map((id) => document.getElementById(id).getBoundingClientRect().top)"
    )
    expect_false(is.unsorted(unlist(order)))
    follows <- "(a, b) => Boolean(document.getElementById(a).compareDocumentPosition(document.getElementById(b)) & 4)"
    for (pair in list(c("rc-mapblock", "rc-side"), c("rc-side", "rc-bottom"), c("rc-bottom", "rc-sidebar"))) {
      expect_true(app$get_js(sprintf("(%s)('%s', '%s')", follows, pair[[1]], pair[[2]])), info = pair)
    }
    expect_false(shown_now(app, "#rc-sidebar-body"))
    # An event does not open the sidebar on a narrow page.
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    app$wait_for_js("document.querySelector('#rc-events .rc-log') !== null")
    expect_false(shown_now(app, "#rc-sidebar-body"))
  })
})

describe("the left panel on a narrow page", {
  it("folds to the rail at 390 and opens again from it, with focus following", {
    app <- open_validation(width = 390, height = 844)
    expect_true(shown_now(app, "#rc-side"))
    expect_false(shown_now(app, "#rc-rail"))
    tap(app, "#rc-side-fold")
    expect_false(shown_now(app, "#rc-side"))
    expect_true(shown_now(app, "#rc-rail"))
    expect_identical(focused(app), "Code")
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    tap(app, "#rc-rail button[data-open=code]")
    expect_true(shown_now(app, "#rc-side"))
    expect_false(shown_now(app, "#rc-rail"))
  })
})

describe("a card picked while a title is typed", {
  it("keeps the typed title, though the pick draws the Inspector again at once", {
    app <- open_validation()
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    app$run_js(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then picked'; i.dispatchEvent(new Event('input', { bubbles: true })); const c = document.querySelector('#map [data-card=\\\"code_fn\\\"]'); c.focus(); c.dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }));"
    )
    app$wait_for_js("document.querySelector('#rc-inspector button[id^=rc_down_]') !== null")
    wait_page(app, "document.querySelector('#rc-copy-text').textContent.includes('Typed then picked')")
    expect_match(app$get_js("document.querySelector('#map').textContent"), "Typed then picked", fixed = TRUE)
  })
})

describe("the Events tab", {
  it("opens with the first event, shows the input and the call back, and stays closed once the reader closes it", {
    app <- open_validation()
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    wait_page(app, "document.querySelector('#rc-events .rc-log') !== null")
    expect_true(shown_now(app, "#rc-events"))
    log <- app$get_js("document.querySelector('#rc-events').textContent")
    expect_match(log, "input$map_pick", fixed = TRUE)
    expect_match(log, "stage_map_select(\"code_fn\")", fixed = TRUE)
    tap(app, "#rc-sidebar-fold")
    expect_identical(focused(app), "rc-sidebar-open")
    tap(app, "#map .v-sm-legbtn[data-group=statuses][data-id=done]")
    app$wait_for_js("document.querySelector('#rc-events').textContent.includes('stage_map_filter')")
    expect_false(shown_now(app, "#rc-sidebar-body"))
    tap(app, "#rc-sidebar-open")
    expect_true(shown_now(app, "#rc-events .rc-log"))
  })
})

describe("a busy Check", {
  it("sends nothing more while it waits for its answer", {
    app <- open_validation()
    app$run_js("const b = document.querySelector('#rc-check'); b.click(); b.click(); b.click();")
    wait_page(
      app,
      "document.querySelector('#rc-checks .rc-results') !== null && !document.querySelector('#rc-check').hasAttribute('aria-busy')"
    )
    page_settle(app)
    expect_identical(app$get_js("document.querySelector('#rc-checks .rc-results').dataset.answered"), "1")
  })
})

describe("the Checks tab", {
  it("is filled by Check, and a result lights its card until Clear highlight", {
    app <- open_validation()
    tap(app, "#rc-check")
    wait_page(app, "document.querySelector('#rc-checks .rc-results[data-answered=\\\"1\\\"]') !== null")
    wait_page(app, "!document.querySelector('#rc-check').hasAttribute('aria-busy')")
    expect_true(shown_now(app, "#rc-checks"))
    expect_equal(faded_cards(app), 0L)
    tap(app, "#rc-checks button.rc-result[data-light=req_in]")
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-dim').length > 5")
    expect_identical(
      app$get_js(
        "document.querySelector('#rc-checks button.rc-result[data-light=req_in]').getAttribute('aria-pressed')"
      ),
      "true"
    )
    lit <- faded_cards(app)
    # A pointer on the data lights its own card, and leaves the result's lit when it goes.
    app$run_js("document.querySelector('#rc-data td[data-id=\\\"cards:code_fn\\\"]').focus()")
    wait_page(app, "!document.querySelector('#map [data-card=\\\"code_fn\\\"]').classList.contains('v-sm-dim')")
    app$run_js("document.activeElement.blur()")
    wait_page(app, "document.querySelector('#map [data-card=\\\"code_fn\\\"]').classList.contains('v-sm-dim')")
    expect_equal(faded_cards(app), lit)
    tap(app, "#rc-clear")
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-dim').length === 0")
    expect_identical(app$get_js("document.querySelectorAll('#rc-checks button[aria-pressed=true]').length"), 0L)
  })

  it("checks the map as just changed when a call is taken out and Check follows at once", {
    app <- open_validation()
    app$run_js(
      "document.querySelector('#rc-code button.rc-drop[data-drop=add_links]').click(); document.querySelector('#rc-check').click();"
    )
    wait_page(app, "document.querySelector('#rc-checks .rc-results[data-answered=\\\"1\\\"]') !== null")
    page_settle(app)
    expect_match(
      app$get_js("document.querySelector('#rc-checks').textContent"),
      "The map has no links, so there is nothing to check.",
      fixed = TRUE
    )
  })

  it("traces a card from its details in the Inspector, lights the path and lists it", {
    app <- open_validation()
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector button[id^=rc_down_]') !== null")
    expect_match(app$get_js("document.querySelector('#rc-inspector').textContent"), "A card of the map", fixed = TRUE)
    page_settle(app)
    click_now(app, "#rc-inspector button[id^=rc_down_]")
    wait_page(app, "document.querySelector('#rc-checks').textContent.includes('Downstream of')")
    expect_true(shown_now(app, "#rc-checks button.rc-result"))
    # The button is busy until the answer to its own click: the stamp carries the click's number.
    trace <- "#rc-inspector button[id^=rc_down_]"
    for (click in 2:3) {
      page_settle(app)
      click_now(app, trace)
      wait_page(
        app,
        sprintf(
          "document.querySelector('#rc-checks .rc-results[data-answered$=\\\"-downstream-%d\\\"]') !== null",
          click
        )
      )
      expect_false(app$get_js(sprintf("document.querySelector('%s').hasAttribute('aria-busy')", trace)), info = click)
    }
    wait_page(app, "document.querySelectorAll('#map [data-card].v-sm-dim').length > 0")
    succeed()
  })
})

describe("Copy with the new areas", {
  it("copies a title typed just before the click, with the code panel folded afterwards", {
    app <- open_validation()
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    app$run_js(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then copied'; i.dispatchEvent(new Event('input', { bubbles: true })); document.querySelector('#rc-copy').click();"
    )
    wait_page(app, "document.querySelector('#rc-copy-text').dataset.answered === '1'")
    expect_match(app$get_js("document.querySelector('#rc-copy-text').textContent"), "Typed then copied", fixed = TRUE)
    tap(app, "#rc-side-fold")
    expect_match(app$get_js("document.querySelector('#rc-copy-text').textContent"), "Typed then copied", fixed = TRUE)
  })
})

pick_card <- function(app, id) tap(app, sprintf("#map [data-card=\\\"%s\\\"]", id))
log_entries <- function(app) {
  app$get_js("[...document.querySelectorAll('#rc-events .rc-log li')].map((li) => li.textContent)")
}
in_view <- function(app, selector) {
  app$get_js(sprintf(
    "(() => { const r = document.querySelector('%s').getBoundingClientRect(); return r.top < window.innerHeight - 40 && r.bottom > 40; })()",
    selector
  ))
}

describe("Events after another recipe is chosen", {
  it("logs the first filter, once, and opens the sidebar with it", {
    app <- open_validation()
    app$set_inputs(recipe = "overnight", wait_ = FALSE)
    app$wait_for_js(
      "document.querySelector('#rc-about').textContent.includes('night') && document.querySelector('#map .v-sm-legbtn[data-group=statuses]') !== null"
    )
    page_settle(app)
    tap(app, "#map .v-sm-legbtn[data-group=statuses]")
    wait_page(app, "document.querySelector('#rc-events .rc-log') !== null")
    page_settle(app)
    expect_length(log_entries(app), 1L)
    expect_true(shown_now(app, "#rc-events"))
  })

  it("starts with nothing filtered, and logs nothing of its own", {
    app <- open_validation()
    tap(app, "#map .v-sm-legbtn[data-group=statuses][data-id=done]")
    wait_page(app, "document.querySelector('#rc-events .rc-log') !== null")
    app$set_inputs(recipe = "overnight", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.includes('night')")
    page_settle(app)
    Sys.sleep(0.5) # nothing announces that no entry is coming
    expect_equal(app$get_js("document.querySelectorAll('#map .v-sm-legbtn[aria-pressed=true]').length"), 0L)
    expect_false(any(grepl("map_state", unlist(log_entries(app)))))
  })
})

describe("a card the reader lets go of", {
  it("leaves the Inspector, with its trace buttons", {
    app <- open_validation()
    pick_card(app, "code_fn")
    app$wait_for_js("document.querySelector('#rc-inspector button[id^=rc_down_]') !== null")
    page_settle(app)
    pick_card(app, "code_fn")
    wait_page(app, "document.querySelector('#rc-inspector button[id^=rc_down_]') === null")
    succeed()
  })
})

describe("the room the map keeps", {
  it("stays when a widened panel meets a smaller window and an open sidebar, with the handle's values right", {
    app <- open_validation()
    for (grip in c("rc-vgrip", "rc-hgrip")) {
      app$run_js(sprintf("document.getElementById('%s').focus()", grip))
      press_key(app, "End")
    }
    app$set_window_size(900, 700)
    tap(app, "#rc-sidebar-open")
    page_settle(app)
    expect_gte(box(app, "#rc-mapblock")$width, 255)
    expect_gte(box(app, "#rc-mapblock")$height, 300)
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    for (grip in list(c("rc-vgrip", "#rc-side", "width"), c("rc-hgrip", "#rc-bottom", "height"))) {
      now <- as.numeric(app$get_js(sprintf("document.getElementById('%s').getAttribute('aria-valuenow')", grip[[1]])))
      expect_equal(now, box(app, grip[[2]])[[grip[[3]]]], tolerance = 0.02, info = grip[[1]])
    }
  })

  it("stacks the areas in a short window, so the map is not squeezed out", {
    app <- open_validation(width = 1200, height = 500)
    expect_gte(box(app, "#rc-map")$height, 200)
    expect_gt(box(app, "#rc-side")$top, box(app, "#rc-mapblock")$top)
  })
})

describe("the narrow page after a press", {
  it("keeps the code when the Inspector is folded", {
    app <- open_validation(width = 390, height = 844)
    tap(app, "#rc-sec-inspector .rc-sechead")
    expect_gt(box(app, "#rc-code")$height, 150)
  })

  it("brings the results of Check into view with focus, and the map with the card of a result", {
    app <- open_validation(width = 390, height = 844)
    tap(app, "#rc-check")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    # Most of the tab, not a sliver of it at the foot of the window, and clear of the pinned map.
    wait_page(app, "document.querySelector('#rc-sidebar').getBoundingClientRect().top <= window.innerHeight - 330")
    expect_gte(box(app, "#rc-sidebar")$top, box(app, "#rc-mapblock")$bottom - 1)
    tap(app, "#rc-checks button.rc-result[data-light=req_in]")
    wait_page(app, "document.activeElement.dataset.card === 'req_in'")
  })
})

describe("the first view of a map on a phone", {
  it("shows a card of a map with a player and a long legend", {
    app <- open_recipes("logistics", width = 390, height = 844)
    wait_page(
      app,
      "(() => { const c = document.querySelector('#map [data-card]'); if (!c) return false; const r = c.getBoundingClientRect(); const m = document.querySelector('#rc-mapblock').getBoundingClientRect(); return r.top >= m.top && r.bottom <= m.bottom + 1; })()"
    )
    succeed()
  })
})

describe("a result tapped on a phone", {
  it("has nothing over its card: the engine's box about it takes its own place", {
    app <- open_recipes("logistics", width = 390, height = 844)
    page_settle(app)
    tap(app, "#rc-check")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    tap(app, "#rc-checks button.rc-result[data-light=c_clear]")
    wait_page(app, "document.activeElement.dataset.card === 'c_clear'")
    wait_page(app, "document.querySelector('#map .sm-detail .sm-d-head') !== null")
    wait_page(
      app,
      "(() => { const c = document.querySelector('#map [data-card=c_clear]'); const r = c.getBoundingClientRect(); return c.contains(document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)); })()"
    )
    succeed()
  })
})

# Chooses the recipe `id` in the picker, and waits until its title is in the code.
choose_recipe <- function(app, id, title) {
  app$run_js(sprintf("document.querySelector('#recipe').selectize.setValue('%s')", id))
  wait_page(app, sprintf("document.querySelector('#rc-code').textContent.includes('%s')", title))
  page_settle(app)
}

describe("an edit of the code, with another recipe chosen and the first chosen again", {
  it("keeps an argument added with a chip, under the recipe's own lesson", {
    app <- open_recipes("lineage")
    page_settle(app)
    lesson <- app$get_js("document.querySelector('#rc-about').textContent.trim()")
    tap(app, "#rc-code button.rc-add[data-add=\"1:legend\"]")
    written <- "document.querySelector('#rc-code button.rc-key[data-key=\"1:legend\"]') !== null"
    wait_page(app, written)
    choose_recipe(app, "sample", "A lab sample")
    choose_recipe(app, "lineage", parts_title("lineage"))
    wait_page(app, written)
    expect_identical(app$get_js("document.querySelector('#rc-about').textContent.trim()"), lesson)
  })

  it("keeps a call taken out", {
    app <- open_recipes("lineage")
    page_settle(app)
    tap(app, "#rc-code button.rc-drop[data-drop=add_links]")
    gone <- "document.querySelector('#rc-code button.rc-addcall[data-addcall=add_links]') !== null"
    wait_page(app, gone)
    choose_recipe(app, "sample", "A lab sample")
    choose_recipe(app, "lineage", parts_title("lineage"))
    wait_page(app, gone)
    succeed()
  })
})

describe("the sidebar's tab", {
  it("stays on Checks when a card is picked after a check", {
    app <- open_validation()
    tap(app, "#rc-check")
    wait_page(app, "document.querySelector('#rc-checks .rc-results') !== null")
    pick_card(app, "code_fn")
    app$wait_for_js("document.querySelector('#rc-events .rc-log') !== null")
    page_settle(app)
    expect_true(shown_now(app, "#rc-checks"))
    expect_false(shown_now(app, "#rc-events"))
  })
})

describe("crossing the narrow width", {
  it("keeps focus on the Inspector's control and on a code key, both ways", {
    app <- open_validation()
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    page_settle(app)
    for (selector in c("#rc-inspector input[type=text]", "#rc-code button.rc-key")) {
      app$run_js(sprintf("window.__held = document.querySelector('%s'); window.__held.focus()", selector))
      for (width in c(600, 1440)) {
        app$set_window_size(width, 900)
        page_settle(app)
        expect_true(app$get_js("document.activeElement === window.__held"), info = paste(selector, width))
      }
    }
  })
})

describe("focus that can be seen", {
  it("draws the Check button's ring outside its own colour", {
    app <- open_validation()
    app$run_js("document.querySelector('#rc-check').focus({ focusVisible: true })")
    expect_gt(
      as.numeric(app$get_js("parseFloat(getComputedStyle(document.querySelector('#rc-check')).outlineOffset)")),
      0
    )
  })

  it("tells a focused pressed result and tab from pressed ones under forced colours", {
    app <- open_validation()
    tap(app, "#rc-check")
    wait_page(app, "document.querySelector('#rc-checks button.rc-result') !== null")
    tap(app, "#rc-checks button.rc-result")
    app$get_chromote_session()$Emulation$setEmulatedMedia(
      features = list(list(name = "forced-colors", value = "active"))
    )
    for (selector in c("#rc-checks button.rc-result[aria-pressed=true]", "#rc-sidebar button[data-side=checks]")) {
      ring <- sprintf(
        "(() => { const s = getComputedStyle(document.querySelector('%s')); return [s.outlineStyle, s.outlineWidth, s.outlineOffset].join(' '); })()",
        selector
      )
      app$run_js("document.activeElement.blur()")
      resting <- app$get_js(ring)
      app$run_js(sprintf("document.querySelector('%s').focus({ focusVisible: true })", selector))
      expect_false(identical(app$get_js(ring), resting), info = selector)
    }
  })
})

# TRUE when the card `id` is wholly inside the map's box and the window.
card_in_map <- function(app, id) {
  app$get_js(sprintf(
    "(() => { const c = document.querySelector('#map [data-card=\"%s\"]').getBoundingClientRect(); const m = document.querySelector('#rc-map').getBoundingClientRect(); return c.top >= m.top - 1 && c.bottom <= Math.min(m.bottom, window.innerHeight) + 1 && c.left >= m.left - 1 && c.right <= Math.min(m.right, window.innerWidth) + 1; })()",
    id
  ))
}

# The app on any recipe, also one whose chain is a single call (open_recipes() waits for a second).
open_on <- function(recipe, env = parent.frame(), width = 1440, height = 900) {
  wrapper <- withr::local_tempdir(.local_envir = env)
  writeLines(
    c("library(stagemap)", sprintf("shiny::shinyAppDir(%s)", deparse(normalizePath(app_dir)))),
    file.path(wrapper, "app.R")
  )
  app <- app_driver(wrapper, env = env, width = width, height = height)
  app$wait_for_js("document.querySelectorAll('#map [data-card]').length > 0")
  if (recipe != "sample") {
    app$set_inputs(recipe = recipe, wait_ = FALSE)
    title <- sprintf("document.querySelector('#recipe').value === '%s'", recipe)
    app$wait_for_js(title)
  }
  page_settle(app)
  app
}

describe("a result of a check on a large map", {
  it("brings its card into the map's box", {
    app <- open_on("scheduler")
    tap(app, "#rc-check")
    wait_page(app, "document.querySelector('#rc-checks button.rc-result') !== null")
    page_settle(app)
    last <- app$get_js("[...document.querySelectorAll('#rc-checks button.rc-result')].pop().dataset.light")
    app$run_js("const b = [...document.querySelectorAll('#rc-checks button.rc-result')].pop(); b.click()")
    page_settle(app)
    expect_true(card_in_map(app, last), info = last)
    expect_equal(
      app$get_js("document.querySelector('.container-fluid').scrollTop + document.documentElement.scrollTop"),
      0
    )
  })
})

describe("the map after widened panels and zoom", {
  it("keeps its room at 1024 after the left panel was widened to its end with the sidebar open", {
    app <- open_validation()
    tap(app, "#rc-check")
    page_settle(app)
    app$run_js("document.getElementById('rc-vgrip').focus()")
    press_key(app, "End")
    app$set_window_size(1024, 768)
    page_settle(app)
    expect_gte(box(app, "#rc-map")$width, 270)
  })

  it("stays usable at 720 by 450, as at 200% zoom", {
    app <- open_on("overnight", width = 720, height = 450)
    expect_gte(box(app, "#rc-map")$height, 220)
  })
})

describe("the chips of the code", {
  it("wrap, so every one is in view at 1440 and 1024", {
    for (width in c(1440, 1024)) {
      app <- open_on("sample", width = width, height = 800)
      expect_equal(
        app$get_js(
          "(() => { const pre = document.querySelector('#rc-code pre').getBoundingClientRect(); return [...document.querySelectorAll('#rc-code button.rc-add')].filter((b) => { const r = b.getBoundingClientRect(); return r.right > pre.right + 1 || r.left < pre.left - 1; }).length; })()"
        ),
        0L,
        info = width
      )
    }
  })
})

describe("the tip above the map", {
  it("speaks of stage names only where they are buttons", {
    app <- open_on("lineage")
    expect_identical(app$get_js("document.querySelector('#rc-mapblock .rc-tip').textContent.trim()"), "Click a card.")
    app$set_inputs(recipe = "overnight", wait_ = FALSE)
    wait_page(
      app,
      "document.querySelector('#rc-mapblock .rc-tip').textContent.trim() === 'Click a card or a stage name.'"
    )
    succeed()
  })
})

describe("another recipe's code", {
  it("starts at its beginning", {
    app <- open_on("overnight")
    app$run_js(
      "const p = document.querySelector('#rc-code pre'); p.scrollLeft = 400; p.scrollTop = 200; p.dispatchEvent(new Event('scroll'))"
    )
    app$set_inputs(recipe = "scheduler", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-code').textContent.toLowerCase().includes('schedul')")
    page_settle(app)
    expect_equal(
      app$get_js(
        "document.querySelector('#rc-code pre').scrollLeft + document.querySelector('#rc-code pre').scrollTop"
      ),
      0
    )
  })
})

describe("a table clicked in the code", {
  it("opens the folded Data panel on it", {
    app <- open_validation()
    tap(app, "#rc-bottom-fold")
    tap(app, "#rc-code button.rc-key.rc-tbl[data-key=\"1:stages\"]")
    wait_page(app, "document.querySelector('#rc-data table[data-table=stages]') !== null")
    expect_true(shown_now(app, "#rc-data table[data-table=stages]"))
  })
})

describe("the Events tab's entries", {
  it("hold no empty pick after another recipe, and say so where no proxy call does it", {
    app <- open_on("lineage")
    app$run_js(
      "document.querySelector('#map [data-card]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))"
    )
    app$wait_for_js("document.querySelector('#rc-events .rc-log') !== null")
    app$set_inputs(recipe = "validation", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#map [data-card=\"code_fn\"]') !== null")
    page_settle(app)
    Sys.sleep(0.5) # nothing announces that no entry is coming
    expect_length(log_entries(app), 0L)
  })
})

describe("the keyboard", {
  it("is taken to the results of Check", {
    app <- open_validation()
    app$run_js("document.querySelector('#rc-check').focus()")
    press_key(app, "Enter")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    succeed()
  })

  it("keeps focus on a card picked with Enter, goes to its trace buttons on T and back on Escape", {
    app <- open_validation()
    app$run_js("document.querySelector('#map [data-card=\"code_fn\"]').focus()")
    press_key(app, "Enter")
    wait_page(app, "document.querySelector('#rc-inspector button[data-of=code_fn]') !== null")
    page_settle(app)
    expect_identical(app$get_js("document.activeElement.dataset.card"), "code_fn")
    press_key(app, "t")
    wait_page(app, "document.activeElement.id.startsWith('rc_up_')")
    press_key(app, "Escape")
    wait_page(app, "document.activeElement.dataset.card === 'code_fn'")
    # From the results of a trace, Escape comes back too.
    press_key(app, "t")
    wait_page(app, "document.activeElement.id.startsWith('rc_up_')")
    app$run_js("document.activeElement.click()")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    press_key(app, "Escape")
    wait_page(app, "document.activeElement.dataset.card === 'code_fn'")
    # With the panel hidden and the Inspector folded, T opens them.
    app$run_js(
      "document.querySelector('#rc-sec-inspector .rc-sechead').click(); document.querySelector('#rc-side-fold').click()"
    )
    app$run_js("document.querySelector('#map [data-card=\"code_fn\"]').focus()")
    press_key(app, "t")
    wait_page(
      app,
      "document.activeElement.id.startsWith('rc_up_') && document.activeElement.getClientRects().length > 0"
    )
    succeed()
  })

  it("keeps focus in the Data panel on Escape", {
    app <- open_validation()
    app$run_js("document.querySelector('#rc-data td[data-id]').focus()")
    press_key(app, "Escape")
    page_settle(app)
    expect_true(app$get_js("document.querySelector('#rc-data').contains(document.activeElement)"))
  })
})

describe("a phone", {
  it("keeps the map in view while the title is typed", {
    app <- open_validation(width = 390, height = 844)
    tap(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    app$run_js(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.scrollIntoView({ block: 'center' })"
    )
    page_settle(app)
    map <- box(app, "#rc-mapblock")
    expect_gte(map$top, -1)
    expect_gt(map$bottom, 300)
    expect_gte(box(app, "#rc-inspector input[type=text]")$top, map$bottom - 1)
  })

  it("has targets of 24 pixels or more among the code's keys and buttons", {
    app <- open_on("overnight", width = 390, height = 844)
    small <- app$get_js(
      "[...document.querySelectorAll('#rc-code button')].filter((b) => { const r = b.getBoundingClientRect(); return r.width > 0 && (r.width < 24 || r.height < 24); }).map((b) => b.textContent.trim())"
    )
    expect_length(small, 0L)
  })
})

describe("the recipe picker in dark", {
  it("draws its group headings dark", {
    app <- open_validation()
    app$run_js(
      "document.documentElement.setAttribute('data-bs-theme', 'dark'); document.querySelector('#recipe').selectize.open()"
    )
    page_settle(app)
    light <- app$get_js(
      "(() => { const c = getComputedStyle(document.querySelector('#rc-picker .optgroup-header')).backgroundColor.match(/[0-9.]+/g).map(Number); return c.length > 3 && c[3] === 0 ? 0 : (c[0] + c[1] + c[2]) / 3; })()"
    )
    expect_lt(light, 100)
  })
})

describe("the first map at 1440", {
  it("fits the map's box", {
    app <- open_on("sample")
    expect_equal(
      app$get_js(
        "[...document.querySelectorAll('#map *')].filter((e) => e.scrollWidth > e.clientWidth + 1 && ['auto', 'scroll'].includes(getComputedStyle(e).overflowX)).map((e) => e.className.baseVal ?? e.className).length + (document.querySelector('#map').scrollWidth > document.querySelector('#map').clientWidth + 1 ? 1 : 0)"
      ),
      0L
    )
  })
})

describe("the legend's note in the Inspector", {
  it("says the legend is above the cards", {
    app <- open_validation()
    tap(app, "#rc-code button.rc-add[data-add=\"1:legend\"]")
    app$wait_for_js("document.querySelector('#rc-inspector .rc-inspector-effect') !== null")
    expect_match(
      app$get_js("document.querySelector('#rc-inspector .rc-inspector-effect').textContent"),
      "above",
      fixed = TRUE
    )
  })
})
