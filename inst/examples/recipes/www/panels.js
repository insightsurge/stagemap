/* The recipes app's areas: see the contract at the top of ../app.R.
 *
 * What it does:
 *   - folds and opens the left panel (to a thin rail), its two sections, the Data panel and the right sidebar;
 *   - resizes the left panel and the Data panel, by dragging a handle or with the arrow keys, Home and End;
 *   - shows the Events or the Checks tab, and opens the sidebar when the server asks (rc_side);
 *   - below 700px of width or 560px of height, where the areas stack, moves the left panel between the map and the
 *     Data panel, so the page reads in the order it shows, and brings into view what a press changes off screen;
 *   - scrolls the map to the card of a clicked result, takes focus to the results of Check and Trace, and opens the
 *     Data panel when a table is clicked in the code.
 * All of it is kept on elements that no output redraws, so it stays through every redraw. After each change the page
 * says it was resized: the map draws for its new width and Shiny draws what has come into view.
 */
(() => {
  const NARROW = '(max-width: 700px), (max-height: 560px)';
  const STEP = 16;
  // The room the map keeps beside a widened left panel and above a heightened Data panel (recipes.css holds it too).
  const MAP_WIDTH = 280;
  const MAP_HEIGHT = 300;

  const stacked = () => window.matchMedia(NARROW).matches;

  const byId = (id) => document.getElementById(id);

  let resizeFrame = 0;
  const resized = () => {
    if (!resizeFrame) {
      resizeFrame = window.requestAnimationFrame(() => {
        resizeFrame = 0;
        window.dispatchEvent(new Event('resize'));
      });
    }
  };

  /* Folding ------------------------------------------------------------------------------------------------------ */

  // When the area that holds focus is folded away, focus goes to the control that opens it again.
  const keepFocus = (area, opener) => {
    if (area.contains(document.activeElement) || document.activeElement === document.body) {
      opener.focus({ preventScroll: true });
    }
  };

  const setSection = (name, open) => {
    const section = byId(`rc-sec-${name}`);
    section.classList.toggle('rc-off', !open);
    section.querySelector('.rc-sechead').setAttribute('aria-expanded', String(open));
    resized();
  };

  // The button of an area's head that folds it. It says what a press does; on a stacked page a folded area keeps its
  // head, so the same button opens it again, in the same place.
  const sayFold = (id, open, area) => {
    const button = byId(id);
    button.setAttribute('aria-expanded', String(open));
    button.textContent = open ? 'Collapse' : 'Open';
    button.setAttribute('aria-label', `${button.textContent} ${area}`);
  };

  const setSide = (open) => {
    byId('rc-shell').classList.toggle('rc-side-off', !open);
    sayFold('rc-side-fold', open, 'the code panel');
    for (const button of byId('rc-rail').querySelectorAll('button')) {
      button.setAttribute('aria-expanded', String(open));
    }
    resized();
  };

  const setBottom = (open) => {
    byId('rc-bottom').classList.toggle('rc-off', !open);
    sayFold('rc-bottom-fold', open, 'the Data panel');
    resized();
  };

  // The sidebar starts closed. Once the reader has opened or closed it, or chosen a tab, an event leaves it alone.
  let readerChose = false;

  const setSidebar = (open) => {
    byId('rc-sidebar').classList.toggle('rc-off', !open);
    byId('rc-shell').classList.toggle('rc-sidebar-on', open);
    byId('rc-sidebar-open').setAttribute('aria-expanded', String(open));
    sayFold('rc-sidebar-fold', open, 'the sidebar');
    resized();
  };

  const showTab = (tab) => {
    for (const button of byId('rc-sidebar').querySelectorAll('button[data-side]')) {
      button.setAttribute('aria-pressed', String(button.dataset.side === tab));
    }
    byId('rc-events').hidden = tab !== 'events';
    byId('rc-checks').hidden = tab !== 'checks';
    byId('rc-verbs').hidden = tab !== 'verbs';
    resized();
  };

  const fromServer = (message) => {
    const tab = message?.tab === 'checks' ? 'checks' : 'events';
    if (message?.auto) {
      // Not over a tab that is open, and not on a stacked page, where the sidebar sits below everything.
      if (!readerChose && !stacked() && byId('rc-sidebar').classList.contains('rc-off')) {
        showTab(tab);
        setSidebar(true);
      }
      return;
    }
    showTab(tab);
    setSidebar(true);
    // Focus goes to what was asked for, so the keyboard is next to it; on a stacked page it is brought into view too.
    byId(`rc-${tab}`).focus({ preventScroll: true });
    if (stacked()) {
      byId('rc-sidebar').scrollIntoView({ block: 'start' });
    }
  };

  // Scrolls the boxes between a card and the map's own area until the card sits in their middle. Only those: the page
  // around the map stays where it is.
  const reveal = (card) => {
    const area = byId('rc-mapblock');
    for (let box = card.parentElement; box && box !== area; box = box.parentElement) {
      const style = window.getComputedStyle(box);
      const at = card.getBoundingClientRect();
      const frame = box.getBoundingClientRect();
      if (box.scrollHeight > box.clientHeight && /auto|scroll/.test(style.overflowY)) {
        box.scrollTop += at.top + at.height / 2 - (frame.top + box.clientHeight / 2);
      }
      if (box.scrollWidth > box.clientWidth && /auto|scroll/.test(style.overflowX)) {
        box.scrollLeft += at.left + at.width / 2 - (frame.left + box.clientWidth / 2);
      }
    }
  };

  // A clicked result's card is brought into the map's box. On a stacked page the map itself is off screen: it comes
  // back too, with focus on the card (on the map when the card is folded away).
  const showCard = (id) => {
    const map = byId('rc-mapblock');
    const card = map.querySelector(`[data-card="${CSS.escape(id)}"]`);
    if (stacked()) {
      map.scrollIntoView({ block: 'start' });
      (card ?? map).focus({ preventScroll: true });
    }
    if (card) {
      reveal(card);
    }
  };

  // The map over the whole window, the second map with it while Compare is on. The button stays where it is, pressed;
  // Escape brings the page back too. The maps are told their new size.
  const setFull = (on) => {
    const block = byId('rc-mapblock');
    const button = byId('rc-full');
    if (!block || !button) {
      return;
    }
    block.classList.toggle('rc-full', on);
    document.body.classList.toggle('rc-has-full', on);
    button.setAttribute('aria-pressed', String(on));
    button.textContent = on ? 'Exit full screen' : 'Full screen';
    resized();
  };

  const onClick = (event) => {
    if (!(event.target instanceof Element)) {
      return;
    }
    const button = event.target.closest('button');
    if (!button) {
      return;
    }
    if (button.matches('#rc-code button.rc-tbl')) {
      setBottom(true);
    } else if (button.dataset.light) {
      showCard(button.dataset.light);
    } else if (button.dataset.sec) {
      setSection(button.dataset.sec, button.getAttribute('aria-expanded') !== 'true');
    } else if (button.dataset.open) {
      setSide(true);
      setSection(button.dataset.open, true);
      byId(`rc-sec-${button.dataset.open}`).querySelector('.rc-sechead').focus();
    } else if (button.dataset.side) {
      readerChose = true;
      showTab(button.dataset.side);
    } else if (button.id === 'rc-side-fold') {
      const open = button.getAttribute('aria-expanded') !== 'true';
      setSide(open);
      // Beside the map a folded panel leaves its rail; stacked, its head and this button stay.
      if (!open && !stacked()) {
        keepFocus(byId('rc-side'), byId('rc-rail').querySelector('button'));
      }
    } else if (button.id === 'rc-theme-btn') {
      setTheme(button.getAttribute('aria-expanded') !== 'true');
    } else if (button.id === 'rc-theme-close') {
      setTheme(false);
    } else if (button.dataset.openTheme) {
      setTheme(true);
    } else if (button.id === 'rc-full') {
      setFull(button.getAttribute('aria-pressed') !== 'true');
    } else if (button.id === 'rc-bottom-fold') {
      setBottom(button.getAttribute('aria-expanded') !== 'true');
    } else if (button.id === 'rc-sidebar-open') {
      readerChose = true;
      setSidebar(true);
      byId('rc-sidebar-fold').focus();
    } else if (button.id === 'rc-sidebar-fold') {
      readerChose = true;
      const open = button.getAttribute('aria-expanded') !== 'true';
      setSidebar(open);
      if (!open && !stacked()) {
        byId('rc-sidebar-open').focus();
      }
    }
  };

  /* Resizing ----------------------------------------------------------------------------------------------------- */

  // Each handle: the CSS variable it sets on the shell, the area it measures, the way the pointer and the arrows make
  // it grow, and its limits, which leave the map its room.
  const GRIPS = {
    'rc-vgrip': {
      property: '--rc-left',
      area: 'rc-side',
      size: (rect) => rect.width,
      from: (event, rect) => event.clientX - rect.left,
      grow: 'ArrowRight',
      shrink: 'ArrowLeft',
      min: () => 260,
      max: () => {
        const taken = byId('rc-sidebar').getBoundingClientRect().width + byId('rc-vgrip').offsetWidth + MAP_WIDTH;
        return Math.max(260, Math.min(640, byId('rc-shell').clientWidth - taken));
      },
    },
    'rc-hgrip': {
      property: '--rc-bottom',
      area: 'rc-bottom',
      size: (rect) => rect.height,
      from: (event, rect) => rect.bottom - event.clientY,
      grow: 'ArrowUp',
      shrink: 'ArrowDown',
      min: () => 120,
      max: () => Math.max(120, byId('rc-right').clientHeight - MAP_HEIGHT),
    },
  };

  const tell = (grip, spec) => {
    grip.setAttribute('aria-valuemin', String(Math.round(spec.min())));
    grip.setAttribute('aria-valuemax', String(Math.round(spec.max())));
    grip.setAttribute('aria-valuenow', String(Math.round(spec.size(byId(spec.area).getBoundingClientRect()))));
  };

  const resizeTo = (grip, spec, size) => {
    const bounded = Math.round(Math.min(Math.max(size, spec.min()), spec.max()));
    byId('rc-shell').style.setProperty(spec.property, `${bounded}px`);
    tell(grip, spec);
    resized();
  };

  const watchGrip = (grip, spec) => {
    grip.addEventListener('keydown', (event) => {
      const now = spec.size(byId(spec.area).getBoundingClientRect());
      const to = { [spec.grow]: now + STEP, [spec.shrink]: now - STEP, Home: spec.min(), End: spec.max() }[event.key];
      if (to !== undefined) {
        event.preventDefault();
        resizeTo(grip, spec, to);
      }
    });
    grip.addEventListener('pointerdown', (event) => {
      if (event.button !== 0) {
        return;
      }
      event.preventDefault();
      grip.focus({ preventScroll: true });
      grip.setPointerCapture(event.pointerId);
      grip.classList.add('rc-dragging');
      const move = (moved) => resizeTo(grip, spec, spec.from(moved, byId(spec.area).getBoundingClientRect()));
      const stop = () => {
        grip.classList.remove('rc-dragging');
        grip.removeEventListener('pointermove', move);
        grip.removeEventListener('lostpointercapture', stop);
      };
      grip.addEventListener('pointermove', move);
      grip.addEventListener('lostpointercapture', stop);
    });
    grip.addEventListener('focus', () => tell(grip, spec));
    // A smaller window or an opened sidebar narrows a widened panel (recipes.css): the handle says the size it has.
    window.addEventListener('resize', () => tell(grip, spec));
    tell(grip, spec);
  };

  /* Narrow pages -------------------------------------------------------------------------------------------------- */

  const place = (narrow) => {
    const side = byId('rc-side');
    const rail = byId('rc-rail');
    // Moving an element takes focus from what is inside it: give it back.
    const held = document.activeElement;
    const moves = side.contains(held) || rail.contains(held);
    if (narrow) {
      byId('rc-right').insertBefore(rail, byId('rc-bottom'));
      byId('rc-right').insertBefore(side, byId('rc-bottom'));
    } else {
      byId('rc-shell').insertBefore(rail, byId('rc-vgrip'));
      byId('rc-shell').insertBefore(side, byId('rc-vgrip'));
    }
    if (moves) {
      held.focus({ preventScroll: true });
    }
    resized();
  };

  // On a phone a map with a player and a long legend starts with no card in the pinned box: after a recipe is first
  // drawn, the box scrolls just far enough to show one.
  let showCards = true;

  const toFirstCard = (card) => {
    const area = byId('rc-mapblock');
    for (let box = card.parentElement; box && box !== area; box = box.parentElement) {
      const frame = box.getBoundingClientRect();
      const at = card.getBoundingClientRect();
      const below = at.bottom - Math.min(frame.top + box.clientHeight, area.getBoundingClientRect().bottom);
      const scrolls = box.scrollHeight > box.clientHeight && /auto|scroll/.test(window.getComputedStyle(box).overflowY);
      if (below > 0 && scrolls) {
        box.scrollTop += Math.min(below + 8, at.top - frame.top);
      }
    }
  };

  // The engine draws after the map's value arrives, over some frames, and a value on the way may still be of the recipe
  // being left. So after a map arrives, a first card is watched for FIRST_CARD_FRAMES and the box moves whenever it has
  // held one place from a frame to the next and is out of view. The next map starts the watch again, and the reader's
  // first touch, click, key or wheel ends it, until another recipe is chosen.
  const FIRST_CARD_FRAMES = 600;
  let watching = 0;

  const keepFirstCard = (map, run, frames, before) => {
    if (run !== watching || !showCards) {
      return;
    }
    const card = map.querySelector('[data-card]');
    const at = card?.getBoundingClientRect();
    const place = at?.height ? `${Math.round(at.top)} ${Math.round(at.height)}` : '';
    if (place !== '' && place === before) {
      toFirstCard(card);
    }
    if (frames > 0) {
      window.requestAnimationFrame(() => keepFirstCard(map, run, frames - 1, place));
    }
  };

  const watchFirstDraw = () => {
    for (const type of ['pointerdown', 'mousedown', 'touchstart', 'keydown', 'wheel']) {
      document.addEventListener(
        type,
        () => {
          showCards = false;
        },
        { capture: true, passive: true },
      );
    }
    window.jQuery?.(document).on('change', '#recipe', () => {
      showCards = true;
    });
    window.jQuery?.(document).on('shiny:value', (event) => {
      const map = byId('rc-map');
      if (event.name !== 'map' || !showCards || !map || !stacked()) {
        return;
      }
      watching += 1;
      const run = watching;
      window.requestAnimationFrame(() => keepFirstCard(map, run, FIRST_CARD_FRAMES, ''));
    });
  };

  // The Theme panel beside the map: its button says whether it is open, the maps are told their new room, and focus
  // goes into it when it opens and back to its button when it closes.
  const setTheme = (open) => {
    const panel = byId('rc-theme-panel');
    const button = byId('rc-theme-btn');
    if (!panel || !button) {
      return;
    }
    panel.hidden = !open;
    button.setAttribute('aria-expanded', String(open));
    resized();
    if (open) {
      panel.querySelector('input, select, button:not(#rc-theme-close)')?.focus({ preventScroll: true });
    } else {
      button.focus({ preventScroll: true });
    }
  };
  window.rcOpenTheme = () => setTheme(true);

  // For recipes.js: T on a map card opens the Inspector when it is closed.
  window.rcOpenInspector = () => {
    if (byId('rc-shell').classList.contains('rc-side-off')) {
      setSide(true);
    }
    if (byId('rc-sec-inspector').classList.contains('rc-off')) {
      setSection('inspector', true);
    }
  };

  const start = () => {
    document.addEventListener('click', onClick);
    document.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && event.target instanceof Element && event.target.closest('#rc-theme-panel')) {
        setTheme(false);
        return;
      }
      if (event.key === 'Escape' && byId('rc-mapblock')?.classList.contains('rc-full')) {
        setFull(false);
        byId('rc-full')?.focus();
      }
    });
    watchFirstDraw();
    for (const [id, spec] of Object.entries(GRIPS)) {
      watchGrip(byId(id), spec);
    }
    const narrow = window.matchMedia(NARROW);
    narrow.addEventListener('change', () => place(narrow.matches));
    if (narrow.matches) {
      place(true);
    }
    // From recipes.js, which the page loads first.
    window.rcHear('rc_side', fromServer);
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
