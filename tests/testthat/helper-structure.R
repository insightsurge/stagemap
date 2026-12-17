# The structure of a drawn map: what is on the page, as data to compare, not pixels. Callers: the structure baseline
# (test-structure-baseline-browser.R).
#
# The engine's classes and data attributes read here (.v-sm-*, [data-card], [data-fold], [data-stage]) are private to
# today's engine and will change when it is rebuilt: only structure_js needs rewriting then, as long as it gives back the
# same fields.

# Gives the calling test file a Chrome of its own, in place of the shared one until `env` ends: its profile is in
# tempdir(), and on a Mac its scrollbars are the classic ones that take room from the page, as on Linux and Windows,
# whatever the system setting. chromote's arguments are put back at once, so no other Chrome gets these.
local_structure_chrome <- function(env = parent.frame()) {
  checkmate::assert_environment(env)
  skip_without_chrome()
  args <- chromote::get_chrome_args()
  withr::defer(chromote::set_chrome_args(args))
  chromote::set_chrome_args(c(
    args,
    paste0("--user-data-dir=", tempfile("structure-chrome-")),
    if (Sys.info()[["sysname"]] == "Darwin") c("-AppleShowScrollBars", "Always")
  ))
  shared <- test_browser_env$browser
  own <- chrome_start()
  test_browser_env$browser <- own
  withr::defer(
    {
      chrome_close(test_browser_env$browser)
      test_browser_env$browser <- shared
    },
    envir = env
  )
  invisible(own)
}

# Run in a page before it loads: every map draws in Arial and Courier New, or on Linux the Liberation fonts that take the
# same room. The map's own fonts are not shipped, so each system would fall back to another one, and the text of a dates
# map's table would set other boxes.
structure_fonts <- r"---((() => {
  const sheet = new CSSStyleSheet();
  sheet.replaceSync(`* {
    --stagemap-font-display: Arial, "Liberation Sans", sans-serif !important;
    --stagemap-font-body: Arial, "Liberation Sans", sans-serif !important;
    --stagemap-font-mono: "Courier New", "Liberation Mono", monospace !important;
  }`);
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
})())---"

# Reads the structure of the map in the element with the id given as `%s`; null while there is no card or an error. Boxes
# are [x, y, width, height] in whole pixels from the top left of the drawing (the svg, or the table of a dates map), so a
# title or legend of another height moves nothing.
structure_js <- r"---((() => {
  const map = document.getElementById(%s);
  const drawing = map && map.querySelector('.v-sm-picture > svg, .v-sm-picture > table');
  if (!drawing || map.querySelector('.sm-has-error') || !drawing.querySelector('[data-card]')) return null;
  const origin = drawing.getBoundingClientRect();
  const all = (selector, root = map) => [...root.querySelectorAll(selector)];
  const clean = (text) => (text || '').replace(/\s+/g, ' ').trim();
  const words = (node) => {
    const walk = document.createTreeWalker(node, NodeFilter.SHOW_TEXT);
    const out = [];
    while (walk.nextNode()) if (clean(walk.currentNode.data)) out.push(clean(walk.currentNode.data));
    return out.join(' ');
  };
  const box = (node) => {
    const r = node.getBoundingClientRect();
    return [r.left - origin.left, r.top - origin.top, r.width, r.height].map((v) => Math.round(v) || 0);
  };
  const byPlace = (a, b) => a.box[1] - b.box[1] || a.box[0] - b.box[0];
  const outline = (card) => card.querySelector('.v-sm-card') || card;

  const cards = all('[data-card]', drawing).map((card) => {
    const out = { id: card.dataset.card, box: box(outline(card)), name: card.getAttribute('aria-label') || words(card) };
    const cell = card.closest('td[data-col]');
    if (cell) {
      const lane = cell.parentElement.querySelector('th[scope="row"]');
      out.cell = `${cell.dataset.col} / ${words(lane)} / ${all('[data-card]', cell).indexOf(card) + 1}`;
    }
    return out;
  });
  const stages = all('[data-stage]')
    .map((s) => ({ id: s.dataset.stage, text: words(s), name: s.getAttribute('aria-label') || '', box: box(s) }))
    .sort(byPlace);
  const lanes = all('.v-sm-lane, .v-sm-level, tbody th[scope="row"]')
    .map((l) => ({ text: words(l), box: box(l) }))
    .sort(byPlace)
    .map((l) => l.text)
    .filter((text) => text);

  /* A link is a path from one card to another, with no data of its own: its ends say which. A bundled link ends on a
     shared trunk instead, and the trunk's own end on that side says which card. */
  const rects = all('[data-card]', drawing).map((c) => ({ id: c.dataset.card, r: outline(c).getBoundingClientRect() }));
  const onScreen = (path, at) => path.getPointAtLength(at).matrixTransform(path.getScreenCTM());
  const near = 2;
  const cardAt = (p) => {
    const found = rects
      .map((c) => ({ id: c.id, d: Math.hypot(Math.max(c.r.left - p.x, 0, p.x - c.r.right), Math.max(c.r.top - p.y, 0, p.y - c.r.bottom)) }))
      .filter((c) => c.d <= near)
      .sort((a, b) => a.d - b.d);
    return found.length ? found[0].id : null;
  };
  const trunks = all('.v-sm-trunk path.v-sm-link', drawing).map((path) => {
    const length = path.getTotalLength();
    const points = [];
    for (let at = 0; at < length; at += 1) points.push(onScreen(path, at));
    points.push(onScreen(path, length));
    return { points, ends: [cardAt(points[0]), cardAt(points[points.length - 1])] };
  });
  const joined = (p, side) => {
    const direct = cardAt(p);
    if (direct !== null) return direct;
    const ids = trunks
      .filter((t) => t.ends[side] !== null && t.points.some((q) => Math.hypot(q.x - p.x, q.y - p.y) <= near))
      .map((t) => t.ends[side]);
    return ids.length ? [...new Set(ids)].sort().join('|') : '(no card)';
  };
  const links = all('path.v-sm-link', drawing)
    .filter((path) => !path.closest('.v-sm-trunk'))
    .map((path) => `${joined(onScreen(path, 0), 0)} -> ${joined(onScreen(path, path.getTotalLength()), 1)}`)
    .sort();

  const folds = all('[data-fold]').map((f) => ({
    id: f.dataset.fold,
    open: f.getAttribute('aria-expanded') === 'true',
    name: f.getAttribute('aria-label') || words(f),
  }));
  const groups = cards
    .filter((c) => c.id.startsWith('fold:'))
    .map((c) => ({ id: c.id, shows: words(drawing.querySelector(`[data-card="${CSS.escape(c.id)}"]`)) }));

  /* What Tab stops on, in page order (the cards share one stop; their order for the arrow keys is that of `cards`). */
  const describe = (n) => {
    if (n.dataset.card) return `card ${n.dataset.card}`;
    if (n.dataset.fold) return `fold button ${n.dataset.fold}`;
    if (n.dataset.stage) return `stage ${n.dataset.stage}`;
    return `${n.tagName.toLowerCase()} "${clean(n.getAttribute('aria-label') || words(n)).slice(0, 60)}"`;
  };
  const focus = all('a[href], button, input, select, textarea, summary, [tabindex]')
    .filter((n) => n.tabIndex >= 0 && !n.disabled && !n.closest('[inert], [hidden]'))
    .filter((n) => n.getClientRects().length > 0 && getComputedStyle(n).visibility === 'visible')
    .map(describe);

  const probe = document.createElement('div');
  probe.style.cssText = 'position:absolute;visibility:hidden;width:100px;height:100px;overflow:scroll';
  document.body.appendChild(probe);
  const scrollbar = probe.offsetWidth - probe.clientWidth;
  probe.remove();
  const summary = map.querySelector('.v-sm-summary');

  return JSON.stringify({
    page: { window: window.innerWidth, scrollbar, drawing: [Math.round(origin.width), Math.round(origin.height)] },
    label: drawing.getAttribute('aria-label') || '',
    summary: summary ? clean(summary.textContent) : '',
    cards,
    stages,
    lanes,
    links,
    folds,
    groups,
    focus,
  });
})())---"

# Waits for the map `id` on `page` to be drawn and to hold still, and returns its structure as JSON text. The pointer is
# parked outside the map first, so that nothing is hovered. A map that never draws fails the test in plain words.
read_structure_json <- function(page, id = "map") {
  checkmate::assert_list(page)
  checkmate::assert_string(id, min.chars = 1L)
  js <- sprintf(structure_js, jsonlite::toJSON(id, auto_unbox = TRUE))
  seconds <- browser_wait()
  problem <- NULL
  read <- function() {
    reply <- page_try(page, js, seconds)
    problem <<- reply$problem
    reply$value
  }
  if (!wait_polls(function() !is.null(read()), seconds = seconds)) {
    page_wait_failed(page, sprintf("The map \"%s\" never drew: no card on the page after %s s.", id, seconds), problem)
  }
  session <- page_session(page)
  session$Input$dispatchMouseEvent(type = "mouseMoved", x = 2, y = 2)
  wait_page(page, sprintf("!document.getElementById('%s').contains(document.elementFromPoint(2, 2))", id))
  page_settle(page)
  json <- wait_stable(read, seconds = seconds)
  if (is.null(json)) {
    page_wait_failed(page, sprintf("The map \"%s\" never held still within %s s.", id, seconds), problem)
  }
  json
}

# The structure in `json` as a plain list: `page`, `label`, `summary`, `cards`, `stages`, `lanes`, `links`, `folds`,
# `groups` (the folded pills) and `focus` (the Tab stops).
parse_structure <- function(json) {
  checkmate::assert_string(json, min.chars = 1L)
  jsonlite::fromJSON(json, simplifyVector = FALSE)
}

# The structure of the map `id` on an open page with one map.
read_structure <- function(page, id = "map") parse_structure(read_structure_json(page, id))

# What differs between the structures `old` and `new`, one plain sentence each; none when they match. A box that moved
# or changed size by 1 px or less counts as the same.
structure_changes <- function(old, new) {
  checkmate::assert_list(old, names = "unique")
  checkmate::assert_list(new, names = "unique")
  if (!identical(old$page$window, new$page$window) || !identical(old$page$scrollbar, new$page$scrollbar)) {
    return(sprintf(
      "The page is not set up as when recorded: window %s px (was %s), scrollbar %s px (was %s).",
      new$page$window,
      old$page$window,
      new$page$scrollbar,
      old$page$scrollbar
    ))
  }
  text <- function(x) paste(unlist(x), collapse = ", ")
  ids_of <- function(items) vapply(items, function(i) i$id, "")
  by_id <- function(items) stats::setNames(items, ids_of(items))
  box_change <- function(what, was, now) {
    was <- unlist(was)
    now <- unlist(now)
    far <- abs(now - was) > 1
    c(
      if (any(far[1:2])) {
        sprintf("%s moved from x %s, y %s to x %s, y %s.", what, was[1], was[2], now[1], now[2])
      },
      if (any(far[3:4])) {
        sprintf("%s changed size from %s x %s to %s x %s.", what, was[3], was[4], now[3], now[4])
      }
    )
  }
  # Items with an id: gone, new, in another order, and each field of those in both.
  items_change <- function(noun, was, now) {
    was <- by_id(was)
    now <- by_id(now)
    both <- intersect(names(was), names(now))
    out <- c(
      sprintf("%s '%s' is gone.", noun, setdiff(names(was), names(now))),
      sprintf("%s '%s' is new.", noun, setdiff(names(now), names(was)))
    )
    if (!identical(both, intersect(names(now), names(was)))) {
      out <- c(out, sprintf("%s order changed from %s to %s.", noun, text(names(was)), text(names(now))))
    }
    for (id in both) {
      for (field in union(names(was[[id]]), names(now[[id]]))) {
        a <- was[[id]][[field]]
        b <- now[[id]][[field]]
        what <- sprintf("%s '%s'", noun, id)
        if (field == "box") {
          out <- c(out, box_change(what, a, b))
        } else if (!identical(a, b)) {
          words <- c(name = "screen-reader label", text = "text", cell = "table cell", open = "open state")
          label <- if (field %in% names(words)) words[[field]] else field
          out <- c(out, sprintf("%s: its %s was \"%s\" and is now \"%s\".", what, label, text(a), text(b)))
        }
      }
    }
    out
  }
  # A plain list of text whose order matters.
  order_change <- function(noun, was, now) {
    if (identical(was, now)) {
      return(NULL)
    }
    sprintf("%s changed from [%s] to [%s].", noun, text(was), text(now))
  }
  counted <- function(links) table(factor(unlist(links), levels = sort(unique(unlist(c(old$links, new$links))))))
  links <- if (!identical(old$links, new$links)) {
    delta <- counted(new$links) - counted(old$links)
    c(
      sprintf("Link added: %s.", rep(names(delta), pmax(delta, 0))),
      sprintf("Link gone: %s.", rep(names(delta), pmax(-delta, 0))),
      sprintf("There are now %d links (were %d).", length(new$links), length(old$links))
    )
  }
  drawing <- box_change("The drawing", c(0, 0, old$page$drawing), c(0, 0, new$page$drawing))
  as.character(c(
    drawing,
    order_change("The map's screen-reader label", old$label, new$label),
    order_change("The screen-reader summary", old$summary, new$summary),
    items_change("Card", old$cards, new$cards),
    items_change("Stage", old$stages, new$stages),
    order_change("Lane order", old$lanes, new$lanes),
    links,
    items_change("Fold button", old$folds, new$folds),
    items_change("Folded group", old$groups, new$groups),
    order_change("Focus order", old$focus, new$focus)
  ))
}
