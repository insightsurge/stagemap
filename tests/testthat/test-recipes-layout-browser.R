skip_without_chrome()

# The recipes app in a real browser (inst/examples/recipes/; what the three browser files share is in
# helper-recipes.R): its areas (how they fold, resize and stack), and in the code panel the room above the chosen
# argument's outline, where each call's "x take out" sits and when it shows, and how long lines wrap. The recipe
# "overnight" has four calls: stage_map(), which cannot be taken out, then add_links(), add_zones() and add_links(), each
# line ending with its button; add_links() fits on one line.

# One app for the tests of this file, opened afresh for each (shared_app(), helper-shiny.R).
recipes_page <- shared_app(recipes_start, env = environment())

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

# Moves the mouse onto the name of the call `fn`, on its line and away from its take out button, once the name has come
# to rest (wait_spot()).
point_at_line <- function(app, fn) {
  spot <- wait_spot(app, sprintf(".rc-line:has(button.rc-drop[data-drop=\"%s\"]) .rc-key", fn))
  app$get_chromote_session()$Input$dispatchMouseEvent(type = "mouseMoved", x = spot[[1L]], y = spot[[2L]])
  invisible(app)
}

describe("the chosen argument in the code panel", {
  it("keeps 0.4em between its outline and the line above, with the focus ring too", {
    app <- open_recipes(recipes_page)
    click_now(app, "#rc-code button.rc-key[data-key=\"2:kinds\"]")
    app$wait_for_js(
      "document.querySelector('#rc-code button.rc-key[data-key=\"2:kinds\"]').getAttribute('aria-pressed') === 'true'"
    )
    # The page gives the key focus once the code is drawn again; a keyboard user has the ring.
    app$run_js("document.querySelector('#rc-code button.rc-key[data-key=\"2:kinds\"]').focus({ focusVisible: true })")
    room <- page_json(app, room_js("2:kinds"))
    expect_equal(room$pressed, "true")
    expect_gte(room$reach, 3)
    expect_gte(room$gap, 0.4 * room$em)
  })

  it("is not clipped at the top of the code box when it is on the first line", {
    app <- open_recipes(recipes_page)
    click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js(
      "document.querySelector('#rc-code button.rc-key[data-key=\"1:title\"]').getAttribute('aria-pressed') === 'true'"
    )
    app$run_js("document.querySelector('#rc-code button.rc-key[data-key=\"1:title\"]').focus({ focusVisible: true })")
    room <- page_json(app, room_js("1:title"))
    expect_equal(room$pressed, "true")
    expect_gte(room$fromTop, 0.4 * room$em)
  })
})

describe("the take out button of a call", {
  it("is the last thing on the call's line, after its closing bracket, and not beside the name", {
    app <- open_recipes(recipes_page)
    state <- page_json(app, drop_js("add_links"))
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
    app <- open_recipes(recipes_page)
    app$get_chromote_session()$Input$dispatchMouseEvent(type = "mouseMoved", x = 2, y = 2)
    resting <- page_json(app, drop_js("add_links"))
    expect_equal(resting$opacity, 0)
    expect_equal(resting$pointer, "none")
    point_at_line(app, "add_links")
    app$wait_for_js(sprintf(
      "(%s).opacity === 1",
      sub("JSON.stringify", "(x => x)", drop_js("add_links"), fixed = TRUE)
    ))
    shown <- page_json(app, drop_js("add_links"))
    expect_equal(shown$opacity, 1)
    expect_equal(shown$pointer, "auto")
  })

  it("is reached with the Tab key, shows with its ring and goes again when focus moves on", {
    app <- open_recipes(recipes_page)
    app$get_chromote_session()$Input$dispatchMouseEvent(type = "mouseMoved", x = 2, y = 2)
    # The last key of the call's line: the button is the next stop.
    app$run_js("document.querySelector('#rc-code button.rc-key[data-key=\"2:kinds\"]').focus({ focusVisible: true })")
    expect_equal(page_json(app, drop_js("add_links"))$opacity, 1)
    press_key(app, "Tab")
    app$wait_for_js("document.activeElement.classList.contains('rc-drop')")
    reached <- page_json(app, drop_js("add_links"))
    expect_true(reached$focused)
    expect_true(reached$ring)
    expect_equal(reached$opacity, 1)
    expect_equal(reached$pointer, "auto")
    press_key(app, "Tab")
    app$wait_for_js("!document.activeElement.classList.contains('rc-drop')")
    expect_equal(page_json(app, drop_js("add_links"))$opacity, 0)
  })

  it("takes the call out when pressed with Enter, and puts focus on its + chip", {
    app <- open_recipes(recipes_page)
    app$run_js(
      "document.querySelector('#rc-code button.rc-drop[data-drop=\"add_links\"]').focus({ focusVisible: true })"
    )
    press_key(app, "Enter")
    app$wait_for_js("document.querySelectorAll('#rc-code button.rc-drop').length === 2")
    app$wait_for_js("document.activeElement?.dataset?.addcall === 'add_links'")
    expect_equal(app$get_js("document.activeElement.dataset.addcall"), "add_links")
  })
})

describe("the areas of the recipes app", {
  it("puts the code on the left at full height, the map top right, Data under it and the sidebar closed", {
    app <- open_validation(recipes_page)
    side <- area_box(app, "#rc-side")
    map <- area_box(app, "#rc-map")
    data <- area_box(app, "#rc-bottom")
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
    app <- open_validation(recipes_page)
    wide <- area_box(app, "#rc-map")$width
    tap(app, "#rc-side-fold")
    page_settle(app)
    expect_false(shown_now(app, "#rc-side"))
    expect_gt(area_box(app, "#rc-map")$width, wide + 200)
    wait_page(app, "document.querySelector('#map svg').getBoundingClientRect().width > 0")
    expect_identical(focused_on(app), "Code")
    app$set_inputs(recipe = "sample", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.length > 0")
    page_settle(app)
    expect_false(shown_now(app, "#rc-side"))
    tap(app, "#rc-rail button[data-open=inspector]")
    expect_true(shown_now(app, "#rc-inspector"))
    expect_identical(focused_on(app), "Inspector")
  })

  it("folds the Code and the Inspector sections apart", {
    app <- open_validation(recipes_page)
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
    app <- open_validation(recipes_page)
    tall <- area_box(app, "#rc-map")$height
    tap(app, "#rc-bottom-fold")
    page_settle(app)
    expect_false(shown_now(app, "#rc-data"))
    expect_gt(area_box(app, "#rc-map")$height, tall + 100)
    app$set_inputs(recipe = "sample", wait_ = FALSE)
    app$wait_for_js("document.querySelector('#rc-about').textContent.includes('five cards')")
    tap(app, "#rc-bottom-fold")
    wait_page(app, "document.querySelectorAll('#rc-data table.rc-table tbody tr').length === 5")
    expect_true(shown_now(app, "#rc-data table"))
  })

  it("resizes the panels from the keyboard, within limits that leave the map its room", {
    app <- open_validation(recipes_page)
    for (grip in list(
      list(id = "rc-vgrip", area = "#rc-side", size = "width", grow = "ArrowRight", shrink = "ArrowLeft"),
      list(id = "rc-hgrip", area = "#rc-bottom", size = "height", grow = "ArrowUp", shrink = "ArrowDown")
    )) {
      app$run_js(sprintf("document.getElementById('%s').focus()", grip$id))
      first <- area_box(app, grip$area)[[grip$size]]
      press_key(app, grip$grow)
      expect_equal(area_box(app, grip$area)[[grip$size]], first + 16, info = grip$id)
      press_key(app, grip$shrink)
      expect_equal(area_box(app, grip$area)[[grip$size]], first, info = grip$id)
      press_key(app, "End")
      largest <- area_box(app, grip$area)[[grip$size]]
      now <- function() {
        as.numeric(app$get_js(sprintf("document.getElementById('%s').getAttribute('aria-valuenow')", grip$id)))
      }
      expect_equal(now(), largest, info = grip$id)
      expect_gt(area_box(app, "#rc-map")$width, 200)
      expect_gt(area_box(app, "#rc-map")$height, 150)
      press_key(app, "Home")
      expect_lt(area_box(app, grip$area)[[grip$size]], first)
    }
  })

  it("resizes the left panel by dragging its handle", {
    app <- open_validation(recipes_page)
    grip <- area_box(app, "#rc-vgrip")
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
    app <- open_validation(recipes_page, width = 1440, height = 768)
    tap(app, "#rc-code button.rc-key[data-key=\\\"1:title\\\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    for (width in c(1440, 1024)) {
      app$set_window_size(width, 768)
      page_settle(app)
      typed <- paste("Seen while typed at", width)
      app$run_js(sprintf(
        "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.value = '%s'; i.dispatchEvent(new Event('input', { bubbles: true })); i.dispatchEvent(new Event('change', { bubbles: true }));",
        typed
      ))
      wait_page(app, sprintf("document.querySelector('#map').textContent.includes('%s')", typed))
      map <- area_box(app, "#rc-map")
      expect_gte(map$top, 0)
      expect_lte(map$bottom, 768)
      expect_gt(map$height, 200)
      expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
      expect_true(app$get_js("document.documentElement.scrollHeight <= window.innerHeight"))
    }
  })

  it("stays usable at 390 wide: stacked in the order it reads, the left panel folds and opens, the map stays in view while the title is typed, Check's results come into view, and the code keeps its room", {
    app <- open_validation(recipes_page, width = 390, height = 844)
    # Stacked in the order it reads, with nothing scrolling sideways and the sidebar closed under Data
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
    # The left panel folds to its head and opens again from the same button, with focus kept
    expect_true(shown_now(app, "#rc-code"))
    tap(app, "#rc-side-fold")
    expect_true(shown_now(app, "#rc-side-fold"))
    expect_false(shown_now(app, "#rc-code"))
    expect_false(shown_now(app, "#rc-inspector"))
    expect_false(shown_now(app, "#rc-rail"))
    expect_identical(focused_on(app), "rc-side-fold")
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    tap(app, "#rc-side-fold")
    expect_true(shown_now(app, "#rc-code"))
    # The map stays in view while the title is typed
    tap(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    app$wait_for_js("document.querySelector('#rc-inspector input[type=text]') !== null")
    app$run_js(
      "const i = document.querySelector('#rc-inspector input[type=text]'); i.focus(); i.scrollIntoView({ block: 'center' })"
    )
    page_settle(app)
    map <- area_box(app, "#rc-mapblock")
    expect_gte(map$top, -1)
    expect_gt(map$bottom, 300)
    expect_gte(area_box(app, "#rc-inspector input[type=text]")$top, map$bottom - 1)
    # The next check starts from the top of the page, as on a page not scrolled by the typing above
    app$run_js("window.scrollTo(0, 0)")
    page_settle(app)
    # Check's results come into view with focus, and the map with the card of a result
    tap(app, "#rc-check")
    wait_page(app, "document.activeElement.id === 'rc-checks'")
    # Most of the tab, not a sliver of it at the foot of the window, and clear of the pinned map.
    wait_page(app, "document.querySelector('#rc-sidebar').getBoundingClientRect().top <= window.innerHeight - 330")
    expect_gte(area_box(app, "#rc-sidebar")$top, area_box(app, "#rc-mapblock")$bottom - 1)
    tap(app, "#rc-checks button.rc-result[data-light=req_in]")
    wait_page(app, "document.activeElement.dataset.card === 'req_in'")
    # The code keeps its room when the Inspector is folded
    tap(app, "#rc-sec-inspector .rc-sechead")
    expect_gt(area_box(app, "#rc-code")$height, 150)
  })
})

describe("the room the map keeps", {
  it("stays when a widened panel meets a smaller window and an open sidebar, with the handle's values right", {
    app <- open_validation(recipes_page)
    for (grip in c("rc-vgrip", "rc-hgrip")) {
      app$run_js(sprintf("document.getElementById('%s').focus()", grip))
      press_key(app, "End")
    }
    app$set_window_size(900, 700)
    tap(app, "#rc-sidebar-open")
    page_settle(app)
    expect_gte(area_box(app, "#rc-mapblock")$width, 255)
    expect_gte(area_box(app, "#rc-mapblock")$height, 300)
    expect_true(app$get_js("document.documentElement.scrollWidth <= window.innerWidth"))
    for (grip in list(c("rc-vgrip", "#rc-side", "width"), c("rc-hgrip", "#rc-bottom", "height"))) {
      now <- as.numeric(app$get_js(sprintf("document.getElementById('%s').getAttribute('aria-valuenow')", grip[[1]])))
      expect_equal(now, area_box(app, grip[[2]])[[grip[[3]]]], tolerance = 0.02, info = grip[[1]])
    }
  })

  it("stacks the areas in a short window, so the map is not squeezed out", {
    app <- open_validation(recipes_page, width = 1200, height = 500)
    expect_gte(area_box(app, "#rc-map")$height, 200)
    expect_gt(area_box(app, "#rc-side")$top, area_box(app, "#rc-mapblock")$top)
  })
})

describe("the first view of a map on a phone", {
  it("shows a card of the border order as it opens as a relay, and of a map with a player and a long legend, and has nothing over a result's card when it is tapped", {
    app <- open_recipes(recipes_page, "logistics", width = 390, height = 844)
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
    # As a stage map, with a player and a long legend
    as_stage_map(app)
    wait_page(app, card_in_view_js)
    # A result tapped on a phone has nothing over its card: the engine's box about it takes its own place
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
  })
})

# Chooses the recipe `id` in the picker, and waits until its title is in the code.
choose_recipe <- function(app, id, title) {
  app$run_js(sprintf("document.querySelector('#recipe').selectize.setValue('%s')", id))
  wait_page(app, sprintf("document.querySelector('#rc-code').textContent.includes('%s')", title))
  page_settle(app)
}

describe("an edit of the code, with another recipe chosen and the first chosen again", {
  it("keeps an argument added with a chip, under the recipe's own lesson, and a call taken out", {
    app <- open_recipes(recipes_page, "lineage")
    page_settle(app)
    lesson <- app$get_js("document.querySelector('#rc-about').textContent.trim()")
    tap(app, "#rc-code button.rc-add[data-add=\"1:legend\"]")
    written <- "document.querySelector('#rc-code button.rc-key[data-key=\"1:legend\"]') !== null"
    wait_page(app, written)
    choose_recipe(app, "sample", "A lab sample")
    choose_recipe(app, "lineage", recipes_title("lineage"))
    wait_page(app, written)
    expect_identical(app$get_js("document.querySelector('#rc-about').textContent.trim()"), lesson)
    # A call taken out stays out in the same way
    tap(app, "#rc-code button.rc-drop[data-drop=add_links]")
    gone <- "document.querySelector('#rc-code button.rc-addcall[data-addcall=add_links]') !== null"
    wait_page(app, gone)
    choose_recipe(app, "sample", "A lab sample")
    choose_recipe(app, "lineage", recipes_title("lineage"))
    wait_page(app, gone)
  })
})

describe("crossing the narrow width", {
  it("keeps focus on the Inspector's control and on a code key, both ways", {
    app <- open_validation(recipes_page)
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

# TRUE when the card `id` is wholly inside the map's box and the window.
card_in_map <- function(app, id) {
  app$get_js(sprintf(
    "(() => { const c = document.querySelector('#map [data-card=\"%s\"]').getBoundingClientRect(); const m = document.querySelector('#rc-map').getBoundingClientRect(); return c.top >= m.top - 1 && c.bottom <= Math.min(m.bottom, window.innerHeight) + 1 && c.left >= m.left - 1 && c.right <= Math.min(m.right, window.innerWidth) + 1; })()",
    id
  ))
}

describe("a result of a check on a large map", {
  it("brings its card into the map's box", {
    app <- open_on(recipes_page, "scheduler")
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
    app <- open_validation(recipes_page)
    tap(app, "#rc-check")
    page_settle(app)
    app$run_js("document.getElementById('rc-vgrip').focus()")
    press_key(app, "End")
    app$set_window_size(1024, 768)
    page_settle(app)
    expect_gte(area_box(app, "#rc-map")$width, 270)
  })

  it("stays usable at 720 by 450, as at 200% zoom", {
    app <- open_on(recipes_page, "overnight", width = 720, height = 450)
    expect_gte(area_box(app, "#rc-map")$height, 220)
  })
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
  seen <- page_json(app, closing_js(key, mark))
  expect_gte(seen$rows, 2)
  expect_identical(seen$found, paste0("\"", mark))
  expect_lte(abs(seen$drop), 2)
  expect_lte(abs(seen$gap), 2)
}

describe("the code panel's long lines", {
  # Types `title` into the title's control, opened by its key in the code, and waits until the code shows it.
  type_title <- function(app, title) {
    box <- "document.querySelector('#rc-inspector input[type=text][id$=title]')"
    if (!isTRUE(app$get_js(sprintf("%s !== null", box)))) {
      click_now(app, "#rc-code button.rc-key[data-key=\"1:title\"]")
    }
    app$wait_for_js(sprintf("%s !== null", box))
    app$run_js(sprintf(
      "$('#rc-inspector input[type=text][id$=title]').val('%s').trigger('input').trigger('change')",
      title
    ))
    app$wait_for_js(sprintf("document.querySelector('#rc-code').textContent.includes('%s')", title))
    page_settle(app)
  }

  it("wrap inside the padded box, keep the comma right after a wrapped title's closing quote, and keep a take out button on the first row of its line, at 1440 and at 390 wide", {
    app <- open_recipes(recipes_page, width = 1440, height = 900)
    # A take out button sits on the first row of its line, clear of the code
    expect_true(app$get_js(
      "[...document.querySelectorAll('#rc-code button.rc-drop')].every((drop) => {
        const line = drop.closest('.rc-line');
        const own = drop.getBoundingClientRect();
        const name = line.querySelector('.rc-key').getBoundingClientRect();
        return own.top < name.bottom && own.bottom > name.top && own.right <= line.getBoundingClientRect().right + 1;
      })"
    ))
    for (size in list(c(1440, 900), c(390, 844))) {
      app$set_window_size(size[[1L]], size[[2L]])
      page_settle(app)
      # Given a title longer than the panel is wide, with a word that has nowhere to break
      title <- paste("A title far longer than the code panel", strrep("x", 90L))
      type_title(app, title)
      # Then nothing runs to the edges or out of sight, chips included
      seen <- page_json(app, wrap_js)
      expect_lte(seen$sideways, 0)
      expect_gte(seen$left, 10)
      expect_gte(seen$right, 10)
      expect_gte(seen$wrapped, 1)
      expect_true(seen$hung)
      # And the copy text is the code with its own lines only
      copied <- app$get_js("document.querySelector('#rc-copy-text').textContent")
      expect_true(grepl(sprintf("title = \"%s\"", title), copied, fixed = TRUE))
      # Given a title that wraps, its last row shorter than the ones above, the comma follows the closing quote
      type_title(app, paste(strrep("x", 90L), "end"))
      expect_follows_quote(app, "1:title", ",")
    }
  })

  it("keep the closing bracket right after a wrapped last argument of a call on one line", {
    # Given a window too narrow for the argument itself, whatever the code font
    app <- open_recipes(recipes_page, "trial", width = 320, height = 844)
    page_settle(app)
    expect_follows_quote(app, "4:intro", ")")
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
  it("have targets of 24 pixels or more among the code's keys, are one head each, alike, and each opens from the button that folded it", {
    app <- open_on(recipes_page, "overnight", width = 390, height = 844)
    # The code's keys and buttons have targets of 24 pixels or more
    small <- app$get_js(
      "[...document.querySelectorAll('#rc-code button')].filter((b) => { const r = b.getBoundingClientRect(); return r.width > 0 && (r.width < 24 || r.height < 24); }).map((b) => b.textContent.trim())"
    )
    expect_length(small, 0L)
    # Given the left panel and the Data panel folded; the sidebar starts closed
    tap(app, "#rc-side-fold")
    tap(app, "#rc-bottom-fold")
    page_settle(app)
    heads <- page_json(app, heads_js)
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
      unlist(lapply(page_json(app, heads_js), `[[`, "name")),
      c("Edit", "Data", "Events, Checks and Verbs")
    )
    tap(app, "#rc-sidebar-fold")
    expect_false(shown_now(app, "#rc-events"))
    expect_identical(focused_on(app), "rc-sidebar-fold")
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
  it("fits both copy buttons and the theme at every width, with nothing over anything else, also while a long word about a copy shows", {
    app <- open_on(recipes_page, "overnight", width = 390, height = 844)
    for (width in c(390, 480, 700, 761, 900, 1024, 1440)) {
      app$set_window_size(width, 844)
      page_settle(app)
      seen <- page_json(app, bar_js)
      expect_identical(seen$over, "", info = width)
      expect_identical(seen$copies, 1L, info = width)
      expect_identical(seen$themes, 1L, info = width)
      expect_identical(seen$cut, 0L, info = width)
    }
    # The theme stays beside the copy buttons while a long word about a copy shows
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
      expect_identical(page_json(app, bar_js)$over, "", info = width)
    }
    app$set_window_size(390, 844)
    page_settle(app)
    expect_identical(page_json(app, bar_js)$over, "")
  })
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
      app <- open_on(recipes_page, recipe, width = 390, height = 844)
      for (size in sizes) {
        app$set_window_size(size[[1L]], size[[2L]])
        for (i in seq_len(nrow(folds))) {
          open <- unlist(folds[i, ], use.names = FALSE)
          set_folds(app, open)
          at <- paste(c(size, as.integer(open)), collapse = " ")
          seen <- page_json(app, stack_js)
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
