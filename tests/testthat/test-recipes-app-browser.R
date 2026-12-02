skip_without_chrome()

# The recipes app's code panel in a real browser (inst/examples/recipes/): the room above the chosen argument's outline,
# and where each call's "x take out" sits and when it shows. The recipe "overnight" has four calls: stage_map(),
# which cannot be taken out, then add_links(), add_zones() and add_links(), each line ending with its button; add_links() fits on one line.

app_dir <- system.file("examples", "recipes", package = "stagemap")

# The app on the recipe `recipe`, once its code is drawn. The app's own file names the package by asNamespace(), which
# the test driver's local-package loading does not cover, so a small app of its own attaches the package first and then
# runs the example's folder.
open_recipes <- function(recipe = "overnight", env = parent.frame()) {
  wrapper <- withr::local_tempdir(.local_envir = env)
  writeLines(
    c("library(stagemap)", sprintf("shiny::shinyAppDir(%s)", deparse(normalizePath(app_dir)))),
    file.path(wrapper, "app.R")
  )
  app <- app_driver(wrapper, env = env)
  app$set_inputs(recipe = recipe)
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

# Moves the mouse onto the name of the call `fn`, on its line and away from its take out button.
point_at_line <- function(app, fn, x = NULL) {
  spot <- app$get_js(sprintf(
    "(() => {
      const line = document.querySelector('#rc-code button.rc-drop[data-drop=\"%s\"]').closest('.rc-line');
      line.scrollIntoView({ block: 'center' });
      // The call's name: on the line itself, and never under the button, which takes no pointer while hidden.
      const box = line.querySelector('.rc-key').getBoundingClientRect();
      return [box.left + box.width / 2, box.top + box.height / 2];
    })()",
    fn
  ))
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
    studio_press(app, "Tab")
    app$wait_for_js("document.activeElement.classList.contains('rc-drop')")
    reached <- read_json(app, drop_js("add_links"))
    expect_true(reached$focused)
    expect_true(reached$ring)
    expect_equal(reached$opacity, 1)
    expect_equal(reached$pointer, "auto")
    studio_press(app, "Tab")
    app$wait_for_js("!document.activeElement.classList.contains('rc-drop')")
    expect_equal(read_json(app, drop_js("add_links"))$opacity, 0)
  })

  it("takes the call out when pressed with Enter, and puts focus on its + chip", {
    app <- open_recipes()
    app$run_js(
      "document.querySelector('#rc-code button.rc-drop[data-drop=\"add_links\"]').focus({ focusVisible: true })"
    )
    studio_press(app, "Enter")
    app$wait_for_js("document.querySelectorAll('#rc-code button.rc-drop').length === 2")
    app$wait_for_js("document.activeElement?.dataset?.addcall === 'add_links'")
    expect_equal(app$get_js("document.activeElement.dataset.addcall"), "add_links")
  })
})
