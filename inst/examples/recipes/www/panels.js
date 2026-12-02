/* The recipes app's areas: see the contract at the top of ../app.R.
 *
 * What it does:
 *   - folds and opens the left panel (to a thin rail), its two sections, the Data panel and the right sidebar;
 *   - resizes the left panel and the Data panel, by dragging a handle or with the arrow keys, Home and End;
 *   - shows the Events or the Checks tab, and opens the sidebar when the server asks (rc_side);
 *   - below 700px, moves the left panel between the map and the Data panel, so the page reads in the order it shows.
 * All of it is kept on elements that no output redraws, so it stays through every redraw. After each change the page
 * says it was resized: the map draws for its new width and Shiny draws what has come into view.
 */
(() => {
  const NARROW = '(max-width: 700px)';
  const STEP = 16;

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

  const setSide = (open) => {
    byId('rc-shell').classList.toggle('rc-side-off', !open);
    byId('rc-side-fold').setAttribute('aria-expanded', String(open));
    for (const button of byId('rc-rail').querySelectorAll('button')) {
      button.setAttribute('aria-expanded', String(open));
    }
    resized();
  };

  const setBottom = (open) => {
    byId('rc-bottom').classList.toggle('rc-off', !open);
    const button = byId('rc-bottom-fold');
    button.setAttribute('aria-expanded', String(open));
    button.textContent = open ? 'Collapse' : 'Open';
    resized();
  };

  // The sidebar starts closed. Once the reader has opened or closed it, an event no longer opens it by itself.
  let readerChose = false;

  const setSidebar = (open) => {
    byId('rc-sidebar').classList.toggle('rc-off', !open);
    byId('rc-shell').classList.toggle('rc-sidebar-on', open);
    byId('rc-sidebar-open').setAttribute('aria-expanded', String(open));
    byId('rc-sidebar-fold').setAttribute('aria-expanded', String(open));
    resized();
  };

  const showTab = (tab) => {
    for (const button of byId('rc-sidebar').querySelectorAll('button[data-side]')) {
      button.setAttribute('aria-pressed', String(button.dataset.side === tab));
    }
    byId('rc-events').hidden = tab !== 'events';
    byId('rc-checks').hidden = tab !== 'checks';
    resized();
  };

  const fromServer = (message) => {
    const tab = message?.tab === 'checks' ? 'checks' : 'events';
    if (message?.auto) {
      // Not on a narrow page, where the sidebar sits below everything and opening it would show nothing.
      if (!readerChose && !window.matchMedia(NARROW).matches) {
        showTab(tab);
        setSidebar(true);
      }
      return;
    }
    showTab(tab);
    setSidebar(true);
  };

  const onClick = (event) => {
    if (!(event.target instanceof Element)) {
      return;
    }
    const button = event.target.closest('button');
    if (!button) {
      return;
    }
    if (button.dataset.sec) {
      setSection(button.dataset.sec, button.getAttribute('aria-expanded') !== 'true');
    } else if (button.dataset.open) {
      setSide(true);
      setSection(button.dataset.open, true);
      byId(`rc-sec-${button.dataset.open}`).querySelector('.rc-sechead').focus();
    } else if (button.dataset.side) {
      showTab(button.dataset.side);
    } else if (button.id === 'rc-side-fold') {
      setSide(false);
      keepFocus(byId('rc-side'), byId('rc-rail').querySelector('button'));
    } else if (button.id === 'rc-bottom-fold') {
      setBottom(button.getAttribute('aria-expanded') !== 'true');
    } else if (button.id === 'rc-sidebar-open') {
      readerChose = true;
      setSidebar(true);
      byId('rc-sidebar-fold').focus();
    } else if (button.id === 'rc-sidebar-fold') {
      readerChose = true;
      setSidebar(false);
      byId('rc-sidebar-open').focus();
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
      max: () => Math.max(260, Math.min(640, window.innerWidth - 560)),
    },
    'rc-hgrip': {
      property: '--rc-bottom',
      area: 'rc-bottom',
      size: (rect) => rect.height,
      from: (event, rect) => rect.bottom - event.clientY,
      grow: 'ArrowUp',
      shrink: 'ArrowDown',
      min: () => 120,
      max: () => Math.max(120, byId('rc-right').clientHeight - 260),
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
    tell(grip, spec);
  };

  /* Narrow pages -------------------------------------------------------------------------------------------------- */

  const place = (narrow) => {
    const side = byId('rc-side');
    const rail = byId('rc-rail');
    if (narrow) {
      byId('rc-right').insertBefore(rail, byId('rc-bottom'));
      byId('rc-right').insertBefore(side, byId('rc-bottom'));
    } else {
      byId('rc-shell').insertBefore(rail, byId('rc-vgrip'));
      byId('rc-shell').insertBefore(side, byId('rc-vgrip'));
    }
    resized();
  };

  const start = () => {
    document.addEventListener('click', onClick);
    for (const [id, spec] of Object.entries(GRIPS)) {
      watchGrip(byId(id), spec);
    }
    const narrow = window.matchMedia(NARROW);
    narrow.addEventListener('change', () => place(narrow.matches));
    if (narrow.matches) {
      place(true);
    }
    const listen = () => window.Shiny.addCustomMessageHandler('rc_side', fromServer);
    if (typeof window.Shiny?.addCustomMessageHandler === 'function') {
      listen();
    } else {
      window.jQuery?.(document).one('shiny:connected', listen);
    }
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
