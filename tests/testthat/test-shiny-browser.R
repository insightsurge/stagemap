skip_without_chrome()

# The map under the common practices of a Shiny app that builds its page on the server (apps/shiny-practices/, whose
# header says what each button does): maps drawn late in renderUI(), insertUI(), tabs, hidden containers, modules and a
# modal. What the reader does and what the verbs do on a map that is already there are in
# test-stage_map-shiny-browser.R.

# Counts what a page holds that its reader never sees: event listeners, observers that were not disconnected, timers
# and animation frames still to run. It knows a listener by its target, type, function and capture, so removing one that
# was added before the counter started changes nothing. A listener on a node that has left the page is not listed (the
# browser drops it with the node); an observer counts until it is disconnected, wherever its target is.
counter_js <- "(() => {
  const add = EventTarget.prototype.addEventListener;
  const remove = EventTarget.prototype.removeEventListener;
  const listeners = [];
  const captureOf = (options) => (typeof options === 'boolean' ? options : !!options?.capture);
  const find = (target, type, fn, capture) =>
    listeners.findIndex((l) => l.target === target && l.type === type && l.fn === fn && l.capture === capture);
  const drop = (...key) => { const i = find(...key); if (i >= 0) listeners.splice(i, 1); };
  EventTarget.prototype.addEventListener = function (type, fn, options) {
    const target = this ?? window;
    const capture = captureOf(options);
    if (fn && !options?.signal?.aborted && find(target, type, fn, capture) < 0) {
      listeners.push({ target, type, fn, capture });
      if (options?.signal) add.call(options.signal, 'abort', () => drop(target, type, fn, capture), { once: true });
    }
    add.call(target, type, fn, options);
    if (fn && options?.once) add.call(target, type, () => drop(target, type, fn, capture), { once: true, capture });
  };
  EventTarget.prototype.removeEventListener = function (type, fn, options) {
    drop(this ?? window, type, fn, captureOf(options));
    remove.call(this ?? window, type, fn, options);
  };
  const observers = new Map();
  for (const kind of ['MutationObserver', 'ResizeObserver', 'IntersectionObserver']) {
    const proto = window[kind].prototype;
    const { observe, unobserve, disconnect } = proto;
    proto.observe = function (target, options) {
      if (!observers.has(this)) observers.set(this, { kind, targets: new Set() });
      observers.get(this).targets.add(target);
      return observe.call(this, target, options);
    };
    if (unobserve) proto.unobserve = function (target) {
      observers.get(this)?.targets.delete(target);
      if (observers.get(this)?.targets.size === 0) observers.delete(this);
      return unobserve.call(this, target);
    };
    proto.disconnect = function () { observers.delete(this); return disconnect.call(this); };
  }
  const waiting = (set, clear) => {
    const start = window[set].bind(window);
    const stop = window[clear].bind(window);
    const ids = new Set();
    window[set] = (fn, ...rest) => {
      const id = start((...args) => { ids.delete(id); if (typeof fn === 'function') fn(...args); }, ...rest);
      ids.add(id);
      return id;
    };
    window[clear] = (id) => { ids.delete(id); stop(id); };
    return ids;
  };
  window.__smsRawTimeout = window.setTimeout.bind(window);
  const timers = waiting('setTimeout', 'clearTimeout');
  const frames = waiting('requestAnimationFrame', 'cancelAnimationFrame');
  const name = (t) => t === window ? 'window' : t === document ? 'document' :
    t instanceof Node ? t.nodeName.toLowerCase() + (t.id ? '#' + t.id : '') : t.constructor.name;
  const tally = (words) => {
    const out = {};
    for (const word of words.sort()) out[word] = (out[word] ?? 0) + 1;
    return Object.entries(out).map(([key, n]) => key + ' x' + n);
  };
  window.__count = {
    pending: () => timers.size + frames.size,
    listeners: () => tally(listeners.filter((l) => !(l.target instanceof Node) || l.target.isConnected)
      .map((l) => l.type + ' on ' + name(l.target))),
    observers: () => tally([...observers.values()].map((o) => o.kind + ' of ' + [...o.targets].map(name).join(' and '))),
    watching: (node) => [...observers.values()].filter((o) => o.targets.has(node)).length,
    elements: () => document.querySelectorAll('*').length,
    styles: () => document.querySelectorAll('style').length,
  };
})()"

# Waits until the map `id` has drawn its cards.
map_drawn <- function(app, id) wait_page(app, sprintf("document.querySelector('#%s [data-card]') !== null", id))

# The app shared by the tests of this file, opened afresh for each (shared_app(), helper-shiny.R). A test of what the
# page brings as it first loads, or of what is left behind over many rounds, has an app of its own (`fresh`).
practices_page <- shared_app(
  function(env, width, height) {
    app_driver(test_path("apps", "shiny-practices"), env = env, width = width, height = height)
  },
  env = environment()
)

# Opens the app, the shared one at the query string `query` (see the app's header), and waits for its first map, which
# arrives with a renderUI().
open_practices <- function(env = parent.frame(), fresh = FALSE, query = "") {
  app <- if (fresh) {
    app_driver(test_path("apps", "shiny-practices"), env = env)
  } else {
    practices_page(width = NULL, height = NULL, query = query)
  }
  map_drawn(app, "main")
  dump_wait(app, "d.selected.main_selected")
  app
}

# Clicks the card `card` of the map `id`, as a person's click is, and waits until the server has it selected.
pick_card <- function(app, id, card) {
  card_click(app, id, card)
  wait_selected(app, id, card)
}

wait_selected <- function(app, id, card) {
  dump_wait(app, sprintf("d.selected['%s_selected']?.join() === '%s'", id, card))
}

# Presses the button `button` and waits until the server says it has had that click.
tell <- function(app, button) dump_press(app, button, count = sprintf("d.counts.%s?.[0]", button))

# The cards marked as selected in the map `id`.
marked <- function(app, id) {
  app$get_js(sprintf("[...document.querySelectorAll('#%s .sm-on')].map((n) => n.dataset.card).join()", id))
}

# How wide the map `id` is drawn: from its output's left edge to the right edge of its widest drawing (a map is drawn in
# more than one <svg>, and its buttons hold small ones).
drawn_width_js <- function(id) {
  sprintf(
    "(() => { const box = document.getElementById('%s'); if (!box) return 0; const left = box.getBoundingClientRect().left;
       return Math.max(0, ...[...box.querySelectorAll('svg[role=group]')].map((s) => s.getBoundingClientRect().right - left)); })()",
    id
  )
}

# Waits until the map `id` is drawn to fill its output: neither wider than it nor much narrower.
fits <- function(app, id) {
  wait_page(
    app,
    sprintf(
      "(() => { const w = %s; const box = document.getElementById('%s')?.clientWidth;
         return box > 0 && w > box * 0.8 && w <= box + 1; })()",
      drawn_width_js(id),
      id
    )
  )
  succeed()
}

# Draws the slot again (or with `button`, "leak") and waits for the new map: the server's new render of the slot holds
# a new output, in which Shiny draws the map it already has.
draw_slot <- function(app, button = "redraw") {
  app$run_js("document.getElementById('main').dataset.old = 'yes'")
  draw <- as.integer(app$get_js("Number(document.getElementById('slot_draw').textContent)"))
  tell(app, button)
  wait_page(app, sprintf("document.getElementById('slot_draw')?.textContent === '%d'", draw + 1L))
  wait_page(app, "document.querySelector('#main:not([data-old]) [data-card]') !== null")
}

# One insert and one removal of the map "extra".
insert_and_remove <- function(app) {
  click_now(app, "#insert")
  map_drawn(app, "extra")
  dump_wait(app, "d.selected.extra_selected")
  tell(app, "remove")
  wait_page(app, "document.getElementById('extra') === null")
}

# One in-place sm_render() redraw of "fixed".
redraw_fixed <- function(app) {
  next_n <- (dump_read(app)$counts$inplace[[1]] %||% 0L) + 1L
  tell(app, "inplace")
  wait_page(app, sprintf("document.querySelector('#fixed .sm-head')?.textContent.includes('Fixed %d')", next_n))
}

# One run-time module added and removed; with `kind`, both its maps must be drawn by that layout.
add_and_remove_module <- function(app, kind = NULL) {
  next_n <- (dump_read(app)$counts$add_module[[1]] %||% 0L) + 1L
  tell(app, "add_module")
  map_drawn(app, sprintf("run-time-%d-map", next_n))
  map_drawn(app, sprintf("run-time-%d-inner-map", next_n))
  dump_wait(app, sprintf("d.selected['run-time-%d-inner-map_selected']", next_n))
  if (!is.null(kind)) {
    expect_identical(drawn_kind(app, sprintf("run-time-%d-map", next_n)), kind)
    expect_identical(drawn_kind(app, sprintf("run-time-%d-inner-map", next_n)), kind)
  }
  tell(app, "remove_module")
  wait_page(app, sprintf("document.getElementById('run-time-%d-map') === null", next_n))
}

# What the page holds now, read once it is quiet and no timer or animation frame is waiting.
page_holds <- function(app) {
  page_settle(app)
  wait_page(app, "window.__count.pending() === 0")
  list(
    listeners = unlist(app$get_js("window.__count.listeners()")),
    observers = unlist(app$get_js("window.__count.observers()")),
    elements = app$get_js("window.__count.elements()"),
    styles = app$get_js("window.__count.styles()")
  )
}

# Opens the app with the counter in place and the first round of `change` done, so what the page makes once is there.
open_counted <- function(change, env = parent.frame()) {
  app <- open_practices(env = env, fresh = TRUE)
  app$run_js(counter_js)
  change(app)
  app
}

describe("a map that first arrives from renderUI()", {
  it("brings its files with it: the page sent first has none, and the map draws and answers, and a new render replaces it with state that starts again", {
    app <- open_practices(fresh = TRUE)
    sent_first <- app$get_js("fetch(location.href).then((reply) => reply.text())")
    expect_false(grepl("stage-map|stage_map", sent_first))
    pick_card(app, "main", "a")
    click_now(app, "#select_main")
    wait_selected(app, "main", "b")
    expect_identical(marked(app, "main"), "b")
    # A new render of the slot replaces the map: one root, nothing selected, and it answers
    draw_slot(app)
    dump_wait(app, "d.selected.main_selected.length === 0")
    expect_identical(app$get_js("document.querySelectorAll('#main > div').length"), 1L)
    pick_card(app, "main", "c")
    expect_identical(page_console(app), character())
  })

  it("brings its files with it on the very first insertUI() when the page started with no map at all", {
    app <- open_practices(fresh = TRUE)
    app$run_js("location.search = '?empty=1'")
    wait_page(app, "document.getElementById('empty_start') !== null")
    sent_first <- app$get_js("fetch(location.href).then((reply) => reply.text())")
    expect_false(grepl("stage-map|stage_map", sent_first))
    expect_false(app$get_js("typeof window.stagemap !== 'undefined'"))
    click_now(app, "#insert")
    map_drawn(app, "extra")
    dump_wait(app, "d.selected.extra_selected")
    pick_card(app, "extra", "c")
    expect_identical(marked(app, "extra"), "c")
    tell(app, "remove")
    wait_page(app, "document.getElementById('extra') === null")
    # Inserted again, the map starts afresh, and the page keeps no error from the one that left
    click_now(app, "#insert")
    map_drawn(app, "extra")
    dump_wait(app, "d.selected.extra_selected.length === 0")
    pick_card(app, "extra", "b")
    expect_identical(page_console(app), character())
  })

  for (change in c("redraw", "clear")) {
    it(paste("lets go of full screen when the map it covers is replaced:", change), {
      app <- open_practices()
      pick_card(app, "main", "a")
      app$run_js("document.querySelector('#main [data-k=full-screen]').click()")
      wait_page(app, "document.documentElement.style.overflow === 'hidden'")
      # When the server replaces the slot while the map is over the window
      tell(app, change)
      wait_page(app, "document.documentElement.style.overflow === ''")
      page_settle(app)
      # Then nothing of the full screen is left: no cover, no hold on the keyboard
      expect_identical(app$get_js("document.querySelectorAll('.v-sm-full, [aria-modal=true]').length"), 0L)
      expect_false(app$get_js(
        "(() => { const e = new KeyboardEvent('keydown', { key: 'Tab', bubbles: true, cancelable: true });
           document.body.dispatchEvent(e); return e.defaultPrevented; })()"
      ))
      expect_identical(page_console(app), character())
    })
  }
})

# Loads the page again with the slot's map and the modules' maps of the kind `kind`.
open_kind <- function(app, kind) {
  app$run_js(sprintf("window.__old = true; location.search = '?kind=%s'", kind))
  wait_page(app, "window.__old === undefined && document.querySelector('#main [data-card]') !== null")
  dump_wait(app, "d.selected.main_selected")
}

describe("a map drawn and removed over and over leaves nothing behind", {
  expect_same_after <- function(change, times = 10L, env = parent.frame()) {
    app <- open_counted(change, env = env)
    before <- page_holds(app)
    for (i in seq_len(times)) {
      change(app)
    }
    after <- page_holds(app)
    expect_identical(after, before)
    expect_identical(page_console(app), character())
    list(app = app, before = before)
  }

  it("across 10 renderUI() redraws: no more listeners, observers, timers, elements or styles, also with map_theme(), flow, focus_column and moments", {
    app <- open_counted(draw_slot)
    before <- page_holds(app)
    for (i in seq_len(10L)) {
      draw_slot(app)
    }
    expect_identical(page_holds(app), before)
    expect_identical(page_console(app), character())
    # The same slot with map_theme(), flow, focus_column and moments, once its first round is done
    tell(app, "toggle_rich")
    draw_slot(app)
    before <- page_holds(app)
    for (i in seq_len(10L)) {
      draw_slot(app)
    }
    expect_identical(page_holds(app), before)
    expect_identical(page_console(app), character())
  })

  it("across 10 in-place sm_render() redraws with map_theme(), flow, focus_column and moments: no leaks", {
    app <- open_practices(fresh = TRUE)
    app$run_js("location.search = '?fixed=1'")
    map_drawn(app, "fixed")
    dump_wait(app, "d.selected.main_selected && d.selected.fixed_selected")
    app$run_js(counter_js)
    redraw_fixed(app)
    before <- page_holds(app)
    for (i in seq_len(10L)) {
      redraw_fixed(app)
    }
    expect_identical(page_holds(app), before)
    expect_identical(page_console(app), character())
  })

  it("across 10 rounds of insertUI() and removeUI()", {
    expect_same_after(insert_and_remove)
  })

  it("across 10 rounds of adding and removing a nested run-time module", {
    app <- open_practices(fresh = TRUE)
    tell(app, "toggle_rich")
    app$run_js(counter_js)
    add_and_remove_module(app)
    before <- page_holds(app)
    for (i in seq_len(10L)) {
      add_and_remove_module(app)
    }
    expect_identical(page_holds(app), before)
    expect_identical(page_console(app), character())
  })

  for (kind in c("relay", "dates")) {
    map_fn <- paste0(kind, "_map()")
    it(paste("across 10 renderUI() redraws and 10 rounds of a run-time module, also for", map_fn), {
      app <- open_practices(fresh = TRUE)
      open_kind(app, kind)
      tell(app, "toggle_rich")
      app$run_js(counter_js)
      # Each change also checks that the layout asked for is the one drawn.
      redraw <- function(app) {
        draw_slot(app)
        expect_identical(drawn_kind(app, "main"), kind)
      }
      module <- function(app) add_and_remove_module(app, kind)
      for (change in list(redraw, module)) {
        change(app)
        before <- page_holds(app)
        for (i in seq_len(10L)) {
          change(app)
        }
        expect_identical(page_holds(app), before)
      }
      expect_identical(page_console(app), character())
    })
  }

  it("would show a leak: a listener planted in what each redraw replaces is counted 10 times more", {
    leaky <- function(app) draw_slot(app, "leak")
    app <- open_counted(leaky)
    planted <- function(holds) {
      found <- grep("^planted on document", holds$listeners, value = TRUE)
      as.integer(sub(".* x", "", found))
    }
    before <- page_holds(app)
    for (i in 1:10) {
      leaky(app)
    }
    expect_identical(planted(page_holds(app)) - planted(before), 10L)
  })

  it("stops watching the page once its last map has gone", {
    app <- open_practices(fresh = TRUE)
    app$run_js(counter_js)
    watching <- function() app$get_js("window.__count.watching(document.body)")
    tell(app, "clear")
    wait_page(app, "document.getElementById('main') === null")
    none <- watching()
    draw_slot(app)
    expect_gt(watching(), none)
    tell(app, "clear")
    wait_page(app, "document.getElementById('main') === null")
    page_settle(app)
    expect_identical(watching(), none)
  })
})

describe("modules added while the app runs", {
  it("keeps two copies and the modules inside them apart, with namespaced ids that hold hyphens", {
    app <- open_practices()
    for (n in 1:2) {
      click_now(app, "#add_module")
      map_drawn(app, sprintf("run-time-%d-map", n))
      map_drawn(app, sprintf("run-time-%d-inner-map", n))
      dump_wait(app, sprintf("d.selected['run-time-%d-inner-map_selected']", n))
    }
    click_now(app, "#run-time-1-pick")
    wait_selected(app, "run-time-1-map", "a")
    click_now(app, "#run-time-1-hide_b")
    wait_page(app, "JSON.parse(document.getElementById('run-time-1-dump').textContent).state.hidden[0] === 'b'")
    click_now(app, "#run-time-2-inner-pick")
    wait_selected(app, "run-time-2-inner-map", "c")
    click_now(app, "#run-time-2-inner-light")
    wait_page(
      app,
      "JSON.parse(document.getElementById('run-time-2-inner-dump').textContent).state.highlight.ids.length === 2"
    )
    pick_card(app, "run-time-2-map", "b")
    page_settle(app)
    ids <- c("run-time-1-map", "run-time-2-map", "run-time-1-inner-map", "run-time-2-inner-map", "main")
    expect_identical(vapply(ids, marked, character(1), app = app, USE.NAMES = FALSE), c("a", "b", "", "c", ""))
    # And the server has each copy's own selection, none in another's input
    selected <- dump_read(app)$selected[paste0(ids, "_selected")]
    expect_identical(vapply(selected, paste, character(1), collapse = ",", USE.NAMES = FALSE), c("a", "b", "", "c", ""))
    tell(app, "remove_module")
    wait_page(app, "document.getElementById('run-time-2-map') === null")
    expect_identical(marked(app, "run-time-1-map"), "a")
    expect_identical(page_console(app), character())
  })

  it("keeps static nested hyphenated modules apart with distinct map_theme()s, verbs and inputs", {
    app <- open_practices(query = "?static=1")
    for (id in c("static-a-map", "static-a-inner-map", "static-b-map", "static-b-inner-map")) {
      map_drawn(app, id)
    }
    dump_wait(
      app,
      paste(
        sprintf(
          "d.selected['%s_selected']",
          c("static-a-map", "static-a-inner-map", "static-b-map", "static-b-inner-map")
        ),
        collapse = " && "
      )
    )
    expect_identical(map_accent(app, "static-a-map"), "rgb(138, 59, 107)")
    expect_identical(map_accent(app, "static-a-inner-map"), "rgb(27, 107, 90)")
    expect_identical(map_accent(app, "static-b-map"), "rgb(27, 107, 90)")
    expect_identical(map_accent(app, "static-b-inner-map"), "rgb(138, 59, 107)")
    click_now(app, "#static-a-disable_c")
    wait_page(app, "JSON.parse(document.getElementById('static-a-dump').textContent).state.disabled[0] === 'c'")
    click_now(app, "#static-b-inner-filter_ann")
    wait_page(
      app,
      "JSON.parse(document.getElementById('static-b-inner-dump').textContent).state.focus.values[0] === 'Ann'"
    )
    pick_card(app, "static-a-inner-map", "b")
    wait_page(app, "JSON.parse(document.getElementById('static-a-inner-dump').textContent).pick?.id?.[0] === 'b'")
    expect_identical(
      unlist(jsonlite::fromJSON(app$get_js("document.getElementById('static-b-dump').textContent"))$state$disabled),
      NULL
    )
    expect_identical(page_console(app), character())
  })
})

describe("a map in a tab added while the app runs", {
  for (how in list(list(button = "append_tab", id = "appended"), list(button = "insert_tab", id = "inserted_tab"))) {
    it(paste("draws, answers, and leaves cleanly when the tab is removed:", how$button), {
      app <- open_practices()
      for (round in 1:2) {
        click_now(app, paste0("#", how$button))
        map_drawn(app, how$id)
        fits(app, how$id)
        dump_wait(app, sprintf("d.selected['%s_selected']", how$id))
        pick_card(app, how$id, if (round == 1L) "a" else "c")
        click_now(app, "#remove_tab")
        wait_page(app, sprintf("document.getElementById('%s') === null", how$id))
      }
      fits(app, "main")
      expect_identical(page_console(app), character())
    })
  }
})

describe("a map in a tab that is not shown when the page loads", {
  it("applies a command sent meanwhile, keeps every command of 150 sent while hidden, and tells the server the state of a map drawn while hidden", {
    app <- open_practices(query = "?tabs=1")
    wait_page(app, "document.querySelector('a[data-value=\"Hidden\"]') !== null")
    map_drawn(app, "main")
    expect_identical(app$get_js("document.querySelectorAll('#hidden_map [data-card]').length"), 0L)
    # The commands for the hidden tab and for the tab of 150 cards are sent before either is shown
    click_now(app, "#select_hidden")
    click_now(app, "#hide_many")
    # The map of a tab not shown when the page loaded is drawn with the command sent meanwhile
    app$run_js("document.querySelector('a[data-value=\"Hidden\"]').click()")
    map_drawn(app, "hidden_map")
    wait_selected(app, "hidden_map", "b")
    expect_identical(marked(app, "hidden_map"), "b")
    expect_identical(
      app$get_js(
        "document.getElementById('hidden_map').style.overflow || getComputedStyle(document.getElementById('hidden_map')).overflow"
      ),
      "auto"
    )
    # Every command sent to a map in a hidden tab is kept, however many, and applied when the tab is shown
    app$run_js("document.querySelector('a[data-value=\"Many\"]').click()")
    # Every card is hidden, so none is in the page: the map is drawn when its root is
    wait_page(app, "document.querySelector('#many_map > div') !== null")
    dump_wait(app, "d.many_hidden === 150")
    expect_identical(app$get_js("document.querySelectorAll('#many_map [data-card]').length"), 0L)
    # The selection and the state of a map drawn in a hidden tab reach the server once the tab is shown
    app$run_js("document.querySelector('a[data-value=\"Eager\"]').click()")
    map_drawn(app, "eager_map")
    dump_wait(app, "d.eager_state !== null && d.selected.eager_map_selected !== undefined")
    expect_identical(dump_read(app)$selected$eager_map_selected, list())
    expect_identical(page_console(app), character())
  })
})

describe("a map in a container that is hidden", {
  containers <- list(
    list(name = "a conditionalPanel()", id = "cond", title = "Conditional", open = "#show"),
    list(name = "a collapsed box", id = "folded", title = "Collapsed", open = "#unfold_box"),
    list(name = "an accordion panel", id = "panelled", title = "Accordion", open = "#unfold_panel")
  )
  for (box in containers) {
    it(paste("shows what the server drew last, at the box's width, when it is opened:", box$name), {
      app <- open_practices()
      click_now(app, "#containers")
      wait_page(app, "document.getElementById('map_panel') !== null")
      # Given a new render while the box is shut
      tell(app, "retitle")
      page_settle(app)
      click_now(app, box$open)
      map_drawn(app, box$id)
      if (box$id == "panelled") {
        # Opening the second panel of the accordion shuts the first
        wait_page(app, "!document.getElementById('first_panel').classList.contains('in')")
      }
      wait_page(app, sprintf("document.querySelector('#%s .sm-head').textContent.includes('%s 1')", box$id, box$title))
      fits(app, box$id)
      dump_wait(app, sprintf("d.selected.%s_selected", box$id))
      pick_card(app, box$id, "a")
      # And shut again, drawn again and opened in a narrower window
      click_now(app, box$open)
      wait_page(app, sprintf("document.getElementById('%s').offsetParent === null", box$id))
      app$set_window_size(width = 700, height = 800)
      tell(app, "retitle")
      page_settle(app)
      click_now(app, box$open)
      wait_page(app, sprintf("document.querySelector('#%s .sm-head').textContent.includes('%s 2')", box$id, box$title))
      fits(app, box$id)
      expect_identical(page_console(app), character())
    })
  }

  it("applies sm_select() sent while conditionalPanel() is hidden, draws map_theme(), and reports pick and state", {
    app <- open_practices()
    click_now(app, "#containers")
    wait_page(app, "document.getElementById('cond_box') !== null")
    tell(app, "select_cond")
    click_now(app, "#show")
    map_drawn(app, "cond")
    wait_selected(app, "cond", "b")
    expect_identical(marked(app, "cond"), "b")
    expect_identical(unlist(dump_read(app)$cond$state$ids), "b")
    expect_identical(map_accent(app, "cond"), "rgb(138, 59, 107)")
    pick_card(app, "cond", "c")
    dump_wait(app, "d.cond.pick?.id?.[0] === 'c'")
    expect_identical(page_console(app), character())
  })
})

describe("a map in Shiny and the width of its box", {
  it("draws no wider than its box, so that nothing scrolls sideways when the cards fit", {
    app <- open_practices()
    fits(app, "main")
    page_settle(app)
    expect_true(app$get_js(
      "(() => { const s = document.querySelector('#main .sm-scroll'); return s.scrollWidth <= s.clientWidth; })()"
    ))
  })
})

describe("a map moved by the page's own script", {
  it("stays drawn and answers in a box over the window, and back where it was", {
    app <- open_practices()
    app$set_window_size(width = 900, height = 800)
    app$run_js(
      "const home = document.getElementById('main').parentElement;
       const small = document.createElement('div'); small.id = 'card_box'; small.style.width = '420px';
       home.append(small); small.append(document.getElementById('main'));"
    )
    fits(app, "main")
    small <- app$get_js(drawn_width_js("main"))
    app$run_js(
      "const box = document.getElementById('card_box');
       box.style.cssText = 'position:fixed;inset:0;z-index:1050;background:#fff';
       document.body.append(box);"
    )
    fits(app, "main")
    expect_gt(app$get_js(drawn_width_js("main")), small)
    pick_card(app, "main", "c")
    click_now(app, "#select_main")
    wait_selected(app, "main", "b")
    expect_identical(marked(app, "main"), "b")
    # And back where it was in the narrower container
    app$run_js(
      "const box = document.getElementById('card_box');
       const slot = document.getElementById('slot');
       box.style.cssText = 'width: 420px';
       slot.append(box);"
    )
    fits(app, "main")
    expect_lt(app$get_js(drawn_width_js("main")), 430)
    pick_card(app, "main", "a")
    expect_identical(marked(app, "main"), "a")
    expect_identical(page_console(app), character())
  })

  it("closes full_screen cleanly when a modal closes, and draws freshly when the modal re-opens", {
    app <- open_practices()
    tell(app, "open_modal")
    map_drawn(app, "modal_map")
    app$run_js("document.querySelector('#modal_map [data-k=full-screen]').click()")
    wait_page(app, "document.documentElement.style.overflow === 'hidden'")
    expect_true(app$get_js("document.querySelector('#modal_map .v-sm-full') !== null"))
    tell(app, "close_modal")
    wait_page(app, "document.getElementById('modal_map') === null")
    wait_page(app, "document.documentElement.style.overflow === ''")
    expect_identical(app$get_js("document.querySelectorAll('.v-sm-full').length"), 0L)
    tell(app, "open_modal")
    map_drawn(app, "modal_map")
    pick_card(app, "modal_map", "b")
    expect_identical(unlist(dump_read(app)$modal$selected), "b")
    expect_identical(page_console(app), character())
  })
})

describe("a map the page's own script puts in and takes out", {
  it("draws in HTML added with innerHTML and Shiny.bindAll(), and lets go after Shiny.unbindAll()", {
    app <- open_practices()
    output <- jsonlite::toJSON(as.character(sm_output("js_map")), auto_unbox = TRUE)
    for (card in c("a", "c")) {
      app$run_js(sprintf(
        "(async () => { const host = document.getElementById('by_js'); host.innerHTML = %s; await Shiny.bindAll(host); })()",
        output
      ))
      map_drawn(app, "js_map")
      pick_card(app, "js_map", card)
      app$run_js("const host = document.getElementById('by_js'); Shiny.unbindAll(host, true); host.innerHTML = '';")
      wait_page(app, "document.getElementById('js_map') === null")
    }
    pick_card(app, "main", "a")
    expect_identical(page_console(app), character())
  })

  it("keeps working when the script hides it, changes its classes and attributes, and sends its own messages", {
    app <- open_practices()
    app$run_js(
      "const map = document.getElementById('main'); map.style.display = 'none';
       map.classList.add('disabled', 'app-own'); map.setAttribute('aria-disabled', 'true');"
    )
    click_now(app, "#select_main")
    wait_selected(app, "main", "b")
    app$run_js("document.getElementById('main').style.display = ''")
    fits(app, "main")
    wait_page(app, "document.querySelector('#main .sm-on')?.dataset.card === 'b'")
    # The app's own message of a name close to the package's reaches the app's handler, and the map is as it was
    click_now(app, "#own")
    wait_page(app, "window.__own?.n === 1")
    # Values the script sends itself do not disturb the map's
    app$run_js("Shiny.setInputValue('main', 'mine'); Shiny.setInputValue('selected', 'mine');")
    pick_card(app, "main", "c")
    expect_identical(page_console(app), character())
  })

  it("draws in jQuery html with Shiny.renderContent(), fires shiny:value, shiny:inputchanged, onRender, and coexists with Bootstrap", {
    app <- open_practices()
    rendered <- jsonlite::toJSON(as.character(sm_output("js_map")), auto_unbox = TRUE)
    app$run_js(sprintf(
      "(async () => {
        window.__onRender = 0;
        window.__shinyValue = 0;
        window.__inputChanged = [];
        $(document).on('shiny:value.testjs', (e) => { if (e.name === 'js_map') window.__shinyValue += 1; });
        $(document).on('shiny:inputchanged.testjs', (e) => { if (e.name.startsWith('js_map_')) window.__inputChanged.push(e.name); });
        await Shiny.renderContent($('#by_js'), { html: %s, deps: [] });
      })()",
      rendered
    ))
    map_drawn(app, "js_map")
    wait_page(app, "window.__onRender >= 1 && window.__shinyValue >= 1")
    pick_card(app, "js_map", "b")
    wait_page(app, "window.__inputChanged.some((n) => n.startsWith('js_map_selected'))")
    # Bootstrap dropdown and tooltip work alongside the map
    click_now(app, "#bs_drop")
    expect_true(app$get_js("document.querySelector('.dropdown').classList.contains('open')"))
    app$run_js("$('#bs_tip').tooltip('show')")
    wait_page(app, "document.querySelector('.tooltip') !== null")
    app$run_js("const host = document.getElementById('by_js'); Shiny.unbindAll(host, true); host.innerHTML = '';")
    wait_page(app, "document.getElementById('js_map') === null")
    page_settle(app)
    expect_identical(page_console(app), character())
  })
})

describe("a map that arrives from a task which runs in the background", {
  it("shows that it is waiting, keeps the old map meanwhile, and draws the new one", {
    app <- open_practices()
    click_now(app, "#insert_late")
    wait_page(app, "document.getElementById('late') !== null")
    tell(app, "start")
    wait_page(app, "document.getElementById('late').classList.contains('recalculating')")
    click_now(app, "#finish")
    map_drawn(app, "late")
    dump_wait(app, "d.task[0] === 'success'")
    wait_page(app, "!document.getElementById('late').classList.contains('recalculating')")
    expect_false(app$get_js("document.getElementById('late').hasAttribute('aria-busy')"))
    # And a second run: busy, with the first map still there
    tell(app, "start")
    wait_page(app, "document.getElementById('late').getAttribute('aria-busy') === 'true'")
    expect_match(app$get_js("document.querySelector('#late .sm-head').textContent"), "Late 1", fixed = TRUE)
    click_now(app, "#finish")
    wait_page(app, "document.querySelector('#late .sm-head').textContent.includes('Late 2')")
    wait_page(app, "!document.getElementById('late').hasAttribute('aria-busy')")
  })

  it("leaves nothing bound when its output is removed before the task ends", {
    app <- open_practices()
    click_now(app, "#insert_late")
    wait_page(app, "document.getElementById('late') !== null")
    tell(app, "start")
    tell(app, "remove_late")
    wait_page(app, "document.getElementById('late') === null")
    click_now(app, "#finish")
    dump_wait(app, "d.task[0] === 'success'")
    page_settle(app)
    expect_identical(app$get_js("document.querySelectorAll('#late, #late_box').length"), 0L)
    # The same id inserted again draws the task's map
    click_now(app, "#insert_late")
    map_drawn(app, "late")
    dump_wait(app, "d.selected.late_selected")
    pick_card(app, "late", "b")
    expect_identical(page_console(app), character())
  })

  it("draws a map returned directly as a promises::promise() from sm_render()", {
    app <- open_practices()
    tell(app, "direct_promise")
    map_drawn(app, "direct_p")
    wait_page(app, "document.querySelector('#direct_p .sm-head')?.textContent.includes('Promise 1')")
    pick_card(app, "direct_p", "c")
    expect_identical(unlist(dump_read(app)$selected$direct_p_selected), "c")
    expect_identical(page_console(app), character())
  })
})

describe("a map and more than one session or frame", {
  it("keeps two sessions of one app apart", {
    app <- open_practices()
    other <- local_chrome_session()
    other$go_to(app$get_url())
    map_drawn(other, "main")
    pick_card(app, "main", "a")
    click_now(app, "#select_main")
    wait_selected(app, "main", "b")
    page_settle(other)
    expect_identical(page_try(other, "document.querySelectorAll('#main .sm-on').length")$value, 0L)
    expect_identical(
      page_try(other, "JSON.parse(document.getElementById('dump').textContent).selected.main_selected.length")$value,
      0L
    )
  })

  it("draws and answers inside an iframe", {
    app <- open_practices()
    app$run_js(
      "const frame = document.createElement('iframe'); frame.id = 'frame'; frame.src = location.href;
       frame.style.cssText = 'width:700px;height:600px'; document.body.prepend(frame);"
    )
    inner <- "document.getElementById('frame').contentDocument"
    wait_page(app, paste0(inner, "?.querySelector('#main [data-card]') != null"))
    wait_page(app, paste0(inner, ".getElementById('dump').textContent.includes('main_selected')"))
    app$run_js(paste0(
      inner,
      ".querySelector('#main [data-card=\"c\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))"
    ))
    wait_page(
      app,
      paste0("JSON.parse(", inner, ".getElementById('dump').textContent).selected.main_selected[0] === 'c'")
    )
    expect_identical(dump_read(app)$selected$main_selected, list())
  })

  it("draws twenty maps on one page, each answering for itself", {
    app <- open_practices()
    click_now(app, "#many")
    wait_page(app, "document.querySelectorAll('[id^=many].stage_map [data-card]').length === 60")
    dump_wait(app, "Object.keys(d.selected).filter((k) => k.startsWith('many')).length === 20")
    pick_card(app, "many01", "a")
    pick_card(app, "many20", "c")
    selected <- dump_read(app)$selected
    chosen <- Filter(length, selected[grep("^many", names(selected))])
    expect_identical(sort(names(chosen)), c("many01_selected", "many20_selected"))
  })
})

describe("a map under a Content-Security-Policy", {
  # Opens the app under `policy`, where its first map arrives with renderUI(); `query` can add the output that is in the
  # page from the start ("&fixed=1").
  under <- function(policy, query = "", env = parent.frame()) {
    app <- open_practices(env = env, query = sprintf("?csp=%s%s", policy, query))
    wait_page(app, "window.__violations !== undefined")
    map_drawn(app, "main")
    pick_card(app, "main", "a")
    page_settle(app)
    app
  }
  # What the page refused that came from the package's own scripts, or from jQuery running a script of theirs inline.
  refused <- function(app) {
    unlist(app$get_js(
      "window.__violations.filter((v) => /stage-map|stage_map|jquery/.test(v.source) && v.directive.startsWith('script'))
         .map((v) => v.directive)"
    ))
  }

  it("draws a map that first arrives with renderUI() where only scripts from the app's own site may run", {
    app <- under("script")
    expect_null(refused(app))
    click_now(app, "#select_main")
    wait_selected(app, "main", "b")
    expect_identical(marked(app, "main"), "b")
  })

  it("draws a map whose output is in the page from the start under the same policy", {
    app <- under("script", "&fixed=1")
    map_drawn(app, "fixed")
    expect_null(refused(app))
    pick_card(app, "fixed", "c")
    expect_identical(marked(app, "fixed"), "c")
  })

  it("draws and answers where only style sheets from the app's own site may apply: its scripts are refused no style", {
    app <- under("style", "&fixed=1")
    map_drawn(app, "fixed")
    expect_null(unlist(app$get_js(
      "window.__violations.filter((v) => /stage-map|stage_map/.test(v.source)).map((v) => v.directive)"
    )))
    pick_card(app, "fixed", "c")
    expect_identical(marked(app, "fixed"), "c")
  })

  it("uses relative dependency URLs so a sub-path or reverse proxy resolves them", {
    app <- open_practices()
    urls <- unlist(app$get_js(
      "[...document.querySelectorAll('script[src], link[href]')].map((e) => e.getAttribute('src') || e.getAttribute('href')).filter((u) => /stage-map|stage_map|d3\\.min/.test(u))"
    ))
    expect_gt(length(urls), 0L)
    expect_false(any(grepl("^(/|https?:)", urls)))
  })
})

describe("a bookmarked app", {
  it("restores a selection the app saved itself, as the help page says", {
    app <- open_practices()
    pick_card(app, "main", "c")
    click_now(app, "#bookmark")
    dump_wait(app, "d.url[0] !== ''")
    link <- dump_read(app)$url[[1]]
    restored <- local_chrome_session()
    restored$go_to(link)
    map_drawn(restored, "main")
    wait_page(restored, "document.querySelector('#main .sm-on')?.dataset.card === 'c'")
    wait_page(
      restored,
      "JSON.parse(document.getElementById('dump').textContent).selected.main_selected?.join() === 'c'"
    )
    expect_identical(page_try(restored, "document.querySelectorAll('#main .sm-on').length")$value, 1L)
  })

  it("restores a selection saved under server bookmarking", {
    skip_if_not_installed("shiny")
    store <- withr::local_tempdir()
    dir <- withr::local_tempdir()
    app_lines <- c(
      "library(shiny)",
      "library(stagemap)",
      sprintf("store <- %s", deparse(store)),
      "shinyOptions(save.interface = function(id, callback) {",
      "  d <- file.path(store, id); dir.create(d, recursive = TRUE, showWarnings = FALSE); callback(d)",
      "}, load.interface = function(id, callback) {",
      "  callback(file.path(store, id))",
      "})",
      "cards <- data.frame(id = c('a', 'b', 'c'), label = c('A', 'B', 'C'), stage = c('s1', 's1', 's2'), lane = 'l')",
      "ui <- function(request) fluidPage(sm_output('map'), actionButton('bookmark', 'Bookmark'), verbatimTextOutput('out'))",
      "server <- function(input, output, session) {",
      "  output$map <- sm_render(stage_map(cards))",
      "  url <- reactiveVal('')",
      "  onBookmark(function(state) state$values$picked <- input$map_selected)",
      "  onBookmarked(function(link) url(link))",
      "  onRestored(function(state) sm_select(sm_proxy('map'), unlist(state$values$picked)))",
      "  observeEvent(input$bookmark, session$doBookmark())",
      "  output$out <- renderText(as.character(jsonlite::toJSON(list(selected = input$map_selected, url = url()), null = 'null')))",
      "}",
      "shinyApp(ui, server, enableBookmarking = 'server')"
    )
    writeLines(app_lines, file.path(dir, "app.R"))
    app <- app_driver(dir)
    map_drawn(app, "map")
    app$run_js(
      "document.querySelector('#map [data-card=\"b\"]').dispatchEvent(new MouseEvent('click', { bubbles: true, detail: 1 }))"
    )
    wait_page(app, "JSON.parse(document.getElementById('out').textContent).selected[0] === 'b'")
    click_now(app, "#bookmark")
    wait_page(app, "JSON.parse(document.getElementById('out').textContent).url[0] !== ''")
    link <- jsonlite::fromJSON(app$get_js("document.getElementById('out').textContent"))$url[[1]]
    restored <- local_chrome_session()
    restored$go_to(link)
    map_drawn(restored, "map")
    wait_page(restored, "document.querySelector('#map .sm-on')?.dataset.card === 'b'")
    wait_page(restored, "JSON.parse(document.getElementById('out').textContent).selected[0] === 'b'")
    expect_identical(page_try(restored, "document.querySelectorAll('#map .sm-on').length")$value, 1L)
    expect_true(dir.exists(file.path(store, sub(".*_state_id_=", "", link))))
  })
})

describe("a map in a Shiny document", {
  it("draws and answers in an R Markdown document with runtime: shiny", {
    skip_if_not_installed("rmarkdown")
    skip_if_not(rmarkdown::pandoc_available(), "no pandoc")
    folder <- withr::local_tempdir()
    file.copy(test_path("apps", "shiny-document", "document.Rmd"), folder)
    app <- app_driver(file.path(folder, "document.Rmd"))
    map_drawn(app, "map")
    click_now(app, "#pick")
    wait_page(app, "document.getElementById('picked').textContent === 'b'")
    expect_identical(page_console(app), character())
  })
})
