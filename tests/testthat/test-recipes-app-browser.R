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
    closed <- function() {
      expect_false(shown_now(app, "#rc-events"))
      expect_identical(app$get_js("document.querySelector('#rc-sidebar-fold').textContent"), "Open")
    }
    closed()
    # An event does not open the sidebar on a narrow page.
    tap(app, "#map [data-card=\\\"code_fn\\\"]")
    app$wait_for_js("document.querySelector('#rc-events .rc-log') !== null")
    closed()
  })
})

describe("the left panel on a narrow page", {
  it("folds to its head at 390 and opens again from the same button, with focus kept", {
    app <- open_validation(width = 390, height = 844)
    expect_true(shown_now(app, "#rc-code"))
    tap(app, "#rc-side-fold")
    expect_true(shown_now(app, "#rc-side-fold"))
    expect_false(shown_now(app, "#rc-code"))
    expect_false(shown_now(app, "#rc-inspector"))
    expect_false(shown_now(app, "#rc-rail"))
    expect_identical(focused(app), "rc-side-fold")
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    tap(app, "#rc-side-fold")
    expect_true(shown_now(app, "#rc-code"))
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
    expect_match(log, "sm_select(\"code_fn\")", fixed = TRUE)
    tap(app, "#rc-sidebar-fold")
    expect_identical(focused(app), "rc-sidebar-open")
    tap(app, "#map .v-sm-legbtn[data-group=statuses][data-id=done]")
    app$wait_for_js("document.querySelector('#rc-events').textContent.includes('sm_focus')")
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
  card_in_view <- paste0(
    "(() => { const c = document.querySelector('#map [data-card]'); if (!c) return false; ",
    "const r = c.getBoundingClientRect(); const m = document.querySelector('#rc-mapblock').getBoundingClientRect(); ",
    "return r.top >= m.top && r.bottom <= m.bottom + 1; })()"
  )

  # The order across a border opens as a relay: these look at its stage map, with a player and a long legend.
  as_stage_map <- function(app) {
    tap(app, "button.rc-kind[data-kind=stage]")
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.startsWith('stage_map(')")
  }

  it("shows a card of a map with a player and a long legend", {
    app <- open_recipes("logistics", width = 390, height = 844)
    as_stage_map(app)
    wait_page(app, card_in_view)
    succeed()
  })

  it("shows a card when a recipe is chosen while the one before is still on its way", {
    app <- open_recipes("overnight", width = 390, height = 844)
    page_settle(app)
    app$run_js(paste0(
      "(() => { const s = document.querySelector('#recipe').selectize; s.setValue('sample'); ",
      "setTimeout(() => s.setValue('logistics'), 20); })()"
    ))
    wait_page(app, sprintf("document.querySelector('#rc-code').textContent.includes('%s')", parts_title("logistics")))
    as_stage_map(app)
    wait_page(app, card_in_view)
    succeed()
  })
})

describe("a result tapped on a phone", {
  it("has nothing over its card: the engine's box about it takes its own place", {
    app <- open_recipes("logistics", width = 390, height = 844)
    page_settle(app)
    tap(app, "button.rc-kind[data-kind=stage]")
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.startsWith('stage_map(')")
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
      "const p = document.querySelector('#rc-code pre'); p.scrollTop = 200; p.dispatchEvent(new Event('scroll'))"
    )
    app$set_inputs(recipe = "scheduler", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-code').textContent.toLowerCase().includes('schedul')")
    page_settle(app)
    expect_equal(app$get_js("document.querySelector('#rc-code pre').scrollTop"), 0)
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

describe("the map's Full screen button", {
  for (size in list(c(1440, 900), c(390, 844))) {
    it(
      sprintf("covers the window at %d wide with an opaque map, light and dark, and gives the page back", size[[1L]]),
      {
        # Given a map with the button, which no recipe writes
        app <- open_recipes(width = size[[1L]], height = size[[2L]])
        click_now(app, "#rc-code button.rc-add[data-add=\"1:full_screen\"]")
        app$wait_for_js("document.querySelector('#rc-inspector input[type=checkbox][id$=full_screen]') !== null")
        click_now(app, "#rc-inspector input[type=checkbox][id$=full_screen]")
        app$wait_for_js("document.querySelector('#map [data-k=full-screen]') !== null")
        page_settle(app)
        ground <- "getComputedStyle(document.querySelector('#map [data-stagemap-visual]')).backgroundColor"
        expect_equal(app$get_js(ground), "rgba(0, 0, 0, 0)")
        for (theme in c("light", "dark")) {
          app$run_js(sprintf("document.documentElement.setAttribute('data-bs-theme', '%s')", theme))
          wait_page(
            app,
            sprintf("document.querySelector('#map [data-stagemap-mode]').dataset.stagemapMode === '%s'", theme)
          )
          # When the map is put over the window
          click_now(app, "#map [data-k=full-screen]")
          wait_page(app, "document.querySelector('#map .v-sm-full') !== null")
          # Then it fills the window and nothing of the app shows through it
          full <- read_json(
            app,
            "(() => {
          const map = document.querySelector('#map .v-sm-full');
          const box = map.getBoundingClientRect();
          const colour = getComputedStyle(map).backgroundColor.match(/[0-9.]+/g).map(Number);
          return JSON.stringify({
            width: box.width - innerWidth,
            height: box.height - innerHeight,
            alpha: colour.length > 3 ? colour[3] : 1,
            light: (colour[0] + colour[1] + colour[2]) / 3 > 128,
            corners: [[5, 5], [innerWidth - 20, 5], [5, innerHeight - 20], [innerWidth - 20, innerHeight - 20]]
              .every(([x, y]) => map.contains(document.elementFromPoint(x, y)))
          });
        })()"
          )
          expect_equal(full$width, 0)
          expect_equal(full$height, 0)
          expect_equal(full$alpha, 1)
          expect_identical(full$light, theme == "light")
          expect_true(full$corners)
          # And leaving it puts the map back on the page
          click_now(app, "#map [data-k=full-screen]")
          wait_page(app, "document.querySelector('#map .v-sm-full') === null")
          expect_equal(app$get_js(ground), "rgba(0, 0, 0, 0)")
        }
      }
    )
  }
})

# How the code sits in its box: whether the box scrolls sideways, the least room between a glyph or chip and each side
# of the box, how many lines wrap, and whether every wrapped row starts further in than its line's first word.
wrap_js <- "(() => {
  const pre = document.querySelector('#rc-code pre.rc-code');
  const box = pre.getBoundingClientRect();
  let left = Infinity, right = Infinity, wrapped = 0, hung = true;
  for (const line of pre.querySelectorAll('.rc-line')) {
    const rects = [];
    const walker = document.createTreeWalker(line, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node; node = walker.nextNode()) {
      if (node.parentElement.closest('.rc-drop')) continue;
      for (const found of node.data.matchAll(/[^ \\n]/g)) {
        const range = document.createRange();
        range.setStart(node, found.index);
        range.setEnd(node, found.index + 1);
        rects.push(range.getBoundingClientRect());
      }
    }
    for (const chip of line.querySelectorAll('.rc-add')) rects.push(chip.getBoundingClientRect());
    if (rects.length === 0) continue;
    left = Math.min(left, ...rects.map((r) => r.left - box.left));
    right = Math.min(right, ...rects.map((r) => box.right - r.right));
    const first = Math.min(...rects.map((r) => r.top));
    const later = rects.filter((r) => r.top > first + 8);
    if (line.classList.contains('rc-adds') || later.length === 0) continue;
    wrapped += 1;
    hung = hung && Math.min(...later.map((r) => r.left)) > rects[0].left + 4;
  }
  return JSON.stringify({ sideways: pre.scrollWidth - pre.clientWidth, left, right, wrapped, hung });
})()"

# The line of the key `key` in the code: how many rows the key takes, and how far the `mark` after its closing quote
# sits from that quote, to its right and downwards, in pixels.
closing_js <- function(key, mark) {
  sprintf(
    "(() => {
      const key = document.querySelector('#rc-code button.rc-key[data-key=\"%s\"]');
      const line = key.closest('.rc-line');
      const walker = document.createTreeWalker(line, NodeFilter.SHOW_TEXT);
      const chars = [];
      while (walker.nextNode()) {
        for (let i = 0; i < walker.currentNode.length; i += 1) chars.push([walker.currentNode, i]);
      }
      const box = (at) => {
        const range = document.createRange();
        range.setStart(chars[at][0], chars[at][1]);
        range.setEnd(chars[at][0], chars[at][1] + 1);
        return range.getBoundingClientRect();
      };
      const at = line.textContent.lastIndexOf('\"%s') + 1;
      const quote = box(at - 1);
      const mark = box(at);
      return JSON.stringify({
        rows: Math.round(key.getBoundingClientRect().height / parseFloat(getComputedStyle(key).lineHeight)),
        found: line.textContent.slice(at - 1, at + 1),
        gap: mark.left - quote.right,
        drop: mark.top - quote.top
      });
    })()",
    key,
    mark
  )
}

expect_follows_quote <- function(app, key, mark) {
  seen <- read_json(app, closing_js(key, mark))
  expect_gte(seen$rows, 2)
  expect_identical(seen$found, paste0("\"", mark))
  expect_lte(abs(seen$drop), 2)
  expect_lte(abs(seen$gap), 2)
}

describe("the code panel's long lines", {
  for (size in list(c(1440, 900), c(390, 844))) {
    it(sprintf("wrap inside the padded box at %d wide, and Copy gets no breaks from it", size[[1L]]), {
      # Given a title longer than the panel is wide, with a word that has nowhere to break
      app <- open_recipes(width = size[[1L]], height = size[[2L]])
      title <- paste("A title far longer than the code panel", strrep("x", 90L))
      click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
      app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
      app$run_js(sprintf(
        "$('#rc-inspector input[type=text][id$=title]').val('%s').trigger('input').trigger('change')",
        title
      ))
      app$wait_for_js(sprintf("document.querySelector('#rc-code').textContent.includes('%s')", title))
      page_settle(app)
      # Then nothing runs to the edges or out of sight, chips included
      seen <- read_json(app, wrap_js)
      expect_lte(seen$sideways, 0)
      expect_gte(seen$left, 10)
      expect_gte(seen$right, 10)
      expect_gte(seen$wrapped, 1)
      expect_true(seen$hung)
      # And the copy text is the code with its own lines only
      copied <- app$get_js("document.querySelector('#rc-copy-text').textContent")
      expect_true(grepl(sprintf("title = \"%s\"", title), copied, fixed = TRUE))
    })
  }

  for (size in list(c(1440, 900), c(390, 844))) {
    it(sprintf("keep the comma right after a wrapped title's closing quote at %d wide", size[[1L]]), {
      # Given a title that wraps, its last row shorter than the ones above
      app <- open_recipes(width = size[[1L]], height = size[[2L]])
      title <- paste(strrep("x", 90L), "end")
      click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
      app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
      app$run_js(sprintf(
        "$('#rc-inspector input[type=text][id$=title]').val('%s').trigger('input').trigger('change')",
        title
      ))
      app$wait_for_js(sprintf("document.querySelector('#rc-code').textContent.includes('%s')", title))
      page_settle(app)
      expect_follows_quote(app, "1:title", ",")
    })
  }

  it("keep the closing bracket right after a wrapped last argument of a call on one line", {
    # Given a window too narrow for the argument itself, whatever the code font
    app <- open_recipes("trial", width = 320, height = 844)
    page_settle(app)
    expect_follows_quote(app, "4:intro", ")")
  })

  it("keeps a take out button on the first row of its line, clear of the code", {
    app <- open_recipes(width = 1440, height = 900)
    expect_true(app$get_js(
      "[...document.querySelectorAll('#rc-code button.rc-drop')].every((drop) => {
        const line = drop.closest('.rc-line');
        const own = drop.getBoundingClientRect();
        const name = line.querySelector('.rc-key').getBoundingClientRect();
        return own.top < name.bottom && own.bottom > name.top && own.right <= line.getBoundingClientRect().right + 1;
      })"
    ))
  })
})

# The elements outside the map that are drawn on a light ground, by name. Check is left out: it is filled with the
# accent, which is light in dark.
light_grounds_js <- "[...document.querySelectorAll('body *')].filter((node) => {
  if (node.closest('#map, #rc-check') || !node.getClientRects().length) return false;
  const colour = getComputedStyle(node).backgroundColor.match(/[0-9.]+/g).map(Number);
  return (colour.length < 4 || colour[3] > 0.5) && (colour[0] + colour[1] + colour[2]) / 3 > 170 &&
    node.getBoundingClientRect().width > 6;
}).map((node) => node.tagName + '#' + node.id + '.' + node.className).join(' ')"

# The theme the page asks for, the pressed button, the map's mode and whether the page's ground is dark.
theme_js <- "JSON.stringify({
  asked: document.documentElement.getAttribute('data-bs-theme'),
  pressed: [...document.querySelectorAll('button[data-scheme][aria-pressed=true]')].map((b) => b.dataset.scheme),
  map: document.querySelector('#map [data-stagemap-mode]').dataset.stagemapMode,
  dark: getComputedStyle(document.body).backgroundColor.match(/[0-9]+/g).slice(0, 3).reduce((a, b) => a + +b, 0) < 200
})"

expect_theme <- function(app, pressed, shown) {
  wait_page(app, sprintf("document.querySelector('#map [data-stagemap-mode]').dataset.stagemapMode === '%s'", shown))
  seen <- read_json(app, theme_js)
  expect_identical(seen$asked, shown)
  expect_identical(unlist(seen$pressed), pressed)
  expect_identical(seen$map, shown)
  expect_identical(seen$dark, shown == "dark")
}

describe("the theme buttons in the bar", {
  it("start on System and follow the system's setting as it changes", {
    app <- open_recipes()
    system_is <- function(value) {
      app$get_chromote_session()$Emulation$setEmulatedMedia(
        features = list(list(name = "prefers-color-scheme", value = value))
      )
    }
    system_is("dark")
    expect_theme(app, "system", "dark")
    system_is("light")
    expect_theme(app, "system", "light")
    # A choice of the reader's holds whatever the system says
    click_now(app, "button[data-scheme=dark]")
    expect_theme(app, "dark", "dark")
    system_is("dark")
    click_now(app, "button[data-scheme=light]")
    expect_theme(app, "light", "light")
    click_now(app, "button[data-scheme=system]")
    expect_theme(app, "system", "dark")
  })

  it("turn every panel and the map dark, and keep them so through another recipe", {
    app <- open_recipes()
    click_now(app, "button[data-scheme=dark]")
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    click_now(app, "#rc-check")
    app$wait_for_js("document.querySelector('#rc-checks .rc-results') !== null")
    page_settle(app)
    expect_identical(app$get_js(light_grounds_js), "")
    app$set_inputs(recipe = "lineage", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.length > 0")
    page_settle(app)
    expect_theme(app, "dark", "dark")
    expect_identical(app$get_js(light_grounds_js), "")
  })
})

# Whether the page would ask before it is left.
leaving_js <- "(() => { const e = new Event('beforeunload', { cancelable: true }); window.dispatchEvent(e); return e.defaultPrevented; })()"

# The title of the recipe, as the code shows it.
shown_title_js <- "document.querySelector('#rc-code button.rc-key[data-key=\"1:title\"]').textContent"

# The sample recipe with a new title typed and drawn.
open_edited <- function(title, env = parent.frame()) {
  app <- open_on("sample", env = env)
  click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
  app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
  app$run_js(sprintf(
    "$('#rc-inspector input[type=text][id$=title]').val('%s').trigger('input').trigger('change')",
    title
  ))
  wait_page(app, sprintf("%s.includes('%s')", shown_title_js, title))
  app
}

describe("Reset this recipe", {
  it("asks about an edit with focus on keeping it, takes Escape as no, and resets on yes", {
    app <- open_edited("Edited title")
    wait_page(app, leaving_js)
    click_now(app, "#rc_reset")
    wait_page(app, "document.activeElement?.id === 'rc_no'")
    app$run_js(
      "document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true, cancelable: true }))"
    )
    wait_page(app, "document.querySelector('#rc_no') === null && document.activeElement?.id === 'rc_reset'")
    expect_match(app$get_js(shown_title_js), "Edited title", fixed = TRUE)
    click_now(app, "#rc_reset")
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    click_now(app, "#rc_yes")
    wait_page(app, sprintf("!%s.includes('Edited title')", shown_title_js))
    wait_page(app, sprintf("!(%s)", leaving_js))
    expect_match(app$get_js(shown_title_js), parts_title("sample"), fixed = TRUE)
    expect_identical(app$get_js("document.activeElement?.id"), "rc_reset")
  })

  it("asks about a title still waiting to be sent when it is pressed at once", {
    app <- open_on("sample")
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
    page_settle(app)
    # Typed and Reset pressed in one go: the box holds focus, and nothing has waited for the server.
    app$run_js(
      "const box = document.querySelector('#rc-inspector input[type=text][id$=title]');
      box.focus();
      box.value = 'Typed at once';
      box.dispatchEvent(new Event('input', { bubbles: true }));
      document.querySelector('#rc_reset').click();"
    )
    wait_page(app, "document.querySelector('#rc_yes') !== null")
    expect_match(app$get_js(shown_title_js), "Typed at once", fixed = TRUE)
  })
})

describe("the recipes app without a way to add data", {
  it("offers no data entry, only the recipes' tables", {
    app <- open_on("sample")
    expect_identical(
      app$get_js(
        "[...document.querySelectorAll('button, input[type=file], textarea')].filter((c) => /add data|upload|paste|empty tables/i.test(c.textContent + c.type)).length"
      ),
      0L
    )
    expect_true(app$get_js("document.querySelector('#rc-data table[data-table=cards]') !== null"))
    expect_gt(app$get_js("document.querySelector('#rc-data').getBoundingClientRect().height"), 100)
    expect_false(app$get_js(leaving_js))
  })
})

# The points of the open picker's list, as far as the window shows it, where something else is on top of it.
covered_js <- "(() => {
  const list = document.querySelector('#rc-picker .selectize-dropdown');
  const box = list.getBoundingClientRect();
  const bottom = Math.min(box.bottom, innerHeight) - 3;
  const out = [];
  for (let y = box.top + 3; y < bottom; y += 12) {
    for (const x of [box.left + 3, box.left + box.width / 2, box.right - 3]) {
      const hit = document.elementFromPoint(x, y);
      if (!list.contains(hit)) out.push(Math.round(x) + ',' + Math.round(y) + ' ' + hit?.className);
    }
  }
  return JSON.stringify({ height: bottom - box.top, covered: out.slice(0, 3).join('; ') });
})()"

# Chooses the recipe, opens the picker's list over its drawn map and expects nothing on top of the list.
expect_list_on_top <- function(app, recipe) {
  app$run_js(sprintf("document.querySelector('#recipe').selectize.setValue('%s')", recipe))
  app$wait_for_js(sprintf("document.querySelector('#recipe').value === '%s'", recipe))
  page_settle(app)
  app$run_js("document.querySelector('#recipe').selectize.open()")
  wait_page(app, "document.querySelector('#rc-picker .selectize-dropdown').getClientRects().length > 0")
  seen <- read_json(app, covered_js)
  expect_gt(seen$height, 100)
  expect_identical(seen$covered, "", info = recipe)
  app$run_js("document.querySelector('#recipe').selectize.close(); document.querySelector('#recipe').selectize.blur()")
}

describe("the recipe picker's list", {
  it("opens over the map of every recipe", {
    app <- open_recipes()
    for (recipe in app$get_js("Object.keys(document.querySelector('#recipe').selectize.options).join()") |>
      strsplit(",") |>
      unlist()) {
      expect_list_on_top(app, recipe)
    }
  })

  it("opens over grid and dates maps in dark and on a phone's pinned map", {
    for (size in list(c(1440, 900), c(390, 844))) {
      app <- open_recipes(width = size[[1L]], height = size[[2L]])
      click_now(app, "button[data-scheme=dark]")
      for (recipe in c("startup", "validation", "scheduler")) {
        expect_list_on_top(app, recipe)
      }
      app$stop()
    }
  })
})

# The head of each area that folds at the foot of a narrow page: its height, the button's words, how far its right edge
# and its name are from the head's edges, and the height of the whole area.
heads_js <- "JSON.stringify(['#rc-side', '#rc-bottom', '#rc-sidebar'].map((area) => {
  const box = document.querySelector(area).getBoundingClientRect();
  const head = document.querySelector(area + ' .rc-panelhead');
  const at = head.getBoundingClientRect();
  const button = head.querySelector(':scope > [id$=-fold]');
  const name = [...head.querySelectorAll('strong')].find((node) => node.getClientRects().length > 0);
  const end = button.getBoundingClientRect();
  return {
    area: Math.round(box.height), head: Math.round(at.height), says: button.textContent, name: name.textContent,
    right: Math.round(at.right - end.right), left: Math.round(name.getBoundingClientRect().left - at.left),
    shown: [...head.querySelectorAll('button')].filter((b) => b.getClientRects().length > 0).length
  };
}))"

describe("the folded areas of a narrow page", {
  it("are one head each, alike, and each opens from the button that folded it", {
    app <- open_on("overnight", width = 390, height = 844)
    # Given the left panel and the Data panel folded; the sidebar starts closed
    tap(app, "#rc-side-fold")
    tap(app, "#rc-bottom-fold")
    page_settle(app)
    heads <- read_json(app, heads_js)
    pick <- function(field) unlist(lapply(heads, `[[`, field))
    expect_identical(pick("name"), c("Edit", "Data", "Events, Checks and Verbs"))
    expect_identical(pick("says"), rep("Open", 3L))
    expect_identical(pick("shown"), rep(1L, 3L))
    expect_length(unique(pick("head")), 1L)
    expect_length(unique(pick("right")), 1L)
    expect_length(unique(pick("left")), 1L)
    expect_true(all(pick("area") - pick("head") <= 2L))
    expect_false(shown_now(app, "#rc-sidebar-open"))
    # Then each button opens its own area and then says Collapse, in the same place
    for (button in c("#rc-side-fold", "#rc-bottom-fold", "#rc-sidebar-fold")) {
      tap(app, button)
      expect_identical(app$get_js(sprintf("document.querySelector('%s').textContent", button)), "Collapse")
    }
    expect_true(shown_now(app, "#rc-code"))
    expect_true(shown_now(app, "#rc-data"))
    expect_true(shown_now(app, "#rc-events"))
    expect_identical(
      unlist(lapply(read_json(app, heads_js), `[[`, "name")),
      c("Edit", "Data", "Events, Checks and Verbs")
    )
    tap(app, "#rc-sidebar-fold")
    expect_false(shown_now(app, "#rc-events"))
    expect_identical(focused(app), "rc-sidebar-fold")
  })
})

# Whether anything in the bar lies over anything else or runs off the page, and the rows the two pairs sit on.
bar_js <- "(() => {
  const nodes = ['.rc-brand', '#rc-picker label', '#rc-picker .selectize-control', '#rc-copy', '#rc-copy-module',
    '.rc-theme'].map((s) => [s, document.querySelector(s).getBoundingClientRect()]);
  const over = [];
  for (const [i, [a, one]] of nodes.entries()) {
    if (one.left < 0 || one.right > innerWidth + 0.5) over.push(a + ' off the page');
    for (const [b, other] of nodes.slice(i + 1)) {
      if (one.left < other.right - 0.5 && other.left < one.right - 0.5 &&
        one.top < other.bottom - 0.5 && other.top < one.bottom - 0.5) over.push(a + ' over ' + b);
    }
  }
  const rows = (s) => new Set([...document.querySelectorAll(s)].map((n) => Math.round(n.getBoundingClientRect().top))).size;
  return JSON.stringify({
    over: over.join('; '), copies: rows('.rc-copy'), themes: rows('.rc-theme button'),
    cut: [...document.querySelectorAll('.rc-top button')].filter((b) => b.scrollWidth > b.clientWidth + 1).length
  });
})()"

describe("the top bar", {
  it("fits both copy buttons and the theme at every width, with nothing over anything else", {
    app <- open_on("overnight", width = 390, height = 844)
    for (width in c(390, 480, 700, 761, 900, 1024, 1440)) {
      app$set_window_size(width, 844)
      page_settle(app)
      seen <- read_json(app, bar_js)
      expect_identical(seen$over, "", info = width)
      expect_identical(seen$copies, 1L, info = width)
      expect_identical(seen$themes, 1L, info = width)
      expect_identical(seen$cut, 0L, info = width)
    }
  })

  it("keeps the theme beside the copy buttons while a long word about a copy shows", {
    app <- open_on("overnight")
    app$run_js(
      "document.querySelector('.rc-status').textContent =
        'Copy failed. The text to copy is shown below and selected: press Ctrl+C or Cmd+C.'"
    )
    rows <- "(() => {
      const mid = (s) => { const b = document.querySelector(s).getBoundingClientRect(); return b.top + b.height / 2; };
      return Math.abs(mid('.rc-theme') - mid('#rc-copy'));
    })()"
    for (width in c(1440, 1024)) {
      app$set_window_size(width, 900)
      page_settle(app)
      expect_lt(app$get_js(rows), 4)
      expect_identical(read_json(app, bar_js)$over, "", info = width)
    }
    app$set_window_size(390, 844)
    page_settle(app)
    expect_identical(read_json(app, bar_js)$over, "")
  })
})

# The text the module button's source holds once the server has answered the page's click number `n`.
module_after <- function(app, n) {
  wait_page(app, sprintf("document.querySelector('#rc-module-text').dataset.answered === '%d'", n))
  app$get_js("document.querySelector('#rc-module-text').textContent")
}

# Runs the copied script as pasted, in a Chrome of its own, and waits for its map's cards.
run_copied <- function(script, env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  writeLines(script, file.path(dir, "app.R"), useBytes = TRUE)
  app <- app_driver(dir, env = env, width = 1440, height = 900)
  app$wait_for_js("document.querySelectorAll('#first-map [data-card]').length > 0")
  app
}

describe("Copy Shiny module", {
  it("copies a title typed just before the click", {
    app <- open_recipes()
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text][id$=title]') !== null")
    page_settle(app)
    app$run_js(
      "const box = document.querySelector('#rc-inspector input[type=text][id$=title]');
      box.focus();
      box.value = 'Typed then copied';
      box.dispatchEvent(new Event('input', { bubbles: true }));
      document.querySelector('#rc-copy-module').click();"
    )
    copied <- module_after(app, 1L)
    expect_match(copied, "title = \"Typed then copied\"", fixed = TRUE)
    expect_match(copied, "my_map_module_server <- function", fixed = TRUE)
  })

  for (recipe in c("overnight", "validation")) {
    it(sprintf("gives a script that runs and draws the %s recipe's map, picked cards and all", recipe), {
      app <- open_on(recipe)
      click_now(app, "#rc-copy-module")
      copied <- module_after(app, 1L)
      cards <- app$get_js("document.querySelectorAll('#map [data-card]').length")
      app$stop()
      ran <- run_copied(copied)
      expect_identical(ran$get_js("document.querySelectorAll('#first-map [data-card]').length"), cards)
      first <- ran$get_js("document.querySelector('#first-map [data-card]').dataset.card")
      tap(ran, "#first-map [data-card]")
      wait_page(ran, sprintf("document.querySelector('#picked').textContent.includes('%s')", first))
      succeed()
    })
  }
})

# Folds or opens the left panel, the Data panel and the sidebar of a stacked page by their heads' buttons.
set_folds <- function(app, open) {
  buttons <- c("#rc-side-fold", "#rc-bottom-fold", "#rc-sidebar-fold")
  for (i in seq_along(buttons)) {
    now <- app$get_js(sprintf("document.querySelector('%s').getAttribute('aria-expanded') === 'true'", buttons[[i]]))
    if (!identical(now, open[[i]])) {
      tap(app, buttons[[i]])
    }
  }
  app$run_js("window.scrollTo(0, 0)")
  page_settle(app)
}

# Where a stacked page's areas are: the room under the last one, how far the page runs past the window, the map's
# height, how much one area lies over the next, and whether the page runs sideways.
stack_js <- "(() => {
  const boxes = ['#rc-mapblock', '#rc-side', '#rc-bottom', '#rc-sidebar']
    .map((s) => document.querySelector(s).getBoundingClientRect());
  const page = document.documentElement;
  return JSON.stringify({
    under: innerHeight - boxes[3].bottom,
    past: page.scrollHeight - innerHeight,
    sideways: page.scrollWidth - innerWidth,
    map: boxes[0].height,
    drawn: document.querySelector('#map').getBoundingClientRect().height,
    over: Math.max(...boxes.slice(1).map((box, i) => boxes[i].bottom - box.top))
  });
})()"

# The parts of a stacked page that a press cannot reach, scrolled to the foot of the window: each head's button and,
# of an open area, something inside it. The phone's pinned map must not be what lies over them.
unreached_js <- "(() => {
  const wanted = ['#rc-side-fold', '#rc-bottom-fold', '#rc-sidebar-fold', '#rc-code button.rc-key',
    '#rc-code button.rc-addcall', '#rc-inspector', '#rc-data button.rc-tab', '#rc-data .rc-table tr:last-child td',
    '#rc-sidebar button[data-side=checks]', '#rc-events'];
  const out = [];
  for (const selector of wanted) {
    const node = [...document.querySelectorAll(selector)].pop();
    if (!node || node.getClientRects().length === 0) continue;
    node.scrollIntoView({ block: 'end', inline: 'nearest' });
    const box = node.getBoundingClientRect();
    // Above the foot of the box, where a scroll box may lay its own scroll bar.
    const hit = document.elementFromPoint(box.left + Math.min(box.width, 40) / 2, box.bottom - Math.min(box.height * 0.8, 30));
    if (!node.contains(hit)) out.push(selector + ' under ' + (hit?.id || hit?.className));
  }
  window.scrollTo(0, 0);
  return out.join('; ');
})()"

describe("the room of a stacked page", {
  # Narrow and tall, narrow and short, at both ends of the narrow widths.
  sizes <- list(c(390, 844), c(700, 1000), c(390, 568), c(700, 500))
  folds <- expand.grid(side = c(FALSE, TRUE), data = c(FALSE, TRUE), sidebar = c(FALSE, TRUE))
  for (recipe in c("startup", "validation")) {
    it(sprintf("goes to the %s map, and every fold leaves the areas apart and in reach", recipe), {
      app <- open_on(recipe, width = 390, height = 844)
      for (size in sizes) {
        app$set_window_size(size[[1L]], size[[2L]])
        for (i in seq_len(nrow(folds))) {
          open <- unlist(folds[i, ], use.names = FALSE)
          set_folds(app, open)
          at <- paste(c(size, as.integer(open)), collapse = " ")
          seen <- read_json(app, stack_js)
          expect_lte(seen$over, 0.5, label = paste("overlap at", at))
          expect_lte(seen$sideways, 0, label = paste("sideways at", at))
          expect_gte(seen$map, 239, label = paste("map at", at))
          expect_gt(seen$drawn, 100, label = paste("drawn map at", at))
          # A page that does not scroll has no room left under its last area: the map has it.
          if (seen$past <= 1) {
            expect_lt(abs(seen$under), 1.5, label = paste("room under the last area at", at))
          }
          # With everything folded the page does not scroll: the three heads rest at the foot of the window.
          if (!any(open)) {
            expect_lte(seen$past, 1, label = paste("page past the window at", at))
          }
          expect_identical(app$get_js(unreached_js), "", info = at)
        }
      }
    })
  }
})

describe("a kind chosen while a title is typed", {
  it("keeps the typed title and draws the map and its code as the new kind", {
    app <- open_recipes("qc")
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    # The title and the kind in one go: the page sends the waiting title before the kind.
    app$run_js(paste(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then relay';",
      "i.dispatchEvent(new Event('input', { bubbles: true }));",
      "document.querySelector('button.rc-kind[data-kind=\"relay\"]').click();"
    ))
    wait_page(
      app,
      "document.querySelector('button.rc-kind[data-kind=\"relay\"]')?.getAttribute('aria-pressed') === 'true'"
    )
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.startsWith('relay_map(')")
    code <- app$get_js("document.querySelector('#rc-code pre').textContent")
    expect_match(code, "Typed then relay", fixed = TRUE)
    expect_false(app$get_js("document.querySelector('#rc-map .shiny-output-error') !== null"))
  })

  it("draws a second kind beside the map while Compare is pressed, and only then", {
    app <- open_recipes("qc")
    expect_identical(app$get_js("getComputedStyle(document.querySelector('#rc-map2')).display"), "none")
    tap(app, "button.rc-compare")
    wait_page(app, "document.querySelectorAll('#rc-map2 [data-card]').length > 0")
    expect_identical(app$get_js("getComputedStyle(document.querySelector('#rc-map2')).display"), "block")
    tap(app, "button.rc-compare")
    wait_page(app, "getComputedStyle(document.querySelector('#rc-map2')).display === 'none'")
  })
})

describe("a look and a verb chosen while a title is typed", {
  type_title <- function(app, title) {
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    sprintf(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = '%s'; i.dispatchEvent(new Event('input', { bubbles: true }));",
      title
    )
  }

  it("keeps the typed title with the look, and with the verb", {
    app <- open_recipes("qc")
    app$run_js(paste(
      type_title(app, "Typed then violet"),
      "document.querySelector('button.rc-look[data-look=\"violet\"]').click();"
    ))
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.includes('map_theme')")
    expect_match(app$get_js("document.querySelector('#rc-code pre').textContent"), "Typed then violet", fixed = TRUE)
    tap(app, "#rc-sidebar-open")
    tap(app, "button[data-side=\"verbs\"]")
    # The title's control is still open from the edit above: type into it again, without a new drawing.
    app$run_js(paste(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = 'Typed then hidden';",
      "i.dispatchEvent(new Event('input', { bubbles: true }));",
      "document.querySelector('button.rc-verb[data-verb=\"hide\"]').click();"
    ))
    wait_page(app, "document.querySelector('.rc-verb-ran')?.textContent.includes('sm_hide')")
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.includes('Typed then hidden')")
  })

  it("keeps focus on Compare and on a verb after their own row is drawn again", {
    app <- open_recipes("qc")
    app$run_js("const b = document.querySelector('button.rc-compare'); b.focus(); b.click();")
    wait_page(app, "document.querySelector('button.rc-compare')?.getAttribute('aria-pressed') === 'true'")
    wait_page(app, "document.activeElement?.matches('button.rc-compare')")
    tap(app, "#rc-sidebar-open")
    tap(app, "button[data-side=\"verbs\"]")
    app$run_js("const v = document.querySelector('button.rc-verb[data-verb=\"select\"]'); v.focus(); v.click();")
    wait_page(app, "document.querySelector('.rc-verb-ran') !== null")
    wait_page(app, "document.activeElement?.dataset.verb === 'select'")
    succeed()
  })
})

describe("the kinds a recipe is not written for, and the kind beside the map", {
  it("says why a dimmed kind is not drawn, and draws the kind chosen beside the map at once", {
    app <- open_recipes("qc")
    # A dimmed kind keeps the map as it is and says why, in words a screen reader reads too.
    tap(app, "button.rc-kind[data-kind=\"dates\"]")
    wait_page(app, "document.querySelector('.rc-kind-note')?.textContent.includes('not offered')")
    expect_true(app$get_js("document.querySelector('#rc-code pre').textContent.startsWith('stage_map(')"))
    # Compare and the kind beside it in one go: the second map is the kind chosen.
    app$stop()
    # A recipe of three kinds: the map beside starts on the stage map, then shows the relay chosen.
    app <- open_recipes("startup")
    tap(app, "button.rc-compare")
    wait_page(
      app,
      "document.querySelector('button.rc-beside[data-beside=\"stage\"]')?.getAttribute('aria-pressed') === 'true'"
    )
    app$run_js("document.querySelector('button.rc-beside[data-beside=\"relay\"]').click();")
    wait_page(
      app,
      paste0(
        "(() => { try { const x = JSON.parse(document.querySelector('#rc-map2 script[data-for]').textContent).x; ",
        "const data = typeof x.data === 'string' ? JSON.parse(x.data) : x.data; ",
        "return data.options.layout === 'relay' && document.querySelectorAll('#rc-map2 [data-card]').length > 0; ",
        "} catch (e) { return false; } })()"
      )
    )
    expect_identical(
      app$get_js("document.querySelector('button.rc-beside[data-beside=\"relay\"]').getAttribute('aria-pressed')"),
      "true"
    )
  })
})

describe("a relay on a phone", {
  it("shows a card of the border order as it opens, as a relay", {
    app <- open_recipes("logistics", width = 390, height = 844)
    wait_page(app, "document.querySelector('#rc-code pre')?.textContent.startsWith('relay_map(')")
    wait_page(
      app,
      paste0(
        # On a phone a relay is a list: each item under the cards it passes.
        "(() => { const c = document.querySelector('#map .v-sm-list [data-item]'); if (!c) return false; ",
        "const r = c.getBoundingClientRect(); const m = document.querySelector('#rc-mapblock').getBoundingClientRect(); ",
        "return r.height > 0 && r.top >= m.top && r.top < m.bottom; })()"
      )
    )
    expect_false(app$get_js("document.documentElement.scrollWidth > window.innerWidth"))
  })
})

describe("the map over the whole window", {
  it("covers the window with both maps while Compare is on, and Escape brings the page back", {
    app <- open_recipes("qc")
    tap(app, "button.rc-compare")
    wait_page(app, "document.querySelectorAll('#rc-map2 [data-card]').length > 0")
    tap(app, "#rc-full")
    wait_page(app, "document.querySelector('#rc-mapblock').classList.contains('rc-full')")
    box <- read_json(
      app,
      paste0(
        "JSON.stringify((() => { const r = document.querySelector('#rc-mapblock').getBoundingClientRect(); ",
        "return { w: r.width, h: r.height, two: getComputedStyle(document.querySelector('#rc-map2')).display }; })())"
      )
    )
    expect_gte(box$w, 1439)
    expect_gte(box$h, 899)
    expect_identical(box$two, "block")
    expect_identical(app$get_js("document.querySelector('#rc-full').getAttribute('aria-pressed')"), "true")
    app$run_js("document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));")
    wait_page(app, "!document.querySelector('#rc-mapblock').classList.contains('rc-full')")
    expect_identical(app$get_js("document.querySelector('#rc-full').getAttribute('aria-pressed')"), "false")
  })
})

describe("the recipe picker on one line", {
  it("keeps the chosen recipe, its title and kinds, on one line", {
    app <- open_recipes("qc")
    lines <- app$get_js(paste0(
      "(() => { const i = document.querySelector('#rc-picker .selectize-input > .item'); ",
      "return Math.round(i.getBoundingClientRect().height / parseFloat(getComputedStyle(i).lineHeight)); })()"
    ))
    expect_identical(lines, 1L)
  })
})

describe("the Theme panel", {
  it("opens beside the map without covering it, and closes with Escape back to its button", {
    app <- open_recipes("qc")
    before <- app$get_js("document.querySelector('#rc-map').getBoundingClientRect().width")
    tap(app, "#rc-theme-btn")
    wait_page(app, "!document.querySelector('#rc-theme-panel').hidden")
    seen <- read_json(
      app,
      paste0(
        "JSON.stringify((() => { const p = document.querySelector('#rc-theme-panel').getBoundingClientRect(); ",
        "const m = document.querySelector('#rc-map').getBoundingClientRect(); ",
        "return { apart: m.right <= p.left + 1, width: m.width }; })())"
      )
    )
    expect_true(seen$apart)
    expect_lt(seen$width, before)
    expect_identical(app$get_js("document.querySelector('#rc-theme-btn').getAttribute('aria-expanded')"), "true")
    app$run_js(paste0(
      "document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));"
    ))
    wait_page(app, "document.querySelector('#rc-theme-panel').hidden")
    wait_page(app, "document.activeElement?.id === 'rc-theme-btn'")
  })

  it("copies a colour typed in the panel just before Copy, and a look redraws the panel", {
    app <- open_recipes("qc")
    tap(app, "#rc-theme-btn")
    wait_page(app, "document.querySelector('#rc-theme-panel input.rc-th-hex[data-part=accent]') !== null")
    # The colour and Copy in one go: the box is left (change) before the copy is asked for.
    app$run_js(paste(
      "const h = document.querySelector('#rc-theme-panel input.rc-th-hex[data-part=accent]'); h.focus();",
      "h.value = '#1d4ed8'; h.dispatchEvent(new Event('change', { bubbles: true }));",
      "document.querySelector('#rc-copy').click();"
    ))
    wait_page(app, "document.querySelector('#rc-copy-text').dataset.answered === '1'")
    expect_match(
      app$get_js("document.querySelector('#rc-copy-text').textContent"),
      'theme = map_theme(accent = "#1d4ed8")',
      fixed = TRUE
    )
    tap(app, "#rc-theme-panel button.rc-look[data-look=\"serif\"]")
    wait_page(
      app,
      paste0(
        "document.querySelector('#rc-theme-panel input.rc-th-hex[data-part=accent]')?.value === '#9a3412'"
      )
    )
    succeed()
  })
})
