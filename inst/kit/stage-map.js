// stagemap stage map 0.63.0, built from its source; do not edit.
(() => {
  const VERSION = '0.63.0';
  if (window.stagemap) {
    if (window.stagemap.version !== VERSION) {
      console.warn(
        `stagemap ${window.stagemap.version} is already on this page, so stagemap ${VERSION} was not loaded; visuals use ${window.stagemap.version}.`,
      );
    }
    return;
  }
  const ownD3 = window.d3;
  const datumOf = (el) => (ownD3 ?? window.d3).select(el).datum();
  const SVG_NS = 'http://www.w3.org/2000/svg';
  const TONES = ['teal', 'good', 'warn', 'bad', 'muted', 'orange', 'blue', 'violet', 'pink', 'gold', 'grey'];
  const STATUSES = ['done', 'running', 'waiting', 'failed', 'skipped'];
  const ICONS = Object.freeze({
    bell: '<path d="M10.268 21a2 2 0 0 0 3.464 0"/><path d="M3.262 15.326A1 1 0 0 0 4 17h16a1 1 0 0 0 .74-1.673C19.41 13.956 18 12.499 18 8A6 6 0 0 0 6 8c0 4.499-1.411 5.956-2.738 7.326"/>',
    calendar: '<path d="M8 2v3"/><path d="M16 2v3"/><rect x="3" y="3" width="18" height="18" rx="2"/><path d="M3 9h18"/>',
    'chart-column': '<path d="M3 3v16a2 2 0 0 0 2 2h16"/><path d="M18 17V9"/><path d="M13 17V5"/><path d="M8 17v-3"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    'chevron-down': '<path d="m6 9 6 6 6-6"/>',
    'chevron-left': '<path d="m15 18-6-6 6-6"/>',
    'chevron-right': '<path d="m9 18 6-6-6-6"/>',
    clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
    'file-text': '<path d="M6 22a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h8a2.4 2.4 0 0 1 1.704.706l3.588 3.588A2.4 2.4 0 0 1 20 8v12a2 2 0 0 1-2 2z"/><path d="M14 2v5a1 1 0 0 0 1 1h5"/><path d="M10 9H8"/><path d="M16 13H8"/><path d="M16 17H8"/>',
    flag: '<path d="M4 22V4a1 1 0 0 1 .4-.8A6 6 0 0 1 8 2c3 0 5 2 7.333 2q2 0 3.067-.8A1 1 0 0 1 20 4v10a1 1 0 0 1-.4.8A6 6 0 0 1 16 16c-3 0-5-2-8-2a6 6 0 0 0-4 1.528"/>',
    'flask-conical': '<path d="M14 2v6a2 2 0 0 0 .245.96l5.51 10.08A2 2 0 0 1 18 22H6a2 2 0 0 1-1.755-2.96l5.51-10.08A2 2 0 0 0 10 8V2"/><path d="M6.453 15h11.094"/><path d="M8.5 2h7"/>',
    'git-pull-request': '<circle cx="18" cy="18" r="3"/><circle cx="6" cy="6" r="3"/><path d="M13 6h3a2 2 0 0 1 2 2v7"/><line x1="6" x2="6" y1="9" y2="21"/>',
    hourglass: '<path d="M5 22h14"/><path d="M5 2h14"/><path d="M17 22v-4.172a2 2 0 0 0-.586-1.414L12 12l-4.414 4.414A2 2 0 0 0 7 17.828V22"/><path d="M7 2v4.172a2 2 0 0 0 .586 1.414L12 12l4.414-4.414A2 2 0 0 0 17 6.172V2"/>',
    house: '<path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"/><path d="M3 10a2 2 0 0 1 .709-1.528l7-6a2 2 0 0 1 2.582 0l7 6A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
    info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>',
    'layout-grid': '<rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="14" y="3" rx="1"/><rect width="7" height="7" x="14" y="14" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/>',
    'list-checks': '<path d="M13 5h8"/><path d="M13 12h8"/><path d="M13 19h8"/><path d="m3 17 2 2 4-4"/><path d="m3 7 2 2 4-4"/>',
    lock: '<rect width="18" height="11" x="3" y="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
    map: '<path d="M14.106 5.553a2 2 0 0 0 1.788 0l3.659-1.83A1 1 0 0 1 21 4.619v12.764a1 1 0 0 1-.553.894l-4.553 2.277a2 2 0 0 1-1.788 0l-4.212-2.106a2 2 0 0 0-1.788 0l-3.659 1.83A1 1 0 0 1 3 19.381V6.618a1 1 0 0 1 .553-.894l4.553-2.277a2 2 0 0 1 1.788 0z"/><path d="M15 5.764v15"/><path d="M9 3.236v15"/>',
    'octagon-alert': '<path d="M12 16h.01"/><path d="M12 8v4"/><path d="M15.312 2a2 2 0 0 1 1.414.586l4.688 4.688A2 2 0 0 1 22 8.688v6.624a2 2 0 0 1-.586 1.414l-4.688 4.688a2 2 0 0 1-1.414.586H8.688a2 2 0 0 1-1.414-.586l-4.688-4.688A2 2 0 0 1 2 15.312V8.688a2 2 0 0 1 .586-1.414l4.688-4.688A2 2 0 0 1 8.688 2z"/>',
    'panel-left': '<rect width="18" height="18" x="3" y="3" rx="2"/><path d="M9 3v18"/>',
    'panel-right': '<rect width="18" height="18" x="3" y="3" rx="2"/><path d="M15 3v18"/>',
    settings: '<path d="M9.671 4.136a2.34 2.34 0 0 1 4.659 0 2.34 2.34 0 0 0 3.319 1.915 2.34 2.34 0 0 1 2.33 4.033 2.34 2.34 0 0 0 0 3.831 2.34 2.34 0 0 1-2.33 4.033 2.34 2.34 0 0 0-3.319 1.915 2.34 2.34 0 0 1-4.659 0 2.34 2.34 0 0 0-3.32-1.915 2.34 2.34 0 0 1-2.33-4.033 2.34 2.34 0 0 0 0-3.831A2.34 2.34 0 0 1 6.35 6.051a2.34 2.34 0 0 0 3.319-1.915"/><circle cx="12" cy="12" r="3"/>',
    table: '<path d="M12 3v18"/><rect width="18" height="18" x="3" y="3" rx="2"/><path d="M3 9h18"/><path d="M3 15h18"/>',
    'triangle-alert': '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/><path d="M12 9v4"/><path d="M12 17h.01"/>',
    users: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><path d="M16 3.128a4 4 0 0 1 0 7.744"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><circle cx="9" cy="7" r="4"/>',
    x: '<path d="M18 6 6 18"/><path d="m6 6 12 12"/>',
  });
  const instances = new WeakMap();
  const placeOwners = new WeakMap();
  const registry = new Map();
  const pluginRegistry = new Map();
  const warned = new Set();
  let serial = 0;
  const ZERO_WAIT = 1000;

  const listeners = new WeakMap();
  const joined = new Set();
  const parked = new Set();
  const listening = new WeakSet();

  function toEach(doc, hear) {
    for (const ref of [...parked]) {
      const entry = ref.deref();
      if (!entry) parked.delete(ref);
      else if (entry.root.isConnected) {
        parked.delete(ref);
        join(entry);
      }
    }
    for (const entry of [...joined]) {
      if (!entry.root.isConnected) {
        joined.delete(entry);
        if (entry.free) park(entry);
      } else if (entry.root.ownerDocument === doc) hear(entry);
    }
  }

  function park(entry) {
    entry.ref ??= typeof WeakRef === 'function' ? new WeakRef(entry) : { deref: () => entry };
    parked.add(entry.ref);
    listen(entry.root.ownerDocument);
  }

  function join(entry) {
    joined.add(entry);
    listen(entry.root.ownerDocument);
  }

  function listen(doc) {
    if (listening.has(doc)) return;
    listening.add(doc);
    doc.addEventListener('report:tab', () => toEach(doc, (one) => one.tab()));
    doc.addEventListener('click', (e) => {
      toEach(doc, (one) => {
        for (const fn of [...one.clicks]) {
          try {
            fn(e);
          } catch (err) {
            console.warn('stagemap: a click handler threw and was skipped.', err);
          }
        }
      });
    });
  }

  function onOutside(root, fn) {
    const hear = (e) => {
      if (!e.target.isConnected) return;
      const other = e.target.closest?.('dialog');
      if ((other && other !== root.closest('dialog')) || e.target.closest?.('[data-stagemap-keep]')) return;
      fn(e);
    };
    const clicks = listeners.get(root)?.clicks;
    const doc = root.ownerDocument;
    if (clicks) clicks.add(hear);
    else doc.addEventListener('click', hear);
    return () => (clicks ? clicks.delete(hear) : doc.removeEventListener('click', hear));
  }

  function readData(root) {
    const block = [...root.children].find((n) => n.matches('script[type="application/json"]'));
    if (!block) throw new Error('it has no data block (<script type="application/json">)');
    try {
      return JSON.parse(block.textContent);
    } catch (e) {
      throw new Error(`its data block is not valid JSON (${e.message})`);
    }
  }

  function problemsOf(visual, data) {
    if (data === null || typeof data !== 'object' || Array.isArray(data)) return ['the data must be a JSON object'];
    if (!visual.validate) return [];
    const found = visual.validate(data);
    return (Array.isArray(found) ? found : [found]).filter(Boolean).map(String);
  }

  const isVisual = (v) => v !== null && typeof v === 'object' && typeof v.draw === 'function';
  const codeOf = (fn) => String(fn).replace(/\s+/g, ' ');

  function define(name, visual) {
    if (typeof name !== 'string' || !name) throw new TypeError('stagemap.define: the first argument must be a name');
    if (!isVisual(visual)) throw new TypeError('stagemap.define: the second argument needs a draw(ctx) function');
    const kept = registry.get(name);
    if (!kept) {
      registry.set(name, visual);
      lookForDefined(name);
      if (waiting.delete(name)) for (const watcher of watchers.values()) watcher.rescan();
      return visual;
    }
    const same = (a, b) => codeOf(a) === codeOf(b);
    if (
      kept !== visual &&
      !warned.has(name) &&
      !(same(kept.draw, visual.draw) && same(kept.validate, visual.validate))
    ) {
      warned.add(name);
      console.warn(`stagemap: "${name}" is defined twice with different code; the first definition is kept by name.`);
    }
    return kept;
  }

  function plugin(visualName, definition) {
    if (typeof visualName !== 'string' || !visualName) {
      throw new TypeError("stagemap.plugin: the first argument must be a visual's name");
    }
    if (!isObject(definition) || typeof definition.name !== 'string' || !definition.name) {
      throw new TypeError('stagemap.plugin: the second argument needs a name');
    }
    if (!pluginRegistry.has(visualName)) pluginRegistry.set(visualName, new Map());
    const own = pluginRegistry.get(visualName);
    const kept = own.get(definition.name);
    if (!kept) {
      own.set(definition.name, definition);
      return definition;
    }
    const code = (p) => JSON.stringify(p, (_, v) => (typeof v === 'function' ? codeOf(v) : v));
    const key = `${visualName}/${definition.name}`;
    if (kept !== definition && !warned.has(key) && code(kept) !== code(definition)) {
      warned.add(key);
      console.warn(`stagemap: plugin "${key}" is registered twice with different code; the first one is kept.`);
    }
    return kept;
  }

  const plugins = (visualName) => [...(pluginRegistry.get(visualName)?.values() ?? [])];

  function mount(root, nameOrVisual, data, options = {}) {
    if (root?.nodeType !== 1) throw new TypeError("stagemap.mount: the first argument must be the visual's root");
    let visual = nameOrVisual;
    if (typeof nameOrVisual === 'string') {
      visual = registry.get(nameOrVisual);
      if (!visual) {
        const known = [...registry.keys()].join(', ') || 'none';
        throw new TypeError(`stagemap.mount: no visual is defined as "${nameOrVisual}" (defined: ${known})`);
      }
    } else if (!isVisual(nameOrVisual)) {
      throw new TypeError('stagemap.mount: the second argument must be a defined name or an object with draw(ctx)');
    }
    instances.get(root)?.destroy();
    const own = Array.isArray(visual.roles) ? visual.roles : [];
    const name = root.dataset.stagemapVisual || (typeof nameOrVisual === 'string' ? nameOrVisual : '');
    const part = name || [...registry].find(([, v]) => v === visual)?.[0] || null;
    const lookOn = typeof visual.lookOn === 'string' ? visual.lookOn : null;
    const look = (given = options) => applyLook(root, given || {}, own, root.dataset.stagemapVisual || name, lookOn);
    return createView(root, visual, data, look, part);
  }

  const AUTO = '[data-stagemap-visual][data-stagemap-auto]';
  const waiting = new Set();
  const watchers = new Map();

  function undefinedName(name, doc) {
    const first = !waiting.has(name);
    waiting.add(name);
    if (!first || warned.has(`auto/${name}`)) return;
    const say = (more) => {
      if (registry.has(name) || warned.has(`auto/${name}`)) return;
      warned.add(`auto/${name}`);
      console.warn(`stagemap.mountAll: no visual is defined as "${name}", so its root was left as it is. ${more}`);
    };
    if (!watchers.has(doc)) {
      say('Load its script first, or call stagemap.observe() to mount it when the script loads.');
      return;
    }
    const later = () =>
      setTimeout(() => say('Its script may have failed to load, or the name may be misspelt.'), ZERO_WAIT);
    const win = doc.defaultView;
    if (doc.readyState === 'complete' || !win) later();
    else win.addEventListener('load', later, { once: true });
  }

  const autoRoots = (scope) => {
    const found = scope.nodeType === 1 && scope.matches(AUTO) ? [scope] : [];
    return found.concat([...scope.querySelectorAll(AUTO)]);
  };

  function mountAll(scope = document) {
    if (![1, 9, 11].includes(scope?.nodeType)) {
      throw new TypeError('stagemap.mountAll: the scope must be an element, a document or a fragment');
    }
    const views = [];
    for (const root of autoRoots(scope)) {
      let view = instances.get(root);
      if (!view) {
        const name = root.getAttribute('data-stagemap-visual');
        if (!registry.has(name)) {
          undefinedName(name, root.ownerDocument);
          continue;
        }
        try {
          view = mount(root, name);
        } catch (e) {
          console.warn(`stagemap.mountAll: ${name} could not be mounted.`, e);
          continue;
        }
      }
      views.push(view);
    }
    return views;
  }

  function watch(doc) {
    const added = new Set();
    const gone = new Set();
    let queued = false;
    let live = true;
    let observer = null;
    const flush = () => {
      queued = false;
      if (!live) return;
      const leaving = [...gone];
      gone.clear();
      for (const root of leaving) if (!root.isConnected) instances.get(root)?.destroy();
      const arriving = [...added];
      added.clear();
      for (const node of arriving) if (node.isConnected) mountAll(node);
    };
    const queue = () => {
      if (queued) return;
      queued = true;
      queueMicrotask(flush);
    };
    const hear = (records) => {
      for (const record of records) {
        for (const n of record.removedNodes) {
          if (n.nodeType === 1) for (const root of autoRoots(n)) if (instances.has(root)) gone.add(root);
        }
        for (const n of record.addedNodes) if (n.nodeType === 1) added.add(n);
      }
      if (added.size || gone.size) queue();
    };
    const begin = () => {
      if (!live) return;
      mountAll(doc);
      observer = new MutationObserver(hear);
      observer.observe(doc, { childList: true, subtree: true });
    };
    return {
      users: 0,
      start() {
        if (doc.readyState === 'loading') doc.addEventListener('DOMContentLoaded', begin, { once: true });
        else begin();
      },
      rescan() {
        if (!observer) return;
        added.add(doc.documentElement);
        queue();
      },
      stop() {
        live = false;
        observer?.disconnect();
        doc.removeEventListener('DOMContentLoaded', begin);
      },
    };
  }

  function observe(target = document) {
    const doc = target?.nodeType === 9 ? target : target?.ownerDocument;
    if (!doc) throw new TypeError('stagemap.observe: the argument must be a document or an element in one');
    let watcher = watchers.get(doc);
    if (!watcher) {
      watcher = watch(doc);
      watchers.set(doc, watcher);
      watcher.start();
    }
    watcher.users++;
    let stopped = false;
    return () => {
      if (stopped) return;
      stopped = true;
      watcher.users--;
      if (watcher.users || watchers.get(doc) !== watcher) return;
      watcher.stop();
      watchers.delete(doc);
    };
  }

  const MODE_ROLES = [
    'page',
    'panel',
    'panel-soft',
    'card',
    'sidebar',
    'drawer',
    'popup',
    'backdrop',
    'ink',
    'muted',
    'line',
    'line-strong',
    'accent',
    'accent-soft',
    'accent-ink',
    'accent-line',
    'on-accent',
    'good',
    'good-soft',
    'warn',
    'warn-soft',
    'bad',
    'bad-soft',
    'info',
    'mark-muted',
    'focus',
    'cat-1',
    'cat-2',
    'cat-3',
    'cat-4',
    'cat-5',
    'cat-6',
    'cat-7',
    'cat-8',
    'seq-lo',
    'seq-hi',
    'div-lo',
    'div-mid',
    'div-hi',
    'shadow-1',
    'shadow-2',
    'shadow-3',
  ];
  const BASE_ROLES = [
    'space-1',
    'space-2',
    'space-3',
    'space-4',
    'space-5',
    'space-6',
    'radius-s',
    'radius-m',
    'radius-l',
    'radius-pill',
    'line-width',
    'focus-width',
  ];
  const TYPE_ROLES = [
    'text-label',
    'text-caption',
    'text-small',
    'text-body',
    'text-sub',
    'text-heading',
    'text-value',
    'text-title',
  ];
  const PALETTE_ROLES = [
    'accent',
    'accent-soft',
    'accent-ink',
    'accent-line',
    'on-accent',
    'focus',
    ...MODE_ROLES.filter((r) => /^(cat|seq|div)-/.test(r)),
  ];
  const LEADERS = {
    'accent-soft': (p) => p.accent && `color-mix(in srgb, ${p.accent} 16%, var(--stagemap-panel))`,
    'accent-ink': (p) => p.accent,
    'accent-line': (p) => p.accent,
    focus: (p) => p.accent,
    'cat-1': (p) => p.accent,
    'seq-hi': (p) => p.accent,
    'seq-lo': (p) => p['accent-soft'],
  };
  const CHART_LEADERS = {
    'cat-1': 'accent',
    'seq-lo': 'accent-soft',
    'seq-hi': 'accent',
    'div-mid': 'panel-soft',
    'accent-ink': 'accent',
    'accent-line': 'accent',
  };
  const OPTIONAL_ROLES = ['info'];
  const OPTIONAL_DEFAULTS = { info: { light: '#2563a8', dark: '#74aef0' } };
  const NAME = /^[a-z][a-z0-9-]*$/;
  const COLOUR = /^(#[0-9a-fA-F]{3,8}|(rgb|rgba|hsl|hsla|oklch|color-mix)\(.*\))$/;

  function applyLook(root, options, own, visualName, lookOn = null) {
    const done = [];
    const target = (lookOn && root.querySelector(lookOn)) || root;
    const set = (attr, value) => {
      const before = root.getAttribute(attr);
      root.setAttribute(attr, value);
      done.push(() => (before === null ? root.removeAttribute(attr) : root.setAttribute(attr, before)));
    };
    const { theme, palette } = options;
    if (options.look !== undefined && options.look !== null) done.push(rootLook(target, options.look, own, visualName));
    if (typeof theme === 'string') {
      if (NAME.test(theme)) set('data-stagemap-theme', theme);
      else console.warn(`stagemap.mount: theme "${theme}" is not a theme name; the visual keeps the page's theme.`);
    } else if (isObject(theme)) {
      const name = themeStyle(theme, root.ownerDocument);
      if (name) set('data-stagemap-theme', name);
    } else if (theme !== undefined && theme !== null) {
      console.warn(
        "stagemap.mount: theme must be a theme's name or a theme object; the visual keeps the page's theme.",
      );
    }
    if (typeof palette === 'string' && Object.hasOwn(PALETTES, palette)) {
      done.push(rootLook(target, palette, own, visualName));
    } else if (typeof palette === 'string') {
      if (NAME.test(palette)) {
        if (!themeOnPage(palette, root.ownerDocument, 'data-stagemap-palette'))
          console.warn(
            `stagemap.mount: no palette "${palette}" on the page yet (ready-made: ${oneOf(Object.keys(PALETTES))}; a theme's palette needs its CSS on the page).`,
          );
        set('data-stagemap-palette', palette);
      } else
        console.warn(`stagemap.mount: palette "${palette}" is not a theme name; the visual keeps the page's colours.`);
    } else if (isObject(palette)) {
      const given = {};
      for (const [written, value] of Object.entries(palette)) {
        const role = roleName(written);
        if (!PALETTE_ROLES.includes(role) && !own.includes(role)) {
          const roles = [...PALETTE_ROLES, ...own].join(', ');
          console.warn(
            `stagemap.mount: "${role}" is not a palette role or one of this visual's (${roles}); it is left out.`,
          );
        } else if (!PALETTE_ROLES.includes(role) && !visualName) {
          console.warn(
            `stagemap.mount: "${role}" is a visual's own role, but this root names no visual (data-stagemap-visual); it is left out.`,
          );
        } else if (safeColour(value)) {
          given[role] = value.trim();
        } else if (value !== null) {
          console.warn(`stagemap.mount: palette ${role} "${value}" is not a colour; it is left out.`);
        }
      }
      for (const [role, leader] of Object.entries(LEADERS)) {
        if (!(role in given) && leader(given)) given[role] = leader(given);
      }
      if (own.includes('active-ink')) {
        const pages = pageColours(target);
        for (const mode of ['light', 'dark']) checkChosen(given, given, mode, pages, own, 'mount palette');
      }
      for (const [role, value] of Object.entries(given)) {
        const prop = own.includes(role) ? `--stagemap-${visualName}-${role}` : `--stagemap-${role}`;
        const before = target.style.getPropertyValue(prop);
        target.style.setProperty(prop, value);
        done.push(() => (before ? target.style.setProperty(prop, before) : target.style.removeProperty(prop)));
      }
    } else if (palette !== undefined && palette !== null) {
      console.warn(
        "stagemap.mount: palette must be a theme's name or an object of roles; the visual keeps the page's colours.",
      );
    }
    return () => {
      for (const f of done.reverse()) f();
    };
  }

  const PALETTES = Object.freeze({
    teal: { light: { accent: '#0a7675', sidebar: '#eef6f5' }, dark: { accent: '#4cc3bf', sidebar: '#16292b' } },
    indigo: { light: { accent: '#3e4fc1', sidebar: '#eff1fb' }, dark: { accent: '#8b9cf6', sidebar: '#1b1f33' } },
    violet: { light: { accent: '#8a3aa8', sidebar: '#f8eefb' }, dark: { accent: '#d9a0ee', sidebar: '#2a1b30' } },
    crimson: { light: { accent: '#b8284f', sidebar: '#fbeff2' }, dark: { accent: '#f2809f', sidebar: '#2e1a20' } },
    amber: { light: { accent: '#94560a', sidebar: '#fbf4e8' }, dark: { accent: '#f2b54b', sidebar: '#2b2216' } },
    slate: { light: { accent: '#3f5168', sidebar: '#f0f3f6' }, dark: { accent: '#a3b5cc', sidebar: '#1c232c' } },
  });
  const LOOK_KEYS = [
    'palette',
    'seeds',
    'light',
    'dark',
    'mode',
    'css',
    'fonts',
    'base',
    'font_scale',
    'decor',
    'parts',
  ];
  const SEED_NAMES = ['accent', 'background', 'foreground'];
  const SEED_PATTERN =
    /^(#[0-9a-fA-F]{3}|#[0-9a-fA-F]{6}|rgb\(\s*(?:25[0-5]|2[0-4]\d|1\d\d|\d{1,2})\s*,\s*(?:25[0-5]|2[0-4]\d|1\d\d|\d{1,2})\s*,\s*(?:25[0-5]|2[0-4]\d|1\d\d|\d{1,2})\s*\)|var\(\s*--[A-Za-z0-9_-]+\s*(,\s*(#[0-9a-fA-F]{3}|#[0-9a-fA-F]{6}|rgb\(\s*(?:25[0-5]|2[0-4]\d|1\d\d|\d{1,2})\s*,\s*(?:25[0-5]|2[0-4]\d|1\d\d|\d{1,2})\s*,\s*(?:25[0-5]|2[0-4]\d|1\d\d|\d{1,2})\s*\)))?\))$/;
  const SEED_PER_MODE = ['background', 'foreground'];
  const CHECK_KINDS = ['text', 'mark', 'chart'];
  const CHECK_SOURCES = ['derived', 'persona', 'pinned', 'host'];
  const LOOK_EVENT_KEYS = ['font_scale', 'accent', 'background', 'foreground'];
  const DECOR = Object.freeze({
    divider: ['line', 'rule'],
    texture: ['hatch'],
    callout: ['bar', 'margin', 'fill', 'boxed'],
    bold: ['type', 'colour', 'structure'],
  });
  const lookWarned = new Set();
  const FONT_ROLES = ['body', 'display', 'mono', 'title'];
  const FONT_FALLBACK = {
    body: '"Helvetica Neue", Arial, sans-serif',
    display: '"Helvetica Neue", Arial, sans-serif',
    mono: 'ui-monospace, Menlo, monospace',
    title: '"Helvetica Neue", Arial, sans-serif',
  };
  const roleName = (role) => String(role).trim().replace(/_/g, '-');
  const unsafeCss = (t) => /[;{}<>\\]|\/\*/.test(t);
  const safeShadow = (v) => {
    if (typeof v !== 'string') return false;
    const t = v.trim();
    if (!t || unsafeCss(t)) return false;
    if (t === 'none') return true;
    if (globalThis.CSS?.supports) return CSS.supports('box-shadow', t);
    return /\d/.test(t);
  };
  const fontValue = (v, role) => {
    const family =
      typeof v === 'string' ? v.trim() : isObject(v) && typeof v.family === 'string' ? v.family.trim() : '';
    const fallback = isObject(v) && typeof v.fallback === 'string' ? v.fallback.trim() : FONT_FALLBACK[role];
    const value = /^var\(--[A-Za-z0-9_-]+\)$/.test(family)
      ? `${family.slice(0, -1)}, ${fallback})`
      : `"${family}", ${fallback}`;
    if (
      !family ||
      !fallback ||
      /["'`]/.test(family) ||
      /[`]/.test(fallback) ||
      (fallback.match(/"/g) || []).length % 2 === 1 ||
      (fallback.match(/'/g) || []).length % 2 === 1 ||
      [...(family + fallback)].some((c) => c.charCodeAt(0) < 32 || c.charCodeAt(0) === 127) ||
      unsafeCss(family) ||
      unsafeCss(fallback)
    )
      return null;
    if (globalThis.CSS?.supports && !CSS.supports('font-family', value)) return null;
    if ((value.match(/\(/g) || []).length !== (value.match(/\)/g) || []).length) return null;
    return value;
  };
  const MODES = ['auto', 'light', 'dark', 'host'];
  const LIFT = /^(accent|accent-line|focus|good|warn|bad|cat-\d+|seq-hi|div-(lo|hi))$/;
  const WORDS = /^(ink|muted|on-accent|.*-ink)$/;

  const roleVar = () => new RegExp(`^${VAR_PATTERN}$`);
  function spacingRoleValue(v) {
    const onGrid = (n) => Number.isFinite(n) && n >= 0 && n % 2 === 0;
    if (typeof v === 'number') return onGrid(v) ? `${v}px` : null;
    if (typeof v !== 'string') return null;
    const text = v.trim();
    const px = /^(\d+(?:\.\d+)?)px$/.exec(text);
    if (px) return onGrid(Number(px[1])) ? text : null;
    const host = roleVar().exec(text);
    if (!host) return null;
    if (host[1] === undefined) return text;
    const fallback = /^(\d+(?:\.\d+)?)px$/.exec(host[1]);
    return fallback && onGrid(Number(fallback[1])) ? text : null;
  }
  function textRoleValue(role, v) {
    const spec = TEXT_ROLES[role];
    if (spec.values) {
      if (typeof v !== 'string') return null;
      const word = v.trim();
      if (spec.values.includes(word)) return spec.css[word];
      const host = roleVar().exec(word);
      if (!host) return null;
      if (host[1] === undefined) return word;
      return spec.values.includes(host[1]) ? `var(${/--[A-Za-z0-9_-]+/.exec(word)[0]}, ${spec.css[host[1]]})` : null;
    }
    if (typeof v === 'string' && roleVar().test(v.trim())) return v.trim();
    const m = typeof v === 'number' ? [null, String(v)] : /^(-?\d*\.?\d+)(em)?$/.exec(String(v).trim());
    if (!m || (m[2] && spec.unit !== 'em')) return null;
    const n = Number(m[1]);
    if (!Number.isFinite(n) || n < spec.min || n > spec.max || (spec.step && n % spec.step !== 0)) return null;
    return spec.unit ? `${n}${spec.unit}` : String(n);
  }
  const textSizeCss = (roles) =>
    roles
      .map((r) => `--stagemap-${r}: max(${FONT_SCALE.floor}px, calc(var(--stagemap-${r}-base) * var(--stagemap-font-scale)));`)
      .join(' ');
  function fontScaleValue(v) {
    const numeric = typeof v === 'string' && /^\s*-?\d*\.?\d+\s*$/.test(v);
    const n = typeof v === 'number' ? v : numeric ? Number(v) : Number.NaN;
    if (!Number.isFinite(n)) return null;
    const scale = Math.min(FONT_SCALE.max, Math.max(FONT_SCALE.min, n));
    return scale === n ? { scale } : { scale, from: n };
  }
  function phoneCss(values, selectors) {
    const lines = [];
    for (const role of PHONE_ROLES) {
      const regular = values[role];
      const compact = values[`${role}-compact`];
      if (regular !== undefined) lines.push(`--stagemap-${role}: min(${regular}, var(--stagemap-${role}-compact));`);
      else if (compact !== undefined) lines.push(`--stagemap-${role}: var(--stagemap-${role}-compact);`);
    }
    return lines.length
      ? `@media (max-width: ${PHONE_WIDTH}px) { ${selectors.join(', ')} { ${lines.join(' ')} } }\n`
      : '';
  }
  const colourCache = new Map();
  let colourCanvas = null;
  function parseColour(text) {
    if (typeof text !== 'string') return null;
    const t = text.trim();
    if (!t || t.includes('var(')) return null;
    if (colourCache.has(t)) return colourCache.get(t);
    let out = null;
    const h6 = /^#([0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/i.exec(t);
    const rgbm = h6
      ? null
      : /^rgba?\(\s*([\d.]+)(%?)[\s,]+([\d.]+)(%?)[\s,]+([\d.]+)(%?)\s*(?:[,/]\s*([\d.]+)(%?))?\s*\)$/i.exec(t);
    if (h6) {
      let h = h6[1];
      if (h.length <= 4) h = [...h].map((c) => c + c).join('');
      out = {
        rgb: [0, 2, 4].map((k) => parseInt(h.slice(k, k + 2), 16) / 255),
        alpha: h.length === 8 ? parseInt(h.slice(6), 16) / 255 : 1,
      };
    } else if (rgbm) {
      const m = rgbm;
      const ch = (v, pc) => Math.min(1, Number(v) / (pc ? 100 : 255));
      const a = m[7] === undefined ? 1 : Math.min(1, Number(m[7]) / (m[8] ? 100 : 1));
      out = { rgb: [ch(m[1], m[2]), ch(m[3], m[4]), ch(m[5], m[6])], alpha: a };
    } else if (typeof document !== 'undefined' && safeColour(t)) {
      try {
        colourCanvas ??= document.createElement('canvas').getContext('2d', { willReadFrequently: true });
        if (colourCanvas) {
          colourCanvas.canvas.width = colourCanvas.canvas.height = 1;
          colourCanvas.clearRect(0, 0, 1, 1);
          colourCanvas.fillStyle = '#000';
          colourCanvas.fillStyle = t;
          colourCanvas.fillRect(0, 0, 1, 1);
          const [r, g, b, a] = colourCanvas.getImageData(0, 0, 1, 1).data;
          out = a ? { rgb: [r, g, b].map((v) => v / 255), alpha: a / 255 } : null;
        }
      } catch {
        out = null;
      }
    }
    colourCache.set(t, out);
    return out;
  }
  const toLinear = (c) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
  const toGamma = (c) => (c <= 0.0031308 ? 12.92 * c : 1.055 * c ** (1 / 2.4) - 0.055);
  const luminance = (rgb) => {
    const [r, g, b] = rgb.map(toLinear);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const contrast = (a, b) => {
    const [x, y] = [luminance(a), luminance(b)].sort((p, q) => q - p);
    return (x + 0.05) / (y + 0.05);
  };
  function toOklch(rgb) {
    const [r, g, b] = rgb.map(toLinear);
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
    const A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
    const B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
    return [L, Math.hypot(A, B), Math.atan2(B, A)];
  }
  function fromOklch([L, C, H]) {
    const A = C * Math.cos(H);
    const B = C * Math.sin(H);
    const l = (L + 0.3963377774 * A + 0.2158037573 * B) ** 3;
    const m = (L - 0.1055613458 * A - 0.0638541728 * B) ** 3;
    const s = (L - 0.0894841775 * A - 1.291485548 * B) ** 3;
    return [
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
    ].map(toGamma);
  }
  function inGamut([L, C, H]) {
    for (let c = C; c >= 0; c -= 0.005) {
      const rgb = fromOklch([L, c, H]);
      if (rgb.every((v) => v >= -0.0005 && v <= 1.0005)) return rgb.map((v) => Math.min(1, Math.max(0, v)));
    }
    return fromOklch([L, 0, H]).map((v) => Math.min(1, Math.max(0, v)));
  }
  const hex = (rgb) =>
    `#${rgb
      .map((v) =>
        Math.round(v * 255)
          .toString(16)
          .padStart(2, '0'),
      )
      .join('')}`;
  function fitColour(rgb, page, need = 3) {
    if (contrast(rgb, page) >= need) return rgb;
    const [L, C, H] = toOklch(rgb);
    const up = luminance(page) < 0.2;
    for (let step = 1; step <= 60; step++) {
      const next = inGamut([Math.min(0.98, Math.max(0.02, L + (up ? 1 : -1) * step * 0.01)), C, H]);
      if (contrast(next, page) >= need) return next;
    }
    return rgb;
  }
  const wordsOn = (rgb, darkInk = [0.078, 0.149, 0.165]) =>
    contrast([1, 1, 1], rgb) >= contrast(darkInk, rgb) ? '#ffffff' : hex(darkInk);

  const leftOut = (v) =>
    v === null ||
    v === undefined ||
    (typeof v === 'string' && v.trim() === '') ||
    (Array.isArray(v) && v.length === 0) ||
    (isObject(v) && Object.keys(v).length === 0);
  const safeColour = (v) => {
    if (typeof v !== 'string') return false;
    const t = v.trim();
    if (!t || /[;{}<>\\]|\/\*/.test(t)) return false;
    if (globalThis.CSS?.supports) return CSS.supports('color', t);
    return COLOUR.test(t);
  };
  const knownThemes = new Map();
  function themeOnPage(name, doc = document, attr = 'data-stagemap-theme') {
    const key = `${attr} ${name}`;
    if (knownThemes.has(key)) return knownThemes.get(key);
    let found = attr === 'data-stagemap-theme' && Boolean(doc.querySelector(`style[data-stagemap-theme-css="${name}"]`));
    if (!found) {
      for (const sheet of doc.styleSheets) {
        let rules;
        try {
          rules = sheet.cssRules;
        } catch {
          continue;
        }
        if ([...rules].some((r) => r.cssText.includes(`[${attr}="${name}"]`))) {
          found = true;
          break;
        }
      }
    }
    if (found) knownThemes.set(key, true);
    return found;
  }

  function readLook(look, own, where, { visual = null, doc = document } = {}) {
    const out = {
      theme: null,
      palette: null,
      light: {},
      dark: {},
      css: {},
      base: {},
      mode: null,
      given: { light: {}, dark: {} },
      both: {},
      seeds: null,
    };
    if (leftOut(look)) return out;
    const note = (text) => console.warn(`stagemap ${where}: ${text}`);
    const roleOk = (role) => {
      if (own.includes(role) && !visual) {
        note(`"${role}" is a part's own colour, but this element names no part (data-stagemap-visual); it is left out.`);
        return false;
      }
      if (PALETTE_ROLES.includes(role) || MODE_ROLES.includes(role) || own.includes(role)) return true;
      note(`"${role}" is not a colour role (${lookRoles(own)}); it is left out.`);
      return false;
    };
    const colours = (map, into, label) => {
      if (leftOut(map)) return;
      if (!isObject(map)) {
        note(`${label} must be an object of colour roles; it is left out.`);
        return;
      }
      for (const [given, value] of Object.entries(map)) {
        const role = roleName(given);
        if (leftOut(value) || !roleOk(role)) continue;
        if (/^shadow-\d$/.test(role)) {
          if (safeShadow(value)) into[role] = value.trim();
          else
            note(
              `${label}.${given} ${quoted(value)} is not a shadow ("0 2px 8px rgba(0, 0, 0, 0.12)" or "none"); it is left out.`,
            );
        } else if (safeColour(value)) into[role] = value.trim();
        else note(`${label}.${given} ${quoted(value)} is not a colour; it is left out.`);
      }
    };
    let full;
    let both = false;
    if (typeof look === 'string') {
      const name = look.trim();
      if (Object.hasOwn(PALETTES, name)) full = { palette: name };
      else if (NAME.test(name)) {
        if (!themeOnPage(name, doc))
          note(
            `no theme "${name}" on the page yet (ready-made palettes: ${oneOf(Object.keys(PALETTES))}; a theme needs its CSS on the page).`,
          );
        out.theme = name;
        return out;
      } else {
        note(`${quoted(name)} is not a palette's or a theme's name; it is left out.`);
        return out;
      }
    } else if (isObject(look) && !Object.keys(look).some((k) => LOOK_KEYS.includes(k))) {
      full = { light: look };
      both = true;
    } else if (isObject(look)) {
      full = look;
    } else {
      note(
        'a look is a palette or theme name, an object of colour roles, or { palette, seeds, light, dark, mode, css, fonts, base, font_scale }; it is left out.',
      );
      return out;
    }
    for (const k of Object.keys(full)) {
      if (k === 'parts' && !leftOut(full.parts) && where !== 'look' && where !== 'root look')
        note('"parts" belongs to the page look (stagemap.look); a part\'s own look leaves it out.');
      else if (k === 'decor' && !leftOut(full.decor) && where !== 'look' && where !== 'root look')
        note('"decor" is for the page\'s look; a part\'s own look leaves it out.');
      else if (!LOOK_KEYS.includes(k)) note(`"${k}" is not part of a look (${oneOf(LOOK_KEYS)}); it is left out.`);
    }
    if (!leftOut(full.palette)) {
      if (typeof full.palette === 'string' && Object.hasOwn(PALETTES, full.palette.trim())) {
        out.palette = full.palette.trim();
        const p = PALETTES[out.palette];
        Object.assign(out.light, p.light);
        Object.assign(out.dark, p.dark);
      } else note(`no palette ${quoted(full.palette)} (${oneOf(Object.keys(PALETTES))}); it is left out.`);
    }
    if (!leftOut(full.seeds)) out.seeds = checkSeeds(full.seeds, note);
    if (both) colours(full.light, out.both, 'look');
    else {
      colours(full.light, out.given.light, 'light');
      colours(full.dark, out.given.dark, 'dark');
    }
    if (!leftOut(full.mode)) {
      if (MODES.includes(full.mode)) out.mode = full.mode;
      else note(`mode must be one of ${oneOf(MODES)}, not ${quoted(full.mode)}; it is left out.`);
    }
    if (!leftOut(full.css)) {
      if (!isObject(full.css)) note('css must be an object: role -> a CSS variable name ("--brand-blue").');
      else
        for (const [given, v] of Object.entries(full.css)) {
          const role = roleName(given);
          if (leftOut(v) || !roleOk(role)) continue;
          if (typeof v === 'string' && /^--[A-Za-z0-9_-]+$/.test(v.trim())) out.css[role] = v.trim();
          else
            note(
              `css.${role} must be a CSS variable's name, such as "--brand-blue", not ${quoted(v)}; it is left out.`,
            );
        }
    }
    if (!leftOut(full.fonts)) {
      if (!isObject(full.fonts))
        note(`fonts must be an object: ${oneOf(FONT_ROLES)} -> a family's name or { family, fallback }.`);
      else
        for (const [role, v] of Object.entries(full.fonts)) {
          if (leftOut(v)) continue;
          if (!FONT_ROLES.includes(role))
            note(`fonts.${role} is not a font role (${oneOf(FONT_ROLES)}); it is left out.`);
          else if (fontValue(v, role)) out.base[`font-${role}`] = fontValue(v, role);
          else
            note(
              `fonts.${role} must be a family's name or { family, fallback }, without quotes, not ${quoted(v)}; it is left out.`,
            );
        }
    }
    if (!leftOut(full.base)) {
      const roles = [...BASE_ROLES, ...TYPE_ROLES, ...SPACING_ROLES, ...Object.keys(TEXT_ROLES)];
      if (!isObject(full.base)) note(`base must be an object of sizes: ${oneOf(roles)}.`);
      else
        for (const [given, v] of Object.entries(full.base)) {
          const role = roleName(given);
          if (leftOut(v)) continue;
          if (!roles.includes(role)) note(`base.${given} is not a size role (${oneOf(roles)}); it is left out.`);
          else if (TEXT_ROLES[role]) {
            const text = textRoleValue(role, v);
            if (text !== null) out.base[role] = text;
            else
              note(
                TEXT_ROLES[role].values
                  ? `base.${given} must be ${oneOf(TEXT_ROLES[role].values)}, or a host variable "var(--x)" (a fallback is one of those words), not ${quoted(v)}; it is left out.`
                  : `base.${given} must be a number from ${TEXT_ROLES[role].min} to ${TEXT_ROLES[role].max}${TEXT_ROLES[role].unit ? ` (in ${TEXT_ROLES[role].unit})` : ''}, or a host variable "var(--x)", not ${quoted(v)}; it is left out.`,
              );
          } else if (SPACING_ROLES.includes(role)) {
            const px = spacingRoleValue(v);
            if (px !== null) out.base[role] = px;
            else
              note(
                `base.${given} must be a whole number of 2 pixels (16), a px length ("16px") or a host variable ("var(--x)" or "var(--x, 16px)"), not ${quoted(v)}; it is left out.`,
              );
          } else if (cssLength(v) !== null) out.base[role] = cssLength(v);
          else
            note(
              `base.${given} must be a number of pixels (12) or a length ("30vh", "50%", "0.75rem", "0", "var(--x)", no calc() and no spaces), not ${quoted(v)}; it is left out.`,
            );
        }
    }
    if (!leftOut(full.font_scale)) {
      const got = fontScaleValue(full.font_scale);
      if (!got)
        note(
          `font_scale must be a number from ${FONT_SCALE.min} to ${FONT_SCALE.max}, not ${quoted(full.font_scale)}; it is left out.`,
        );
      else {
        if (got.from !== undefined)
          note(`font_scale ${got.from} is outside ${FONT_SCALE.min} to ${FONT_SCALE.max}; ${got.scale} is used.`);
        out.base['font-scale'] = String(got.scale);
      }
    }
    return out;
  }
  const lookRoles = (own) => oneOf([...PALETTE_ROLES, ...MODE_ROLES.filter((r) => !PALETTE_ROLES.includes(r)), ...own]);

  const pageCache = new Map();
  function pageColours(at) {
    const doc = at.ownerDocument;
    const theme = at.closest?.('[data-stagemap-theme]')?.getAttribute('data-stagemap-theme') ?? '';
    const rootLook = at.closest?.('[data-stagemap-root-look]')?.getAttribute('data-stagemap-root-look') ?? '';
    const key = `${theme}|${rootLook}`;
    if (pageCache.has(key)) return pageCache.get(key);
    const read = (mode) => {
      const probe = doc.createElement('span');
      probe.dataset.stagemapProbe = '';
      probe.setAttribute('data-stagemap-mode', mode);
      probe.hidden = true;
      at.append(probe);
      const css = getComputedStyle(probe);
      const values = {};
      for (const r of MODE_ROLES) values[r] = css.getPropertyValue(`--stagemap-${r}`).trim();
      probe.remove();
      return {
        page: parseColour(values.page)?.rgb ?? (mode === 'dark' ? [0.055, 0.09, 0.098] : [0.96, 0.97, 0.97]),
        ink: parseColour(values.ink)?.rgb ?? parseColour(mode === 'dark' ? '#e3eeee' : '#14262a').rgb,
        values,
      };
    };
    const found = { light: read('light'), dark: read('dark') };
    pageCache.set(key, found);
    return found;
  }

  const mix = (a, b, share) => a.map((v, i) => v * share + b[i] * (1 - share));
  function fitBoth(rgb, page, need = 4.5) {
    const ok = (c) =>
      contrast(c, page) >= need && Math.max(contrast([1, 1, 1], c), contrast([0.078, 0.149, 0.165], c)) >= need;
    if (ok(rgb)) return rgb;
    const [L, C, H] = toOklch(rgb);
    const up = luminance(page) < 0.2;
    for (let step = 1; step <= 80; step++) {
      const next = inGamut([Math.min(0.98, Math.max(0.02, L + (up ? 1 : -1) * step * 0.01)), C, H]);
      if (ok(next)) return next;
    }
    return fitColour(rgb, page, need);
  }

  function finishLook(read, at, own, where, host = null, report = null) {
    const pages = pageColours(at);
    const seeded = read.seeds ? lookDerive(read, at, where) : null;
    if (report) {
      report.seeds = seeded ? seeded.shown : null;
      report.seedState = seeded?.seedState ?? null;
    }
    const checkPages = host
      ? { ...pages, [host.mode]: { ...pages[host.mode], page: host.rgb, host: true } }
      : pages;
    const final = {};
    const showing = host
      ? [host.mode]
      : read.mode === 'light' || read.mode === 'dark'
        ? [read.mode]
        : ['light', 'dark'];
    for (const mode of ['light', 'dark']) {
      const v = { ...read.base, ...read[mode], ...(seeded?.roles[mode] ?? {}) };
      const other = mode === 'light' ? 'dark' : 'light';
      for (const [role, value] of Object.entries(read.both)) {
        const c = LIFT.test(role) && mode === 'dark' ? parseColour(value) : null;
        v[role] = c && c.alpha === 1 ? hex(fitColour(c.rgb, pages[mode].page)) : value;
      }
      Object.assign(v, read.given[mode]);
      if (
        !read.given[mode].accent &&
        !read.both.accent &&
        !seeded?.shown[mode].accent &&
        !('accent' in (seeded?.roles[mode] ?? {})) &&
        read.given[other].accent
      ) {
        const c = parseColour(read.given[other].accent);
        const pageRgb = parseColour(v.page)?.rgb ?? pages[mode].page;
        if (c) v.accent = hex(fitBoth(c.rgb, pageRgb));
      }
      for (const [role, name] of Object.entries(read.css)) {
        const before = v[role] ?? pages[mode].values[role];
        v[role] = before ? `var(${name}, ${before})` : `var(${name})`;
      }
      const sidebar = v.sidebar ?? pages[mode].values.sidebar;
      if (!('accent-soft' in v) && v.accent && sidebar && !read.css.accent) {
        const a = parseColour(v.accent);
        const t = parseColour(sidebar);
        if (a && t) v['accent-soft'] = hex(mix(a.rgb, t.rgb, colourRules().pairs.mixes.soft_fill.share[mode]));
      }
      for (const [role, leader] of Object.entries(LEADERS)) if (!(role in v) && leader(v)) v[role] = leader(v);
      if (v.accent && !('on-accent' in v)) {
        const c = parseColour(read.css.accent ? resolveVar(at, read.css.accent) : v.accent);
        const lightInk = parseColour(final.light?.ink ?? v.ink)?.rgb ?? pages.light.ink;
        if (c) v['on-accent'] = wordsOn(c.rgb, lightInk ?? undefined);
      }
      if (showing.includes(mode)) {
        const ownPage = host ? null : parseColour(v.page ?? '');
        const here =
          ownPage && ownPage.alpha === 1
            ? { ...checkPages, [mode]: { ...checkPages[mode], page: ownPage.rgb } }
            : checkPages;
        checkLook(v, read, mode, here, own, where);
        checkChosen(v, { ...read.both, ...read.given[mode] }, mode, here, own, where);
      }
      final[mode] = v;
    }
    return final;
  }
  const resolveVar = (at, name) => getComputedStyle(at).getPropertyValue(name).trim() || null;
  function checkLook(v, read, mode, pages, own, where) {
    const chosen = { ...read.both, ...read.given[mode], ...(v['on-accent'] ? { 'on-accent': v['on-accent'] } : {}) };
    for (const role of Object.keys(chosen)) {
      if (!(LIFT.test(role) || WORDS.test(role))) continue;
      const need = WORDS.test(role) ? 4.5 : 3;
      const fill =
        role === 'on-accent' ? 'accent' : role.endsWith('-ink') && role !== 'accent-ink' ? role.slice(0, -4) : null;
      const under = fill && v[fill] ? v[fill] : own.length && v.surface && WORDS.test(role) ? v.surface : null;
      const fg = parseColour(v[role]);
      const bgParsed = under ? parseColour(under) : { rgb: pages[mode].page, alpha: 1 };
      const key = `${where} ${mode} ${role} ${v[role]} ${pages[mode].host ? hex(pages[mode].page) : ''}`;
      if (!fg || !bgParsed) {
        if (!lookWarned.has(`${key} ?`)) {
          lookWarned.add(`${key} ?`);
          console.info(`stagemap ${where}: ${role} ${v[role]} in ${mode} mode can't be checked for contrast here.`);
        }
        continue;
      }
      const bg = bgParsed.alpha < 1 ? mix(bgParsed.rgb, pages[mode].page, bgParsed.alpha) : bgParsed.rgb;
      const shown = fg.alpha < 1 ? mix(fg.rgb, bg, fg.alpha) : fg.rgb;
      const has = contrast(shown, bg);
      if (has < need && !lookWarned.has(key)) {
        lookWarned.add(key);
        console.warn(
          `stagemap ${where}: ${role} ${v[role]} has ${has.toFixed(1)}:1 contrast in ${mode} mode against ${under ? (fill ?? 'surface') : pages[mode].host ? `the host's background ${hex(pages[mode].page)}` : `the page ${hex(pages[mode].page)}`} (at least ${need}:1 is readable); it is kept.`,
        );
      }
    }
  }

  const CHOSEN_ROLES = ['active', 'active-ink', 'mark', 'surface', 'ink'];
  function checkChosen(v, given, mode, pages, own, where) {
    if (!['active', 'active-ink', 'mark'].every((r) => own.includes(r))) return;
    if (!CHOSEN_ROLES.some((r) => r in given)) return;
    const page = pages[mode];
    const pick = (...options) => options.map((o) => parseColour(o)).find(Boolean) ?? null;
    const words = pick(v['active-ink'], v.ink, page.values.ink);
    const fill = pick(v.active, v['accent-soft'], page.values['accent-soft']);
    const bar = pick(v.mark, v['accent-ink'], page.values['accent-ink'], v.accent, page.values.accent);
    const surface = pick(v.surface, v.sidebar, page.values.sidebar);
    const surfaceEnd = pick(v['surface-end']) ?? surface;
    if (!words || !fill || !bar || !surface) return;
    const onPage = (c) => (c.alpha < 1 ? mix(c.rgb, page.page, c.alpha) : c.rgb);
    const ground = onPage(surface);
    const endGround = onPage(surfaceEnd);
    const fillRgb = fill.alpha < 1 ? mix(fill.rgb, ground, fill.alpha) : fill.rgb;
    const wordsRgb = words.alpha < 1 ? mix(words.rgb, fillRgb, words.alpha) : words.rgb;
    const barRgb = bar.alpha < 1 ? mix(bar.rgb, fillRgb, bar.alpha) : bar.rgb;
    const checks = [
      ['words', wordsRgb, fillRgb, 4.5, 'its fill'],
      ['bar', barRgb, fillRgb, 3, 'its fill'],
      ['bar', barRgb, ground, 3, 'the surface'],
    ];
    if (endGround.some((c, i) => c !== ground[i])) checks.push(['bar', barRgb, endGround, 3, "the surface's end"]);
    for (const [what, fg, bg, need, on] of checks) {
      const has = contrast(fg, bg);
      if (has >= need) continue;
      const key = `${where} ${mode} chosen ${what} ${hex(fg)} on ${hex(bg)}`;
      if (lookWarned.has(key)) continue;
      lookWarned.add(key);
      console.warn(
        `stagemap ${where}: the chosen item's ${what} ${hex(fg)} has ${has.toFixed(1)}:1 contrast in ${mode} mode against ${on} ${hex(bg)} (at least ${need}:1 is readable); it is kept.`,
      );
    }
  }

  function lookCss(scope, final, partOf) {
    const prop = (role) => {
      const part = partOf(role);
      return part ? `--stagemap-${part}-${role}` : `--stagemap-${role}`;
    };
    const decl = (v) => {
      const sized = TYPE_ROLES.filter((r) => ('font-scale' in v ? true : r in v));
      const lines = Object.entries(v).map(([r, c]) =>
        TYPE_ROLES.includes(r) ? `--stagemap-${r}-base: ${c};` : `${prop(r)}: ${c};`,
      );
      return [...lines, textSizeCss(sized)].filter(Boolean).join(' ');
    };
    const m = (mode) => `[data-stagemap-mode="${mode}"]`;
    const around = (mode) => {
      const others = ['light', 'dark', 'auto'].filter((o) => o !== mode).map((o) => `${m(mode)} ${m(o)} *`);
      return `${m(mode)} ${scope}:where(:not(${others.join(', ')})), ${scope} ${m(mode)}`;
    };
    const L = decl(final.light);
    const D = decl(final.dark);
    if (!L && !D) return '';
    const phone = phoneCss(final.light, [
      scope,
      around('dark'),
      around('auto'),
      around('light'),
      `${scope}${m('light')}`,
      `${scope}${m('dark')}`,
      `${scope}${m('auto')}`,
    ]);
    return (
      `${scope} { ${L} }\n` +
      `@media screen { ${around('dark')} { ${D} } }\n` +
      `@media screen and (prefers-color-scheme: dark) { ${around('auto')} { ${D} } }\n` +
      `${around('light')} { ${L} }\n` +
      `${scope}${m('light')} { ${L} }\n` +
      `@media screen { ${scope}${m('dark')} { ${D} } }\n` +
      `@media screen and (prefers-color-scheme: dark) { ${scope}${m('auto')} { ${D} } }\n` +
      phone
    );
  }
  const hasColours = (read) =>
    [read.light, read.dark, read.both, read.given.light, read.given.dark, read.css, read.base, read.seeds ?? {}].some(
      (o) => Object.keys(o).length,
    );
  const warnCssNames = (read, at, where) => {
    for (const [role, name] of Object.entries(read.css)) {
      if (!resolveVar(at, name))
        console.warn(
          `stagemap ${where}: css.${role} names ${name}, which this page doesn't set (yet); the colour it replaces stays until it does.`,
        );
    }
  };

  const HOST_ATTRS = ['class', 'style', 'data-bs-theme'];
  const upFrom = (el) => el.parentElement ?? el.parentNode?.host ?? null;
  function hostBackground(root) {
    const view = root.ownerDocument?.defaultView;
    const layers = [];
    let under = [1, 1, 1];
    for (let el = upFrom(root); el && view; el = upFrom(el)) {
      const c = parseColour(view.getComputedStyle(el).backgroundColor);
      if (!c || c.alpha <= 0) continue;
      if (c.alpha >= 1) {
        under = c.rgb;
        break;
      }
      layers.push(c);
    }
    for (const c of layers.reverse()) under = mix(c.rgb, under, c.alpha);
    return under;
  }
  const adoptedWatchers = new WeakMap();
  const ADOPTED_MUTATORS = new Set(['push', 'pop', 'shift', 'unshift', 'splice', 'reverse', 'sort']);
  function watchAdopted(target, onChange) {
    if (!target || !('adoptedStyleSheets' in target)) return () => {};
    let entry = adoptedWatchers.get(target);
    if (!entry) {
      let desc = null;
      for (let p = Object.getPrototypeOf(target); p && !desc; p = Object.getPrototypeOf(p))
        desc = Object.getOwnPropertyDescriptor(p, 'adoptedStyleSheets');
      if (!desc?.get || !desc?.set) return () => {};
      const cbs = new Set();
      const notify = () => {
        for (const fn of [...cbs]) fn();
      };
      let cachedTarget = null;
      let cachedProxy = null;
      try {
        Object.defineProperty(target, 'adoptedStyleSheets', {
          configurable: true,
          enumerable: desc.enumerable,
          get() {
            const arr = desc.get.call(this);
            if (arr !== cachedTarget) {
              cachedTarget = arr;
              cachedProxy = new Proxy(arr, {
                get(t, prop) {
                  const v = Reflect.get(t, prop, t);
                  if (typeof v === 'function') {
                    if (ADOPTED_MUTATORS.has(prop)) {
                      return (...args) => {
                        const r = Reflect.apply(v, t, args);
                        notify();
                        return r;
                      };
                    }
                    return v.bind(t);
                  }
                  return v;
                },
                set(t, prop, value) {
                  const r = Reflect.set(t, prop, value);
                  notify();
                  return r;
                },
              });
            }
            return cachedProxy;
          },
          set(val) {
            desc.set.call(this, val);
            notify();
          },
        });
      } catch {
        return () => {};
      }
      entry = { cbs };
      adoptedWatchers.set(target, entry);
    }
    entry.cbs.add(onChange);
    return () => {
      entry.cbs.delete(onChange);
      if (entry.cbs.size === 0 && adoptedWatchers.get(target) === entry) {
        adoptedWatchers.delete(target);
        try {
          delete target.adoptedStyleSheets;
        } catch {
        }
      }
    };
  }

  function watchHost(at, onSignal, { includeSelf = false } = {}) {
    const doc = at.ownerDocument;
    const view = doc?.defaultView;
    if (!view) return { stop() {}, flush() {} };
    let stopped = false;
    let queued = false;
    const offs = [];
    const run = () => {
      queued = false;
      if (stopped) return;
      onSignal();
    };
    const again = () => {
      if (stopped || queued) return;
      queued = true;
      if (typeof view.requestAnimationFrame === 'function') view.requestAnimationFrame(run);
      else queueMicrotask(run);
    };
    const listen = (target, type, fn, options) => {
      target.addEventListener(type, fn, options);
      offs.push(() => target.removeEventListener(type, fn, options));
    };
    let chain = null;
    const chainEnded = [];
    const ended = (e) => {
      if (
        e.target === e.currentTarget &&
        (e.propertyName === 'background-color' || (includeSelf && e.propertyName === 'color'))
      )
        again();
    };
    const unarm = () => {
      chain?.disconnect();
      for (const el of chainEnded.splice(0)) el.removeEventListener('transitionend', ended);
    };
    const arm = () => {
      unarm();
      chain = new view.MutationObserver(again);
      const targets = new Set();
      if (includeSelf && (at === doc.documentElement || at === doc.body)) {
        if (doc.body) targets.add(doc.body);
        if (doc.documentElement) targets.add(doc.documentElement);
      } else {
        for (let el = includeSelf ? at : upFrom(at); el; el = upFrom(el)) targets.add(el);
      }
      for (const el of targets) {
        chain.observe(el, { attributes: true, attributeFilter: HOST_ATTRS });
        el.addEventListener('transitionend', ended);
        chainEnded.push(el);
      }
    };
    offs.push(unarm);
    arm();
    if (!at.isConnected) {
      const joined = new view.MutationObserver(() => {
        if (!at.isConnected) return;
        joined.disconnect();
        arm();
        again();
      });
      joined.observe(doc, { childList: true, subtree: true });
      offs.push(() => joined.disconnect());
    }
    const ours = (n) => [...n.attributes].some((a) => a.name.startsWith('data-stagemap-'));
    const checkSheetNode = (n) => {
      if (n.nodeType !== 1 || ours(n)) return;
      const link = n.localName === 'link' && /\bstylesheet\b/i.test(n.rel ?? '');
      if (link && n.isConnected) {
        listen(n, 'load', again, { once: true });
        listen(n, 'error', again, { once: true });
      }
      if (link || n.localName === 'style') {
        again();
        return;
      }
      if (n.childElementCount && n.querySelectorAll) {
        for (const sub of n.querySelectorAll('style, link[rel~="stylesheet" i]')) checkSheetNode(sub);
      }
    };
    const sheets = new view.MutationObserver((records) => {
      for (const r of records) for (const n of [...r.addedNodes, ...r.removedNodes]) checkSheetNode(n);
    });
    let observedBody = false;
    const observeSheets = () => {
      if (doc.head) sheets.observe(doc.head, { childList: true });
      if (doc.body && !observedBody) {
        sheets.observe(doc.body, { childList: true, subtree: true });
        observedBody = true;
      }
    };
    observeSheets();
    offs.push(() => sheets.disconnect());
    offs.push(watchAdopted(doc, again));
    const rootNode = at.getRootNode?.();
    if (rootNode && rootNode !== doc) offs.push(watchAdopted(rootNode, again));
    if (typeof view.matchMedia === 'function') {
      const mq = view.matchMedia('(prefers-color-scheme: dark)');
      const onMedia = () => again();
      if (typeof mq.addEventListener === 'function') {
        mq.addEventListener('change', onMedia);
        offs.push(() => mq.removeEventListener('change', onMedia));
      } else if (typeof mq.addListener === 'function') {
        mq.addListener(onMedia);
        offs.push(() => mq.removeListener(onMedia));
      }
    }
    if (doc.readyState !== 'complete')
      listen(
        view,
        'load',
        () => {
          arm();
          observeSheets();
          again();
        },
        { once: true },
      );
    return {
      stop() {
        stopped = true;
        for (const off of offs.splice(0)) off();
      },
      flush() {
        chain?.takeRecords();
        sheets?.takeRecords();
      },
    };
  }

  function hostLook(root) {
    let themeInks = null;
    const out = {
      now: null,
      checks: [],
      pick(read) {
        const rgb = hostBackground(root);
        if (!themeInks) {
          const pages = pageColours(root);
          themeInks = { light: pages.light.ink, dark: pages.dark.ink };
        }
        const ink = (mode) => {
          const css = read.css.ink ? parseColour(resolveVar(root, read.css.ink) ?? '') : null;
          const given = parseColour(read.given[mode].ink ?? read.both.ink ?? '');
          return css?.rgb ?? given?.rgb ?? themeInks[mode];
        };
        const better = (light, dark) => contrast(dark, rgb) - contrast(light, rgb);
        const by = better(ink('light'), ink('dark'));
        const mode = (Math.abs(by) > 1e-6 ? by : better(themeInks.light, themeInks.dark)) > 0 ? 'dark' : 'light';
        out.now = { mode, rgb, key: `${mode} ${hex(rgb)}` };
        return out.now;
      },
    };
    return out;
  }

  let pageLook = null;
  let pageLookDoc = null;
  const pageLookStops = new WeakMap();
  function restoreLookTheme(html) {
    if (html.dataset.stagemapLookTheme === undefined) return;
    const was = html.dataset.stagemapLookTheme;
    if (was) html.setAttribute('data-stagemap-theme', was);
    else html.removeAttribute('data-stagemap-theme');
    delete html.dataset.stagemapLookTheme;
  }
  const ROOT_ATTR = 'data-stagemap-root-look';
  const OUTSIDE_ROOTS = `:where(:not([${ROOT_ATTR}], [${ROOT_ATTR}] *))`;
  function look(given, { doc = document, root = null } = {}) {
    if (root !== null && root !== undefined) {
      if (root?.nodeType !== 1) {
        console.warn("stagemap.look: root must be an element (the page's root); the look is left out.");
        return false;
      }
      return lookOnRoot(given, root);
    }
    if (given === undefined) return pageLook === null ? null : JSON.parse(JSON.stringify(pageLook));
    if (!(given === null || typeof given === 'string' || isObject(given))) {
      console.warn(
        'stagemap.look: give a palette or theme name, an object of colour roles, or { palette, seeds, light, dark, mode, css, fonts, base, font_scale, parts }; the page keeps its look.',
      );
      return false;
    }
    const html = doc.documentElement;
    modeStart(html);
    seedLookSeen(html, readBuiltLook(doc)?.shown);
    pageLookStops.get(doc)?.();
    pageLookStops.delete(doc);
    restoreLookTheme(html);
    let css = '';
    let theme = null;
    let mode = null;
    let keepBuilt = false;
    let page = null;
    const pagePartReads = [];
    const report = {};
    const buildPageCss = (at, rep, keepBuiltNow) => {
      let outCss = '';
      if (keepBuiltNow) {
        const rest = restOfBuiltLook(page);
        if (hasColours(rest)) {
          warnCssNames(rest, html, 'look');
          outCss += lookCss(':root', finishLook(rest, at, [], 'look'), () => null);
        }
      } else if (hasColours(page)) {
        warnCssNames(page, html, 'look');
        outCss += lookCss(':root', finishLook(page, at, [], 'look', null, rep), () => null);
      }
      for (const p of pagePartReads) {
        outCss += lookCss(p.scope, finishLook(p.read, at, p.own, `look parts.${p.name}`), (r) =>
          p.own.includes(r) ? p.name : null,
        );
      }
      return outCss;
    };
    if (given !== null && !leftOut(given)) {
      let pageOnly = given;
      if (isObject(given) && ('parts' in given || 'decor' in given)) {
        pageOnly = { ...given };
        delete pageOnly.parts;
        delete pageOnly.decor;
      }
      page = readLook(pageOnly, [], 'look', { doc });
      if (page.mode === 'host') {
        if (!lookWarned.has('look: host without a root')) {
          lookWarned.add('look: host without a root');
          console.info(
            'stagemap.look: mode "host" needs a root (stagemap.look(look, { root })); on the whole page it acts as "auto".',
          );
        }
        page.mode = 'auto';
      }
      theme = page.theme;
      mode = page.mode;
      pageCache.clear();
      const built = page.seeds ? matchBuiltLook(doc, html, page) : null;
      if (built) {
        keepBuilt = true;
        report.seeds = built.shown;
        report.seedState = built.seedState ?? null;
      }
      const parts = isObject(given) ? given.parts : null;
      if (!leftOut(parts)) {
        if (!isObject(parts)) console.warn('stagemap.look: parts must be an object: part name -> look.');
        else
          for (const [written, partLook] of Object.entries(parts)) {
            const name = roleName(written);
            if (!NAME.test(name)) {
              console.warn(`stagemap.look: parts.${quoted(name)} is not a part's name; it is left out.`);
              continue;
            }
            const def = registry.get(name);
            if (!def) continue;
            const own = Array.isArray(def.roles) ? def.roles : [];
            const read = readLook(partLook, own, `look parts.${name}`, { visual: name, doc });
            if (!hasColours(read)) continue;
            const on = typeof def.lookOn === 'string' ? ` ${def.lookOn}` : '';
            const scope = `[data-stagemap-visual="${name}"][data-stagemap-visual]${on}${OUTSIDE_ROOTS}`;
            pagePartReads.push({ name, own, read, scope });
          }
      }
      css = buildPageCss(doc.body ?? html, report, keepBuilt);
    }
    doc.querySelector('style[data-stagemap-look-page]')?.remove();
    if (!keepBuilt) doc.querySelector('style[data-stagemap-look-built]')?.remove();
    restoreLookTheme(html);
    if (html.dataset.stagemapLookMode !== undefined) {
      if (html.getAttribute('data-stagemap-mode') === html.dataset.stagemapLookMode) {
        const was = html.dataset.stagemapLookModeWas;
        if (was) html.setAttribute('data-stagemap-mode', was);
        else html.removeAttribute('data-stagemap-mode');
      }
      delete html.dataset.stagemapLookMode;
      delete html.dataset.stagemapLookModeWas;
    }
    pageCache.clear();
    if (given === null || leftOut(given)) {
      pageLook = null;
      modeEnd(html);
      settleLook(html, null, 'host');
      return true;
    }
    pageLook = JSON.parse(JSON.stringify(given));
    pageLookDoc = doc;
    if (theme) {
      html.dataset.stagemapLookTheme = html.getAttribute('data-stagemap-theme') ?? '';
      html.setAttribute('data-stagemap-theme', theme);
    }
    const current = html.getAttribute('data-stagemap-mode');
    if (mode && mode !== 'auto' && (current === null || current === 'auto')) {
      html.dataset.stagemapLookModeWas = current ?? '';
      html.setAttribute('data-stagemap-mode', mode);
      html.dataset.stagemapLookMode = mode;
    } else if (mode && mode !== 'auto') {
      console.info(`stagemap.look: the page is already ${current} (the reader's choice), so mode "${mode}" waits.`);
    }
    if (css) {
      const style = doc.createElement('style');
      style.dataset.stagemapLookPage = '';
      style.textContent = css;
      doc.head.append(style);
    }
    const watchVars = hasVarSeeds(page) || pagePartReads.some((p) => hasVarSeeds(p.read));
    if (watchVars) {
      const initState = pagePartReads.some((p) => hasVarSeeds(p.read)) ? null : report.seedState;
      const tracker = makeSeedTracker(doc.body ?? html, page, pagePartReads, initState);
      const watcher = watchHost(
        doc.body ?? html,
        () => {
          const at = doc.body ?? html;
          if (!tracker.changed(at)) return;
          pageCache.clear();
          doc.querySelector('style[data-stagemap-look-built]')?.remove();
          const nextReport = {};
          const nextCss = buildPageCss(at, nextReport, false);
          let style = doc.querySelector('style[data-stagemap-look-page]');
          if (nextCss) {
            if (!style) {
              style = doc.createElement('style');
              style.dataset.stagemapLookPage = '';
              doc.head.append(style);
            }
            style.textContent = nextCss;
          } else {
            style?.remove();
          }
          pageCache.clear();
          settleLook(html, nextReport.seeds ?? null, 'host', page?.base['font-scale'] ?? null);
          watcher.flush();
        },
        { includeSelf: true },
      );
      pageLookStops.set(doc, watcher.stop);
    }
    modeEnd(html);
    settleLook(html, report.seeds ?? null, 'host', page?.base['font-scale'] ?? null);
    return true;
  }
  const names = (given, name) =>
    isObject(given) && isObject(given.parts) && Object.keys(given.parts).some((k) => roleName(k) === name);
  const lookForDefined = (name) => {
    if (pageLook && names(pageLook, name)) look(pageLook, { doc: pageLookDoc ?? document });
    for (const ref of [...rootRefs]) {
      const root = ref.deref();
      const held = root && rootLooks.get(root);
      if (!held) rootRefs.delete(ref);
      else if (names(held.given, name)) lookOnRoot(held.given, root, held.token);
    }
  };

  const rootLooks = new WeakMap();
  const rootRefs = new Set();
  const weakRef = (el) => (typeof WeakRef === 'function' ? new WeakRef(el) : { deref: () => el });
  let rootSerial = 0;
  function lookOnRoot(given, root, token = Symbol('root look')) {
    const held = rootLooks.get(root);
    if (given === undefined) return held ? JSON.parse(JSON.stringify(held.given)) : null;
    if (!(given === null || typeof given === 'string' || isObject(given))) {
      console.warn(
        'stagemap.look: give a palette or theme name, an object of colour roles, or { palette, seeds, light, dark, mode, css, fonts, base, font_scale, parts }; the root keeps its look.',
      );
      return false;
    }
    modeStart(root);
    held?.undo(true);
    if (given === null || leftOut(given)) {
      modeEnd(root);
      settleLook(root, null, 'host');
      return true;
    }
    const doc = root.ownerDocument;
    const id = `r${++rootSerial}`;
    const undo = [];
    const before = (attr) => {
      const was = root.getAttribute(attr);
      undo.push(() => (was === null ? root.removeAttribute(attr) : root.setAttribute(attr, was)));
    };
    before(ROOT_ATTR);
    root.setAttribute(ROOT_ATTR, id);
    if (isObject(given) && 'decor' in given) {
      const decor = given.decor;
      before('data-stagemap-decor');
      if (decor === null || (isObject(decor) && Object.keys(decor).length === 0)) {
        root.removeAttribute('data-stagemap-decor');
      } else if (!isObject(decor)) {
        const id = 'root-look: decor-not-object';
        if (!lookWarned.has(id)) {
          lookWarned.add(id);
          console.warn(
            'stagemap root look: decor must be an object ({ callout: "margin", divider: "rule" }); it is left out.',
          );
        }
        root.removeAttribute('data-stagemap-decor');
      } else {
        const valid = {};
        for (const [k, v] of Object.entries(decor)) {
          if (!Object.hasOwn(DECOR, k)) {
            const id = `root-look: decor-key-${k}`;
            if (!lookWarned.has(id)) {
              lookWarned.add(id);
              console.warn(
                `stagemap root look: "${k}" is not a decor key (${oneOf(Object.keys(DECOR))}); it is left out.`,
              );
            }
          } else if (v === null) {
          } else if (!DECOR[k].includes(v)) {
            const id = `root-look: decor-value-${k}-${v}`;
            if (!lookWarned.has(id)) {
              lookWarned.add(id);
              console.warn(
                `stagemap root look: decor.${k} must be one of ${oneOf(DECOR[k])}, not ${quoted(v)}; it is left out.`,
              );
            }
          } else {
            valid[k] = v;
          }
        }
        const words = Object.keys(valid)
          .sort()
          .map((k) => `${k}-${valid[k]}`);
        if (words.length) {
          root.setAttribute('data-stagemap-decor', words.join(' '));
        } else {
          root.removeAttribute('data-stagemap-decor');
        }
      }
    }
    let rootOnly = given;
    if (isObject(given) && ('parts' in given || 'decor' in given)) {
      rootOnly = { ...given };
      delete rootOnly.parts;
      delete rootOnly.decor;
    }
    const read = readLook(rootOnly, [], 'root look', { doc });
    if (read.theme) {
      before('data-stagemap-theme');
      root.setAttribute('data-stagemap-theme', read.theme);
    }
    pageCache.clear();
    const host = read.mode === 'host' ? hostLook(root) : null;
    if (read.mode) {
      before('data-stagemap-mode');
      if (host) hostModeRoots.add(root);
      root.setAttribute('data-stagemap-mode', host ? host.pick(read).mode : read.mode);
    }
    const R = `[${ROOT_ATTR}="${id}"]`;
    const partReads = [];
    const parts = isObject(given) ? given.parts : null;
    if (!leftOut(parts)) {
      if (!isObject(parts)) console.warn('stagemap.look: parts must be an object: part name -> look.');
      else
        for (const [written, partLook] of Object.entries(parts)) {
          const name = roleName(written);
          if (!NAME.test(name)) {
            console.warn(`stagemap.look: parts.${quoted(name)} is not a part's name; it is left out.`);
            continue;
          }
          const def = registry.get(name);
          if (!def) continue;
          const own = Array.isArray(def.roles) ? def.roles : [];
          const partRead = readLook(partLook, own, `root look parts.${name}`, { visual: name, doc });
          if (!hasColours(partRead)) continue;
          const on = typeof def.lookOn === 'string' ? ` ${def.lookOn}` : '';
          partReads.push({ name, own, read: partRead, on });
        }
    }
    const buildRootCss = (hostNow, rep) => {
      let outCss = '';
      if (hasColours(read)) {
        warnCssNames(read, root, 'root look');
        outCss += lookCss(
          `${R}[${ROOT_ATTR}][${ROOT_ATTR}]`,
          finishLook(read, root, [], 'root look', hostNow, rep),
          () => null,
        );
      }
      for (const p of partReads) {
        const final = finishLook(p.read, root, p.own, `root look parts.${p.name}`, hostNow);
        const partOf = (r) => (p.own.includes(r) ? p.name : null);
        const part = `[data-stagemap-visual="${p.name}"][data-stagemap-visual]`;
        outCss += lookCss(`${part}:where(${R} *)${p.on}`, final, partOf);
        outCss += lookCss(`${part}${R}[${ROOT_ATTR}][${ROOT_ATTR}]${p.on}`, final, partOf);
      }
      return outCss;
    };
    const report = {};
    const css = buildRootCss(host?.now, report);
    if (host) {
      if (hasColours(read)) host.checks.push((now) => finishLook(read, root, [], 'root look', now));
      for (const p of partReads)
        host.checks.push((now) => finishLook(p.read, root, p.own, `root look parts.${p.name}`, now));
    }
    if (css) {
      const style = doc.createElement('style');
      style.dataset.stagemapRootLookCss = id;
      style.textContent = css;
      root.append(style);
    }
    undo.push(() => {
      for (const old of root.querySelectorAll(':scope > style[data-stagemap-root-look-css]')) old.remove();
    });
    const watchVars = hasVarSeeds(read) || partReads.some((p) => hasVarSeeds(p.read));
    if (host || watchVars) {
      const initState = partReads.some((p) => hasVarSeeds(p.read)) ? null : report.seedState;
      const tracker = watchVars ? makeSeedTracker(root, read, partReads, initState) : null;
      const watcher = watchHost(
        root,
        () => {
          let modeChanged = false;
          let hostNow = host?.now ?? null;
          if (host) {
            const was = host.now?.key;
            hostNow = host.pick(read);
            if (hostNow.key !== was) {
              modeChanged = true;
              root.setAttribute('data-stagemap-mode', hostNow.mode);
              settleMode(root, 'host');
            }
          }
          let seedsChanged = false;
          if (tracker?.changed(root)) {
            seedsChanged = true;
            pageCache.clear();
            const nextReport = {};
            const nextCss = buildRootCss(hostNow, nextReport);
            let style = root.querySelector(':scope > style[data-stagemap-root-look-css]');
            if (nextCss) {
              if (!style) {
                style = doc.createElement('style');
                style.dataset.stagemapRootLookCss = id;
                root.append(style);
              }
              style.textContent = nextCss;
            } else {
              style?.remove();
            }
            pageCache.clear();
            settleLook(root, nextReport.seeds ?? null, 'host', read.base['font-scale'] ?? null);
          }
          if (modeChanged && !seedsChanged && host) {
            for (const check of host.checks) check(hostNow);
          }
          watcher.flush();
        },
        { includeSelf: watchVars },
      );
      undo.push(watcher.stop);
    }
    pageCache.clear();
    let done = false;
    const record = {
      given: JSON.parse(JSON.stringify(given)),
      token,
      undo(keepMode = false) {
        if (done) return;
        done = true;
        hostModeRoots.delete(root);
        for (const f of undo.reverse()) f();
        if (rootLooks.get(root) === record) rootLooks.delete(root);
        rootRefs.delete(record.ref);
        pageCache.clear();
        if (!keepMode) {
          modeEnd(root);
          settleLook(root, null, 'host');
        }
      },
    };
    record.ref = weakRef(root);
    rootLooks.set(root, record);
    rootRefs.add(record.ref);
    modeEnd(root);
    settleLook(root, report.seeds ?? null, 'host', read.base['font-scale'] ?? null);
    return () => {
      if (rootLooks.get(root)?.token === token) rootLooks.get(root).undo();
    };
  }

  let lookSerial = 0;
  function rootLook(root, given, own, visualName) {
    const read = readLook(given, own, 'mount look', { visual: visualName || null, doc: root.ownerDocument });
    const undo = [];
    if (read.theme) {
      const before = root.getAttribute('data-stagemap-theme');
      root.setAttribute('data-stagemap-theme', read.theme);
      undo.push(() =>
        before === null ? root.removeAttribute('data-stagemap-theme') : root.setAttribute('data-stagemap-theme', before),
      );
    }
    read.mode ??= darkByBackground(read, root, 'mount look');
    const host = read.mode === 'host' ? hostLook(root) : null;
    host?.pick(read);
    const doc = root.ownerDocument;
    let mountId = null;
    let mountScope = null;
    const mountReport = {};
    if (hasColours(read)) {
      mountId = `l${++lookSerial}`;
      root.setAttribute('data-stagemap-look', mountId);
      const style = doc.createElement('style');
      style.dataset.stagemapLookCss = mountId;
      mountScope = `[data-stagemap-look="${mountId}"][data-stagemap-look][data-stagemap-look]`;
      warnCssNames(read, root, 'mount look');
      style.textContent = lookCss(mountScope, finishLook(read, root, own, 'mount look', host?.now, mountReport), (r) =>
        own.includes(r) && visualName ? visualName : null,
      );
      host?.checks.push((now) => finishLook(read, root, own, 'mount look', now));
      doc.head.append(style);
      undo.push(() => {
        doc.querySelector(`style[data-stagemap-look-css="${mountId}"]`)?.remove();
        root.removeAttribute('data-stagemap-look');
      });
    }
    if (read.mode) {
      const before = root.getAttribute('data-stagemap-mode');
      root.setAttribute('data-stagemap-mode', host ? host.now.mode : read.mode);
      undo.push(() =>
        before === null ? root.removeAttribute('data-stagemap-mode') : root.setAttribute('data-stagemap-mode', before),
      );
    }
    const watchVars = hasVarSeeds(read);
    if (host || watchVars) {
      const tracker = watchVars ? makeSeedTracker(root, read, [], mountReport.seedState) : null;
      const watcher = watchHost(
        root,
        () => {
          let modeChanged = false;
          let hostNow = host?.now ?? null;
          if (host) {
            const was = host.now?.key;
            hostNow = host.pick(read);
            if (hostNow.key !== was) {
              modeChanged = true;
              root.setAttribute('data-stagemap-mode', hostNow.mode);
            }
          }
          let seedsChanged = false;
          if (tracker && mountId && mountScope && tracker.changed(root)) {
            seedsChanged = true;
            pageCache.clear();
            const style = doc.querySelector(`style[data-stagemap-look-css="${mountId}"]`);
            if (style)
              style.textContent = lookCss(mountScope, finishLook(read, root, own, 'mount look', hostNow), (r) =>
                own.includes(r) && visualName ? visualName : null,
              );
            pageCache.clear();
          }
          if (modeChanged && !seedsChanged && host) {
            for (const check of host.checks) check(hostNow);
          }
          watcher.flush();
        },
        { includeSelf: watchVars },
      );
      undo.push(watcher.stop);
    }
    return () => {
      for (const f of undo.reverse()) f();
    };
  }

  function themeStyle(theme, doc = document) {
    const name = theme.name;
    const complete = (block, roles) => isObject(block) && roles.every((r) => typeof block[r] === 'string');
    const REQUIRED = MODE_ROLES.filter((r) => !(r in CHART_LEADERS) && !OPTIONAL_ROLES.includes(r));
    if (
      ![1, 2].includes(theme.stagemap_theme) ||
      typeof name !== 'string' ||
      !NAME.test(name) ||
      !complete(theme.base, BASE_ROLES) ||
      !complete(theme.light, REQUIRED) ||
      !complete(theme.dark, REQUIRED) ||
      !isObject(theme.fonts) ||
      !['display', 'body', 'mono'].every((r) => complete(theme.fonts[r], ['family', 'fallback']))
    ) {
      console.warn(
        "stagemap.mount: the theme object is not a complete theme (themes/README.md); the visual keeps the page's theme.",
      );
      return null;
    }
    if (typeof name === 'string' && Object.hasOwn(PALETTES, name)) {
      console.warn(
        `stagemap.mount: "${name}" is a ready-made palette's name; give the theme another name. The visual keeps the page's theme.`,
      );
      return null;
    }
    if (doc.querySelector(`style[data-stagemap-theme-css="${name}"]`)) return name;
    const decl = (block, roles) =>
      roles
        .map((r) => [r, block[r] ?? block[CHART_LEADERS[r]]])
        .filter(([, v]) => v !== undefined)
        .map(([r, v]) => `--stagemap-${r}: ${v};`)
        .join(' ');
    const own = (mode) =>
      Object.entries(isObject(theme.visuals) ? theme.visuals : {})
        .flatMap(([v, modes]) =>
          Object.entries(isObject(modes?.[mode]) ? modes[mode] : {}).map(([r, c]) => `--stagemap-${v}-${r}: ${c};`),
        )
        .join(' ');
    const fonts = ['display', 'body', 'mono', ...(complete(theme.fonts.title, ['family', 'fallback']) ? ['title'] : [])]
      .map((r) => `--stagemap-font-${r}: "${theme.fonts[r].family}", ${theme.fonts[r].fallback};`)
      .join(' ');
    const sizes = TYPE_ROLES.filter((r) => typeof theme.base[r] === 'string');
    const bases = sizes.map((r) => `--stagemap-${r}-base: ${theme.base[r]};`).join(' ');
    const scale = theme.font_scale === undefined ? null : fontScaleValue(theme.font_scale);
    if (theme.font_scale !== undefined && !scale)
      console.warn(
        `stagemap.mount: the theme's font_scale must be a number from ${FONT_SCALE.min} to ${FONT_SCALE.max}; it is left out.`,
      );
    const scaled = scale ? `--stagemap-font-scale: ${scale.scale}; ${textSizeCss(TYPE_ROLES)}` : textSizeCss(sizes);
    const light = `${decl(theme.base, BASE_ROLES)} ${bases} ${scaled} ${fonts} ${decl(theme.light, MODE_ROLES)} ${own('light')}`;
    const dark = `${decl(theme.dark, MODE_ROLES)} ${own('dark')} color-scheme: dark;`;
    const a = `[data-stagemap-theme="${name}"]`;
    const m = (mode) => `[data-stagemap-mode="${mode}"]`;
    const forms = (mode) => {
      const others = ['light', 'dark', 'auto'].filter((o) => o !== mode).map((o) => `${m(mode)} ${m(o)} *`);
      return `${a}${m(mode)}, ${m(mode)} ${a}:where(:not(${others.join(', ')})), ${a} ${m(mode)}`;
    };
    const style = doc.createElement('style');
    style.dataset.stagemapThemeCss = name;
    style.textContent =
      `${a} { ${light} }\n` +
      `@media screen { ${forms('dark')} { ${dark} } }\n` +
      `@media screen and (prefers-color-scheme: dark) { ${forms('auto')} { ${dark} } }\n` +
      `${forms('light')} { ${decl(theme.light, MODE_ROLES)} ${own('light')} color-scheme: light; }\n`;
    doc.head.append(style);
    return name;
  }

  let trailOn = false;
  let trailSeq = 0;
  let currentCause;
  let currentStartedBy;
  function trail(on) {
    if (on === undefined) return trailOn;
    if (on === null) on = false;
    if (typeof on !== 'boolean') throw new TypeError('stagemap.trail: give true or false');
    trailOn = on;
    return trailOn;
  }
  const trailing = (doc) => trailOn || Boolean(doc?.documentElement?.hasAttribute('data-stagemap-trail'));
  function stamp(detail, doc = document) {
    const said = { ...detail };
    if (trailing(doc)) Object.assign(said, { at: new Date().toISOString(), seq: ++trailSeq, via: said.via ?? null });
    else delete said.via;
    if (currentCause !== undefined && !('cause' in said)) said.cause = currentCause;
    if (currentStartedBy !== undefined && !('started_by' in said)) said.started_by = currentStartedBy;
    return said;
  }

  function parseCause(info, part) {
    if (info === undefined || info === null) return undefined;
    if (!isObject(info)) {
      const key = `${part || 'visual'}/cause-shape`;
      if (!warned.has(key)) {
        warned.add(key);
        console.warn(`stagemap: ${part || 'a visual'} send() info must be an object with { cause }; ignored.`);
      }
      return undefined;
    }
    if (!('cause' in info) || info.cause === undefined || info.cause === null) return undefined;
    const raw = info.cause;
    if (typeof raw === 'string') {
      if (raw.trim().length > 0) return raw;
      const key = `${part || 'visual'}/cause-blank`;
      if (!warned.has(key)) {
        warned.add(key);
        console.warn(`stagemap: ${part || 'a visual'} send() cause cannot be blank; ignored.`);
      }
      return undefined;
    }
    if (typeof raw === 'number' && Number.isFinite(raw)) {
      return String(raw);
    }
    const key = `${part || 'visual'}/cause-invalid`;
    if (!warned.has(key)) {
      warned.add(key);
      console.warn(
        `stagemap: ${part || 'a visual'} send() cause must be a non-blank string or a finite number; ignored.`,
      );
    }
    return undefined;
  }

  const STARTED_BY_VALUES = new Set(['reader', 'host', 'data']);
  function parseStartedBy(info, part) {
    if (info === undefined || info === null || !isObject(info)) return undefined;
    if (!('started_by' in info) || info.started_by === undefined || info.started_by === null) return undefined;
    const raw = info.started_by;
    if (STARTED_BY_VALUES.has(raw)) return raw;
    if (typeof raw === 'string' && raw.trim().length === 0) {
      const key = `${part || 'visual'}/started_by-blank`;
      if (!warned.has(key)) {
        warned.add(key);
        console.warn(`stagemap: ${part || 'a visual'} send() started_by cannot be blank; ignored.`);
      }
      return undefined;
    }
    const key = `${part || 'visual'}/started_by-invalid`;
    if (!warned.has(key)) {
      warned.add(key);
      console.warn(`stagemap: ${part || 'a visual'} send() started_by must be 'reader', 'host' or 'data'; ignored.`);
    }
    return undefined;
  }

  function runAll(fns) {
    for (const fn of fns.splice(0)) {
      try {
        fn();
      } catch (e) {
        console.warn('stagemap: a cleanup threw and was skipped.', e);
      }
    }
  }

  const FALLBACK = '[data-stagemap-fallback]';
  const dropFallback = (root) => {
    for (const n of [...root.children]) if (n.matches(FALLBACK)) n.remove();
  };

  function isBare(root) {
    return ![...root.childNodes].some((n) =>
      n.nodeType === 1 ? !n.matches(`style, script, ${FALLBACK}`) : n.nodeType === 3 && n.textContent.trim(),
    );
  }

  function writeSkeleton(root, skeleton, part) {
    const later = isObject(skeleton) && typeof skeleton.html === 'function';
    if (!isObject(skeleton) || (typeof skeleton.html !== 'string' && !later) || !isBare(root)) return false;
    root.classList.add(
      ...String(skeleton.class ?? '')
        .split(/\s+/)
        .filter(Boolean),
    );
    root.setAttribute('data-stagemap-visual', part ?? '');
    if (later) return true;
    root.insertAdjacentHTML('afterbegin', skeleton.html);
    ownPlaces(root);
    return false;
  }

  function ownPlaces(root) {
    for (const place of root.querySelectorAll('[data-stagemap-slot]'))
      if (!placeOwners.has(place)) placeOwners.set(place, root);
  }

  function roomIn(root) {
    if (!root.clientWidth) return 0;
    const style = getComputedStyle(root);
    return Math.max(
      1,
      Math.round(
        root.clientWidth - (Number.parseFloat(style.paddingLeft) || 0) - (Number.parseFloat(style.paddingRight) || 0),
      ),
    );
  }

  function createView(root, visual, given, look, part) {
    const id = ++serial;
    let unlook;
    const teardown = [() => unlook()];
    const undraw = [];
    const saved = {
      className: root.getAttribute('class'),
      visual: root.getAttribute('data-stagemap-visual'),
      children: [...root.childNodes].map((n) => n.cloneNode(true)),
    };
    const skeletonLater = writeSkeleton(root, visual.skeleton, part);
    unlook = look();
    const commands = Array.isArray(visual.commands) ? visual.commands : [];
    const handlers = new Map();
    const held = [];
    const entry = { root, tab: null, clicks: new Set(), free: visual.widthFree === true };
    listeners.set(root, entry);
    let data;
    let problems = [];
    let hidOwn = false;
    let width = 0;
    let height = 0;
    let ready = false;
    let zeroTimer = 0;
    let zeroSaid = false;
    let stale = true;
    let draws = 0;
    let frame = 0;
    let drawing = false;
    let alive = true;
    let started = false;
    const widthFree = visual.widthFree === true;
    if (widthFree && visual.fill === true && !warned.has(`${part}/fill`)) {
      warned.add(`${part}/fill`);
      console.warn(
        `stagemap: ${part || 'a visual'} says both widthFree and fill; widthFree wins, so it does not draw again when its height changes.`,
      );
    }

    const load = (value) => {
      try {
        data = value === undefined ? readData(root) : value;
        problems = problemsOf(visual, data);
      } catch (e) {
        problems = [e.message];
      }
      stale = true;
    };

    let tearingDown = false;
    const emit = (type, detail) => {
      if (!alive && !tearingDown) return;
      const said = { ...detail, part, name: root.dataset.stagemapName ?? null };
      const stamped = stamp(said, root.ownerDocument);
      root.dispatchEvent(new CustomEvent(type, { bubbles: true, cancelable: type === 'stagemap:need', detail: stamped }));
    };

    const kept = {};
    const owns = (el) => {
      const hit = el.closest('[data-stagemap-visual]');
      return !hit || hit === root || !root.contains(hit);
    };
    const ctx = () => ({
      root,
      data,
      width,
      height,
      first: draws === 0,
      state: kept,
      select: (selector) => [...root.querySelectorAll(selector)].find(owns) ?? null,
      uid: (name) => `${name}-${id}`,
      cleanup: (fn) => undraw.push(fn),
      destroyed: (fn) => teardown.push(fn),
      outside: (fn) => undraw.push(onOutside(root, fn)),
      redraw: () => view.resize(),
      emit,
      handle(command, fn) {
        if (!commands.includes(command) && !warned.has(`${part}/${command}`)) {
          warned.add(`${part}/${command}`);
          console.warn(
            `stagemap: ${part || 'a visual'} handles "${command}", which its "commands" list leaves out, so send() answers false.`,
          );
        }
        handlers.set(command, fn);
      },
    });

    const run = (command, value, cause, startedBy) => {
      const fn = handlers.get(command);
      if (!fn) return false;
      const prevCause = currentCause;
      const prevStartedBy = currentStartedBy;
      currentCause = cause;
      currentStartedBy = startedBy;
      try {
        return fn(value) ?? true;
      } catch (e) {
        console.warn(`stagemap: ${part || 'a visual'} could not run "${command}".`, e);
        return false;
      } finally {
        currentCause = prevCause;
        currentStartedBy = prevStartedBy;
      }
    };

    const watchWidth = () => {
      if (zeroSaid || zeroTimer) return;
      zeroTimer = setTimeout(() => {
        zeroTimer = 0;
        if (!alive || !stale || root.clientWidth || !root.isConnected || !root.getClientRects().length) return;
        zeroSaid = true;
        console.warn(
          `stagemap: ${part || 'a visual'} is on the page with no width yet; it draws once its root has a width. If it stays blank, give its root a width: it must not be inline, and its parent must have one.`,
        );
      }, ZERO_WAIT);
    };

    const takeDown = () => {
      tearingDown = true;
      try {
        runAll(undraw);
        runAll(teardown);
      } finally {
        tearingDown = false;
      }
      root.replaceChildren(...saved.children);
      if (saved.className === null) root.removeAttribute('class');
      else root.setAttribute('class', saved.className);
      if (saved.visual === null) root.removeAttribute('data-stagemap-visual');
      else root.setAttribute('data-stagemap-visual', saved.visual);
    };

    const render = () => {
      if (drawing) {
        stale = true;
        schedule();
        return;
      }
      if (frame) cancelAnimationFrame(frame);
      frame = 0;
      if (!alive || !started) return;
      if (root.isConnected) join(entry);
      else if (widthFree) park(entry);
      if (typeof visual.empty === 'function') {
        let none = false;
        try {
          none = !problems.length && Boolean(visual.empty(data));
        } catch (e) {
          console.warn(`stagemap: ${root.dataset.stagemapVisual || 'a visual'}'s empty() threw; it draws.`, e);
        }
        if (none) {
          if (!root.hidden) {
            root.hidden = true;
            hidOwn = true;
          }
          runAll(undraw);
          handlers.clear();
          ready = false;
          stale = true;
          return;
        }
        if (hidOwn) {
          root.hidden = false;
          hidOwn = false;
        }
      }
      const w = roomIn(root);
      const h = Math.round(root.clientHeight);
      if (widthFree) {
        if (!stale) return;
      } else {
        if (!w && stale) watchWidth();
        if (!w || (w === width && !stale && !(visual.fill === true && h !== height))) return;
      }
      width = w;
      height = h;
      stale = false;
      ready = false;
      drawing = true;
      runAll(undraw);
      handlers.clear();
      if (!draws) dropFallback(root);
      if (problems.length) {
        showError(root, problems);
      } else {
        clearError(root);
        root.classList.toggle('sm-enter', draws === 0);
        try {
          applyMotionOptions(root, data);
          applyTooltipOptions(root, data);
          visual.draw(ctx());
          draws++;
          ready = true;
        } catch (e) {
          showError(root, [`the drawing stopped: ${e.message}`]);
          console.warn(`stagemap: ${root.dataset.stagemapVisual || 'a visual'} could not be drawn.`, e);
        }
      }
      drawing = false;
      if (!alive) {
        takeDown();
        return;
      }
      while (alive && ready && !stale && held.length) run(...held.shift());
    };

    const schedule = () => {
      if (alive && !frame) frame = requestAnimationFrame(render);
    };

    const start = () => {
      if (!alive) return;
      started = true;
      const observer = widthFree ? null : new ResizeObserver(schedule);
      observer?.observe(root);
      teardown.push(() => {
        if (hidOwn) root.hidden = false;
        observer?.disconnect();
        joined.delete(entry);
        if (entry.ref) parked.delete(entry.ref);
        clearTimeout(zeroTimer);
      });
      render();
    };

    entry.tab = schedule;
    load(given);
    if (skeletonLater && !problems.length) {
      try {
        root.insertAdjacentHTML('afterbegin', String(visual.skeleton.html(data) ?? ''));
        ownPlaces(root);
      } catch (e) {
        console.warn(`stagemap: ${part || 'a visual'}'s skeleton threw; it starts with none.`, e);
      }
    }

    const view = Object.freeze({
      root,
      update(next, options) {
        if (alive) {
          const looks = options !== undefined && options !== null;
          if (looks) {
            unlook();
            unlook = look(options);
            stale = true;
          }
          const fresh = next !== undefined || !looks;
          if (fresh) load(next);
          render();
          if (fresh && !problems.length) emit('stagemap:data', {});
        }
        return view;
      },
      resize() {
        if (alive) {
          stale = true;
          render();
        }
        return view;
      },
      send(command, value, info) {
        if (!alive || !commands.includes(command)) return false;
        const cause = parseCause(info, part);
        const startedBy = parseStartedBy(info, part);
        if (!ready || stale || held.length) {
          held.push([command, value, cause, startedBy]);
          return null;
        }
        return run(command, value, cause, startedBy);
      },
      data: () => (data === undefined ? null : JSON.parse(JSON.stringify(data))),
      destroy() {
        if (!alive) return;
        alive = false;
        if (frame) cancelAnimationFrame(frame);
        if (instances.get(root) === view) instances.delete(root);
        if (!drawing) takeDown();
      },
    });
    instances.set(root, view);
    const doc = root.ownerDocument;
    if (doc.readyState === 'loading') {
      doc.addEventListener('DOMContentLoaded', start, { once: true });
      teardown.push(() => doc.removeEventListener('DOMContentLoaded', start));
    } else {
      start();
    }
    return view;
  }

  function showError(root, problems) {
    root.classList.add('sm-has-error');
    let box = root.querySelector(':scope > .sm-error');
    if (!box) {
      box = document.createElement('div');
      box.className = 'sm-error';
      root.prepend(box);
    }
    const head = document.createElement('b');
    head.textContent = 'This visual could not be drawn: ';
    const list = document.createElement('ul');
    for (const p of problems.slice(0, 5)) list.append(Object.assign(document.createElement('li'), { textContent: p }));
    if (problems.length > 5) {
      list.append(Object.assign(document.createElement('li'), { textContent: `and ${problems.length - 5} more` }));
    }
    box.replaceChildren(head, list);
  }

  function clearError(root) {
    root.classList.remove('sm-has-error');
    root.querySelector(':scope > .sm-error')?.remove();
  }

  const reducedMotion = () => matchMedia('(prefers-reduced-motion: reduce)').matches || pageMotionScale() === 0;

  function onTheme(fn) {
    const listener = (e) => fn(e.detail);
    document.addEventListener('report:theme', listener);
    return () => document.removeEventListener('report:theme', listener);
  }

  const toneClass = (tone) => `sm-t-${TONES.includes(tone) ? tone : 'muted'}`;
  const statusClass = (status) => `sm-s-${STATUSES.includes(status) ? status : 'skipped'}`;

  function markerPath(shape, r) {
    switch (shape) {
      case 'diamond':
        return `M0,${-r * 1.25}L${r * 1.25},0L0,${r * 1.25}L${-r * 1.25},0Z`;
      case 'square':
        return `M${-r},${-r}H${r}V${r}H${-r}Z`;
      case 'triangle':
        return `M0,${-r * 1.2}L${r * 1.15},${r * 0.9}H${-r * 1.15}Z`;
      default:
        return `M${-r},0a${r},${r} 0 1,0 ${2 * r},0a${r},${r} 0 1,0 ${-2 * r},0Z`;
    }
  }

  function legendItem(list, { shape, line, tone, label }) {
    const li = document.createElement('li');
    li.className = toneClass(tone);
    const svg = document.createElementNS(SVG_NS, 'svg');
    svg.setAttribute('viewBox', '-8 -8 16 16');
    svg.setAttribute('aria-hidden', 'true');
    const path = document.createElementNS(SVG_NS, 'path');
    if (line) {
      path.setAttribute('d', 'M-7,0H7');
      path.setAttribute('class', `sm-line sm-${line}`);
    } else {
      path.setAttribute('d', markerPath(shape || 'circle', 4.5));
      path.setAttribute('class', 'sm-mark sm-solid');
    }
    svg.append(path);
    li.append(svg, document.createTextNode(label));
    list.append(li);
    return li;
  }

  function icon(name, { label } = {}) {
    const added = ADDED_ICONS.get(name);
    if (!Object.hasOwn(ICONS, name) && !added) {
      console.warn(`stagemap.ui.icon: no icon "${name}" (icons: ${iconNames().join(', ')})${iconHint(name)}`);
      return null;
    }
    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    for (const [k, v] of Object.entries({
      viewBox: '0 0 24 24',
      fill: 'none',
      stroke: 'currentColor',
      'stroke-width': '2',
      'stroke-linecap': 'round',
      'stroke-linejoin': 'round',
      class: 'sm-icon',
      ...added?.attrs,
    })) {
      svg.setAttribute(k, v);
    }
    if (added) svg.append(...added.nodes.map((n) => n.cloneNode(true)));
    else svg.innerHTML = ICONS[name];
    if (label) {
      svg.setAttribute('role', 'img');
      svg.setAttribute('aria-label', label);
    } else {
      svg.setAttribute('aria-hidden', 'true');
    }
    return svg;
  }

  function chip(text, { tone, status, hollow = false, icon: name } = {}) {
    const span = document.createElement('span');
    span.className = `sm-chip ${status ? statusClass(status) : toneClass(tone)}${hollow ? ' sm-hollow' : ''}`;
    span.textContent = text;
    const mark = name ? icon(name) : null;
    if (mark) {
      span.classList.add('sm-chip-icon');
      span.prepend(mark);
    }
    return span;
  }

  const BUTTON_VARIANTS = ['solid', 'outline', 'plain'];
  const BUTTON_SIZES = ['s', 'm', 'l'];
  let buttonSerial = 0;
  let warnedButton = false;
  function button(spec = {}, el) {
    const { label, icon: name, tone, variant, size, icon_only: iconOnly, disabled, reason, busy } = spec;
    const b = el ?? document.createElement('button');
    b.type = 'button';
    for (const c of [...b.classList]) if (c.startsWith('sm-btn-') || c.startsWith('sm-t-')) b.classList.remove(c);
    b.classList.add(
      'sm-btn',
      'sm-btn-ui',
      `sm-btn-${BUTTON_VARIANTS.includes(variant) ? variant : 'outline'}`,
      `sm-btn-${BUTTON_SIZES.includes(size) ? size : 'm'}`,
      toneClass(TONES.includes(tone) ? tone : 'teal'),
    );
    b.classList.toggle('sm-btn-tone', TONES.includes(tone));
    const words = Object.assign(document.createElement('span'), {
      className: 'sm-btn-label',
      textContent: label ?? '',
    });
    b.classList.toggle('sm-btn-busy', Boolean(busy));
    b.classList.toggle('sm-btn-off', Boolean(disabled));
    const mark = busy ? spinner() : name ? icon(name) : null;
    b.classList.toggle('sm-btn-icon', Boolean(iconOnly) && Boolean(mark));
    b.replaceChildren(...(mark ? [mark, words] : [words]));
    if (iconOnly && mark) {
      words.classList.add('sm-sr');
      b.title = String(label ?? '');
    } else b.removeAttribute('title');
    if (disabled && !reason && !warnedButton) {
      warnedButton = true;
      console.warn('stagemap.ui.button: a disabled button needs a reason, as words: the reader is told why');
    }
    if (busy) b.setAttribute('aria-busy', 'true');
    else b.removeAttribute('aria-busy');
    if (disabled && reason) {
      b.setAttribute('aria-disabled', 'true');
      b.dataset.reason = reason;
      const why = Object.assign(document.createElement('span'), {
        className: 'sm-sr sm-btn-why',
        id: b.dataset.whyId || `sm-btn-why-${++buttonSerial}`,
        textContent: reason,
      });
      why.setAttribute('aria-hidden', 'true');
      b.dataset.whyId = why.id;
      b.setAttribute('aria-describedby', why.id);
      b.append(why);
    } else {
      if (disabled || busy) b.setAttribute('aria-disabled', 'true');
      else b.removeAttribute('aria-disabled');
      b.removeAttribute('data-reason');
      b.removeAttribute('aria-describedby');
    }
    buttonStatus(b, busy ? String(label ?? '') : null);
    return b;
  }

  function spinner() {
    const box = Object.assign(document.createElement('span'), { className: 'sm-btn-spin' });
    box.setAttribute('aria-hidden', 'true');
    const ring = Object.assign(document.createElement('span'), { className: 'sm-btn-ring' });
    const still = icon('hourglass');
    still?.classList.add('sm-btn-still');
    box.append(ring, ...(still ? [still] : []));
    return box;
  }

  const buttonSaid = new WeakMap();
  function buttonStatus(b, words) {
    let status = b.nextElementSibling?.classList.contains('sm-btn-status') ? b.nextElementSibling : null;
    if (!status && b.parentNode) {
      status = Object.assign(document.createElement('span'), { className: 'sm-sr sm-btn-status' });
      status.setAttribute('role', 'status');
      status.setAttribute('aria-live', 'polite');
      b.after(status);
      if (words !== null) buttonSaid.set(b, words);
    }
    if (!status) return;
    if (words === null) {
      buttonSaid.delete(b);
      status.textContent = '';
    } else if (buttonSaid.get(b) !== words) {
      buttonSaid.set(b, words);
      status.textContent = words;
    }
  }

  function pauseButton(ctx, host) {
    if (reducedMotion() || host.querySelector('.sm-pause')) return;
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'sm-btn sm-pause';
    button.setAttribute('aria-pressed', 'false');
    button.textContent = 'Pause animation';
    button.addEventListener('click', () => {
      const paused = ctx.root.classList.toggle('sm-paused');
      button.setAttribute('aria-pressed', String(paused));
      button.textContent = paused ? 'Play animation' : 'Pause animation';
    });
    host.append(button);
  }

  function reveal(box, el) {
    const spot = el.getBoundingClientRect();
    const view = box.getBoundingClientRect();
    const style = getComputedStyle(box);
    const left = view.left + (Number.parseFloat(style.scrollPaddingLeft) || 0);
    const right = view.right - (Number.parseFloat(style.scrollPaddingRight) || 0);
    if (spot.right > right) box.scrollLeft += Math.min(spot.right - right, spot.left - left);
    else if (spot.left < left) box.scrollLeft -= left - spot.left;
  }

  function scrollBox(ctx, box, key = 'picture') {
    if (!ctx.state.scroll) ctx.state.scroll = {};
    const place = ctx.state.scroll;
    box.scrollLeft = place[key] || 0;
    const focused = document.activeElement;
    if (focused && focused !== box && box.contains(focused)) {
      reveal(box, focused);
      place[key] = box.scrollLeft;
    }
    const mark = () => {
      const more = box.scrollWidth - box.clientWidth;
      const rtl = getComputedStyle(box).direction === 'rtl';
      const gone = Math.abs(box.scrollLeft);
      const before = gone > 1;
      const after = more > 1 && gone < more - 1;
      box.classList.toggle('sm-more-left', rtl ? after : before);
      box.classList.toggle('sm-more-right', rtl ? before : after);
    };
    const scrolled = () => {
      place[key] = box.scrollLeft;
      mark();
    };
    box.addEventListener('scroll', scrolled, { passive: true });
    ctx.cleanup(() => box.removeEventListener('scroll', scrolled));
    mark();
  }

  function travel(el, d, { animate = true, duration = 0.9, delay = 0 } = {}) {
    el.style.offsetPath = `path("${d}")`;
    el.style.setProperty('--dur', `${duration}s`);
    el.style.setProperty('--delay', `${delay}s`);
    el.classList.add('sm-rest');
    el.classList.toggle('sm-hop', animate && !reducedMotion());
    return el;
  }

  const PLAYER_WORDS = Object.freeze({
    play: 'Play',
    pause: 'Pause',
    back: 'Back',
    back_label: 'Back one step',
    next: 'Next',
    next_label: 'Next step',
    reset: 'Reset',
    reset_label: 'Back to the start',
    count: Object.freeze({ one: '{n} step', other: '{n} steps' }),
    place: 'Step {at} of {n}',
    start: 'Start',
  });

  function playerWords(given) {
    const out = { ...PLAYER_WORDS };
    const asked = new Set();
    const text = (v) => typeof v === 'string' && v.trim() !== '';
    const none = (v) => v === undefined || v === null || (typeof v === 'string' && v.trim() === '');
    const refuse = (key, why) => console.warn(`stagemap.ui.player: words.${key} ${why}; it is left out.`);
    if (given != null && !isObject(given)) {
      console.warn('stagemap.ui.player: words must be an object of text; the defaults are used.');
      return out;
    }
    for (const [key, value] of Object.entries(given ?? {})) {
      if (!Object.hasOwn(PLAYER_WORDS, key)) refuse(key, `is not one of ${Object.keys(PLAYER_WORDS).join(', ')}`);
      else if (none(value)) continue;
      else if (key === 'count') {
        const forms = typeof value === 'string' ? { one: value, other: value } : value;
        if (text(forms.one) && text(forms.other)) out.count = forms;
        else refuse(key, 'must be text, or { one, other } of text');
      } else if (!text(value)) refuse(key, 'must be text');
      else {
        out[key] = value;
        asked.add(key);
      }
    }
    for (const key of ['back', 'next', 'reset'])
      if (asked.has(key) && !asked.has(`${key}_label`)) out[`${key}_label`] = '';
    return out;
  }

  function player(
    ctx,
    {
      controls,
      caption,
      list,
      steps,
      onStep,
      intro = 'Press Play to start, or choose a step in the list to jump there.',
      interval = 2800,
      motion = true,
      words,
      field: asked,
    },
  ) {
    const field = typeof asked === 'string' && asked.trim() ? asked : 'steps.text';
    if (!ctx.state.player) ctx.state.player = { i: -1, playing: false };
    const place = ctx.state.player;
    const last = steps.length - 1;
    place.i = Math.min(place.i, last);
    let timer = 0;
    const make = (tag, props) => Object.assign(document.createElement(tag), props);
    const button = (key, text, label) => {
      const b = make('button', { type: 'button', className: 'sm-btn', textContent: text });
      b.dataset.k = key;
      if (label) b.setAttribute('aria-label', label);
      return b;
    };
    const said = playerWords(words);
    const fill = (text, values) =>
      text.replace(/\{(\w+)\}/g, (m, k) => (Object.hasOwn(values, k) ? String(values[k]) : m));
    const play = button('play', said.play);
    const back = button('back', said.back, said.back_label);
    const next = button('next', said.next, said.next_label);
    const reset = button('reset', said.reset, said.reset_label);
    const count = make('span', {
      className: 'sm-count',
      textContent: fill(steps.length === 1 ? said.count.one : said.count.other, { n: steps.length }),
    });
    controls.classList.add('sm-player');
    controls.replaceChildren(play, back, next, reset, count);
    caption.classList.add('sm-caption');
    caption.setAttribute('aria-live', 'polite');
    list.classList.add('sm-steps');
    const items = steps.map((s, i) => {
      const b = make('button', { type: 'button' });
      b.dataset.k = `step-${i}`;
      b.append(
        make('span', { className: 'sm-step-n', textContent: String(i + 1) }),
        make('span', { className: 'sm-step-t', textContent: s.title }),
      );
      if (s.text) {
        const x = make('span', { className: 'sm-step-x' });
        b.append(x);
        markdown(x, s.text, { inline: true, field, id: s.id ?? null });
      }
      const li = make('li');
      li.append(b);
      return li;
    });
    list.replaceChildren(...items);

    const write = () => {
      const s = steps[place.i];
      caption.replaceChildren(
        make('span', {
          className: 'sm-cap-k',
          textContent: s ? fill(said.place, { at: place.i + 1, n: steps.length }) : said.start,
        }),
        s
          ? make('b', { textContent: s.title })
          : markdown(make('b', {}), intro, { inline: true, field: 'options.intro' }),
        ...(s?.text ? [markdown(make('div', { className: 'sm-cap-text' }), s.text, { field, id: s.id ?? null })] : []),
      );
      play.textContent = place.playing ? said.pause : said.play;
      play.classList.toggle('sm-playing', place.playing);
      back.setAttribute('aria-disabled', String(place.i < 0));
      next.setAttribute('aria-disabled', String(place.i >= last));
      reset.setAttribute('aria-disabled', String(place.i < 0 && !place.playing));
      items.forEach((li, i) => {
        li.classList.toggle('sm-done', i < place.i);
        li.classList.toggle('sm-now', i === place.i);
        if (i === place.i) li.firstChild.setAttribute('aria-current', 'step');
        else li.firstChild.removeAttribute('aria-current');
      });
    };
    const go = (i, moving = true) => {
      place.i = Math.max(-1, Math.min(last, i));
      write();
      onStep(place.i, { animate: moving && motion && !reducedMotion(), again: !moving });
    };
    const schedule = () => {
      clearTimeout(timer);
      timer = place.playing ? setTimeout(tick, interval) : 0;
    };
    const stop = () => {
      place.playing = false;
      schedule();
      write();
    };
    function tick() {
      if (place.i >= last) stop();
      else {
        go(place.i + 1);
        if (place.i >= last) stop();
        else schedule();
      }
    }
    play.addEventListener('click', () => {
      if (place.playing) {
        stop();
        return;
      }
      place.playing = true;
      go(place.i >= last ? 0 : place.i + 1);
      if (place.i >= last) stop();
      else schedule();
    });
    const step = (to) => () => {
      const i = Math.max(-1, Math.min(last, to()));
      const was = place.playing;
      place.playing = false;
      schedule();
      if (i === place.i) {
        if (was) write();
        return;
      }
      go(i);
    };
    const toBack = step(() => (place.i < 0 ? -1 : place.i - 1));
    const toNext = step(() => place.i + 1);
    const toStart = step(() => -1);
    back.addEventListener('click', toBack);
    next.addEventListener('click', toNext);
    reset.addEventListener('click', toStart);
    for (const [i, li] of items.entries()) {
      const toStep = step(() => i);
      li.firstChild.addEventListener('click', toStep);
    }

    ctx.cleanup(() => {
      clearTimeout(timer);
      const focused = [...controls.children, ...items.map((li) => li.firstChild)].find(
        (el) => el === document.activeElement,
      );
      place.focus = focused?.dataset.k;
    });
    go(place.i, false);
    schedule();
    const all = [...controls.children, ...items.map((li) => li.firstChild)];
    const refocus = all.find((el) => el.dataset.k === place.focus);
    place.focus = undefined;
    refocus?.focus({ preventScroll: true });
    return { go };
  }

  const HOLD_MAX = 240;
  const ARROWS = { ArrowRight: ['x', 1], ArrowLeft: ['x', -1], ArrowDown: ['y', 1], ArrowUp: ['y', -1] };
  const LINED_UP = 0.25;
  const SAME_STEP = 16;

  function beside(marks, i, key) {
    const [axis, dir] = ARROWS[key];
    const cross = axis === 'x' ? 'y' : 'x';
    const boxes = marks.map((el) => {
      const r = el.getBoundingClientRect();
      return { x: [r.left, r.right], y: [r.top, r.bottom] };
    });
    const middle = ([a, b]) => (a + b) / 2;
    const size = ([a, b]) => b - a;
    const overlap = ([a, b], [c, d]) => Math.min(b, d) - Math.max(a, c);
    const from = boxes[i];
    let best = -1;
    let bestRank = null;
    boxes.forEach((box, j) => {
      const ahead = (middle(box[axis]) - middle(from[axis])) * dir;
      const lined = overlap(from[cross], box[cross]) > LINED_UP * Math.min(size(from[cross]), size(box[cross]));
      if (j === i || ahead <= 0 || (overlap(from[axis], box[axis]) > 1 && !lined)) return;
      const rank = [lined ? 0 : 1, Math.round(ahead / SAME_STEP), Math.abs(middle(box[cross]) - middle(from[cross]))];
      const order = bestRank && (rank[0] - bestRank[0] || rank[1] - bestRank[1] || rank[2] - bestRank[2]);
      if (!bestRank || order < 0) {
        best = j;
        bestRank = rank;
      }
    });
    if (best >= 0) return best;
    const oneLine = Math.max(...boxes.map((b) => b[axis][0])) < Math.min(...boxes.map((b) => b[axis][1]));
    return oneLine ? Math.min(marks.length - 1, Math.max(0, i + dir)) : i;
  }

  function ids(selection) {
    if (!isObject(selection)) return [];
    const given = selection.ids ?? selection.id ?? null;
    if (given === null) return [];
    return (Array.isArray(given) ? given : [given]).filter((x) => x !== null && x !== undefined).map(String);
  }

  const kpisOf = (f) => (f.kpis || []).filter(([, value]) => value !== null && value !== undefined);

  function record(box, f, idle = '', at = {}) {
    box.replaceChildren();
    const look = f?.status ? statusClass(f.status) : f?.tone ? toneClass(f.tone) : '';
    box.className = `sm-detail ${look}`.trim();
    if (!f) {
      box.append(Object.assign(document.createElement('p'), { textContent: idle }));
      return;
    }
    if (f.kicker) {
      box.append(
        Object.assign(document.createElement('span'), { className: 'sm-label sm-d-kicker', textContent: f.kicker }),
      );
    }
    const head = document.createElement('div');
    head.className = 'sm-d-head';
    head.append(Object.assign(document.createElement('span'), { className: 'sm-d-title', textContent: f.title }));
    if (f.meta) {
      head.append(Object.assign(document.createElement('span'), { className: 'sm-d-meta', textContent: f.meta }));
    }
    box.append(head);
    if (f.text) {
      const text = Object.assign(document.createElement('div'), { className: 'sm-d-text' });
      box.append(markdown(text, f.text, { field: at.field ?? null, id: at.id ?? null }));
    }
    const kpis = kpisOf(f);
    if (kpis.length) {
      const row = document.createElement('div');
      row.className = 'sm-d-kpis';
      for (const [label, value] of kpis) {
        const span = document.createElement('span');
        span.append(Object.assign(document.createElement('em'), { textContent: label }), String(value));
        row.append(span);
      }
      box.append(row);
    }
  }

  function move(parent, node, before = null) {
    if (parent.moveBefore && parent.isConnected && node.isConnected) {
      try {
        parent.moveBefore(node, before);
        return node;
      } catch {
      }
    }
    return parent.insertBefore(node, before);
  }

  function detail(
    ctx,
    items,
    fill,
    idle = 'Hover or tap a mark for details, or use Tab and the arrow keys.',
    {
      onShow,
      onPin,
      key,
      many = false,
      disabled = null,
      field = null,
      outside = true,
      selection: store = null,
      undrawn = null,
    } = {},
  ) {
    if (store && !key)
      throw new TypeError('stagemap.ui.detail: options.selection needs options.key, to give marks ids');
    const panel = ctx.select('.sm-detail');
    const marks = items.nodes();
    const why = marks.map((el) => {
      const reason = disabled?.(datumOf(el));
      return typeof reason === 'string' && reason.trim() ? reason.trim() : null;
    });
    const off = (i) => why[i] !== null;
    const facts = marks.map((el, i) => {
      const f = fill(datumOf(el));
      return off(i)
        ? { ...f, text: [f.text, `Not available: ${markdown.escape(why[i])}`].filter(Boolean).join('\n\n') }
        : f;
    });
    const ids = key ? marks.map((el) => String(key(datumOf(el)))) : null;
    const place = ctx.state;
    const leadBefore = place.detailLead ?? null;
    let current = -1;
    let pinned = [];
    const lead = () => (pinned.length ? pinned[pinned.length - 1] : -1);
    const drawnPins = () => store.values.map((id) => ids.indexOf(id)).filter((j) => j >= 0);
    const picked = () => (store ? store.values.length : pinned.length);
    const several = () => (many || Boolean(store)) && picked() > 1;
    const recordOf = (id) => undrawn?.(id) ?? null;
    const restAt = (f) => ({ field: f.field ?? null, id: rowId(f, store.values.at(-1)) });
    const resting = () => {
      if (!store?.values.length || drawnPins().length) return null;
      return recordOf(store.values.at(-1));
    };
    let byPointer = false;

    const atOf = (i) => ({
      field: typeof field === 'function' ? field(datumOf(marks[i])) : field,
      id: ids ? rowId(facts[i], ids[i]) : null,
    });
    const rowId = (f, key) => (store && isScalar(f.id) ? String(f.id) : key);
    const write = (f, box = panel, at = {}) => record(box, f, idle, at);
    const doc = ctx.root.ownerDocument;
    const inPanel = () => panel.contains(doc.activeElement);
    let returning = false;
    const visible = (el) => {
      try {
        return el.matches(':focus-visible');
      } catch {
        return true;
      }
    };
    const keyboardInPanel = () => inPanel() && place.panelKeys !== false && visible(doc.activeElement);
    let drawn = false;
    const writeOver = (draw) => {
      const held = drawn && keyboardInPanel();
      draw();
      if (!held) return;
      queueMicrotask(() => {
        const to = current >= 0 ? current : tabStop();
        if (live && to >= 0 && doc.activeElement === doc.body) focusMark(to, { preventScroll: true });
      });
    };
    let written = null;
    const writeShown = (i) => {
      const key = `${i}|${pinned.includes(i)}|${picked()}`;
      if (written?.key === key && written.head.parentNode === panel) return;
      writeOver(() => {
        write(facts[i], panel, atOf(i));
        if (pinned.includes(i)) howMany();
      });
      const head = panel.querySelector('.sm-d-head');
      written = head && { key, head };
    };
    const howMany = () => {
      if (picked() > 1)
        panel.append(
          Object.assign(document.createElement('p'), { className: 'sm-d-picked', textContent: `${picked()} picked` }),
        );
    };
    const markPinned = () => {
      marks.forEach((el, j) => {
        el.setAttribute('aria-pressed', String(pinned.includes(j)));
        if (many || store) el.classList.toggle('sm-picked', several() && pinned.includes(j));
      });
    };
    let heldWidth = 0;
    const hold = () => {
      const width = panel.getBoundingClientRect().width;
      if (!width || width === heldWidth) return;
      heldWidth = width;
      const probe = panel.cloneNode(false);
      probe.style.cssText = `position:absolute;visibility:hidden;width:${width}px`;
      probe.setAttribute('aria-hidden', 'true');
      panel.after(probe);
      let tallest = 0;
      const rest = resting();
      const records = [[null, {}], ...facts.map((f, i) => [f, atOf(i)]), ...(rest ? [[rest, restAt(rest)]] : [])];
      for (const [f, at] of records) {
        write(f, probe, at);
        tallest = Math.max(tallest, probe.getBoundingClientRect().height);
      }
      probe.remove();
      panel.style.minHeight = `${Math.min(Math.ceil(tallest), HOLD_MAX)}px`;
    };
    const show = (i) => {
      current = i;
      ctx.root.classList.add('sm-dim');
      const kept = several() ? pinned : [];
      marks.forEach((el, j) => {
        el.classList.toggle('sm-on', j === i);
        el.classList.toggle('sm-off', j !== i && !kept.includes(j));
      });
      writeShown(i);
      onShow?.(datumOf(marks[i]));
    };
    const clear = () => {
      current = -1;
      ctx.root.classList.remove('sm-dim');
      for (const el of marks) el.classList.remove('sm-on', 'sm-off');
      const rest = resting();
      written = null;
      writeOver(() => {
        write(rest, panel, rest ? restAt(rest) : {});
        if (rest) howMany();
      });
      onShow?.(null);
    };
    const settle = () => {
      if (keyboardInPanel()) return;
      const focused = marks.indexOf(doc.activeElement);
      if (pinned.length) show(lead());
      else if (focused >= 0 && !byPointer) show(focused);
      else clear();
    };
    let from = leadBefore;
    const announce = (by, via = null) => {
      const i = lead();
      const hosts = by === 'data' && place.hostBy;
      place.detailLead = ids && i >= 0 ? ids[i] : null;
      onPin?.(i >= 0 ? datumOf(marks[i]) : null, {
        by: hosts ? 'host' : by,
        via: hosts ? 'command' : via,
        from,
        details: i >= 0 ? facts[i] : null,
        ids: ids ? pinned.map((j) => ids[j]) : [],
      });
      from = place.detailLead;
    };
    let live = true;
    const repaint = () => {
      if (!live) return;
      pinned = drawnPins();
      markPinned();
      if (pinned.length) show(lead());
      else clear();
    };
    const unpin = (by = 'reader', via = null) => {
      if (store) {
        store.clear({ by, via });
        return repaint();
      }
      const had = pinned.length > 0;
      pinned = [];
      markPinned();
      clear();
      if (had) announce(by, via);
    };
    const pinAll = (list, by, via = null) => {
      if (!list.length) return unpin(by, via);
      if (list.length === pinned.length && list.every((j, k) => j === pinned[k])) return;
      pinned = list;
      markPinned();
      show(lead());
      announce(by, via);
    };
    const toggle = (i, adding, via) => {
      if (off(i)) return;
      if (store) {
        const how = { by: 'reader', via };
        const alone = store.values.length === 1 && store.values[0] === ids[i];
        const changed =
          many && adding ? store.toggle(ids[i], how) : alone ? store.clear(how) : store.set([ids[i]], how);
        if (changed) repaint();
        return;
      }
      if (many && adding) pinAll(pinned.includes(i) ? pinned.filter((j) => j !== i) : [...pinned, i], 'reader', via);
      else if (pinned.length === 1 && pinned[0] === i) unpin('reader', via);
      else pinAll([i], 'reader', via);
    };
    const clickVia = (e) => (e.detail === 0 ? 'key' : 'click');
    const pin = (id) => {
      const wanted = Array.isArray(id) ? id : id === null || id === undefined ? [] : [id];
      if (!wanted.length) {
        if (picked()) unpin('host', 'command');
        return true;
      }
      if (!many && wanted.length > 1) return false;
      if (store) {
        if (!wanted.every(isScalar)) return false;
        const list = [...new Set(wanted.map(String).reverse())].reverse();
        if (list.some((x) => ids.includes(x) && off(ids.indexOf(x)))) return false;
        const changed = store.set(list, { by: 'host', via: 'command' });
        if (changed) repaint();
        return changed !== false;
      }
      const found = wanted.map((x) => (ids ? ids.indexOf(String(x)) : -1));
      if (found.some((i) => i < 0 || off(i))) return false;
      pinAll([...new Set(found.reverse())].reverse(), 'host', 'command');
      return true;
    };
    const adds = (e) => e.shiftKey || e.ctrlKey || e.metaKey;
    const focusMark = (i, options) => {
      marks.forEach((el, j) => {
        el.tabIndex = j === i ? 0 : -1;
      });
      marks[i].focus(options);
    };
    const tabStop = () => marks.findIndex((el) => el.tabIndex === 0);
    const spoken = (f) =>
      [f.kicker, f.title, f.meta, markdown.plain(f.text), ...kpisOf(f).map(([label, value]) => `${label} ${value}`)]
        .filter(Boolean)
        .join('. ');

    marks.forEach((el, i) => {
      el.tabIndex = i === 0 ? 0 : -1;
      el.setAttribute('role', 'button');
      el.setAttribute('aria-label', spoken(facts[i]));
      if (off(i)) el.setAttribute('aria-disabled', 'true');
      el.addEventListener('mouseenter', () => {
        if (!keyboardInPanel()) show(i);
      });
      el.addEventListener('mouseleave', settle);
      el.addEventListener('pointerdown', () => {
        byPointer = true;
      });
      el.addEventListener('focus', () => {
        place.detailBack = undefined;
        if (!returning) show(i);
      });
      el.addEventListener('blur', (e) => {
        if (marks.includes(e.relatedTarget)) return;
        if (!panel.contains(e.relatedTarget)) settle();
        byPointer = false;
      });
      el.addEventListener('click', (e) => {
        if (many && adds(e)) document.getSelection()?.removeAllRanges();
        toggle(i, adds(e), clickVia(e));
      });
      el.addEventListener('keydown', (e) => {
        const last = marks.length - 1;
        let to = null;
        if (ARROWS[e.key]) to = beside(marks, i, e.key);
        else if (e.key === 'Home') to = 0;
        else if (e.key === 'End') to = last;
        else if (e.key === 'Escape') {
          if (e.isComposing || e.keyCode === 229) return;
          if (current >= 0 || picked()) {
            e.preventDefault();
            e.stopPropagation();
          }
          unpin('reader', 'key');
          return;
        } else if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          toggle(i, adds(e), 'key');
          return;
        }
        if (to === null) return;
        e.preventDefault();
        focusMark(to);
      });
    });

    const keyed = (e) => {
      if (marks.some((el) => el.contains(e.target))) byPointer = false;
    };
    ctx.root.addEventListener('keydown', keyed, true);

    const panelIn = (e) => {
      place.panelKeys = visible(e.target);
      if (current >= 0) place.detailBack = ids ? ids[current] : current;
    };
    const panelOut = (e) => {
      const { target, relatedTarget: to } = e;
      if (panel.contains(to) || marks.includes(to)) return;
      queueMicrotask(() => {
        if (!live || inPanel() || marks.includes(doc.activeElement) || (!to && !panel.contains(target))) return;
        place.detailBack = undefined;
        settle();
      });
    };
    const usedAbove = (e) => {
      const above = ctx.root.parentNode;
      const used = (later) => {
        if (later !== e) return;
        later.preventDefault();
        later.stopPropagation();
      };
      above?.addEventListener('keydown', used);
      setTimeout(() => above?.removeEventListener('keydown', used));
    };
    const markBack = () => {
      const was = ids ? ids.indexOf(place.detailBack) : (place.detailBack ?? -1);
      return [current, lead(), was, tabStop()].find((j) => j >= 0 && j < marks.length);
    };
    const panelKey = (e) => {
      if (e.key !== 'Escape' || e.isComposing || e.keyCode === 229) return;
      const back = markBack();
      if (back === undefined) return;
      usedAbove(e);
      returning = true;
      focusMark(back, { preventScroll: true });
      returning = false;
      if (back !== current) queueMicrotask(() => live && doc.activeElement === marks[back] && show(back));
    };
    panel.addEventListener('focusin', panelIn);
    panel.addEventListener('focusout', panelOut);
    panel.addEventListener('keydown', panelKey);

    const stopHearing = onOutside(ctx.root, (e) => {
      if (!picked() || marks.some((el) => el.contains(e.target)) || panel.contains(e.target)) return;
      if (outside === false && !ctx.root.contains(e.target)) return;
      unpin('reader', clickVia(e));
    });
    const watcher = new ResizeObserver(() => requestAnimationFrame(() => live && hold()));
    watcher.observe(panel);
    if (document.fonts?.status !== 'loaded') {
      document.fonts?.ready.then(() => {
        if (!live) return;
        heldWidth = 0;
        hold();
      });
    }
    ctx.cleanup(() => {
      live = false;
      watcher.disconnect();
      stopHearing();
      ctx.root.removeEventListener('keydown', keyed, true);
      panel.removeEventListener('focusin', panelIn);
      panel.removeEventListener('focusout', panelOut);
      panel.removeEventListener('keydown', panelKey);
      const focused = marks.indexOf(doc.activeElement);
      place.detail = { focused, pinned, showing: current, byPointer, inPanel: keyboardInPanel() };
      if (ids) place.detail.ids = { focused: ids[focused], pinned: pinned.map((j) => ids[j]), showing: ids[current] };
      if (store) Object.assign(place.detail.ids, { pinned: [], held: place.detail.ids.pinned });
    });

    hold();
    clear();
    const back = place.detail;
    place.detail = undefined;
    if (back && marks.length) {
      const last = marks.length - 1;
      const valid = (i) => (i >= 0 ? Math.min(i, last) : -1);
      const found = (which) => (back.ids && ids ? ids.indexOf(back.ids[which]) : valid(back[which]));
      byPointer = back.byPointer;
      pinned = store
        ? drawnPins()
        : back.ids && ids
          ? back.ids.pinned.map((id) => ids.indexOf(id)).filter((j) => j >= 0 && !off(j))
          : [...new Set(back.pinned.map(valid))].filter((j) => j >= 0 && !off(j));
      markPinned();
      const focused = found('focused') >= 0 ? found('focused') : valid(back.focused);
      if (focused >= 0) focusMark(focused, { preventScroll: true });
      const showing = found('showing');
      const gone = store && showing >= 0 && !pinned.includes(showing) && back.ids?.held?.includes(ids[showing]);
      if (gone) settle();
      else if (showing >= 0 && (pinned.includes(showing) || !off(showing))) show(showing);
      else if (pinned.length) show(lead());
      else if (focused >= 0) clear();
    } else {
      if (store) pinned = drawnPins();
      markPinned();
      if (store && pinned.length) show(lead());
    }
    if (back?.inPanel) {
      queueMicrotask(() => {
        if (!live || doc.activeElement !== doc.body) return;
        const to = markBack();
        if (to !== undefined) focusMark(to, { preventScroll: true });
      });
    }
    if (!store && back?.ids && back.ids.pinned.length !== pinned.length) announce('data');
    place.hostBy = undefined;
    drawn = true;
    return {
      clear: (via = 'key') => unpin('reader', via),
      showing: () => current >= 0,
      pin,
      pinned: () => {
        if (store) {
          const id = store.values.at(-1);
          if (id === undefined) return null;
          return { id, details: facts[ids.indexOf(id)] ?? recordOf(id), ids: store.values };
        }
        return pinned.length
          ? { id: ids ? ids[lead()] : null, details: facts[lead()], ids: ids ? pinned.map((j) => ids[j]) : [] }
          : null;
      },
    };
  }

  function detailGone(ctx, onPin) {
    const place = ctx.state;
    const held = place.detail?.ids?.pinned?.length > 0;
    if (held) {
      const hosts = Boolean(place.hostBy);
      onPin({
        by: hosts ? 'host' : 'data',
        via: hosts ? 'command' : null,
        from: place.detailLead ?? null,
        details: null,
        ids: [],
      });
    }
    place.detail = undefined;
    place.detailLead = null;
    place.hostBy = undefined;
    return held;
  }

  const HOVER_WAIT = 100;
  function hover(ctx, items, which) {
    ctx.state.hover ??= { said: null, want: null, timer: 0, last: Number.NEGATIVE_INFINITY };
    const place = ctx.state.hover;
    const emit = ctx.emit;
    const key = (v) => `${v.kind}\u0000${v.id}`;
    const send = () => {
      place.timer = 0;
      place.last = performance.now();
      if (!place.want || (place.said && key(place.said) === key(place.want))) return;
      place.said = place.want;
      emit('stagemap:hover', { ...place.want });
    };
    const want = (v) => {
      place.want = v;
      if (place.timer) return;
      const wait = v.id === null ? HOVER_WAIT : Math.max(0, place.last + HOVER_WAIT - performance.now());
      place.timer = setTimeout(send, wait);
    };
    const pointer = (e) => e.pointerType !== 'touch';
    for (const el of items.nodes()) {
      const at = which(datumOf(el));
      if (!at) continue;
      const here = { kind: at.kind, id: at.id === null || at.id === undefined ? null : String(at.id) };
      el.addEventListener('pointerenter', (e) => pointer(e) && want(here));
      el.addEventListener('pointerleave', (e) => {
        if (pointer(e) && place.want && key(place.want) === key(here)) want({ kind: here.kind, id: null });
      });
    }
  }

  function paragraphs(text) {
    if (text === null || text === undefined) return [];
    const words = String(text)
      .replace(/\r\n?/g, '\n')
      .replace(/\n\s*$/, '');
    if (!words) return [];
    if (!words.includes('\n')) return [Object.assign(document.createElement('p'), { textContent: words })];
    const out = [];
    let rows = null;
    for (const line of words.split('\n')) {
      const item = /^\s*- (.*)$/.exec(line);
      if (item) {
        if (!rows) {
          rows = document.createElement('ul');
          out.push(rows);
        }
        rows.append(Object.assign(document.createElement('li'), { textContent: item[1] }));
      } else if (line.trim()) {
        rows = null;
        out.push(Object.assign(document.createElement('p'), { textContent: line }));
      }
    }
    return out;
  }

  function slotWords(slot, text, name, how = {}) {
    const own = [...slot.children].find((c) => c.classList.contains(name)) ?? null;
    const hosts = [...slot.childNodes].some(
      (n) => n !== own && (n.nodeType === 1 || (n.nodeType === 3 && n.textContent.trim())),
    );
    if (hosts || !hasText(text)) {
      own?.remove();
      return null;
    }
    const box = own ?? Object.assign(document.createElement('div'), { className: name });
    markdown(box, text, how);
    if (!own) slot.append(box);
    return box;
  }

  let sanitiser = null;
  function setSanitizer(fn) {
    if (fn !== null && typeof fn !== 'function')
      throw new TypeError('stagemap.setSanitizer: give a function, or null to remove it');
    sanitiser = fn;
  }
  function html(el, text) {
    if (text === null || text === undefined) {
      el.replaceChildren();
      return;
    }
    try {
      if (!sanitiser) {
        el.innerHTML = String(text);
        return;
      }
      const clean = sanitiser(String(text));
      if (typeof clean === 'string') el.innerHTML = clean;
      else if ([1, 3, 11].includes(clean?.nodeType)) el.replaceChildren(clean);
      else {
        console.warn(
          'stagemap: the sanitiser gave back neither text nor an element, text or fragment node; nothing was inserted.',
        );
        el.replaceChildren();
      }
    } catch (e) {
      console.warn(
        `stagemap: ${sanitiser ? 'the sanitiser threw' : 'the HTML could not be inserted'}; nothing was inserted.`,
        e,
      );
      el.replaceChildren();
    }
  }

  const isTime = (s) => typeof s === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(s);
  const minutes = (hhmm) => {
    const [h, m] = hhmm.split(':').map(Number);
    return h * 60 + m;
  };
  const hhmm = (mins) => {
    if (!Number.isFinite(mins)) return '--:--';
    const m = ((Math.round(mins) % 1440) + 1440) % 1440;
    return `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
  };

  const num = (value) => (Number.isFinite(value) ? Number(value.toPrecision(12)) : value);

  function decimalParts(abs) {
    if (abs === 0) return { digits: '0', dot: 1 };
    const m = /^(\d+)(?:\.(\d+))?(?:[eE]([+-]?\d+))?$/.exec(String(abs));
    const raw = `${m[1]}${m[2] ?? ''}`;
    let dot = m[1].length + (m[3] ? Number(m[3]) : 0);
    let i = 0;
    while (i < raw.length && raw[i] === '0') i++;
    if (i === raw.length) return { digits: '0', dot: 1 };
    dot -= i;
    return { digits: raw.slice(i), dot };
  }

  function roundDecimalEven(digits, dot, places) {
    if (digits === '0') return { digits: '0', dot: 1 };
    const keepLen = dot + places;
    if (keepLen < 0) return { digits: '0', dot: 1 };
    if (keepLen >= digits.length) return { digits, dot };
    const first = digits[keepLen];
    const restNonZero = /[^0]/.test(digits.slice(keepLen + 1));
    const lastKept = keepLen === 0 ? 0 : Number(digits[keepLen - 1]);
    const roundUp = first > '5' || (first === '5' && (restNonZero || lastKept % 2 === 1));
    if (!roundUp) return keepLen === 0 ? { digits: '0', dot: 1 } : { digits: digits.slice(0, keepLen), dot };
    if (keepLen === 0) return { digits: '1', dot: 1 - places };
    const out = digits.slice(0, keepLen).split('');
    for (let i = out.length - 1; i >= 0; i--) {
      if (out[i] !== '9') {
        out[i] = String(Number(out[i]) + 1);
        return { digits: out.join(''), dot };
      }
      out[i] = '0';
    }
    return { digits: `1${out.join('')}`, dot: dot + 1 };
  }

  function formatDecimalParts(digits, dot, fixedDigits) {
    if (fixedDigits !== null) {
      if (digits === '0') return fixedDigits > 0 ? `0.${'0'.repeat(fixedDigits)}` : '0';
      let intPart = '0';
      let fracPart = '';
      if (dot <= 0) {
        fracPart = `${'0'.repeat(-dot)}${digits}`;
      } else if (dot >= digits.length) {
        intPart = `${digits}${'0'.repeat(dot - digits.length)}`;
      } else {
        intPart = digits.slice(0, dot);
        fracPart = digits.slice(dot);
      }
      if (fixedDigits === 0) return intPart;
      return `${intPart}.${fracPart.padEnd(fixedDigits, '0')}`;
    }
    const trimmed = digits.replace(/0+$/, '');
    if (!trimmed) return '0';
    if (dot < -5 || dot > 21) {
      const exp = dot - 1;
      const mant = trimmed.length > 1 ? `${trimmed[0]}.${trimmed.slice(1)}` : trimmed;
      return `${mant}e${exp >= 0 ? `+${exp}` : exp}`;
    }
    if (dot <= 0) return `0.${'0'.repeat(-dot)}${trimmed}`;
    if (dot >= trimmed.length) return `${trimmed}${'0'.repeat(dot - trimmed.length)}`;
    return `${trimmed.slice(0, dot)}.${trimmed.slice(dot)}`;
  }

  const DOUBLE_BUF = new ArrayBuffer(8);
  const DOUBLE_VIEW = new DataView(DOUBLE_BUF);

  function roundDoubleExactBigInt(abs, places) {
    if (abs === 0) return { digits: '0', dot: 1 };
    DOUBLE_VIEW.setFloat64(0, abs, false);
    const hi = DOUBLE_VIEW.getUint32(0, false);
    const lo = DOUBLE_VIEW.getUint32(4, false);
    const expBits = (hi >>> 20) & 0x7ff;
    const mant = (BigInt(hi & 0xfffff) << 32n) | BigInt(lo);
    const m = expBits === 0 ? mant : mant | (1n << 52n);
    const e = expBits === 0 ? -1074 : expBits - 1075;
    const shift = e + places;
    const numScaled = m * 5n ** BigInt(places);
    let q;
    if (shift >= 0) {
      q = numScaled << BigInt(shift);
    } else {
      const den = 1n << BigInt(-shift);
      q = numScaled / den;
      const twiceR = (numScaled % den) << 1n;
      if (twiceR > den || (twiceR === den && (q & 1n) === 1n)) q += 1n;
    }
    if (q === 0n) return { digits: '0', dot: 1 };
    const s = q.toString();
    return { digits: s, dot: s.length - places };
  }

  const FORMAT_NUMBER_KEYS = ['digits', 'percent'];
  function format_number(value, options) {
    let digits = null;
    let percent = false;
    if (given(options)) {
      if (!isObject(options)) {
        const id = 'format_number|options';
        if (!noted.has(id)) {
          noted.add(id);
          console.warn(`stagemap: format_number options must be an object, got ${kindOf(options)}.`);
        }
      } else {
        for (const [key, val] of Object.entries(options)) {
          if (!FORMAT_NUMBER_KEYS.includes(key)) {
            const id = `format_number|${key}`;
            if (!noted.has(id)) {
              noted.add(id);
              console.warn(
                `stagemap: format_number does not take ${quoted(key)}; it takes ${oneOf(FORMAT_NUMBER_KEYS)}${didYouMean(key, FORMAT_NUMBER_KEYS)}`,
              );
            }
          } else if (key === 'digits' && given(val)) {
            if (Number.isInteger(val) && val >= 0 && val <= 100) digits = val;
            else {
              const id = `format_number|digits|${String(val)}`;
              if (!noted.has(id)) {
                noted.add(id);
                const got = quoted(val);
                console.warn(`stagemap: format_number "digits" must be an integer from 0 to 100, got ${got}.`);
              }
            }
          } else if (key === 'percent' && given(val)) {
            if (typeof val === 'boolean') percent = val;
            else {
              const id = `format_number|percent|${String(val)}`;
              if (!noted.has(id)) {
                noted.add(id);
                console.warn(`stagemap: format_number "percent" must be true or false, got ${quoted(val)}.`);
              }
            }
          }
        }
      }
    }
    if (typeof value !== 'number' || !Number.isFinite(value)) return '';
    const neg = value < 0;
    const abs = Math.abs(value);
    let rounded;
    if (digits === null) {
      rounded = decimalParts(Number(abs.toPrecision(15)));
    } else {
      const places = digits + (percent ? 2 : 0);
      if (abs < 1e21 && places <= 40) {
        const exact = decimalParts(abs.toFixed(100));
        rounded = roundDecimalEven(exact.digits, exact.dot, places);
      } else {
        rounded = roundDoubleExactBigInt(abs, places);
      }
    }
    const shiftedDot = rounded.digits === '0' ? 1 : rounded.dot + (percent ? 2 : 0);
    const body = formatDecimalParts(rounded.digits, shiftedDot, digits);
    const isZero = /^0(?:\.0+)?$/.test(body);
    return `${neg && !isZero ? '-' : ''}${body}${percent ? '%' : ''}`;
  }

  const isObject = (value) => value !== null && typeof value === 'object' && !Array.isArray(value);
  const list = (value) => (Array.isArray(value) ? value : []);
  const asRows = (value) => (Array.isArray(value) ? value : isObject(value) ? [value] : []);
  const given = (value) => value !== null && value !== undefined;
  const hasText = (value) => typeof value === 'string' && value.trim() !== '';
  const isScalar = (value) => hasText(value) || Number.isFinite(value);

  const oneOf = (values) => values.map((v) => JSON.stringify(v)).join(', ');
  const quoted = (v) => {
    if (typeof v === 'string') return `"${v.length > 40 ? `${v.slice(0, 39)}…` : v}"`;
    return JSON.stringify(v) ?? typeof v;
  };
  const kindOf = (v) => {
    if (Array.isArray(v)) return 'a list';
    if (v === null) return 'null';
    return { object: 'an object', string: 'text', number: 'a number', boolean: 'true or false' }[typeof v] || 'a value';
  };
  function closest(word, known, most = 2) {
    const far = (a, b) => {
      let row = Array.from({ length: b.length + 1 }, (_, j) => j);
      for (let i = 1; i <= a.length; i++) {
        const next = [i];
        for (let j = 1; j <= b.length; j++)
          next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
        row = next;
      }
      return row[b.length];
    };
    let best = null;
    let distance = most + 1;
    for (const k of known) {
      const d = far(String(word).toLowerCase(), String(k).toLowerCase());
      if (d < distance) [best, distance] = [k, d];
    }
    return best;
  }
  const didYouMean = (word, known) => {
    const near = closest(word, known);
    return near === null ? '' : `; did you mean ${quoted(near)}?`;
  };

  const LENGTH_RULE = /^(0|(\d+(\.\d+)?|\.\d+)(px|rem|em|vh|vw|%))$|^var\(--[A-Za-z0-9_-]+\)$/;
  function cssLength(value) {
    if (typeof value === 'number') return Number.isFinite(value) && value >= 0 ? `${value}px` : null;
    if (typeof value !== 'string') return null;
    return LENGTH_RULE.test(value) ? value : null;
  }
  const NEAREST = Object.freeze({ cutoff: 0.6, max: 1 });
  function nearest(word, known) {
    if (typeof word !== 'string' || word === '' || !known || typeof known[Symbol.iterator] !== 'function') return [];
    const far = (a, b) => {
      let row = Array.from({ length: b.length + 1 }, (_, j) => j);
      for (let i = 1; i <= a.length; i++) {
        const next = [i];
        for (let j = 1; j <= b.length; j++)
          next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
        row = next;
      }
      return row[b.length];
    };
    return [...known]
      .map(String)
      .sort()
      .map((k) => [1 - far(word, k) / Math.max(word.length, k.length), k])
      .filter(([ratio]) => ratio >= NEAREST.cutoff)
      .sort((x, y) => y[0] - x[0])
      .slice(0, NEAREST.max)
      .map(([, k]) => k);
  }
  const iconHint = (name) => {
    const [near] = nearest(name, iconNames());
    return near === undefined ? '' : `; did you mean ${quoted(near)}?`;
  };

  const noted = new Set();
  function checkOptions(options, rules, who = 'a part', where = '"options"') {
    if (!given(options)) return [];
    if (!isObject(options)) return [`${where} must be an object`];
    const problems = [];
    const known = Object.keys(rules);
    for (const [key, value] of Object.entries(options)) {
      if (!Object.hasOwn(rules, key)) {
        const id = `${who}|${where}|${key}`;
        if (!noted.has(id)) {
          noted.add(id);
          console.warn(
            `stagemap: ${who}'s ${where} has ${quoted(key)}, which it doesn't take; ${known.length ? `it takes ${oneOf(known)}${didYouMean(key, known)}` : 'it takes no options'}`,
          );
        }
        continue;
      }
      if (!given(value)) continue;
      const problem = rules[key](value, key);
      if (problem) problems.push(problem);
    }
    return problems;
  }

  function wrap(text, max) {
    const lines = [];
    let line = '';
    for (const word of String(text).split(/\s+/).filter(Boolean)) {
      if (line && `${line} ${word}`.length > max) {
        lines.push(line);
        line = word;
      } else {
        line = line ? `${line} ${word}` : word;
      }
    }
    if (line) lines.push(line);
    return lines;
  }

  function placeFlags(items, { levels = 6, pole = 3, gap = 5, bounds = [0, Number.POSITIVE_INFINITY] } = {}) {
    const span = (it, flip) => (flip ? [it.x - it.w, it.x + pole] : [it.x - pole, it.x + it.w]);
    const fits = (it, flip) => {
      const [a, b] = span(it, flip);
      return a >= bounds[0] && b <= bounds[1];
    };
    const free = (taken, lo, hi) => taken.every(([a, b]) => hi + gap <= a || lo - gap >= b);

    const attempt = (order, firstTurn) => {
      const taken = { '-1': Array.from({ length: levels }, () => []), 1: Array.from({ length: levels }, () => []) };
      const out = new Map();
      let clashes = 0;
      let turn = firstTurn;
      for (const it of order) {
        const sides = turn++ % 2 === 0 ? [-1, 1] : [1, -1];
        const flips = [it.flip, !it.flip].filter((f) => fits(it, f));
        if (!flips.length) flips.push(it.flip);
        const top = it.priority ? 1 : levels;
        let spot = null;
        for (let level = 1; level <= top && !spot; level++) {
          for (const side of sides) {
            const clear = taken[side].slice(0, level - 1).every((l) => free(l, it.x - pole, it.x + pole));
            const flip = clear ? flips.find((f) => free(taken[side][level - 1], ...span(it, f))) : undefined;
            if (flip !== undefined) {
              spot = { side, level, flip };
              break;
            }
          }
        }
        if (!spot) {
          clashes++;
          spot = { side: sides[0], level: top, flip: flips[0] };
        }
        out.set(it, spot);
        taken[spot.side][spot.level - 1].push(span(it, spot.flip));
        const poleTo = it.priority ? levels : spot.level - 1;
        for (let l = it.priority ? 2 : 1; l <= poleTo; l++) taken[spot.side][l - 1].push([it.x - pole, it.x + pole]);
      }
      return { out, clashes, cost: clashes * 1000 + [...out.values()].reduce((n, v) => n + v.level, 0) };
    };

    const first = items.filter((i) => i.priority);
    const rest = items.filter((i) => !i.priority);
    const orders = [[...first, ...rest], [...first, ...[...rest].reverse()], items, [...items].reverse()];
    let best = null;
    for (const order of orders) {
      for (const turn of [0, 1]) {
        const r = attempt(order, turn);
        if (!best || r.cost < best.cost) best = r;
      }
    }
    for (const [it, spot] of best.out) Object.assign(it, spot);
    return best.clashes;
  }

  function machine({ initial, states, on, name = 'machine' } = {}) {
    if (!isObject(states) || !Object.hasOwn(states, initial)) {
      throw new TypeError(`stagemap.machine: give "states" and an "initial" state among them`);
    }
    for (const [s, steps] of Object.entries(states)) {
      for (const [step, to] of Object.entries(steps ?? {})) {
        if (!Object.hasOwn(states, to))
          throw new TypeError(`stagemap.machine: step "${step}" from "${s}" leads to "${to}", which is not a state`);
      }
    }
    let state = initial;
    const can = (step) => Object.hasOwn(states[state] ?? {}, step);
    const send = (step, info = {}) => {
      if (!can(step)) {
        console.warn(`stagemap ${name}: "${step}" is not a step from "${state}" (${stepsFrom(states[state])})`);
        return false;
      }
      const to = states[state][step];
      if (to === state) return null;
      const from = state;
      state = to;
      on?.({ ...info, from, to, step });
      return true;
    };
    return Object.freeze({
      get state() {
        return state;
      },
      can,
      send,
    });
  }
  const stepsFrom = (steps) => {
    const names = Object.keys(steps ?? {});
    return names.length ? `steps from here: ${oneOf(names)}` : 'no steps from here';
  };

  function hostStore() {
    const hidden = new Map();
    const reason = new Map();
    const badge = new Map();
    const busy = new Map();
    const label = new Map();
    const maps = [hidden, reason, badge];
    return {
      hidden,
      reason,
      badge,
      busy,
      label,
      keepOnly(ids) {
        const keep = new Set(ids);
        for (const m of [...maps, busy, label]) for (const id of [...m.keys()]) if (!keep.has(id)) m.delete(id);
      },
      rows(order) {
        return order
          .filter((id) => maps.some((m) => m.has(id)))
          .map((id) => ({
            id,
            hidden: hidden.has(id) ? hidden.get(id) : null,
            disabled: reason.has(id) ? reason.get(id) !== null : null,
            reason: reason.get(id) ?? null,
            badge: badge.has(id) ? badge.get(id) : null,
            badge_set: badge.has(id) ? true : null,
          }));
      },
    };
  }

  function collection(rows, { name = 'items', noun = 'item', keep = null } = {}) {
    const given_ = asRows(rows);
    const problems = [];
    const items = [];
    const byId = new Map();
    given_.forEach((row, i) => {
      const at = `${noun} ${i + 1} (in "${name}")`;
      if (!isObject(row)) {
        problems.push(`${at} must be an object`);
        return;
      }
      if (!isScalar(row.id)) {
        problems.push(`${at}: "id" is required, as text or a number`);
        return;
      }
      const id = String(row.id);
      if (byId.has(id)) {
        problems.push(`${at}: "id" ${quoted(id)} is used twice; ids must be unique`);
        return;
      }
      const words = (v) => (hasText(v) ? v : Number.isFinite(v) ? String(v) : null);
      const disabled = row.disabled === true;
      const item = {
        ...row,
        id,
        label: words(row.label),
        parent: isScalar(row.parent) ? String(row.parent) : null,
        group: words(row.group),
        hidden: row.hidden === true,
        disabled,
        reason: disabled && hasText(row.reason) ? row.reason : null,
      };
      byId.set(id, item);
      items.push(item);
    });
    const at = (item) =>
      `${noun} ${given_.findIndex((r) => isObject(r) && isScalar(r.id) && String(r.id) === item.id) + 1} (in "${name}")`;
    for (const item of items) {
      if (item.parent === null) continue;
      if (item.parent === item.id) {
        problems.push(`${at(item)}: "parent" is the item's own id (${quoted(item.id)}); name another item`);
        item.parent = null;
      } else if (!byId.has(item.parent)) {
        problems.push(`${at(item)}: "parent" is ${quoted(item.parent)}, which is not the id of any item`);
        item.parent = null;
      }
    }
    const safe = new Set();
    for (const item of items) {
      const chain = [item.id];
      const seen = new Set(chain);
      for (let up = item.parent; up !== null && !safe.has(up); up = byId.get(up).parent) {
        if (seen.has(up)) {
          const loop = [...chain.slice(chain.indexOf(up)), up];
          const start = byId.get(up);
          problems.push(
            `${at(start)}: "parent" makes a loop (${loop.map(quoted).join(' under ')}); an item cannot sit under itself`,
          );
          start.parent = null;
          break;
        }
        chain.push(up);
        seen.add(up);
      }
      for (const id of chain) safe.add(id);
    }
    const kids = new Map([[null, []]]);
    for (const item of items) {
      if (!kids.has(item.parent)) kids.set(item.parent, []);
      kids.get(item.parent).push(item);
    }
    const item = (id) => (isScalar(id) ? (byId.get(String(id)) ?? null) : null);
    const path = (id) => {
      const out = [];
      for (let t = item(id); t; t = t.parent === null ? null : byId.get(t.parent)) out.unshift(t.id);
      return out;
    };
    const changed = isObject(keep) && keep.host ? keep.host : hostStore();
    changed.keepOnly(items.map((t) => t.id));
    const hidden = (id) => {
      const t = item(id);
      return t ? (changed.hidden.has(t.id) ? changed.hidden.get(t.id) : t.hidden) : false;
    };
    const reason = (id) => {
      const t = item(id);
      if (!t) return null;
      return changed.reason.has(t.id) ? changed.reason.get(t.id) : t.disabled ? (t.reason ?? '') : null;
    };
    const badge = (id) => {
      const t = item(id);
      if (!t) return null;
      return changed.badge.has(t.id) ? changed.badge.get(t.id) : isScalar(t.badge) ? t.badge : null;
    };
    const wordsOrNull = (v) => (hasText(v) ? v : Number.isFinite(v) ? String(v) : null);
    const busy = (id) => {
      const t = item(id);
      if (!t) return false;
      return changed.busy.has(t.id) ? changed.busy.get(t.id) !== false : t.busy === true;
    };
    const busyLabel = (id) => {
      const t = item(id);
      if (!t || !busy(id)) return null;
      const set = changed.busy.get(t.id);
      return typeof set === 'string' ? set : wordsOrNull(t.busy_label);
    };
    const label = (id) => {
      const t = item(id);
      if (!t) return null;
      return changed.label.has(t.id) ? changed.label.get(t.id) : wordsOrNull(t.label);
    };
    const visible = (id) => {
      const p = path(id);
      return p.length > 0 && p.every((x) => !hidden(x));
    };
    const putBusy = (id, value) => {
      const t = item(id);
      if (!t) return false;
      const before = `${busy(t.id)}\u0000${busyLabel(t.id)}`;
      changed.busy.set(t.id, value);
      return before === `${busy(t.id)}\u0000${busyLabel(t.id)}` ? null : true;
    };
    const put = (map, id, value, now) => {
      const t = item(id);
      if (!t) return false;
      const before = now(t.id);
      map.set(t.id, value);
      return before === value ? null : true;
    };
    return Object.freeze({
      items: Object.freeze(items),
      problems: Object.freeze(problems),
      item,
      children: (id = null) => [...(kids.get(id === null ? null : String(id)) ?? [])],
      shown: (id = null) => (kids.get(id === null ? null : String(id)) ?? []).filter((t) => !hidden(t.id)),
      roots: () => [...kids.get(null)],
      path,
      depth: (id) => path(id).length,
      hidden,
      reason,
      badge,
      visible,
      open: (id) => visible(id) && reason(id) === null,
      show: (id) => put(changed.hidden, id, false, hidden),
      hide: (id) => put(changed.hidden, id, true, hidden),
      disable: (id, why) => (hasText(why) ? put(changed.reason, id, why, reason) : false),
      enable: (id) => put(changed.reason, id, null, reason),
      busy,
      busyLabel,
      setBusy: (id, words = null) =>
        words === null || words === undefined || typeof words === 'string' || Number.isFinite(words)
          ? putBusy(id, wordsOrNull(words) ?? true)
          : false,
      clearBusy: (id) => putBusy(id, false),
      label,
      setLabel: (id, words = null) => {
        const t = item(id);
        if (!t) return false;
        if (words !== null && words !== undefined && typeof words !== 'string' && !Number.isFinite(words)) return false;
        const before = label(t.id);
        const next = wordsOrNull(words);
        if (next === null) changed.label.delete(t.id);
        else changed.label.set(t.id, next);
        return before === label(t.id) ? null : true;
      },
      setBadge: (id, value) => (value === null || isScalar(value) ? put(changed.badge, id, value, badge) : false),
      changes: () => changed.rows(items.map((t) => t.id)),
      host: changed,
    });
  }

  function selection({ choosable = () => true, on, value = null, fallback = null, multiple = false } = {}) {
    const text = (v) => (isScalar(v) ? String(v) : null);
    const listOf = (v) => {
      const out = [...new Set((Array.isArray(v) ? v : [v]).map(text).filter((x) => x !== null))];
      return multiple ? out : out.slice(-1);
    };
    let picked = multiple ? listOf(value) : isScalar(value) ? [String(value)] : [];
    const lead = () => picked.at(-1) ?? null;
    const change = (next, info) => {
      if (next.length === picked.length && next.every((x, i) => x === picked[i])) return null;
      const from = lead();
      const added = next.filter((x) => !picked.includes(x));
      const removed = picked.filter((x) => !next.includes(x));
      picked = next;
      const to = lead();
      on?.(multiple ? { ...info, from, to, values: [...picked], added, removed } : { ...info, from, to });
      return true;
    };
    return Object.freeze({
      get value() {
        return lead();
      },
      get values() {
        return [...picked];
      },
      select(id, info = {}) {
        if (!isScalar(id)) return id === null ? change([], info) : false;
        const to = String(id);
        if (!picked.includes(to) && !choosable(to)) return false;
        return change(multiple ? [...picked.filter((x) => x !== to), to] : [to], info);
      },
      toggle(id, info = {}) {
        if (!isScalar(id)) return false;
        const to = String(id);
        if (picked.includes(to))
          return change(
            picked.filter((x) => x !== to),
            info,
          );
        if (!choosable(to)) return false;
        return change(multiple ? [...picked, to] : [to], info);
      },
      set(ids, info = {}) {
        const given_ = ids === null || ids === undefined ? [] : Array.isArray(ids) ? ids : [ids];
        if (!given_.every(isScalar)) return false;
        const next = [...new Set(given_.map(String))];
        if (!multiple && next.length > 1) return false;
        if (next.some((x) => !picked.includes(x) && !choosable(x))) return false;
        return change(next, info);
      },
      clear: (info = {}) => change([], info),
      recheck(info = {}) {
        if (picked.every(choosable)) return null;
        if (multiple) return change(picked.filter(choosable), info);
        const next = fallback ? fallback() : null;
        return change(isScalar(next) && choosable(String(next)) ? [String(next)] : [], info);
      },
      quiet(id) {
        picked = listOf(id);
      },
    });
  }

  function disclosure({ open = false, on, name = 'disclosure' } = {}) {
    const m = machine({
      name,
      initial: open ? 'open' : 'closed',
      states: {
        closed: { open: 'open', close: 'closed', toggle: 'open' },
        open: { open: 'open', close: 'closed', toggle: 'closed' },
      },
      on: (c) => {
        if (!c.quiet) on?.({ ...c, from: c.from === 'open', to: c.to === 'open' });
      },
    });
    return Object.freeze({
      get value() {
        return m.state === 'open';
      },
      open: (info) => m.send('open', info),
      close: (info) => m.send('close', info),
      toggle: (info) => m.send('toggle', info),
      set: (value, info) => m.send(value ? 'open' : 'close', info),
      quiet(value) {
        if (Boolean(value) !== (m.state === 'open')) m.send(value ? 'open' : 'close', { quiet: true });
      },
    });
  }

  const stacks = new WeakMap();
  function layerStack(doc = document) {
    const at = doc?.nodeType === 9 ? doc : document;
    if (!stacks.has(at)) {
      const list = [];
      stacks.set(
        at,
        Object.freeze({
          push(layer) {
            if (!list.includes(layer)) list.push(layer);
            return list.indexOf(layer);
          },
          remove(layer) {
            const i = list.indexOf(layer);
            if (i >= 0) list.splice(i, 1);
            return i;
          },
          index: (layer) => list.indexOf(layer),
          get layers() {
            return [...list];
          },
          close(layer, info = {}) {
            if (!list.includes(layer)) return false;
            for (const above of list.slice(list.indexOf(layer) + 1).reverse()) {
              if (list.includes(above)) above.close({ ...info, reason: 'below' });
            }
            layer.close(info);
            return true;
          },
        }),
      );
    }
    return stacks.get(at);
  }

  function hostItems(ctx, rowsOf) {
    if (!ctx.state.hostItems) ctx.state.hostItems = hostStore();
    const mine = ctx.state.hostItems;
    const rows = () => {
      const list = asRows(rowsOf()).filter((r) => isObject(r) && isScalar(r.id));
      mine.keepOnly(list.map((r) => String(r.id)));
      return list;
    };
    const find = (id) => rows().find((r) => String(r.id) === String(id));
    const view = (r) => {
      const id = String(r.id);
      const hidden = mine.hidden.has(id) ? mine.hidden.get(id) : r.hidden === true;
      const reason = mine.reason.has(id)
        ? mine.reason.get(id)
        : r.disabled === true && hasText(r.reason)
          ? r.reason
          : null;
      const disabled = mine.reason.has(id) ? reason !== null : r.disabled === true;
      return { hidden, disabled, reason: disabled ? (reason ?? 'Not available') : null };
    };
    const apply = (list) => {
      rows();
      return asRows(list).map((r) => (isObject(r) && isScalar(r.id) ? { ...r, ...view(r) } : r));
    };
    const idOf = (value) => {
      if (isScalar(value)) return String(value);
      if (!isObject(value)) return undefined;
      const all = ids(value);
      return all.length === 1 ? all[0] : undefined;
    };
    const change = (value, set) => {
      const id = idOf(value);
      const row = id === undefined ? undefined : find(id);
      if (!row) {
        console.warn(`stagemap: no item with the id ${JSON.stringify(value) ?? String(value)} to change.`);
        return false;
      }
      const before = JSON.stringify(view(row));
      set(String(row.id));
      if (JSON.stringify(view(row)) !== before) {
        ctx.state.hostBy = true;
        ctx.redraw();
      }
      return true;
    };
    return {
      apply,
      state: () => {
        const list = rows();
        return {
          hidden: list.filter((r) => view(r).hidden).map((r) => String(r.id)),
          disabled: list.filter((r) => view(r).disabled).map((r) => String(r.id)),
          host_changes: mine.rows(list.map((r) => String(r.id))),
        };
      },
      hide: (value) => change(value, (id) => mine.hidden.set(id, true)),
      show: (value) => change(value, (id) => mine.hidden.set(id, false)),
      enable: (value) => change(value, (id) => mine.reason.set(id, null)),
      disable(value) {
        const reason = isObject(value) ? value.reason : null;
        if (!hasText(reason)) {
          console.warn('stagemap: "disable" needs a "reason", as text: the reader is told why');
          return false;
        }
        return change(value, (id) => mine.reason.set(id, reason));
      },
    };
  }
  const ADDED_ICONS = new Map();
  const ICON_NAME = /^[a-z0-9]+(-[a-z0-9]+)*$/;
  const ICON_ATTRS = ['viewBox', 'fill', 'stroke', 'stroke-width', 'stroke-linecap', 'stroke-linejoin'];
  const ICON_SHAPES = new Set(['g', 'path', 'circle', 'ellipse', 'line', 'polyline', 'polygon', 'rect']);
  const ICON_SHAPE_ATTRS = new Set([
    'd',
    'cx',
    'cy',
    'r',
    'rx',
    'ry',
    'x',
    'y',
    'x1',
    'y1',
    'x2',
    'y2',
    'width',
    'height',
    'points',
    'transform',
    'fill',
    'fill-rule',
    'fill-opacity',
    'clip-rule',
    'stroke',
    'stroke-width',
    'stroke-linecap',
    'stroke-linejoin',
    'stroke-opacity',
    'stroke-miterlimit',
    'opacity',
  ]);
  const safeIconValue = (v) => !/url\s*\(|:|expression|[<>]/i.test(v);
  const iconCopy = (src) => {
    const name = src.localName;
    if (src.namespaceURI !== SVG_NS || !ICON_SHAPES.has(name)) return null;
    const out = document.createElementNS(SVG_NS, name);
    for (const a of src.attributes) {
      if (!a.namespaceURI && ICON_SHAPE_ATTRS.has(a.name) && safeIconValue(a.value)) out.setAttribute(a.name, a.value);
    }
    for (const kid of src.children) {
      const copy = iconCopy(kid);
      if (copy) out.append(copy);
    }
    return out;
  };
  function addIcon(name, svg) {
    if (typeof name !== 'string' || !ICON_NAME.test(name)) {
      console.warn(`stagemap.addIcon: the name must be lower-case words joined with "-", not ${quoted(name)}`);
      return false;
    }
    if (Object.hasOwn(ICONS, name) || ADDED_ICONS.has(name)) {
      console.warn(`stagemap.addIcon: an icon named "${name}" is already there`);
      return false;
    }
    const doc = typeof svg === 'string' ? new DOMParser().parseFromString(svg.trim(), 'image/svg+xml') : null;
    const el = doc?.documentElement;
    if (!el || el.localName !== 'svg' || el.namespaceURI !== SVG_NS || doc.getElementsByTagName('parsererror').length) {
      console.warn(`stagemap.addIcon: "${name}" needs one <svg> element as text, with xmlns="${SVG_NS}"`);
      return false;
    }
    const nodes = [...el.children].map(iconCopy).filter(Boolean);
    if (!nodes.length) {
      console.warn(
        `stagemap.addIcon: "${name}" has no shapes (path, circle, ellipse, line, polyline, polygon, rect, g)`,
      );
      return false;
    }
    const attrs = {};
    for (const a of ICON_ATTRS) {
      const v = el.getAttribute(a) ?? (a === 'viewBox' ? el.getAttribute('viewbox') : null);
      if (v !== null && safeIconValue(v)) attrs[a] = v;
    }
    if (attrs.fill && attrs.fill !== 'none' && !attrs.stroke) attrs.stroke = 'none';
    ADDED_ICONS.set(name, { nodes, attrs });
    return true;
  }
  const iconNames = () => Object.freeze([...Object.keys(ICONS), ...ADDED_ICONS.keys()]);

  const MD_ESCAPABLE = '!"#$%&\'()*+,-./:;<=>?@[\\]^_`{|}~';
  const MD_LINK_PREFIXES = ['http://', 'https://', 'mailto:'];
  const MD_LINK_BLANK = ['http://', 'https://'];
  const MD_LINK_SCHEMES = ['http', 'https', 'mailto'];
  const MD_LINK_REL = 'noopener noreferrer';
  const MD_NOTE_EXCLUDED = ' \t\\`*[]^';
  const MD_NOTE_ATTRIBUTE = 'data-sm-note';
  const MD_BULLET = /^[-*+] /;
  const MD_ORDERED = /^([0-9]{1,9})\. /;
  const MD_PICKABLE =
    'button, [role="button"], [role="option"], [role="tab"], [role="menuitem"], [role="tooltip"], .sm-item';
  const mdSpace = (c) => c === ' ' || c === '\t';
  const mdTrim = (t) => t.replace(/^[ \t]+|[ \t]+$/g, '');
  const mdLower = (t) => t.replace(/[A-Z]/g, (c) => String.fromCharCode(c.charCodeAt(0) + 32));
  const mdStarts = (t, prefixes) => prefixes.some((p) => mdLower(t).startsWith(p));

  function mdBlocks(text) {
    const out = [];
    let para = null;
    let items = null;
    let blank = false;
    const endPara = () => {
      if (para) out.push(['p', para.join(' ')]);
      para = null;
    };
    const endList = () => {
      if (items) out.push([items[0], items[1], items[2].map((i) => i.join(' '))]);
      items = null;
    };
    for (const line of text.split(/\r\n|\r|\n/)) {
      if (!mdTrim(line)) {
        endPara();
        blank = true;
        continue;
      }
      const bullet = MD_BULLET.exec(line);
      const ordered = bullet ? null : MD_ORDERED.exec(line);
      if (bullet || ordered) {
        endPara();
        const kind = bullet ? 'ul' : 'ol';
        if (items && items[0] !== kind) endList();
        if (!items) items = [kind, ordered ? Number(ordered[1]) : 1, []];
        const words = mdTrim(line.slice((bullet ?? ordered)[0].length));
        items[2].push(words ? [words] : []);
      } else if (items && !blank) items[2][items[2].length - 1].push(mdTrim(line));
      else {
        endList();
        para = [...(para ?? []), mdTrim(line)];
      }
      blank = false;
    }
    endPara();
    endList();
    return out;
  }

  function mdEscaped(s) {
    const out = new Array(s.length).fill(false);
    for (let i = 0; i < s.length; ) {
      if (s[i] === '\\' && i + 1 < s.length && MD_ESCAPABLE.includes(s[i + 1])) {
        out[i + 1] = true;
        i += 2;
      } else i += 1;
    }
    return out;
  }

  function mdNext(s, escaped, char, inCode) {
    const next = new Array(s.length + 1).fill(-1);
    for (let i = s.length - 1; i >= 0; i -= 1) next[i] = s[i] === char && !escaped[i] && !inCode[i] ? i : next[i + 1];
    return next;
  }

  function mdRuns(s) {
    const runs = new Map();
    for (let i = 0; i < s.length; ) {
      if (s[i] !== '`') {
        i += 1;
        continue;
      }
      let j = i;
      while (j < s.length && s[j] === '`') j += 1;
      if (!runs.has(j - i)) runs.set(j - i, []);
      runs.get(j - i).push(i);
      i = j;
    }
    return runs;
  }

  function mdCodeMask(s, runs) {
    const inCode = new Array(s.length).fill(false);
    const pointer = new Map();
    for (let i = 0; i < s.length; ) {
      if (s[i] === '\\' && i + 1 < s.length && MD_ESCAPABLE.includes(s[i + 1])) i += 2;
      else if (s[i] === '`') {
        let j = i;
        while (j < s.length && s[j] === '`') j += 1;
        const starts = runs.get(j - i) ?? [];
        let p = pointer.get(j - i) ?? 0;
        while (p < starts.length && starts[p] < j) p += 1;
        pointer.set(j - i, p);
        if (p < starts.length) {
          const end = starts[p] + (j - i);
          inCode.fill(true, i, end);
          i = end;
        } else i = j;
      } else i += 1;
    }
    return inCode;
  }

  const mdCode = (raw) =>
    raw.length >= 2 && raw[0] === ' ' && raw.at(-1) === ' ' && /[^ ]/.test(raw) ? raw.slice(1, -1) : raw;

  function mdUnescape(raw) {
    let out = '';
    for (let i = 0; i < raw.length; ) {
      if (raw[i] === '\\' && i + 1 < raw.length && MD_ESCAPABLE.includes(raw[i + 1])) {
        out += raw[i + 1];
        i += 2;
      } else out += raw[i++];
    }
    return out;
  }

  function mdNoteEnd(s, i) {
    if (s[i + 1] !== '^') return -1;
    let j = i + 2;
    while (j < s.length && !MD_NOTE_EXCLUDED.includes(s[j])) j += 1;
    return j > i + 2 && s[j] === ']' ? j : -1;
  }

  function mdInline(s, links = true, notes = true) {
    const tokens = [];
    let buf = '';
    const escaped = mdEscaped(s);
    const runs = mdRuns(s);
    const inCode = links ? mdCodeMask(s, runs) : null;
    const closeBracket = links ? mdNext(s, escaped, ']', inCode) : null;
    const closeParen = links ? mdNext(s, escaped, ')', inCode) : null;
    const pointer = new Map();
    const flush = () => {
      if (buf) tokens.push(['text', buf]);
      buf = '';
    };
    const linkAt = (i) => {
      const j = closeBracket[i + 1];
      if (j === -1 || j + 1 >= s.length || s[j + 1] !== '(') return null;
      const k = closeParen[j + 2];
      if (k === -1) return null;
      const raw = s.slice(j + 2, k);
      return raw && !/[ \t]/.test(raw) ? [j, k] : null;
    };
    const n = s.length;
    for (let i = 0; i < n; ) {
      const c = s[i];
      if (c === '\\' && i + 1 < n && MD_ESCAPABLE.includes(s[i + 1])) {
        buf += s[i + 1];
        i += 2;
      } else if (c === '`') {
        let j = i;
        while (j < n && s[j] === '`') j += 1;
        const starts = runs.get(j - i) ?? [];
        let p = pointer.get(j - i) ?? 0;
        while (p < starts.length && starts[p] < j) p += 1;
        pointer.set(j - i, p);
        if (p < starts.length) {
          flush();
          tokens.push(['code', mdCode(s.slice(j, starts[p]))]);
          i = starts[p] + (j - i);
        } else {
          buf += s.slice(i, j);
          i = j;
        }
      } else if (c === '[' && links && notes && mdNoteEnd(s, i) !== -1) {
        const end = mdNoteEnd(s, i);
        flush();
        tokens.push(['note', s.slice(i + 2, end)]);
        i = end + 1;
      } else if (c === '[' && links && !(i > 0 && s[i - 1] === '!' && !escaped[i - 1]) && linkAt(i)) {
        const [j, k] = linkAt(i);
        const raw = s.slice(j + 2, k);
        flush();
        tokens.push(['link', mdUnescape(raw), mdInline(s.slice(i + 1, j), false), mdStarts(raw, MD_LINK_PREFIXES)]);
        i = k + 1;
      } else if (c === '*') {
        let j = i;
        while (j < n && s[j] === '*') j += 1;
        if (j - i > 3) buf += s.slice(i, j);
        else {
          flush();
          tokens.push({ count: j - i, canOpen: j < n && !mdSpace(s[j]), canClose: i > 0 && !mdSpace(s[i - 1]) });
        }
        i = j;
      } else {
        buf += c;
        i += 1;
      }
    }
    flush();
    return mdEmphasis(tokens);
  }

  function mdJoin(pieces) {
    const joined = [];
    for (const p of pieces) {
      if (p[0] === 'text' && joined.at(-1)?.[0] === 'text')
        joined[joined.length - 1] = ['text', joined.at(-1)[1] + p[1]];
      else if (p[0] !== 'text' || p[1]) joined.push(p);
    }
    return joined;
  }

  function mdEmphasis(tokens) {
    const stack = [];
    const tops = { em: [], strong: [] };
    const close = (kind) => {
      const pos = tops[kind].at(-1);
      for (const mark of stack.slice(pos + 1)) {
        mark[1] = 'text';
        tops[mark[0]].pop();
      }
      stack.length = pos + 1;
      stack.pop()[1] = 'closed';
      tops[kind].pop();
    };
    for (const tok of tokens) {
      if (Array.isArray(tok)) continue;
      const closed = [];
      if (tok.canClose) {
        const wants =
          tok.count === 3
            ? ['em', 'strong'].filter((k) => tops[k].length).sort((a, b) => tops[b].at(-1) - tops[a].at(-1))
            : [tok.count === 1 ? 'em' : 'strong'];
        for (const kind of wants) {
          if (tops[kind].length) {
            close(kind);
            closed.push(kind);
          }
        }
      }
      if (closed.length) {
        const used = closed.reduce((sum, k) => sum + (k === 'strong' ? 2 : 1), 0);
        tok.pieces = [
          ...closed.map((k) => ['close', k]),
          ...(tok.count > used ? [['text', '*'.repeat(tok.count - used)]] : []),
        ];
      } else if (tok.canOpen) {
        tok.opened = { 1: ['em'], 2: ['strong'], 3: ['em', 'strong'] }[tok.count].map((kind) => {
          const mark = [kind, 'open'];
          stack.push(mark);
          tops[kind].push(stack.length - 1);
          return mark;
        });
      } else tok.pieces = [['text', '*'.repeat(tok.count)]];
    }
    for (const mark of stack) mark[1] = 'text';
    const out = [];
    for (const tok of tokens) {
      if (Array.isArray(tok)) out.push(tok);
      else if (tok.opened)
        for (const [kind, state] of tok.opened)
          out.push(state === 'closed' ? ['open', kind] : ['text', kind === 'strong' ? '**' : '*']);
      else out.push(...tok.pieces);
    }
    return mdJoin(out);
  }

  const mdPlain = (pieces) =>
    pieces.map((p) => (p[0] === 'text' || p[0] === 'code' ? p[1] : p[0] === 'link' ? mdPlain(p[2]) : '')).join('');

  function mdLink(href, at) {
    const a = document.createElement('a');
    a.setAttribute('href', href);
    a.setAttribute('rel', MD_LINK_REL);
    if (mdStarts(href, MD_LINK_BLANK)) a.setAttribute('target', '_blank');
    a.addEventListener('click', (e) => {
      e.stopPropagation();
      const root = a.closest('[data-stagemap-visual]');
      const detail = stamp(
        {
          href,
          by: 'reader',
          field: at.field,
          id: at.id,
          part: root?.dataset.stagemapVisual ?? null,
          name: root?.dataset.stagemapName ?? null,
        },
        a.ownerDocument,
      );
      (root ?? a).dispatchEvent(new CustomEvent('stagemap:link', { bubbles: true, detail }));
    });
    return a;
  }

  function mdScheme(href, words, at) {
    const found = /^([a-z][a-z0-9]*):/.exec(mdLower(href));
    if (!found || MD_LINK_SCHEMES.includes(found[1])) return null;
    if (!at.schemes || !Object.hasOwn(at.schemes, found[1]) || typeof at.schemes[found[1]] !== 'function') return null;
    try {
      const node = at.schemes[found[1]]({
        href,
        rest: href.slice(found[1].length + 1),
        words,
        field: at.field,
        id: at.id,
      });
      return node instanceof Node ? node : null;
    } catch {
      return null;
    }
  }

  function mdNodes(pieces, at) {
    const out = [];
    const open = [];
    const into = () => open.at(-1) ?? null;
    const add = (node) => (into() ? into().append(node) : out.push(node));
    for (const p of pieces) {
      if (p[0] === 'text') add(document.createTextNode(p[1]));
      else if (p[0] === 'code') add(Object.assign(document.createElement('code'), { textContent: p[1] }));
      else if (p[0] === 'open') {
        const el = document.createElement(p[1]);
        add(el);
        open.push(el);
      } else if (p[0] === 'close') open.pop();
      else if (p[0] === 'note') {
        const span = document.createElement('span');
        span.setAttribute(MD_NOTE_ATTRIBUTE, p[1]);
        span.textContent = `[^${p[1]}]`;
        add(span);
      } else if (p[3] && !at.words) {
        const a = mdLink(p[1], at);
        a.append(...mdNodes(p[2], at));
        add(a);
      } else {
        const words = mdNodes(p[2], at);
        const drawn = p[3] || at.words ? null : mdScheme(p[1], words, at);
        for (const node of drawn ? [drawn] : words) add(node);
      }
    }
    return out;
  }

  function markdown(el, text, { inline = false, field = null, id = null, notes = true, schemes = null } = {}) {
    const at = {
      field: field ?? null,
      id: id === null || id === undefined ? null : String(id),
      words: Boolean(el.closest?.(MD_PICKABLE)),
      schemes: schemes !== null && typeof schemes === 'object' ? schemes : null,
    };
    const read = notes !== false;
    el.classList.toggle('sm-md', !inline);
    el.classList.toggle('sm-md-inline', !!inline);
    if (text === null || text === undefined) {
      el.replaceChildren();
      return el;
    }
    const parts = mdBlocks(String(text));
    if (inline) {
      const pieces = [];
      for (const b of parts) {
        const marker = (i) => (b[0] === 'ul' ? '-' : `${b[1] + i}.`);
        const lines = b[0] === 'p' ? [b[1]] : b[2].map((item, i) => `${marker(i)} ${item}`.replace(/ +$/, ''));
        for (const line of lines) {
          if (pieces.length) pieces.push(['text', ' ']);
          for (const piece of mdInline(line, true, read)) pieces.push(piece);
        }
      }
      el.replaceChildren(...mdNodes(mdJoin(pieces), at));
      return el;
    }
    const nodes = parts.map((b) => {
      if (b[0] === 'p') {
        const p = document.createElement('p');
        p.append(...mdNodes(mdInline(b[1], true, read), at));
        return p;
      }
      const list = document.createElement(b[0]);
      if (b[0] === 'ol' && b[1] !== 1) list.setAttribute('start', String(b[1]));
      for (const item of b[2]) {
        const li = document.createElement('li');
        li.append(...mdNodes(mdInline(item, true, read), at));
        list.append(li);
      }
      return list;
    });
    el.replaceChildren(...nodes);
    return el;
  }

  const MD_MARKS = ['\\', '`', '*', '[', ']'];
  markdown.escape = (text) => {
    if (text === null || text === undefined) return '';
    let out = String(text).replace(/\s*[\r\n]\s*/g, ' ');
    out = Array.from(out, (c) => (MD_MARKS.includes(c) ? `\\${c}` : c)).join('');
    const ordered = MD_ORDERED.exec(out);
    if (ordered) return `${ordered[1]}\\${out.slice(ordered[1].length)}`;
    return MD_BULLET.test(out) ? `\\${out}` : out;
  };

  markdown.plain = (text, { notes = true } = {}) => {
    if (text === null || text === undefined) return '';
    const words = [];
    for (const b of mdBlocks(String(text))) {
      if (b[0] === 'p') words.push(mdPlain(mdInline(b[1], true, notes !== false)));
      else for (const item of b[2]) words.push(mdPlain(mdInline(item, true, notes !== false)));
    }
    return words.join(' ');
  };
  Object.freeze(markdown);
  const MOTION_SPEEDS = ['off', 'fast', 'normal', 'slow'];
  const MOTION_TYPES = ['smooth', 'snappy', 'spring', 'fade'];
  const MOTION_NUMBER_TO_SCALE = (n) => n;
  const MOTION_MAX = 5;
  const reducedQuery = () => matchMedia('(prefers-reduced-motion: reduce)');

  const motionToken = (el, name) => getComputedStyle(el).getPropertyValue(name).trim();
  const motionNumber = (el, name, fallback) => {
    const n = Number.parseFloat(motionToken(el, name));
    return Number.isFinite(n) ? n : fallback;
  };
  const motionScale = (el = document.documentElement) => motionNumber(el, '--stagemap-motion-scale', 1);

  let pageScale = null;
  function pageMotionScale() {
    if (pageScale === null) {
      pageScale = motionScale();
      Promise.resolve().then(() => {
        pageScale = null;
      });
    }
    return pageScale;
  }

  function motion(settings, root) {
    const el = root ?? document.documentElement;
    if (settings !== undefined && settings !== null) {
      if (!isObject(settings)) console.warn('stagemap.motion: give { speed, type } (or nothing to read the setting).');
      else {
        if ('speed' in settings) setMotionSpeed(el, settings.speed);
        if ('type' in settings) setMotionType(el, settings.type);
      }
    }
    const attr = el.getAttribute('data-stagemap-motion-speed');
    const speed =
      attr !== null && attr !== '' && Number.isFinite(Number(attr))
        ? Number(attr)
        : motionToken(el, '--stagemap-motion-speed') || 'normal';
    return {
      speed,
      type: motionToken(el, '--stagemap-motion-type') || 'smooth',
      scale: motionScale(el),
      reduced: reducedQuery().matches,
    };
  }
  function setMotionSpeed(el, value) {
    el.style.removeProperty('--stagemap-motion-scale');
    if (value === null) {
      el.removeAttribute('data-stagemap-motion-speed');
      return;
    }
    if (MOTION_SPEEDS.includes(value)) {
      el.setAttribute('data-stagemap-motion-speed', value);
      return;
    }
    const n = typeof value === 'string' && value.trim() !== '' ? Number(value) : value;
    if (typeof n !== 'number' || !Number.isFinite(n) || n < 0) {
      console.warn(
        `stagemap.motion: speed must be ${MOTION_SPEEDS.map((s) => `"${s}"`).join(', ')} or a number from 0 to ${MOTION_MAX}; kept the old value.`,
      );
      return;
    }
    const kept = Math.min(n, MOTION_MAX);
    if (kept !== n) console.warn(`stagemap.motion: speed ${n} is above ${MOTION_MAX}; using ${MOTION_MAX}.`);
    if (kept === 0) {
      el.setAttribute('data-stagemap-motion-speed', 'off');
      return;
    }
    el.setAttribute('data-stagemap-motion-speed', String(kept));
    el.style.setProperty('--stagemap-motion-scale', String(MOTION_NUMBER_TO_SCALE(kept)));
    el.style.setProperty('--stagemap-motion-play', 'running');
  }
  function setMotionType(el, value) {
    if (value === null) el.removeAttribute('data-stagemap-motion-type');
    else if (MOTION_TYPES.includes(value)) el.setAttribute('data-stagemap-motion-type', value);
    else
      console.warn(
        `stagemap.motion: type must be ${MOTION_TYPES.map((s) => `"${s}"`).join(', ')}; kept the old value.`,
      );
  }

  const motionRules = Object.freeze({
    motion_speed: (v) =>
      MOTION_SPEEDS.includes(v) ||
      ((typeof v === 'string' ? v.trim() !== '' : typeof v === 'number') &&
        Number.isFinite(Number(v)) &&
        Number(v) >= 0 &&
        Number(v) <= MOTION_MAX)
        ? ''
        : `"options.motion_speed" must be ${MOTION_SPEEDS.join(', ')} or a number from 0 to ${MOTION_MAX}`,
    motion_type: (v) =>
      MOTION_TYPES.includes(v) ? '' : `"options.motion_type" must be one of ${MOTION_TYPES.join(', ')}`,
  });
  const motionOwn = new WeakMap();
  function applyMotionOptions(root, data) {
    const options = isObject(data) && isObject(data.options) ? data.options : null;
    const had = motionOwn.get(root);
    if (!options && !had) return;
    const now = new Set();
    for (const [key, name] of [
      ['motion_speed', 'speed'],
      ['motion_type', 'type'],
    ]) {
      const value = options?.[key];
      if (given(value)) {
        now.add(name);
        if (motionRules[key](value) === '') motion({ [name]: value }, root);
      } else if (had?.has(name)) motion({ [name]: null }, root);
    }
    motionOwn.set(root, now);
  }

  const livePresence = new Set();
  function presence(
    el,
    {
      open = false,
      axis = 'fade',
      side = 'left',
      rise = 6,
      distance = 16,
      scale = 1,
      inner = null,
      show,
      hide,
      shown: isShown,
      backdrop = false,
      exit = 'ghost',
    } = {},
  ) {
    let target = Boolean(open);
    let running = [];
    let primed = null;
    let current = null;
    const phase = machine({
      name: 'presence',
      initial: 'idle',
      states: {
        idle: { enter: 'entering', leave: 'leaving', settle: 'idle' },
        entering: { enter: 'entering', leave: 'leaving', settle: 'idle' },
        leaving: { enter: 'entering', leave: 'leaving', settle: 'idle' },
      },
      on: ({ to }) =>
        to === 'entering' ? el.setAttribute('data-presence', 'entering') : el.removeAttribute('data-presence'),
    });
    const progressOf = (a) => Math.min(1, Math.max(0, a?.effect?.getComputedTiming().progress ?? 1));
    const custom = typeof show === 'function' && typeof hide === 'function';
    const shown = () => (typeof isShown === 'function' ? isShown() : custom ? el.open === true : !el.hidden);
    const apply = (isOpen) => {
      if (!custom) el.hidden = !isOpen;
      else if (isOpen && !shown()) show();
      else if (!isOpen && shown()) hide();
    };
    if (!custom) el.hidden = !target;

    const clear = () => {
      current = null;
      primed?.ghost.remove();
      primed?.scrim?.remove();
      primed = null;
      for (const r of running) {
        livePresence.delete(r);
        r.cancel?.();
        r.ghost?.remove();
      }
      running = [];
    };
    const axisOf = () => (typeof axis === 'function' ? axis() : axis);
    const frames = (node) => {
      const kind = axisOf();
      const travel = motionNumber(el, '--stagemap-motion-travel', 1);
      const size = motionNumber(el, '--stagemap-motion-size', 1);
      const away = { opacity: 0 };
      const rest = { opacity: 1 };
      if (kind === 'fade') {
        const parts = [];
        if (rise * travel) parts.push(`translateY(${rise * travel}px)`);
        if (scale !== 1 && travel) parts.push(`scale(${1 - (1 - scale) * travel})`);
        away.transform = parts.length ? parts.join(' ') : 'none';
        rest.transform = 'none';
      } else if (kind === 'slide') {
        const d = distance * travel;
        away.transform =
          {
            left: `translateX(${-d}px)`,
            right: `translateX(${d}px)`,
            top: `translateY(${-d}px)`,
            bottom: `translateY(${d}px)`,
          }[typeof side === 'function' ? side() : side] ?? 'none';
        rest.transform = 'none';
      } else if (kind === 'none') {
        away.opacity = 1;
        away.transform = 'none';
        rest.transform = 'none';
      } else if (size) {
        const prop = kind === 'inline' ? 'width' : 'height';
        away[prop] = '0px';
        away.boxSizing = 'border-box';
        rest.boxSizing = 'border-box';
        rest[prop] = `${kind === 'inline' ? node.getBoundingClientRect().width : node.scrollHeight}px`;
        if (kind === 'inline') {
          away.flexBasis = '0px';
          rest.flexBasis = rest.width;
        } else {
          const style = getComputedStyle(node);
          away.paddingTop = '0px';
          away.paddingBottom = '0px';
          rest.paddingTop = style.paddingTop;
          rest.paddingBottom = style.paddingBottom;
        }
      }
      return [away, rest];
    };
    const timing = (exiting) => ({
      duration:
        motionNumber(el, '--stagemap-motion-base-m', 200) * motionScale(el) * motionNumber(el, '--stagemap-motion-factor', 1),
      easing: motionToken(el, exiting ? '--stagemap-motion-ease-exit' : '--stagemap-motion-ease') || 'ease-out',
    });
    const play = (node, exiting, from = 0) => {
      const kind = axisOf();
      const [away, rest] = frames(node);
      const edge = kind === 'block' || kind === 'inline' ? node.style.overflow : null;
      if (edge !== null) node.style.overflow = 'hidden';
      const t = timing(exiting);
      const a = node.animate(exiting ? [rest, away] : [away, rest], t);
      if (from > 0) a.currentTime = from * t.duration;
      const done = () => {
        if (edge !== null) node.style.overflow = edge;
      };
      a.finished.then(
        () => {
          done();
          livePresence.delete(a);
          if (a.ghost) a.ghost.remove();
          if (current?.a === a) {
            current = null;
            phase.send('settle');
          }
        },
        () => done(),
      );
      livePresence.add(a);
      running.push(a);
      current = { a, exiting };
      phase.send(exiting ? 'leave' : 'enter');
      return a;
    };
    const inside = (node) => (inner ? node.querySelector(inner) : node) ?? node;
    const canMove = () => motionScale(el) > 0 && typeof el.animate === 'function' && el.isConnected;

    const leaver = () => {
      const rect = el.getBoundingClientRect();
      let ghost;
      if (custom && el.localName === 'dialog') {
        ghost = document.createElement('div');
        for (const attr of el.attributes) ghost.setAttribute(attr.name, attr.value);
        for (const child of el.childNodes) ghost.append(child.cloneNode(true));
      } else ghost = el.cloneNode(true);
      ghost.removeAttribute('id');
      for (const x of ghost.querySelectorAll('[id]')) x.removeAttribute('id');
      for (const x of [ghost, ...ghost.querySelectorAll('[data-stagemap-auto], [data-stagemap-visual]')]) {
        x.removeAttribute('data-stagemap-auto');
        x.removeAttribute('data-stagemap-visual');
      }
      for (const x of ghost.querySelectorAll('input, select, textarea, button')) {
        x.removeAttribute('name');
        x.removeAttribute('form');
      }
      const media = 'iframe, video, audio, object, embed';
      const live = [...el.querySelectorAll(media)];
      [...ghost.querySelectorAll(media)].forEach((x, i) => {
        const box = document.createElement('div');
        const r = live[i]?.getBoundingClientRect();
        if (r) Object.assign(box.style, { width: `${r.width}px`, height: `${r.height}px` });
        x.replaceWith(box);
      });
      ghost.setAttribute('data-stagemap-copy', '');
      ghost.setAttribute('aria-hidden', 'true');
      ghost.setAttribute('inert', '');
      ghost.removeAttribute('hidden');
      ghost.style.pointerEvents = 'none';
      let scrim = null;
      if (custom) {
        ghost.setAttribute('open', '');
        Object.assign(ghost.style, {
          position: 'fixed',
          margin: '0',
          inset: 'auto',
          left: `${rect.left}px`,
          top: `${rect.top}px`,
          width: `${rect.width}px`,
          height: `${rect.height}px`,
          zIndex: '2147483000',
        });
        if (backdrop) {
          const colour = getComputedStyle(el, '::backdrop').backgroundColor;
          scrim = document.createElement('div');
          Object.assign(scrim.style, {
            position: 'fixed',
            inset: '0',
            background: colour,
            pointerEvents: 'none',
            zIndex: '2147482999',
          });
          scrim.setAttribute('aria-hidden', 'true');
        }
      }
      (custom ? (el.getRootNode() === document ? el.parentElement : document.body) : el.parentElement)?.insertBefore(
        ghost,
        custom ? null : el.nextSibling,
      );
      if (scrim) ghost.before(scrim);
      return { ghost, scrim };
    };

    const set = (value) => {
      const next = Boolean(value);
      if (next === target) return;
      target = next;
      const wasShown = shown();
      const carry = current && current.exiting === next ? 1 - progressOf(current.a) : 0;
      if (next) {
        clear();
        apply(true);
        if (!canMove()) {
          phase.send('settle');
          return;
        }
        play(inside(el), false, carry);
        if (backdrop) {
          try {
            const b = el.animate([{ opacity: 0 }, { opacity: 1 }], { ...timing(false), pseudoElement: '::backdrop' });
            running.push(b);
          } catch {
          }
        }
        return;
      }
      const copy = primed ?? (exit === 'ghost' && wasShown && canMove() ? leaver() : null);
      primed = null;
      clear();
      apply(false);
      if (!copy) {
        phase.send('settle');
        return;
      }
      copy.ghost.setAttribute('data-presence', 'leaving');
      const a = play(inside(copy.ghost), true, carry);
      a.ghost = copy.ghost;
      if (copy.scrim) {
        const b = copy.scrim.animate([{ opacity: 1 }, { opacity: 0 }], timing(true));
        b.finished.then(
          () => copy.scrim.remove(),
          () => copy.scrim.remove(),
        );
        running.push({ cancel: () => copy.scrim.remove(), ghost: null });
      }
    };
    return Object.freeze({
      get open() {
        return target;
      },
      set,
      prime() {
        if (!primed && target && exit === 'ghost' && shown() && canMove()) primed = leaver();
      },
      get phase() {
        return phase.state;
      },
      quiet(value) {
        target = Boolean(value);
        clear();
        apply(target);
        phase.send('settle');
      },
      enter() {
        if (!target || axisOf() === 'none' || !canMove()) return;
        clear();
        play(inside(el), false, 0);
      },
      destroy() {
        clear();
        apply(target);
        phase.send('settle');
      },
    });
  }

  if (typeof matchMedia === 'function') {
    reducedQuery().addEventListener?.('change', (e) => {
      if (!e.matches) return;
      for (const a of [...livePresence]) {
        try {
          a.finish();
        } catch {
          a.cancel();
        }
      }
    });
  }
  const MODE_ATTR = 'data-stagemap-mode';
  const modeState = new WeakMap();
  const modeRefs = new Set();
  const modeRefd = new WeakSet();
  const hostModeRoots = new WeakSet();
  const darkQueries = new WeakMap();
  let modeObserver = null;

  const modeSource = (el) => el.closest(`[${MODE_ATTR}]`) ?? el.ownerDocument.documentElement;
  const settingOf = (el) => {
    const src = modeSource(el);
    if (hostModeRoots.has(src)) return 'host';
    const value = src.getAttribute(MODE_ATTR);
    return value === 'dark' || value === 'auto' ? value : 'light';
  };
  const shownOf = (el) => {
    const src = modeSource(el);
    const setting = settingOf(src);
    if (setting === 'auto')
      return src.ownerDocument.defaultView?.matchMedia?.('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
    return setting === 'dark' || (setting === 'host' && src.getAttribute(MODE_ATTR) === 'dark') ? 'dark' : 'light';
  };

  function settleMode(el, by) {
    const was = modeState.get(el);
    if (!was) return false;
    const now = { mode: shownOf(el), setting: settingOf(el) };
    modeState.set(el, now);
    if (was.mode === now.mode) return false;
    const detail = {
      mode: now.mode,
      from: was.mode,
      setting: now.setting,
      by,
      scope: el === el.ownerDocument.documentElement ? 'page' : 'root',
    };
    el.dispatchEvent(new CustomEvent('stagemap:mode', { bubbles: true, detail: stamp(detail, el.ownerDocument) }));
    return true;
  }
  const liveScopes = () => {
    const live = [];
    for (const ref of [...modeRefs]) {
      const el = ref.deref();
      if (!el) modeRefs.delete(ref);
      else if (modeState.has(el)) live.push(el);
    }
    return live;
  };
  function modeStart(el) {
    if (modeState.has(el)) return;
    modeState.set(el, { mode: shownOf(el), setting: settingOf(el) });
    if (!modeRefd.has(el)) {
      modeRefd.add(el);
      liveScopes();
      modeRefs.add(weakRef(el));
    }
    const view = el.ownerDocument.defaultView;
    modeObserver ??= new MutationObserver((records) => {
      for (const target of new Set(records.map((r) => r.target))) {
        if (target.ownerDocument.documentElement !== target && !target.hasAttribute(MODE_ATTR)) modeEnd(target);
        else settleMode(target, 'host');
      }
    });
    modeObserver.observe(el, { attributes: true, attributeFilter: [MODE_ATTR] });
    if (view?.matchMedia && !darkQueries.has(view)) {
      const query = view.matchMedia('(prefers-color-scheme: dark)');
      darkQueries.set(view, query);
      query.addEventListener('change', () => {
        for (const el of liveScopes()) {
          if (settingOf(el) !== 'auto') continue;
          if (el.isConnected) settleMode(el, 'system');
          else modeState.set(el, { mode: shownOf(el), setting: settingOf(el) });
        }
      });
    }
  }
  function modeEnd(el) {
    settleMode(el, 'host');
    if (el !== el.ownerDocument.documentElement && !el.hasAttribute(MODE_ATTR)) {
      modeState.delete(el);
      hostModeRoots.delete(el);
    }
  }
  document.addEventListener('report:theme', () => {
    const html = document.documentElement;
    const was = modeState.get(html);
    if (was) settleMode(html, settingOf(html) !== was.setting ? 'reader' : 'system');
  });
  modeStart(document.documentElement);

  function mode(root) {
    if (root !== undefined && root !== null && root?.nodeType !== 1) {
      console.warn('stagemap.mode: root must be an element (or left out for the page); nothing is read.');
      return null;
    }
    const el = modeSource(root ?? document.documentElement);
    return {
      mode: shownOf(el),
      setting: settingOf(el),
      scope: el === el.ownerDocument.documentElement ? 'page' : 'root',
    };
  }
  const COLOUR_RULES = {"rules":2,"numeric":{"channel":{"scale":255,"half":0.5},"srgb":{"to_linear_below":0.04045,"to_linear_slope":12.92,"offset":0.055,"gamma":2.4,"from_linear_below":0.0031308},"luminance":[0.2126,0.7152,0.0722],"flare":0.05,"oklab":{"rgb_to_lms":[[0.4122214708,0.5363325363,0.0514459929],[0.2119034982,0.6806995451,0.1073969566],[0.0883024619,0.2817188376,0.6299787005]],"lms_to_lab":[[0.2104542553,0.793617785,-0.0040720468],[1.9779984951,-2.428592205,0.4505937099],[0.0259040371,0.7827717662,-0.808675766]],"lab_to_lms":[[1,0.3963377774,0.2158037573],[1,-0.1055613458,-0.0638541728],[1,-0.0894841775,-1.291485548]],"lms_to_rgb":[[4.0767416621,-3.3077115913,0.2309699292],[-1.2684380046,2.6097574011,-0.3413193965],[-0.0041960863,-0.7034186147,1.707614701]]},"machado":{"protan":[[0.152286,1.052583,-0.204868],[0.114503,0.786281,0.099216],[-0.003882,-0.048116,1.051998]],"deutan":[[0.367322,0.860646,-0.227968],[0.280085,0.672501,0.047413],[-0.01182,0.04294,0.968881]]},"l_step":0.005,"halvings":16,"hueless_chroma":0.0005,"ratio_cut":1e-09,"ratio_scale":100,"distance_scale":100,"search_ends":{"lighter":"#ffffff","darker":"#000000"},"notes":"A channel is floor(v * 255 + 0.5) after v is held to 0..1. The lightness search moves in l_step and tests the rounded hex. A colour is brought into sRGB by `halvings` halvings of chroma. A colour under hueless_chroma has chroma 0 and hue 0. A shown ratio is floor(r * 100 + ratio_cut) / 100; a pair passes when r >= need on the uncut ratio."},"guards":{"grey_accent":{"chroma_under":0.03},"surface_room":{"light":{"lightness_at_least":0.79},"dark":{"lightness_at_most":0.4}},"surface_chroma_most":0.04,"status_angle":20,"chart":{"band":{"light":[0.43,0.77],"dark":[0.48,0.67]},"apart_normal":15,"apart_colour_blind":8,"chroma_least":0.1}},"colour_defaults":{"about":"The stand-in persona's own settings for the rules (section 3 of the API note: a persona's surface steps and tints). Each is a number or { light, dark }. A persona's own `colour` block, once themes have one, replaces them by name. They were measured on the default theme: seeding its own page, ink and accent gives back its surfaces within a step or two.","panel_step":{"light":0.023,"dark":0.044},"panel_chroma":{"light":1.0,"dark":1.3},"soft_step":{"light":-0.014,"dark":0.083},"soft_chroma":{"light":2.0,"dark":1.6},"line_step":{"light":-0.075,"dark":0.13},"line_chroma":{"light":3.0,"dark":1.5},"line_strong_step":{"light":-0.125,"dark":0.2},"line_strong_chroma":{"light":4.0,"dark":1.9},"muted_step":{"light":0.25,"dark":-0.195},"mark_muted_step":{"light":0.337,"dark":-0.227},"chart_led_by_accent":true},"pairs":{"sets":{"surface":["page","panel","panel-soft","card","sidebar","drawer","popup"],"chart_surface":["panel","card"],"tone":["good","warn","bad"],"series":["cat-1","cat-2","cat-3","cat-4","cat-5","cat-6","cat-7","cat-8"],"word_colour":["accent-ink","good","warn","bad","info","muted","cat-1","cat-2","cat-3","cat-4","cat-5","cat-6","cat-7","cat-8"]},"mixes":{"word":{"colour":"$role","with":"ink","share":0.7},"chip_soft":{"colour":"$role","with":"panel","share":0.16,"label":"its soft fill"},"solid_rest":{"colour":"accent","with":"ink","share":0.92,"label":"the button at rest"},"solid_hover":{"colour":"accent","with":"ink","share":0.68,"token":"button-solid-hover-bg","label":"the button on hover"},"soft_fill":{"colour":"$role","with":"panel","share":{"light":0.16,"dark":0.24}}},"groups":{"text":{"need":4.5,"kind":"text","rows":[{"role":["ink","muted","accent-ink"],"on":"@surface"},{"role":"accent-ink","on":"accent-soft"},{"role":"@tone","on":"$role-soft"}]},"label":{"need":4.5,"kind":"text","rows":[{"role":"on-accent","on":"accent"},{"role":"on-accent","on_mix":"solid_rest"}]},"label_hover":{"need":4.5,"kind":"text","rows":[{"role":"on-accent","on_mix":"solid_hover"}]},"words":{"need":4.5,"kind":"text","waivable":"words","rows":[{"role":"@word_colour","mix":"word","on":"@surface"},{"role":"@word_colour","mix":"word","on_mix":"chip_soft"}]},"marks":{"need":3,"kind":"mark","rows":[{"role":["focus","accent-line","mark-muted"],"on":"@surface"},{"role":"@tone","on":"@chart_surface"},{"role":"info","on":"@chart_surface"}]},"fill_mark":{"need":3,"kind":"mark","report":false,"rows":[{"role":"accent","on":"@surface"}]},"chart":{"need":3,"kind":"chart","rows":[{"role":"@series","on":"@chart_surface"}]},"chosen":{"need":4.5,"kind":"text","part":"the sidebar's chosen item","rows":[{"role":"ink","on":"accent-soft","part_role":"words"},{"role":"accent-ink","on":["accent-soft","sidebar"],"need":3,"kind":"mark","part_role":"bar"}]}}},"roles":[{"role":"page","family":"background","from":{"seed":"background"}},{"role":"panel","family":"background","from":{"seed":"background"},"set":{"L":{"add":{"setting":"panel_step"}},"C":{"mul":{"setting":"panel_chroma"}}}},{"role":"panel-soft","family":"background","from":{"seed":"background"},"set":{"L":{"add":{"setting":"soft_step"}},"C":{"mul":{"setting":"soft_chroma"}}}},{"role":"card","family":"background","pick":["panel"]},{"role":"sidebar","family":"background","pick":["panel-soft"]},{"role":"drawer","family":"background","pick":["panel"]},{"role":"popup","family":"background","pick":{"light":["panel"],"dark":["panel-soft"]}},{"role":"div-mid","family":"chart","pick":["panel-soft"],"follows":["background"]},{"role":"line","family":"background","from":{"seed":"background"},"set":{"L":{"add":{"setting":"line_step"}},"C":{"mul":{"setting":"line_chroma"}}}},{"role":"line-strong","family":"background","from":{"seed":"background"},"set":{"L":{"add":{"setting":"line_strong_step"}},"C":{"mul":{"setting":"line_strong_chroma"}}}},{"role":"ink","family":"foreground","from":{"seed":"foreground"},"ensure":["text"],"settle":["chosen"],"rule":"text_shifted"},{"role":"muted","family":"foreground","from":"ink","set":{"L":{"add":{"setting":"muted_step"}}},"ensure":["text","words"],"rule":"text_shifted"},{"role":"mark-muted","family":"foreground","from":"ink","set":{"L":{"add":{"setting":"mark_muted_step"}}},"ensure":["marks"],"rule":"text_shifted"},{"role":"backdrop","family":"background","follows":["background","foreground"],"rgba":{"light":"ink","dark":"#000000"}},{"role":"shadow-1","family":"background","follows":["background","foreground"],"rgba":{"light":"ink","dark":"#000000"}},{"role":"shadow-2","family":"background","follows":["background","foreground"],"rgba":{"light":"ink","dark":"#000000"}},{"role":"shadow-3","family":"background","follows":["background","foreground"],"rgba":{"light":"ink","dark":"#000000"}},{"role":"accent","family":"accent","from":{"seed":"accent"},"ensure":{"light":["label"],"dark":["fill_mark","label"]},"rule":{"light":"fill_stepped","dark":"fill_lifted"}},{"role":"accent-soft","family":"accent","from":"accent","mix":"soft_fill","follows":["accent","background"]},{"role":"accent-ink","family":"accent","from":{"seed":"accent"},"ensure":["text","words"],"rule":"text_shifted"},{"role":"accent-line","family":"accent","pick":["accent","accent-ink"],"ensure":["marks"],"rule":"fill_edged"},{"role":"focus","family":"accent","pick":["accent","accent-ink"],"ensure":["marks"]},{"role":"on-accent","family":"accent","pick":["#ffffff","light.ink","#000000"],"ensure":["label","label_hover"],"rule":"label_picked","turn":{"role":"button-solid-hover-bg","ensure":["label_hover"],"rule":"hover_turned"}},{"role":"cat-1","family":"chart","from":{"seed":"accent"},"follows":["accent"],"band":true,"when":"chart_led_by_accent","ensure":["chart","words"],"rule":"series_refit"},{"role":"seq-hi","family":"chart","pick":["cat-1"],"follows":["accent"]},{"role":"seq-lo","family":"chart","pick":["accent-soft"],"follows":["accent","background"]},{"role":"good","family":"status","ensure":["text","marks","words"],"rule":"tone_refit"},{"role":"warn","family":"status","ensure":["text","marks","words"],"rule":"tone_refit"},{"role":"bad","family":"status","ensure":["text","marks","words"],"rule":"tone_refit"},{"role":"info","family":"status","ensure":["text","marks","words"],"rule":"tone_refit"},{"role":"good-soft","family":"status","from":"good","mix":"soft_fill","follows":["background"]},{"role":"warn-soft","family":"status","from":"warn","mix":"soft_fill","follows":["background"]},{"role":"bad-soft","family":"status","from":"bad","mix":"soft_fill","follows":["background"]},{"role":"cat-2","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"cat-3","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"cat-4","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"cat-5","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"cat-6","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"cat-7","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"cat-8","family":"chart","ensure":["chart","words"],"rule":"series_refit"},{"role":"div-lo","family":"chart","pick":["cat-3"],"follows":["background"]},{"role":"div-hi","family":"chart","pick":["cat-2"],"follows":["background"]}],"procedures":{"about":"Steps that are code in every runtime, not row data. Each names the change rule it records, and its numbers live here or in guards.","seeds":{"unset":"seed_unset","one_colour":"other_mode","foreground_reference":{"light":"#ffffff","dark":"#000000"}},"background":{"moved":"background_moved"},"ink":{"settle_passes":4},"hover":{"step":0.08,"dark_label_below":0.179,"dark_label_direction":1,"light_label_direction":-1},"series":{"accent_near_tone":"near_status"},"followers":{"accent-ink":"accent","accent-line":"accent"}},"change_rules":{"text_shifted":{"what":"a text colour went darker (light) or lighter (dark) at the same hue until it held its floor","note":"{role} moved from {asked} to {got} to reach its floor on the surfaces it sits on."},"fill_edged":{"what":"the typed accent stays on fills; where it is too faint against a surface, accent-line takes the text colour","note":"The accent fill {asked} is too faint against a surface, so its edge takes {got}."},"fill_lifted":{"what":"an accent too dark for the dark page was lifted there","note":"The accent {asked} was lifted to {got} so that it stays visible on the dark surfaces and carries a readable label."},"fill_stepped":{"what":"a light-mode accent fill moved a few steps so that a label reads on both the fill and the resting button","note":"The accent {asked} moved to {got} so that a label reads on both the fill and the resting button."},"label_picked":{"what":"on-accent is white, then the page ink, then black: the first that holds its floor on the fill, at rest and on hover","note":"The words on the accent are {got}, the first candidate that reads on the fill and the button."},"hover_turned":{"what":"the solid button's hover fill stepped away from the label, because the usual darker hover would not hold its floor","note":"The button's usual hover {asked} would not hold the text floor under the label, so the hover fill is {got}."},"near_status":{"what":"the accent's hue sits near a status hue: nothing moved; noted, because status is told by shape and word","note":"The accent's hue ({hue}) is near {tone} ({tone_hue}); nothing moved, because status is told by shape and word."},"wash_words":{"what":"words on a soft fill use the ink or the tone's word mix, never the muted ink step; no colour moves for it","note":"Words on a soft fill use the ink or the tone's word mix, never the muted ink step."},"tone_refit":{"what":"a status tone moved in lightness to hold its floor on the surfaces it sits on","note":"{role} moved from {asked} to {got} to hold its floor on these surfaces."},"series_refit":{"what":"a chart colour moved in lightness to hold its floor on the surfaces it sits on","note":"{role} moved from {asked} to {got} to hold its floor on these surfaces."},"background_moved":{"what":"a background was moved to the nearest lightness at which every surface of the mode leaves room for text","note":"The background {asked} left no room for text in the {mode} mode, so the page uses {got}."},"other_mode":{"what":"a background or foreground given as one colour belongs to the mode its lightness suits; the other mode keeps the persona's lightness and takes the seed's hue","note":"The {seed} was given as one colour, so the {mode} mode keeps the persona's lightness and takes its hue: {got}."},"seed_unset":{"what":"a host variable the page does not define, with no fallback: the persona's own seed is used","note":"The host variable {asked} has no fallback, so the persona's own {seed} {got} is used."},"seed_flattened":{"what":"a host variable's colour had alpha and was laid over the colour behind (the kit reads a host page; Python never does)","note":"The host variable {asked} had alpha, so it was laid over the colour behind it and is {got}."}}};
  const colourRules = () => COLOUR_RULES;
  let colourEngine = null;
  const engineOf = () => {
    colourEngine ??= makeColourEngine(colourRules());
    return colourEngine;
  };

  function makeColourEngine(RULES) {
    const NUM = RULES.numeric;
    const GUARDS = RULES.guards;
    const PAIRS = RULES.pairs;
    const PROC = RULES.procedures;
    const MODE_NAMES = ['light', 'dark'];
    const SURFACES = PAIRS.sets.surface;
    const ROWS = Object.fromEntries(RULES.roles.map((r) => [r.role, r]));
    const own = (o, k) => Object.hasOwn(o, k);

    const srgbIn = (c) => {
      const s = NUM.srgb;
      return c <= s.to_linear_below ? c / s.to_linear_slope : ((c + s.offset) / (1 + s.offset)) ** s.gamma;
    };
    const srgbOut = (c) => {
      const s = NUM.srgb;
      return c <= s.from_linear_below ? s.to_linear_slope * c : (1 + s.offset) * c ** (1 / s.gamma) - s.offset;
    };
    const byte = (h, i) => Number.parseInt(h.slice(i, i + 2), 16);
    const lin = (h) => [1, 3, 5].map((i) => srgbIn(byte(h, i) / NUM.channel.scale));
    const channel = (v) => Math.floor(Math.min(1, Math.max(0, v)) * NUM.channel.scale + NUM.channel.half);
    const toHex = (rgb) => `#${rgb.map((v) => channel(v).toString(16).padStart(2, '0')).join('')}`;
    const luminanceOf = (h) => {
      const c = lin(h);
      let sum = 0;
      for (let i = 0; i < 3; i++) sum += NUM.luminance[i] * c[i];
      return sum;
    };
    const contrastOf = (a, b) => {
      const [hi, lo] = [luminanceOf(a), luminanceOf(b)].sort((p, q) => q - p);
      return (hi + NUM.flare) / (lo + NUM.flare);
    };
    const cut = (r) => Math.floor(r * NUM.ratio_scale + NUM.ratio_cut) / NUM.ratio_scale;
    const mixHex = (a, b, share) =>
      toHex(
        [1, 3, 5].map((i) => (byte(a, i) / NUM.channel.scale) * share + (byte(b, i) / NUM.channel.scale) * (1 - share)),
      );
    const matrix = (m, v) => m.map((row) => row[0] * v[0] + row[1] * v[1] + row[2] * v[2]);
    const cubeRoot = (x) => (x < 0 ? -1 : 1) * Math.abs(x) ** (1 / 3);
    const oklab = (rgb) => matrix(NUM.oklab.lms_to_lab, matrix(NUM.oklab.rgb_to_lms, rgb).map(cubeRoot));
    const oklch = (h) => {
      const [L, a, b] = oklab(lin(h));
      const C = Math.hypot(a, b);
      if (C < NUM.hueless_chroma) return [L, 0, 0];
      const deg = Math.atan2(b, a) * (180 / Math.PI);
      return [L, C, ((deg % 360) + 360) % 360];
    };
    const linRgb = (L, C, H) => {
      const rad = H * (Math.PI / 180);
      const lms = matrix(NUM.oklab.lab_to_lms, [L, C * Math.cos(rad), C * Math.sin(rad)]).map((x) => x ** 3);
      return matrix(NUM.oklab.lms_to_rgb, lms);
    };
    const inside = (v) => v.every((x) => x >= 0 && x <= 1);
    const fromLch = (L0, C, H) => {
      const L = Math.min(1, Math.max(0, L0));
      let v = linRgb(L, C, H);
      if (!inside(v)) {
        let lo = 0;
        let hi = C;
        for (let i = 0; i < NUM.halvings; i++) {
          const mid = (lo + hi) / 2;
          if (inside(linRgb(L, mid, H))) lo = mid;
          else hi = mid;
        }
        v = linRgb(L, lo, H);
      }
      return toHex(v.map((x) => srgbOut(Math.min(1, Math.max(0, x)))));
    };
    const hueGap = (a, b) => {
      const d = Math.abs(a - b) % 360;
      return Math.min(d, 360 - d);
    };
    const search = (start, ok, up) => {
      if (ok(start)) return start;
      const [L, C, H] = oklch(start);
      for (let k = 1; ; k++) {
        const Lk = L + (up ? 1 : -1) * k * NUM.l_step;
        if (Lk > 1 || Lk < 0) return NUM.search_ends[up ? 'lighter' : 'darker'];
        const h = fromLch(Lk, C, H);
        if (ok(h)) return h;
      }
    };

    const expand = (spec) => {
      if (Array.isArray(spec)) return [...spec];
      if (typeof spec === 'string' && spec.startsWith('@')) return [...PAIRS.sets[spec.slice(1)]];
      return [spec];
    };
    const perMode = (spec, mode) =>
      isObject(spec) && Object.keys(spec).every((k) => MODE_NAMES.includes(k)) ? spec[mode] : spec;
    const mixOf = (name, role, v, mode) => {
      const spec = PAIRS.mixes[name];
      if (spec.token && own(v, spec.token)) return v[spec.token];
      const colour = spec.colour === '$role' ? role : spec.colour;
      return mixHex(v[colour], v[spec.with], perMode(spec.share, mode));
    };
    const pairRows = (groups = null) => {
      const out = [];
      for (const [group, g] of Object.entries(PAIRS.groups)) {
        if (groups && !groups.includes(group)) continue;
        for (const row of g.rows) {
          for (const role of expand(row.role)) {
            const spec = row.on_mix ? PAIRS.mixes[row.on_mix] : null;
            const ons = row.on ? expand(row.on) : [spec.colour === '$role' ? role : spec.colour];
            for (const on of ons) {
              out.push({
                group,
                role,
                mix: row.mix ?? null,
                on_mix: row.on_mix ?? null,
                on: on.replace('$role', role),
                label: spec ? spec.label : null,
                need: row.need ?? g.need,
                kind: row.kind ?? g.kind,
                report: g.report ?? true,
                part: g.part ?? null,
                part_role: row.part_role ?? null,
              });
            }
          }
        }
      }
      return out;
    };
    const evaluate = (row, v, mode) =>
      contrastOf(
        row.mix ? mixOf(row.mix, row.role, v, mode) : v[row.role],
        row.on_mix ? mixOf(row.on_mix, row.role, v, mode) : v[row.on],
      );
    const withFollowers = (v) => {
      const out = { ...v };
      for (const [role, leader] of Object.entries(PROC.followers)) if (!own(out, role)) out[role] = out[leader];
      return out;
    };
    const checksOf = (v, mode, source) => {
      const out = [];
      for (const row of pairRows()) {
        if (!row.report) continue;
        const r = evaluate(row, v, mode);
        out.push({
          role: row.role,
          on: row.on,
          label: row.label,
          mode,
          ratio: cut(r),
          need: row.need,
          kind: row.kind,
          pass: r >= row.need,
          source: source?.[row.role] ?? 'persona',
        });
      }
      return out;
    };

    const parseColour = (text) => {
      const t = text.trim().toLowerCase();
      if (t.startsWith('#') && (t.length === 4 || t.length === 7) && /^[0-9a-f]+$/.test(t.slice(1)))
        return t.length === 7 ? t : `#${[...t.slice(1)].map((c) => c + c).join('')}`;
      if (t.startsWith('rgb(') && t.endsWith(')')) {
        const parts = t
          .slice(4, -1)
          .replaceAll('/', ',')
          .split(',')
          .map((p) => p.trim());
        if (parts.length === 3 && parts.every((p) => /^\d+$/.test(p) && Number(p) <= NUM.channel.scale))
          return `#${parts.map((p) => Number(p).toString(16).padStart(2, '0')).join('')}`;
      }
      throw new Error(
        `a colour must be a hex such as #0b7c7b or rgb(11, 124, 123), without alpha; got ${quoted(text)}`,
      );
    };
    const readSeed = (value, name) => {
      if (value === null || value === undefined || value === '') return [null, false];
      if (typeof value !== 'string')
        throw new Error(
          `seeds.${name} must be written as text, a hex such as #0b7c7b or rgb(11, 124, 123); got ${quoted(value)}`,
        );
      if (value.trim().toLowerCase().startsWith('var(')) {
        const inner = value.trim().slice(4, -1);
        const comma = inner.indexOf(',');
        const fallback = comma >= 0 ? inner.slice(comma + 1).trim() : '';
        return [fallback ? readSeed(fallback, name)[0] : null, true];
      }
      return [parseColour(value), false];
    };

    const setting = (name, persona, mode) => {
      const block = isObject(persona.colour) ? persona.colour : {};
      return perMode(own(block, name) ? block[name] : RULES.colour_defaults[name], mode);
    };
    const number = (spec, persona, mode) =>
      isObject(spec) && 'setting' in spec ? setting(spec.setting, persona, mode) : spec;
    const applySet = (row, base, persona, mode) => {
      let [L, C, H] = oklch(base);
      for (const key of ['L', 'C']) {
        const spec = row.set[key];
        if (spec === undefined) continue;
        const now = key === 'L' ? L : C;
        const value = 'add' in spec ? now + number(spec.add, persona, mode) : now * number(spec.mul, persona, mode);
        if (key === 'L') L = value;
        else C = value;
      }
      if (row.family === 'background') C = Math.min(C, GUARDS.surface_chroma_most);
      return fromLch(L, C, H);
    };
    const restain = (text, rgb) => {
      if (text.split('rgba(').length !== 2 || !text.trimEnd().endsWith(')')) return null;
      const head = text.slice(0, text.indexOf('rgba('));
      const tail = text.slice(text.indexOf('rgba(') + 5);
      const alpha = tail.slice(tail.lastIndexOf(',') + 1);
      return `${head}rgba(${byte(rgb, 1)}, ${byte(rgb, 3)}, ${byte(rgb, 5)},${alpha}`;
    };

    const surfaceOf = (page, mode, persona) => {
      const out = {};
      for (const name of SURFACES) {
        const row = ROWS[name];
        if (!row) continue;
        const pick = 'pick' in row ? perMode(row.pick, mode) : null;
        out[name] = pick ? out[pick[0]] : 'set' in row ? applySet(row, page, persona, mode) : page;
      }
      return out;
    };
    const roomOf = (mode, persona) => {
      const g = GUARDS.surface_room[mode];
      const steps = [...Object.values(surfaceOf(fromLch(0.5, 0, 0), mode, persona)).map((c) => oklch(c)[0] - 0.5), 0];
      return mode === 'light' ? g.lightness_at_least - Math.min(...steps) : g.lightness_at_most - Math.max(...steps);
    };
    const insideRoom = (page, mode, persona) => {
      const g = GUARDS.surface_room[mode];
      const lights = Object.values(surfaceOf(page, mode, persona)).map((c) => oklch(c)[0]);
      return mode === 'light'
        ? Math.min(...lights) >= g.lightness_at_least
        : Math.max(...lights) <= g.lightness_at_most;
    };
    const limitPage = (hexcolour, mode, persona) => {
      if (insideRoom(hexcolour, mode, persona)) return [hexcolour, false];
      const [, C, H] = oklch(hexcolour);
      const start = fromLch(roomOf(mode, persona), C, H);
      return [search(start, (h) => insideRoom(h, mode, persona), mode === 'light'), true];
    };
    const modeOfBackground = (hexcolour, persona) => {
      const L = oklch(hexcolour)[0];
      const dist = {};
      for (const m of MODE_NAMES)
        dist[m] = m === 'light' ? Math.max(0, roomOf(m, persona) - L) : Math.max(0, L - roomOf(m, persona));
      return dist.light <= dist.dark ? 'light' : 'dark';
    };
    const modeOfForeground = (hexcolour) => {
      const ref = PROC.seeds.foreground_reference;
      const light = contrastOf(hexcolour, ref.light);
      const dark = contrastOf(hexcolour, ref.dark);
      return dark > light ? 'dark' : 'light';
    };
    const otherModeSeed = (seed, personaColour) => {
      const [, C, H] = oklch(seed);
      if (C === 0) return null;
      const [pL, pC] = oklch(personaColour);
      return fromLch(pL, pC, H);
    };
    const fill = (text, fields) => text.replace(/\{(\w+)\}/g, (_, k) => String(fields[k]));

    class Run {
      constructor(persona, seeds, pinned, hostInfo = null) {
        this.persona = persona;
        this.changes = [];
        this.pinned = pinned || {};
        this.unread = [];
        this.seedsOut = {};
        this.v = {};
        this.origin = {};
        this.derived = {};
        this.hostDerived = {};
        for (const m of MODE_NAMES) {
          this.v[m] = { ...persona[m] };
          this.origin[m] = { ...this.v[m] };
          this.derived[m] = new Set();
          this.hostDerived[m] = new Set();
        }
        this.askedAccent = {};
        this.inkOverride = {};
        this.seed = { accent: null, background: { light: null, dark: null }, foreground: { light: null, dark: null } };
        this.hostSeed = {
          accent: false,
          background: { light: false, dark: false },
          foreground: { light: false, dark: false },
        };
        this.rowsByGroup = {};
        for (const g of Object.keys(PAIRS.groups)) this.rowsByGroup[g] = pairRows([g]);
        this.readSeeds(seeds, hostInfo);
      }

      note(rule, role, mode, asked, got, fields = {}) {
        const text = fill(RULES.change_rules[rule].note, { role, mode, asked, got, ...fields });
        this.changes.push({ role, mode, asked, got, rule, note: text });
      }

      readOne(name, value) {
        const [hexed, unread] = readSeed(value, name);
        if (unread) this.unread.push(name);
        if (value !== null && value !== undefined && value !== '' && hexed === null) {
          for (const m of MODE_NAMES) {
            const leader = { accent: this.v[m].accent, background: this.v[m].page, foreground: this.v[m].ink }[name];
            this.note(PROC.seeds.unset, name, m, value.trim(), leader, { seed: name });
          }
        }
        return hexed;
      }

      readSeeds(given, hostInfo = null) {
        const seeds = given || {};
        const hostFlags = hostInfo?.host || {};
        const flattened = hostInfo?.flattened || [];
        const noteFlat = (role, mode) => {
          for (const item of flattened)
            if (item.role === role && (item.mode === null || item.mode === mode))
              this.note('seed_flattened', role, mode, item.asked, item.got, { seed: role });
        };
        for (const name of Object.keys(seeds))
          if (!['accent', 'background', 'foreground'].includes(name))
            throw new Error(`unknown seed "${name}"; the seeds are accent, background and foreground`);
        this.seed.accent = this.readOne('accent', seeds.accent);
        this.seedsOut.accent = this.seed.accent;
        if (this.seed.accent !== null && hostFlags.accent) {
          this.hostSeed.accent = true;
          for (const m of MODE_NAMES) noteFlat('accent', m);
        }
        for (const [name, leader] of [
          ['background', 'page'],
          ['foreground', 'ink'],
        ]) {
          const value = seeds[name];
          if (isObject(value)) {
            if (Object.keys(value).some((k) => !MODE_NAMES.includes(k)))
              throw new Error(`seeds.${name} holds light and dark only`);
            for (const m of MODE_NAMES)
              if (value[m] !== null && value[m] !== undefined) {
                this.seed[name][m] = this.readOne(name, value[m]);
                if (this.seed[name][m] !== null && hostFlags[name]?.[m]) {
                  this.hostSeed[name][m] = true;
                  noteFlat(name, m);
                }
              }
            this.seedsOut[name] = { light: this.seed[name].light, dark: this.seed[name].dark };
            continue;
          }
          const hexed = this.readOne(name, value);
          this.seedsOut[name] = hexed;
          if (hexed === null) continue;
          const mine = name === 'background' ? modeOfBackground(hexed, this.persona) : modeOfForeground(hexed);
          const other = mine === 'light' ? 'dark' : 'light';
          this.seed[name][mine] = hexed;
          if (hostFlags[name]) {
            this.hostSeed[name][mine] = true;
            noteFlat(name, mine);
          }
          const tinted = otherModeSeed(hexed, this.v[other][leader]);
          if (tinted) {
            this.seed[name][other] = tinted;
            if (hostFlags[name]) this.hostSeed[name][other] = true;
            this.note(PROC.seeds.one_colour, leader, other, hexed, tinted, { seed: name });
          }
        }
        for (const m of MODE_NAMES) this.askedAccent[m] = this.seed.accent || this.v[m].accent;
      }

      activeSeeds(mode) {
        return {
          accent: this.seed.accent !== null,
          background: this.seed.background[mode] !== null,
          foreground: this.seed.foreground[mode] !== null,
        };
      }

      isHostRow(row, mode) {
        const families = row.follows ?? [row.family];
        return families.some((f) =>
          f === 'accent'
            ? this.hostSeed.accent
            : f === 'background' || f === 'foreground'
              ? this.hostSeed[f][mode]
              : false,
        );
      }

      active(row, mode) {
        if ('when' in row && !RULES.colour_defaults[row.when]) return false;
        const act = this.activeSeeds(mode);
        return (row.follows ?? [row.family]).some((f) => f in act && act[f]);
      }

      start(row, mode, page) {
        const src = row.from;
        if (!this.active(row, mode) && own(this.origin[mode], row.role)) return this.v[mode][row.role];
        if (isObject(src)) {
          const got =
            src.seed === 'accent'
              ? this.askedAccent[mode]
              : src.seed === 'background'
                ? page
                : this.seed.foreground[mode];
          return got || this.v[mode][row.role];
        }
        return src ? this.v[mode][src] : this.v[mode][row.role];
      }

      candidates(row, mode) {
        const v = this.v[mode];
        return perMode(row.pick, mode).map((c) =>
          c === 'light.ink' ? this.v.light.ink : c.startsWith('#') ? c : v[c],
        );
      }

      moved(rule, role, mode, asked, got, fields, fromHost = false) {
        if (asked !== got) {
          this.note(rule, role, mode, asked, got, fields);
          this.derived[mode].add(role);
          if (fromHost) this.hostDerived[mode].add(role);
        }
      }

      holds(role, trial, env, mode, groups) {
        const e = { ...env, [role]: trial };
        for (const dep of RULES.roles) {
          if (dep.mix && dep.from === role && (this.active(dep, mode) || trial !== this.origin[mode][role]))
            e[dep.role] = mixOf(dep.mix, role, e, mode);
        }
        for (const g of groups) {
          const rows = this.rowsByGroup[g];
          if (rows.some((r) => r.role === role && evaluate(r, e, mode) < r.need)) return false;
          const others = new Set(rows.filter((r) => r.role !== role && r.on === role).map((r) => r.role));
          for (const other of others) {
            const pick = ROWS[other] && 'pick' in ROWS[other] ? ROWS[other] : null;
            const mine = rows.filter((r) => r.role === other);
            if (
              pick &&
              !this.candidates(pick, mode).some((c) =>
                mine.every((r) => evaluate(r, { ...e, [other]: c }, mode) >= r.need),
              )
            )
              return false;
          }
        }
        return true;
      }

      ensure(row, mode, start) {
        const groups = perMode(row.ensure, mode);
        return search(start, (h) => this.holds(row.role, h, this.v[mode], mode, groups), mode === 'dark');
      }

      runMode(mode) {
        const mark = this.changes.length;
        const ink = ROWS.ink;
        for (let pass = 0; pass < PROC.ink.settle_passes; pass++) {
          this.changes.length = mark;
          for (const k of Object.keys(this.v[mode])) delete this.v[mode][k];
          Object.assign(this.v[mode], this.origin[mode]);
          this.derived[mode].clear();
          this.hostDerived[mode].clear();
          this.deriveOnce(mode);
          const v = this.v[mode];
          const groups = [...ink.ensure, ...ink.settle];
          if (this.holds('ink', v.ink, v, mode, groups)) return;
          this.inkOverride[mode] = search(v.ink, (h) => this.holds('ink', h, v, mode, groups), mode === 'dark');
        }
      }

      deriveOnce(mode) {
        const v = this.v[mode];
        let page = this.seed.background[mode];
        if (page) {
          const [got, was] = limitPage(page, mode, this.persona);
          if (was) this.note(PROC.background.moved, 'page', mode, page, got);
          page = got;
        }
        let paletteDone = false;
        const lead = this.lead();
        for (const row of RULES.roles) {
          const role = row.role;
          if ('rgba' in row) this.rowRgba(row, mode);
          else if ('pick' in row && !('ensure' in row)) {
            if (this.active(row, mode)) {
              v[role] = this.candidates(row, mode)[0];
              this.derived[mode].add(role);
              if (this.isHostRow(row, mode)) this.hostDerived[mode].add(role);
            }
          } else if ('pick' in row) this.rowPick(row, mode);
          else if ('mix' in row) {
            if (this.active(row, mode) || v[row.from] !== this.origin[mode][row.from]) {
              v[role] = mixOf(row.mix, row.from, v, mode);
              this.derived[mode].add(role);
              if (this.isHostRow(row, mode) || this.hostDerived[mode].has(row.from)) this.hostDerived[mode].add(role);
            }
          } else if (row.family === 'chart' && 'ensure' in row && role !== lead.role) {
            if (!paletteDone) {
              this.palette(mode);
              paletteDone = true;
            }
          } else {
            this.rowSet(row, mode, page);
            if (role === lead.role) this.nearStatus(mode);
          }
        }
      }

      lead() {
        return RULES.roles.find((r) => r.family === 'chart' && 'ensure' in r);
      }

      rowSet(row, mode, page) {
        const role = row.role;
        const v = this.v[mode];
        let base = this.start(row, mode, page);
        let asked = base;
        if (role === 'ink' && mode in this.inkOverride) base = this.inkOverride[mode];
        const fromHost = this.isHostRow(row, mode);
        if (this.active(row, mode)) {
          this.derived[mode].add(role);
          if (fromHost) this.hostDerived[mode].add(role);
          if ('set' in row) {
            base = applySet(row, base, this.persona, mode);
            asked = base;
          }
        }
        if (row.band && this.active(row, mode)) {
          const [lo, hi] = GUARDS.chart.band[mode];
          const [L, C, H] = oklch(base);
          base = fromLch(Math.min(hi, Math.max(lo, L)), C, H);
        }
        let got;
        if ('ensure' in row) {
          v[role] = base;
          got = this.ensure(row, mode, base);
        } else got = base;
        v[role] = got;
        const movedFromHost =
          fromHost ||
          ((row.family === 'status' || row.family === 'chart' || row.family === 'foreground') &&
            this.hostSeed.background[mode]);
        if ('rule' in row) this.moved(perMode(row.rule, mode), role, mode, asked, got, undefined, movedFromHost);
      }

      rowPick(row, mode) {
        const role = row.role;
        const v = this.v[mode];
        const fresh = !own(this.origin[mode], role);
        const active = this.active(row, mode) || fresh;
        const groups = perMode(row.ensure, mode);
        const cands = this.candidates(row, mode);
        const asked = active ? cands[0] : v[role];
        if (!active && this.holds(role, v[role], v, mode, groups)) return;
        let got = cands.find((c) => this.holds(role, c, v, mode, groups));
        if (got === undefined && row.turn) got = this.turn(row, row.turn, cands, mode);
        else if (got === undefined) got = cands[cands.length - 1];
        v[role] = got;
        const fromHost = this.isHostRow(row, mode);
        if (active) {
          this.derived[mode].add(role);
          if (fromHost) this.hostDerived[mode].add(role);
        }
        if ('rule' in row)
          this.moved(row.rule, role, mode, asked, got, undefined, fromHost || this.hostSeed.background[mode]);
      }

      turn(row, turn, cands, mode) {
        const v = this.v[mode];
        const hover = PROC.hover;
        const rest = perMode(row.ensure, mode).filter((g) => !turn.ensure.includes(g));
        const label = cands.find((c) => this.holds(row.role, c, v, mode, rest));
        const usual = mixOf('solid_hover', 'accent', v, mode);
        const darkLabel = luminanceOf(label) < hover.dark_label_below;
        const direction = darkLabel ? hover.dark_label_direction : hover.light_label_direction;
        const [L, C, H] = oklch(v.accent);
        const env = { ...v, [row.role]: label };
        const turned = search(
          fromLch(L + direction * hover.step, C, H),
          (h) =>
            turn.ensure.every((g) =>
              this.rowsByGroup[g].every((r) => evaluate(r, { ...env, [turn.role]: h }, mode) >= r.need),
            ),
          direction > 0,
        );
        v[turn.role] = turned;
        this.note(turn.rule, turn.role, mode, usual, turned);
        this.derived[mode].add(turn.role);
        if (this.hostSeed.accent || this.hostSeed.background[mode]) this.hostDerived[mode].add(turn.role);
        return label;
      }

      rowRgba(row, mode) {
        if (!this.active(row, mode)) return;
        const rgb = row.rgba[mode];
        const text = restain(this.origin[mode][row.role], rgb === 'ink' ? this.v[mode].ink : rgb);
        if (text === null) return;
        this.v[mode][row.role] = text;
        this.derived[mode].add(row.role);
        if (this.isHostRow(row, mode)) this.hostDerived[mode].add(row.role);
      }

      palette(mode) {
        const v = this.v[mode];
        const seeded = this.activeSeeds(mode);
        if (!seeded.background && !seeded.foreground) return;
        const lead = this.lead();
        const slots = RULES.roles.filter((r) => r.family === 'chart' && 'ensure' in r && r !== lead);
        for (const row of slots) {
          if (!(row.role in v)) continue;
          const start = v[row.role];
          const got = this.ensure(row, mode, start);
          v[row.role] = got;
          this.moved(row.rule, row.role, mode, start, got, undefined, this.hostSeed.background[mode]);
        }
      }

      nearStatus(mode) {
        if (!this.active(this.lead(), mode)) return;
        const asked = this.askedAccent[mode];
        const hue = oklch(asked)[2];
        if (oklch(asked)[1] < GUARDS.grey_accent.chroma_under) return;
        for (const tone of PAIRS.sets.tone) {
          const th = oklch(this.origin[mode][tone])[2];
          if (hueGap(hue, th) < GUARDS.status_angle)
            this.note(PROC.series.accent_near_tone, 'accent', mode, asked, asked, {
              hue: hue.toFixed(0),
              tone,
              tone_hue: th.toFixed(0),
            });
        }
      }
    }

    function deriveFull(persona, seeds = null, pinned = null, hostInfo = null) {
      const run = new Run(persona, seeds, pinned, hostInfo);
      const seeded =
        run.seed.accent !== null ||
        ['background', 'foreground'].some((n) => MODE_NAMES.some((m) => run.seed[n][m] !== null));
      if (seeded) for (const m of MODE_NAMES) run.runMode(m);
      const out = {
        persona: persona.name ?? null,
        rules: RULES.rules,
        seeds: run.seedsOut,
        unread: [...new Set(run.unread)].sort(),
      };
      const sources = {};
      for (const m of MODE_NAMES) {
        const pinnedHere = run.pinned[m] || {};
        let v = seeded ? run.v[m] : { ...run.v[m] };
        Object.assign(v, pinnedHere);
        if (own(pinnedHere, 'accent'))
          for (const role of Object.keys(PROC.followers)) if (!own(pinnedHere, role)) v[role] = pinnedHere.accent;
        if (!seeded) v = withFollowers(v);
        out[m] = Object.fromEntries(Object.entries(v).sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0)));
        sources[m] = {};
        for (const role of Object.keys(v))
          sources[m][role] = own(pinnedHere, role)
            ? 'pinned'
            : run.hostDerived[m].has(role)
              ? 'host'
              : run.derived[m].has(role)
                ? 'derived'
                : 'persona';
      }
      out.checks = MODE_NAMES.flatMap((m) => checksOf(out[m], m, sources[m]));
      out.changes = run.changes;
      const shown = {
        light: {
          accent: run.seed.accent,
          background: run.seed.background.light,
          foreground: run.seed.foreground.light,
        },
        dark: { accent: run.seed.accent, background: run.seed.background.dark, foreground: run.seed.foreground.dark },
      };
      return { out, shown };
    }
    const derive = (persona, seeds, pinned, hostInfo) => deriveFull(persona, seeds, pinned, hostInfo).out;
    const accentFollowers = RULES.roles
      .filter(
        (r) =>
          (r.family === 'accent' && r.role !== 'accent') ||
          (r.follows ?? []).join() === 'accent' ||
          (Array.isArray(r.pick) && r.pick.includes('accent-soft')),
      )
      .flatMap((r) => [r.role, ...(r.turn ? [r.turn.role] : [])]);
    return { derive, deriveFull, parseSeed: readSeed, modeOfBackground, cut, accentFollowers, toHex };
  }

  function splitVarSeed(value) {
    if (typeof value !== 'string') return null;
    const t = value.trim();
    if (!/^var\(/i.test(t) || !t.endsWith(')')) return null;
    const inner = t.slice(4, -1);
    const comma = inner.indexOf(',');
    const varName = (comma >= 0 ? inner.slice(0, comma) : inner).trim();
    const fallback = comma >= 0 ? inner.slice(comma + 1).trim() : '';
    return { varName, fallback: fallback || null, raw: t };
  }

  function hasVarSeeds(read) {
    if (!read?.seeds) return false;
    for (const value of Object.values(read.seeds)) {
      if (typeof value === 'string' && splitVarSeed(value)) return true;
      if (isObject(value) && Object.values(value).some((v) => typeof v === 'string' && splitVarSeed(v))) return true;
    }
    return false;
  }

  function checkSeeds(seeds, note) {
    if (leftOut(seeds)) return null;
    if (!isObject(seeds)) {
      note(`seeds must be an object: ${oneOf(SEED_NAMES)} -> a colour; it is left out.`);
      return null;
    }
    const engine = engineOf();
    const out = {};
    const colour = (value, label) => {
      if (leftOut(value)) return undefined;
      try {
        if (typeof value !== 'string' || !SEED_PATTERN.test(value.trim()))
          throw new Error(
            'must be a hex such as #0b7c7b, rgb(11, 124, 123) without alpha, or a host variable such as var(--brand, #0b7c7b)',
          );
        const v = splitVarSeed(value);
        if (v && v.varName.startsWith('--stagemap-')) {
          note(`${label} points at stagemap token ${v.varName}; it is left out.`);
          return undefined;
        }
        engine.parseSeed(value, label);
        return value.trim();
      } catch (e) {
        note(`${label}: ${e.message}; it is left out.`);
        return undefined;
      }
    };
    for (const [name, value] of Object.entries(seeds)) {
      if (leftOut(value)) continue;
      if (!SEED_NAMES.includes(name)) {
        note(`seeds.${name} is not a seed (${oneOf(SEED_NAMES)}); it is left out.`);
      } else if (isObject(value)) {
        if (name === 'accent') {
          note('seeds.accent is one colour for both modes (its dark twin is worked out); it is left out.');
          continue;
        }
        const both = {};
        for (const [mode, c] of Object.entries(value)) {
          if (mode !== 'light' && mode !== 'dark')
            note(`seeds.${name}.${mode} is not a mode (light, dark); it is left out.`);
          else both[mode] = colour(c, `seeds.${name}.${mode}`);
        }
        const kept = Object.fromEntries(Object.entries(both).filter(([, c]) => c !== undefined));
        if (Object.keys(kept).length) out[name] = kept;
      } else {
        const c = colour(value, `seeds.${name}`);
        if (c !== undefined) out[name] = c;
      }
    }
    return Object.keys(out).length ? out : null;
  }

  function pointsAtstagemap(at, varName) {
    if (varName.startsWith('--stagemap-')) return varName;
    const doc = at?.ownerDocument;
    const view = doc?.defaultView;
    const matchesEl = (el, sel) => {
      try {
        return Boolean(sel && el.matches?.(sel));
      } catch {
        return false;
      }
    };
    const isstagemapSheet = (sheet) => {
      const node = sheet.ownerNode;
      return Boolean(node?.attributes && [...node.attributes].some((a) => a.name.startsWith('data-stagemap-')));
    };
    const walkRules = (rules, el, prop, found) => {
      for (const rule of rules) {
        if (rule.type === 1) {
          const val = rule.style?.getPropertyValue(prop).trim();
          if (val && matchesEl(el, rule.selectorText)) found.raw = val;
          if (rule.cssRules?.length) walkRules(rule.cssRules, el, prop, found);
        } else if (rule.type === 4) {
          if (view?.matchMedia?.(rule.conditionText).matches) walkRules(rule.cssRules, el, prop, found);
        } else if (rule.type === 12) {
          if (view?.CSS?.supports?.(rule.conditionText)) walkRules(rule.cssRules, el, prop, found);
        } else if (rule.cssRules?.length) {
          walkRules(rule.cssRules, el, prop, found);
        }
      }
    };
    const rawDeclared = (prop) => {
      for (let el = at; el; el = upFrom(el)) {
        const inline = el.style?.getPropertyValue(prop).trim();
        if (inline) return inline;
        if (!doc) continue;
        const found = { raw: '' };
        const sheets = [...doc.styleSheets, ...(doc.adoptedStyleSheets ?? [])];
        const rootNode = at?.getRootNode?.();
        if (rootNode && rootNode !== doc && rootNode.adoptedStyleSheets) sheets.push(...rootNode.adoptedStyleSheets);
        for (const sheet of sheets) {
          if (sheet.disabled || isstagemapSheet(sheet)) continue;
          let rules;
          try {
            rules = sheet.cssRules;
          } catch {
            continue;
          }
          walkRules(rules, el, prop, found);
        }
        if (found.raw) return found.raw;
      }
      return '';
    };
    const visited = new Set([varName]);
    const queue = [varName];
    while (queue.length) {
      const prop = queue.shift();
      const raw = rawDeclared(prop);
      if (!raw) continue;
      for (const m of raw.matchAll(/var\(\s*(--[A-Za-z0-9_-]+)/g)) {
        const ref = m[1];
        if (ref.startsWith('--stagemap-')) return ref;
        if (!visited.has(ref)) {
          visited.add(ref);
          queue.push(ref);
        }
      }
    }
    return null;
  }

  function probeHostVar(at, varName) {
    const doc = at?.ownerDocument;
    const view = doc?.defaultView;
    if (!view || !at.isConnected) return { state: 'undefined' };
    const wrap = doc.createElement('span');
    wrap.dataset.stagemapProbe = '';
    wrap.hidden = true;
    wrap.style.color = 'rgb(1, 2, 3)';
    const sp = doc.createElement('span');
    sp.style.color = `var(${varName})`;
    wrap.append(sp);
    at.append(wrap);
    try {
      const cs = view.getComputedStyle(sp);
      const raw = cs.getPropertyValue(varName).trim();
      if (!raw) return { state: 'undefined' };
      const col = cs.color;
      if (col === 'rgb(1, 2, 3)') {
        wrap.style.color = 'rgb(4, 5, 6)';
        if (cs.color === 'rgb(4, 5, 6)') return { state: 'invalid', raw };
      }
      return { state: 'defined', col, raw };
    } finally {
      wrap.remove();
    }
  }

  function resolveHostSeeds(seeds, at, where, { quiet = false } = {}) {
    const engine = engineOf();
    const out = {};
    const host = { accent: false, background: {}, foreground: {} };
    const flattened = [];
    const warnings = [];
    const sig = { connected: Boolean(at?.isConnected), entries: {} };
    let anyFromHost = false;
    let anyRefused = false;
    const warn = (text) => {
      warnings.push(text);
      if (!quiet) console.warn(`stagemap ${where}: ${text}`);
    };
    const resolveOne = (name, modeKey, value) => {
      const label = modeKey ? `seeds.${name}.${modeKey}` : `seeds.${name}`;
      const sigKey = modeKey ? `${name}.${modeKey}` : name;
      const v = splitVarSeed(value);
      if (!v) {
        sig.entries[sigKey] = `lit:${value}`;
        return { value, fromHost: false };
      }
      const stagemapRef = pointsAtstagemap(at, v.varName);
      if (stagemapRef) {
        anyRefused = true;
        sig.entries[sigKey] = `refused:${stagemapRef}:${v.raw}`;
        warn(`${label} (${v.varName}) points at stagemap token ${stagemapRef}; it is left out.`);
        return { value: v.raw, fromHost: false };
      }
      const probed = probeHostVar(at, v.varName);
      if (probed.state === 'undefined') {
        sig.entries[sigKey] = `var:${v.raw}`;
        return { value: v.raw, fromHost: false };
      }
      if (probed.state === 'invalid') {
        anyRefused = true;
        sig.entries[sigKey] = `invalid:${probed.raw}:${v.raw}`;
        warn(`${label} (${v.varName} = ${quoted(probed.raw)}) is not a colour; it is left out.`);
        return { value: v.raw, fromHost: false };
      }
      const parsed = parseColour(probed.col);
      if (!parsed || parsed.alpha <= 0) {
        sig.entries[sigKey] = `clear:${v.raw}`;
        return { value: v.raw, fromHost: false };
      }
      let gotHex;
      if (parsed.alpha < 1) {
        const flatRgb = mix(parsed.rgb, hostBackground(at), parsed.alpha);
        gotHex = engine.toHex(flatRgb);
        flattened.push({ role: name, mode: modeKey, asked: v.raw, got: gotHex });
      } else {
        gotHex = engine.toHex(parsed.rgb);
      }
      anyFromHost = true;
      sig.entries[sigKey] = `host:${gotHex}`;
      return { value: gotHex, fromHost: true };
    };

    for (const [name, value] of Object.entries(seeds || {})) {
      if (isObject(value)) {
        const both = {};
        for (const [m, c] of Object.entries(value)) {
          const got = resolveOne(name, m, c);
          if (got.value !== undefined) both[m] = got.value;
          if (got.fromHost) host[name][m] = true;
        }
        if (Object.keys(both).length) out[name] = both;
      } else {
        const got = resolveOne(name, null, value);
        if (got.value !== undefined) out[name] = got.value;
        if (got.fromHost) host[name] = true;
      }
    }
    return {
      seeds: out,
      hostInfo: { host, flattened },
      anyFromHost,
      anyRefused,
      hasAlpha: flattened.length > 0,
      warnings,
      signature: stableJson(sig),
    };
  }

  function watchedVarNames(read, partReads = []) {
    const names = new Set();
    const collect = (seeds) => {
      if (!seeds) return;
      for (const value of Object.values(seeds)) {
        if (typeof value === 'string') {
          const v = splitVarSeed(value);
          if (v) names.add(v.varName);
        } else if (isObject(value)) {
          for (const sub of Object.values(value)) {
            const v = splitVarSeed(sub);
            if (v) names.add(v.varName);
          }
        }
      }
    };
    collect(read?.seeds);
    for (const p of partReads) collect(p.read?.seeds);
    return [...names].sort();
  }

  function seedSignature(at, read, partReads = []) {
    const parts = [];
    let hasAlpha = false;
    if (hasVarSeeds(read)) {
      const r = resolveHostSeeds(read.seeds, at, 'look', { quiet: true });
      parts.push(`main:${r.signature}`);
      if (r.hasAlpha) hasAlpha = true;
    }
    for (const p of partReads)
      if (hasVarSeeds(p.read)) {
        const r = resolveHostSeeds(p.read.seeds, at, 'look', { quiet: true });
        parts.push(`part:${p.name}:${r.signature}`);
        if (r.hasAlpha) hasAlpha = true;
      }
    return { sig: parts.join('|'), hasAlpha };
  }

  function makeSeedTracker(at, read, partReads = [], initial = null) {
    const names = watchedVarNames(read, partReads);
    let hasAlpha = Boolean(initial?.hasAlpha);
    const rawKey = (el) => {
      const view = el?.ownerDocument?.defaultView;
      if (!view || !el.isConnected) return 'disconnected';
      const cs = view.getComputedStyle(el);
      const vals = names.map((n) => cs.getPropertyValue(n).trim()).join('\0');
      return hasAlpha ? `${vals}\0bg:${hex(hostBackground(el))}` : vals;
    };
    let prevSig = initial?.sig ?? null;
    if (prevSig === null) {
      const init = seedSignature(at, read, partReads);
      prevSig = init.sig;
      hasAlpha = init.hasAlpha;
    }
    let prevRaw = rawKey(at);
    return {
      changed(el) {
        const nextRaw = rawKey(el);
        if (nextRaw === prevRaw) return false;
        prevRaw = nextRaw;
        const next = seedSignature(el, read, partReads);
        hasAlpha = next.hasAlpha;
        if (next.sig === prevSig) return false;
        prevSig = next.sig;
        return true;
      },
    };
  }

  const FOLLOWER_ROLES = ['accent-ink', 'accent-line'];
  function ownLookSheets(at) {
    const doc = at.ownerDocument;
    const found =
      at === doc.body || at === doc.documentElement
        ? [...doc.querySelectorAll('style[data-stagemap-look-page], style[data-stagemap-look-built]')]
        : [...at.querySelectorAll(':scope > style[data-stagemap-root-look-css]')];
    const mount = at.getAttribute?.('data-stagemap-look');
    if (mount) found.push(...doc.querySelectorAll(`style[data-stagemap-look-css="${mount}"]`));
    return found.map((style) => style.sheet).filter(Boolean);
  }
  function applyPalette(persona, read) {
    const softShare = colourRules().pairs.mixes.soft_fill.share;
    const lightInk = parseColour(persona.light.ink)?.rgb;
    for (const mode of ['light', 'dark']) {
      const entries = Object.entries(read[mode]);
      if (!entries.length) continue;
      const v = persona[mode];
      for (const [role, value] of entries) {
        const c = parseColour(value);
        if (c && c.alpha === 1 && role in v) v[role] = hex(c.rgb);
      }
      if (!read.palette) continue;
      const accent = parseColour(v.accent);
      const sidebar = parseColour(v.sidebar);
      if (!accent) continue;
      if (sidebar) v['accent-soft'] = hex(mix(accent.rgb, sidebar.rgb, softShare[mode]));
      for (const follower of ['focus', 'cat-1', 'seq-hi']) v[follower] = v.accent;
      if (v['accent-soft']) v['seq-lo'] = v['accent-soft'];
      v['on-accent'] = wordsOn(accent.rgb, lightInk);
    }
  }

  function applyAccentFollowers(roles, pinned, hasAccentSeed, { skipCssAccent = false } = {}) {
    if (skipCssAccent) return;
    const softShare = colourRules().pairs.mixes.soft_fill.share;
    const lightInk = parseColour(roles.light.ink)?.rgb;
    for (const mode of ['light', 'dark']) {
      const other = mode === 'light' ? 'dark' : 'light';
      const v = roles[mode];
      const pin = pinned[mode];
      const otherPin = pinned[other];
      const autoAccent = !hasAccentSeed && !('accent' in pin) && 'accent' in otherPin;
      if (autoAccent) {
        const a = parseColour(otherPin.accent);
        const p = parseColour(v.page);
        if (a && p) v.accent = hex(fitBoth(a.rgb, p.rgb));
      }
      if ('accent' in pin || autoAccent) {
        for (const follower of ['accent-ink', 'accent-line', 'focus', 'cat-1', 'seq-hi'])
          if (!(follower in pin)) v[follower] = v.accent;
        if (!('accent-soft' in pin)) {
          const a = parseColour(v.accent);
          const s = parseColour(v.sidebar);
          if (a && s) v['accent-soft'] = hex(mix(a.rgb, s.rgb, softShare[mode]));
        }
        if (!('seq-lo' in pin) && v['accent-soft']) v['seq-lo'] = v['accent-soft'];
        if (!('on-accent' in pin)) {
          const a = parseColour(v.accent);
          if (a) v['on-accent'] = wordsOn(a.rgb, lightInk);
        }
        if ('button-solid-hover-bg' in v && !('button-solid-hover-bg' in pin)) delete v['button-solid-hover-bg'];
      }
    }
  }

  function personaAt(at, read, where) {
    const doc = at.ownerDocument;
    const hold = doc.createElement('style');
    hold.dataset.stagemapLookHold = '';
    hold.textContent = '*, *::before, *::after { transition: none !important; }';
    doc.head.append(hold);
    const off = ownLookSheets(at).filter((sheet) => !sheet.disabled);
    for (const sheet of off) sheet.disabled = true;
    const base = { name: null, light: {}, dark: {} };
    let missing = null;
    try {
      for (const mode of ['light', 'dark']) {
        const probe = doc.createElement('span');
        probe.dataset.stagemapProbe = '';
        probe.setAttribute('data-stagemap-mode', mode);
        probe.hidden = true;
        at.append(probe);
        const css = getComputedStyle(probe);
        for (const role of MODE_ROLES) {
          if (FOLLOWER_ROLES.includes(role)) continue;
          const text = css.getPropertyValue(`--stagemap-${role}`).trim();
          if (role === 'backdrop' || /^shadow-\d$/.test(role)) {
            if (text) base[mode][role] = text;
            else missing ??= role;
            continue;
          }
          const c = parseColour(text);
          if (c && c.alpha === 1) base[mode][role] = hex(c.rgb);
          else if (OPTIONAL_ROLES.includes(role))
            base[mode][role] = OPTIONAL_DEFAULTS[role][mode];
          else missing ??= role;
        }
        probe.remove();
      }
    } finally {
      for (const sheet of off) sheet.disabled = false;
      getComputedStyle(at).getPropertyValue('--stagemap-accent');
      hold.remove();
    }
    if (missing) {
      console.warn(
        `stagemap ${where}: seeds need the theme's colours (kit/tokens.css) on the page, and --stagemap-${missing} is not an opaque colour here; the seeds are left out.`,
      );
      return null;
    }
    const persona = { name: null, light: { ...base.light }, dark: { ...base.dark } };
    applyPalette(persona, read);
    return { base, persona };
  }

  function pinnedColours(read) {
    const pinned = { light: {}, dark: {} };
    for (const mode of ['light', 'dark']) {
      const pins = { ...read.both, ...read.given[mode] };
      for (const [role, value] of Object.entries(pins)) {
        const c = parseColour(value);
        if (c && c.alpha === 1 && MODE_ROLES.includes(role) && !/^shadow-\d$/.test(role) && role !== 'backdrop')
          pinned[mode][role] = hex(c.rgb);
      }
    }
    return pinned;
  }

  function stableJson(value) {
    if (isObject(value)) {
      const sorted = {};
      for (const k of Object.keys(value).sort()) sorted[k] = value[k];
      return `{${Object.keys(sorted)
        .map((k) => `${JSON.stringify(k)}:${stableJson(sorted[k])}`)
        .join(',')}}`;
    }
    return JSON.stringify(value);
  }

  function readBuiltLook(doc) {
    const raw = doc.querySelector('style[data-stagemap-look-built]')?.getAttribute('data-stagemap-look-built');
    if (!raw) return null;
    try {
      const parsed = JSON.parse(raw);
      return isObject(parsed) ? parsed : null;
    } catch {
      return null;
    }
  }

  function matchBuiltLook(doc, html, read) {
    const built = readBuiltLook(doc);
    if (!built || !read.seeds || 'accent' in read.css) return null;
    if (built.rules !== colourRules().rules) return null;
    if (built.theme !== (html.getAttribute('data-stagemap-theme') || 'default')) return null;
    if ((built.palette ?? null) !== (read.palette ?? null)) return null;
    if (stableJson(built.seeds) !== stableJson(read.seeds)) return null;
    if (stableJson(built.pinned) !== stableJson(pinnedColours(read))) return null;
    if (!(isObject(built.shown) && isObject(built.shown.light) && isObject(built.shown.dark))) return null;
    if (hasVarSeeds(read) || (Array.isArray(built.unread) && built.unread.length > 0)) {
      const probed = resolveHostSeeds(read.seeds, doc.body ?? html, 'look', { quiet: true });
      if (probed.anyFromHost) return null;
      for (const text of probed.warnings) console.warn(`stagemap look: ${text}`);
      return { ...built, seedState: { sig: `main:${probed.signature}`, hasAlpha: probed.hasAlpha } };
    }
    return built;
  }

  function restOfBuiltLook(read) {
    const pinned = pinnedColours(read);
    const keep = (map, mode) =>
      Object.fromEntries(Object.entries(map).filter(([r]) => !Object.hasOwn(pinned[mode], r)));
    return {
      theme: read.theme,
      palette: null,
      light: {},
      dark: {},
      css: read.css,
      base: read.base,
      mode: read.mode,
      given: { light: keep(read.given.light, 'light'), dark: keep(read.given.dark, 'dark') },
      both: Object.fromEntries(
        Object.entries(read.both).filter(([r]) => !Object.hasOwn(pinned.light, r) && !Object.hasOwn(pinned.dark, r)),
      ),
      seeds: null,
    };
  }

  function lookDerive(read, at, where) {
    const readPersona = personaAt(at, read, where);
    if (!readPersona) return null;
    const { base, persona } = readPersona;
    const pinned = pinnedColours(read);
    const resolved = read.seeds ? resolveHostSeeds(read.seeds, at, where) : null;
    let full;
    try {
      full = engineOf().deriveFull(persona, resolved ? resolved.seeds : {}, pinned, resolved?.hostInfo ?? null);
    } catch (e) {
      console.warn(`stagemap ${where}: ${e.message}; the seeds are left out.`);
      return null;
    }
    const skipCssAccent = 'accent' in read.css;
    applyAccentFollowers(full.out, pinned, Boolean(full.shown.light.accent), { skipCssAccent });
    const roles = { light: {}, dark: {} };
    const followers = engineOf().accentFollowers;
    const writable = { light: new Set(), dark: new Set() };
    const moved = new Set();
    for (const mode of ['light', 'dark']) {
      const nonOpaqueAccent =
        skipCssAccent || (!('accent' in pinned[mode]) && Boolean(read.both.accent || read.given[mode].accent));
      for (const [role, value] of Object.entries(full.out[mode])) {
        if (role in pinned[mode] || role in read.css) continue;
        if (nonOpaqueAccent && followers.includes(role)) continue;
        writable[mode].add(role);
        if (base[mode][role] !== value || role in read[mode]) moved.add(role);
      }
    }
    for (const mode of ['light', 'dark'])
      for (const role of moved) if (writable[mode].has(role)) roles[mode][role] = full.out[mode][role];
    const seedState = resolved ? { sig: `main:${resolved.signature}`, hasAlpha: resolved.hasAlpha } : null;
    return { roles, seedState, ...full };
  }

  function darkByBackground(read, at, where) {
    const given = read.seeds?.background;
    if (read.mode || typeof given !== 'string' || /^\s*var\(/i.test(given)) return null;
    const persona = personaAt(at, read, where)?.persona;
    if (!persona) return null;
    const [colour] = engineOf().parseSeed(given, 'background');
    return colour && engineOf().modeOfBackground(colour, persona) === 'dark' ? 'dark' : null;
  }

  function derive(given, root) {
    if (root !== undefined && root !== null && root?.nodeType !== 1) {
      console.warn('stagemap.derive: root must be an element (or left out for the page); nothing is derived.');
      return null;
    }
    let at = root ?? document.body ?? document.documentElement;
    let wanted = given;
    if (wanted === null || wanted === undefined) {
      const scope = at.closest?.(`[${ROOT_ATTR}]`);
      const held = scope && rootLooks.get(scope)?.given;
      if (held) at = scope;
      else at = at.ownerDocument.body ?? at.ownerDocument.documentElement;
      wanted = held ?? pageLook;
    }
    if (!(wanted === null || wanted === undefined || typeof wanted === 'string' || isObject(wanted))) {
      console.warn(
        'stagemap.derive: give a look (a palette or theme name, or an object), or null; nothing is derived.',
      );
      return null;
    }
    let only = wanted;
    if (isObject(wanted) && ('parts' in wanted || 'decor' in wanted)) {
      only = { ...wanted };
      delete only.parts;
      delete only.decor;
    }
    const read = readLook(only ?? null, [], 'derive', { doc: at.ownerDocument });
    const got = lookDerive(read, at, 'derive');
    if (!got) return null;
    const say = (list) => list.map(({ label, ...rest }) => rest);
    return {
      persona: null,
      rules: got.out.rules,
      setting: read.mode ?? settingOf(modeSource(at)),
      seeds: got.out.seeds,
      unread: got.out.unread,
      light: got.out.light,
      dark: got.out.dark,
      font_scale: Number(read.base['font-scale'] ?? FONT_SCALE.default),
      density: null,
      checks: say(got.out.checks),
      changes: got.out.changes,
    };
  }

  const lookSeen = new WeakMap();
  const NO_SEEDS = Object.freeze({ font_scale: null, accent: null, background: null, foreground: null });
  const shownKeys = (shown, mode) =>
    shown
      ? {
          font_scale: null,
          accent: shown[mode]?.accent ?? null,
          background: shown[mode]?.background ?? null,
          foreground: shown[mode]?.foreground ?? null,
        }
      : NO_SEEDS;
  function seedLookSeen(el, shown) {
    if (!lookSeen.has(el) && isObject(shown?.light) && isObject(shown?.dark))
      lookSeen.set(el, shownKeys(shown, shownOf(el)));
  }
  function settleLook(el, next, by, scale = null) {
    const mode = shownOf(el);
    const was = lookSeen.get(el) ?? NO_SEEDS;
    const now = { ...shownKeys(next, mode), font_scale: scale };
    if (next || scale !== null) lookSeen.set(el, now);
    else lookSeen.delete(el);
    if (el.ownerDocument.readyState !== 'complete') return;
    const page = el === el.ownerDocument.documentElement;
    for (const key of LOOK_EVENT_KEYS) {
      const before = was[key];
      const after = now[key];
      if (before === after) continue;
      const detail = { key, value: after, from: before, by, scope: page ? 'page' : 'root' };
      el.dispatchEvent(new CustomEvent('stagemap:look', { bubbles: true, detail: stamp(detail, el.ownerDocument) }));
    }
  }
  const SPACING_ROLES = ["inset-x","inset-y","inset-cell","gap-s","gap-m","gap-l","row-height","inset-x-compact","inset-y-compact","inset-cell-compact","gap-m-compact","gap-l-compact","row-height-compact"];
  const PHONE_ROLES = ["inset-x","gap-m","gap-l"];
  const PHONE_WIDTH = 520;
  const FONT_SCALE = {"min":0.85,"max":1.5,"default":1,"floor":12};
  const VAR_PATTERN = "var\\(\\s*--[A-Za-z0-9_-]+\\s*(?:,\\s*((?:[^()]|\\([^()]*\\))*?)\\s*)?\\)";
  const TEXT_ROLES = {"lineheight-body":{"setting":"lineheight","unit":null,"min":1,"max":2,"step":null},"lineheight-row":{"setting":"lineheight","unit":null,"min":1,"max":2,"step":null},"lineheight-heading":{"setting":"lineheight","unit":null,"min":1,"max":2,"step":null},"lineheight-figures":{"setting":"lineheight","unit":null,"min":1,"max":2,"step":null},"weight-body":{"setting":"weight","unit":null,"min":100,"max":900,"step":1},"weight-label":{"setting":"weight","unit":null,"min":100,"max":900,"step":1},"weight-heading":{"setting":"weight","unit":null,"min":100,"max":900,"step":1},"weight-figures":{"setting":"weight","unit":null,"min":100,"max":900,"step":1},"weight-strong":{"setting":"weight","unit":null,"min":100,"max":900,"step":1},"letterspacing-heading":{"setting":"letterspacing","unit":"em","min":-0.05,"max":0.05,"step":null},"letterspacing-figures":{"setting":"letterspacing","unit":"em","min":-0.05,"max":0.05,"step":null},"letterspacing-label":{"setting":"letterspacing","unit":"em","min":-0.05,"max":0.15,"step":null},"case-label":{"setting":"case","unit":null,"min":null,"max":null,"step":null,"values":["upper","none"],"css":{"upper":"uppercase","none":"none"}}};
  function applyTooltipOptions() {}

  window.stagemap = Object.freeze({
    version: VERSION,
    define,
    plugin,
    plugins,
    mount,
    mountAll,
    observe,
    visuals: () => [...registry.keys()],
    instance: (root) => instances.get(root),
    owner: (place) => placeOwners.get(place) ?? null,
    reducedMotion,
    motion,
    onTheme,
    setSanitizer,
    trail,
    tones: Object.freeze([...TONES]),
    statuses: Object.freeze([...STATUSES]),
    get icons() {
      return iconNames();
    },
    look,
    derive,
    mode,
    palettes: Object.freeze(Object.keys(PALETTES)),
    addIcon,
    machine,
    markdown,
    ui: Object.freeze({
      toneClass,
      statusClass,
      markerPath,
      legendItem,
      chip,
      button,
      icon,
      pauseButton,
      detail,
      detailGone,
      hover,
      record,
      move,
      collection,
      selection,
      disclosure,
      stack: layerStack,
      presence,
      hostItems,
      hostStore,
      paragraphs,
      slotWords,
      html,
      scrollBox,
      reveal,
      travel,
      player,
    }),
    util: Object.freeze({
      stamp,
      isTime,
      minutes,
      hhmm,
      num,
      format_number,
      isObject,
      list,
      rows: asRows,
      contrast: (a, b) => {
        const x = parseColour(a);
        const y = parseColour(b);
        return x && y ? engineOf().cut(contrast(x.rgb, y.rgb)) : null;
      },
      wrap,
      placeFlags,
      oneOf,
      quoted,
      kindOf,
      closest,
      didYouMean,
      nearest,
      iconHint,
      ids,
      given,
      hasText,
      isScalar,
      checkOptions,
      cssLength,
      motionRules,
    }),
  });
})();
    (() => {
      const { ui, util } = stagemap;
      const { oneOf, closest, quoted: show, kindOf: kind, didYouMean: hint } = util;

      const SKELETON = `
  <div class="sm-head">
    <div>
      <h3 class="sm-title v-sm-title"></h3>
      <p class="sm-sub v-sm-sub"></p>
    </div>
    <div class="v-sm-variants sm-player" role="group" aria-label="Variant"></div>
    <div class="v-sm-tools" data-stagemap-keep></div>
    <div class="v-sm-actions" data-stagemap-keep></div>
  </div>
  <p class="sm-sr v-sm-summary"></p>
  <ul class="sm-legend v-sm-legend" aria-label="Legend" data-stagemap-keep></ul>
  <div class="v-sm-filter" data-stagemap-keep hidden></div>
  <p class="sm-sr v-sm-filtersay" role="status"></p>
  <p class="sm-sr v-sm-picksay" role="status"></p>
  <div class="v-sm-caption"></div>
  <div class="v-sm-notes"></div>
  <div class="v-sm-body">
    <div class="v-sm-main">
      <div class="v-sm-frame">
        <div class="v-sm-lanes"></div>
        <div class="sm-scroll v-sm-picture"></div>
      </div>
      <div class="sm-detail"></div>
    </div>
    <section class="v-sm-panel" aria-label="What happens at this stage">
      <div class="v-sm-say" aria-live="polite">
        <p class="sm-label v-sm-kicker"></p>
        <h4 class="v-sm-ptitle"></h4>
        <div class="v-sm-ptext"></div>
      </div>
      <figure class="v-sm-file">
        <figcaption class="sm-label v-sm-fname"></figcaption>
        <p class="sm-sr v-sm-fnote"></p>
        <pre class="v-sm-code" tabindex="0"><code></code></pre>
      </figure>
    </section>
  </div>
  <ol class="v-sm-steps" aria-label="Moments" data-stagemap-keep></ol>
  <div class="v-sm-zones"></div>
  <div class="v-sm-tiles"></div>
`;

      const LAYOUTS = ['grid', 'levels', 'dates', 'relay'];
      const LINES = ['solid', 'dashed', 'dotted', 'dashdot', 'double'];
      const turned = (one, cls, d, end, angle) => one.append('path').attr('class', cls).attr('d', d).attr('transform', `translate(${pt(end)}) rotate(${r1(angle)})`);
      const END_MARKS = {
        arrow: { pad: 7, take: 4, run: 23, draw: (one, end, angle) => turned(one, 'v-sm-arrow', 'M0,0L-8,-4L-8,4Z', end, angle), key: (s) => s.append('path').attr('class', 'v-sm-arrow').attr('d', 'M29,0L21,-4L21,4Z') },
        ring: { pad: 3, take: 0, run: 23, draw: (one, end) => one.append('circle').attr('class', 'v-sm-ring').attr('cx', r1(end[0])).attr('cy', r1(end[1])).attr('r', 3.6), key: (s) => s.append('circle').attr('class', 'v-sm-ring').attr('cx', 25).attr('cy', 0).attr('r', 3.6) },
        cross: { pad: 7, take: 4, run: 25, draw: (one, end, angle) => turned(one, 'v-sm-cross', 'M-8,-4L0,4M-8,4L0,-4', end, angle), key: (s) => s.append('path').attr('class', 'v-sm-cross').attr('d', 'M21,-4L29,4M21,4L29,-4') },
        diamond: { pad: 8, take: 4, run: 21, draw: (one, end, angle) => turned(one, 'v-sm-ring', 'M0,0L-4.5,-4L-9,0L-4.5,4Z', end, angle), key: (s) => s.append('path').attr('class', 'v-sm-ring').attr('d', 'M29,0L24.5,-4L20,0L24.5,4Z') },
        bar: { pad: 2, take: 0, run: 27, draw: (one, end, angle) => turned(one, 'v-sm-cross', 'M-1,-5L-1,5', end, angle), key: (s) => s.append('path').attr('class', 'v-sm-cross').attr('d', 'M28,-5L28,5') },
        tick: { pad: 9, take: 4, run: 19, draw: (one, end, angle) => one.append('path').attr('class', 'v-sm-cross').attr('d', 'M-4,0L-1,3.5L4,-4').attr('transform', `translate(${pt([end[0] - 5 * Math.cos((angle * Math.PI) / 180), end[1] - 5 * Math.sin((angle * Math.PI) / 180)])})`), key: (s) => s.append('path').attr('class', 'v-sm-cross').attr('d', 'M20,0L23,3.5L28,-4') },
        none: { pad: 0, take: 0, run: 29 },
      };
      const ENDS = Object.keys(END_MARKS);
      const COLOUR_FROM = ['from', 'to'];
      const EFFECTS = ['move', 'back', 'note', 'stay', 'end', 'reopen'];
      const STEP_PANEL = ['snippet_title', 'snippet', 'snippet_lines'];
      const LISTS = {
        stages: { min: 1, required: ['id', 'label'], optional: ['overline', 'subtitle', 'text', 'date', 'flag', 'tone', 'shade', 'width', 'folded', ...STEP_PANEL] },
        lanes: { min: 1, required: ['id', 'label'], optional: ['tone', 'text', 'height', 'folded'] },
        nodes: {
          min: 1,
          required: ['id', 'label', 'stage', 'lane'],
          optional: ['subtitle', 'status', 'tone', 'text', 'zone', 'milestone', 'variants', 'hidden', 'disabled', 'reason', 'item_rows', 'appearance'],
        },
        links: { min: 0, required: ['from', 'to'], optional: ['id', 'kind', 'label', 'text', 'moment', 'variants', 'item'], keep: ['label'] },
        stays: { min: 0, required: ['item', 'card'], optional: ['moment', 'until_moment', 'start', 'end', 'note', 'status', 'tone'] },
        kinds: { min: 0, required: ['id', 'label'], optional: ['line', 'end', 'tone', 'quiet', 'strong', 'colour_from', 'effect'] },
        statuses: { min: 0, required: ['id'], optional: ['label', 'tone', 'icon', 'appearance'] },
        zones: { min: 0, required: ['id', 'label'], optional: ['text', 'tone'] },
        moments: { min: 0, required: ['id', 'label'], optional: ['overline', 'text', 'stage', ...STEP_PANEL] },
        changes: { min: 0, required: ['moment', 'card'], optional: ['status', 'stage', 'hidden'], blank: true },
        variants: { min: 0, required: ['id', 'label'], optional: [] },
        items: { min: 0, required: ['id'], optional: ['label', 'group', 'text', 'status'] },
      };
      const isBlank = (v) => typeof v === 'string' && v.trim() === '';
      const blankIsNone = (spec, key) => spec.optional.includes(key) && !spec.keep?.includes(key);
      const OPTIONS = ['layout', 'title', 'subtitle', 'intro', 'alt', 'motion', 'motion_speed', 'motion_type', 'into', 'variant', 'status_labels', 'legend', 'summary', 'hosted', 'cell_columns', 'bundle_links', 'outside_click', 'highlight', 'focus_column', 'full_screen', 'flow', 'density', 'orientation', 'item_rows', 'item_rows_max', 'selected', 'stage', 'focus', 'moment', 'folded', 'item_bands', 'tone_labels', 'tone_labels_at', 'light_chain', 'routing', 'card_order'];
      const HOST_CONTROLS = 'button, a, input, select, textarea, label, [role="button"], [contenteditable]:not([contenteditable="false"])';
      const onHostControl = (root, e) => {
        if (root.contains(e.target)) return false;
        const control = e.target.closest?.(HOST_CONTROLS);
        return Boolean(control) && !control.contains(root);
      };
      const OUTSIDE_CLICK = ['drop', 'keep'];
      const REGIONS = ['title', 'details', 'stage', 'moments', 'zones'];
      const STATUSES = stagemap.statuses.map((s) => (s === 'running' ? 'active' : s));
      const TONES = stagemap.tones.map((t) => (t === 'teal' ? 'accent' : t));
      const kitStatus = (status) => (status === 'active' ? 'running' : status);
      const kitTone = (tone) => (tone === 'accent' ? 'teal' : tone);
      const statusClass = (status) => ui.statusClass(kitStatus(status));
      const toneClass = (tone) => ui.toneClass(kitTone(tone));
      const toneChip = (words, { tone }) => ui.chip(words, { tone: kitTone(tone) });
      const OUTWARD = { kicker: 'overline', file: 'snippet_title', code: 'snippet', highlight: 'snippet_lines' };
      const OUTWARD_WORDS = { status: { running: 'active' }, tone: { teal: 'accent' } };
      const outward = (record) =>
        record ? Object.fromEntries(Object.entries(record).map(([key, value]) => [OUTWARD[key] ?? key, OUTWARD_WORDS[key]?.[value] ?? value])) : null;
      const JOINS = {
        nodes: { stage: 'stages', lane: 'lanes', zone: 'zones' },
        links: { from: 'nodes', to: 'nodes', kind: 'kinds', moment: 'moments', item: 'items' },
        moments: { stage: 'stages' },
        changes: { moment: 'moments', card: 'nodes', stage: 'stages' },
      };
      const MANY = { nodes: { variants: 'variants' }, links: { variants: 'variants' } };
      const LINE_LIST = /^\s*\d+(\s*-\s*\d+)?(\s*,\s*\d+(\s*-\s*\d+)?)*\s*$/;
      const isDate = (v) =>
        typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v) && !Number.isNaN(Date.parse(`${v}T00:00:00Z`)) &&
        new Date(`${v}T00:00:00Z`).toISOString().startsWith(v);
      const RULES = {
        status: [(v) => STATUSES.includes(v), `one of ${oneOf(STATUSES)}`],
        tone: [(v) => TONES.includes(v), `one of ${oneOf(TONES)}`],
        line: [(v) => LINES.includes(v), `one of ${oneOf(LINES)}`],
        end: [(v) => ENDS.includes(v), `one of ${oneOf(ENDS)}`],
        colour_from: [(v) => COLOUR_FROM.includes(v), `one of ${oneOf(COLOUR_FROM)}`],
        effect: [(v) => EFFECTS.includes(v), `one of ${oneOf(EFFECTS)}`, EFFECTS],
        milestone: [(v) => typeof v === 'boolean', 'true or false'],
        hidden: [(v) => typeof v === 'boolean', 'true or false'],
        disabled: [(v) => typeof v === 'boolean', 'true or false'],
        quiet: [(v) => typeof v === 'boolean', 'true or false'],
        shade: [(v) => typeof v === 'boolean', 'true or false'],
        strong: [(v) => typeof v === 'boolean', 'true or false'],
        appearance: [(v) => wordsOfAppearance(v).every((w) => APPEARANCE.includes(w)) && (wordsOfAppearance(v).length < 2 || !wordsOfAppearance(v).includes('plain')),
          'words from "plain", "tint", "dashed", "strikethrough" and "fill", separated by spaces, with "plain" alone'],
        folded: [(v) => typeof v === 'boolean', 'true or false'],
        item_rows: [(v) => typeof v === 'boolean' || v === 'aligned', 'true, false or "aligned"'],
        date: [isDate, 'a date written YYYY-MM-DD'],
        snippet_lines: [(v) => typeof v === 'string' && LINE_LIST.test(v), 'line numbers such as "3, 5-7"'],
        width: [(v) => !Number.isNaN(pixelsOf(v)), 'a number of pixels'],
        height: [(v) => !Number.isNaN(pixelsOf(v)), 'a number of pixels'],
      };
      const APPEARANCE = ['plain', 'tint', 'dashed', 'strikethrough', 'fill'];
      const wordsOfAppearance = (v) => (Array.isArray(v) ? v : typeof v === 'string' ? v.split(/[\s,]+/) : [v]).filter((w) => w !== '' && w !== null && w !== undefined);
      const appearanceOf = (m, n) => wordsOfAppearance(n.appearance ?? (n.status ? m.statusLookup.get(n.status)?.appearance : undefined)).filter((w) => w !== 'plain');
      const apClass = (m, n) => appearanceOf(m, n).map((w) => ` v-sm-ap-${w}`).join('');

      const DENSITY = ['auto', 'compact', 'comfortable', 'fit'];
      const ORIENTATION = ['landscape', 'portrait'];
      const ROUTING = ['auto', 'fine', 'fast'];
      const CARD_ORDERS = ['auto', 'data'];
      const TONE_LABELS_AT = ['cards', 'key'];
      const LOOKS = {
        grid: {},
        stacked: {},
        levels: {},
        dates: {},
        relay: { text: 'lines', head: 'left', headSpans: (m, P) => relayHeadSpans(m, P), frame: 'open', key: 'below', states: 'lift', marks: 'circles', note: 'once' },
      };
      const lookOf = (m) => LOOKS[m.relay ? 'relay' : m.levels ? 'levels' : m.dates ? 'dates' : m.stacked ? 'stacked' : 'grid'];
      const NAME_LINES = 5;
      const SUB_LINES = 4;
      const ROUTE_LOAD = 15000;
      const STAGE_W_MIN = 100;
      const LANE_H_MIN = 60;
      const SWITCHES = { bundle_links: ['none', 'trunk'], flow: ['off', 'on'], motion: ['off', 'on'] };
      const isOn = (o, key) => o[key] === SWITCHES[key][1];
      const isOff = (o, key) => o[key] === SWITCHES[key][0];
      const densityWord = (v) => (v === undefined || v === null || isBlank(v) ? 'auto' : typeof v === 'string' ? v.trim() : v);
      const orientationWord = (v) => (v === undefined || v === null || isBlank(v) ? 'landscape' : typeof v === 'string' ? v.trim() : v);
      function pixelsOf(v) {
        if (v === undefined || v === null) return undefined;
        const word = typeof v === 'string' ? v.trim() : v;
        if (word === '') return undefined;
        const k = typeof word === 'string' && /^-?\d+(\.\d+)?$/.test(word) ? Number(word) : word;
        return typeof k === 'number' && Number.isFinite(k) ? k : Number.NaN;
      }
      const sizeAsked = (row, key, least) => {
        const v = pixelsOf(row[key]);
        return v === undefined || Number.isNaN(v) ? null : Math.max(least, Math.round(v));
      };
      const TEXT = [(v) => typeof v === 'string', 'text'];
      const ID = [(v) => typeof v === 'string' && v.trim() !== '', 'text that is not empty, or a number'];
      const STAY_RULE = { item: ID, card: ID, moment: [() => true, 'any value'], until_moment: [() => true, 'any value'], start: [() => true, 'any value'], end: [() => true, 'any value'], note: [() => true, 'any value'] };
      const STAY_IDS = ['item', 'card', 'moment', 'until_moment'];
      const momentRows = (d) => {
        const own = util.rows(d.moments).filter(util.isObject);
        return own.length ? own : util.rows(d.stages).filter(util.isObject).map((s) => ({ id: s.id, label: s.label, text: s.text, overline: s.overline, stage: s.id }));
      };

      const typo = (key, known) => closest(key, known, String(key).length <= 4 ? 1 : 2);
      const unused = (where, what, plural, key, known) => {
        const near = typo(key, known);
        return `${where} has ${what} ${show(key)}; ${near === null ? 'it is not used.' : `did you mean ${show(near)}? It is not used.`} Known ${plural}: ${oneOf(known)}.`;
      };
      const several = (text) =>
        String(text)
          .split(',')
          .map((s) => s.trim())
          .filter(Boolean);
      const given = (row, key) => row[key] !== undefined && row[key] !== null;
      const filled = (spec, row, key) => given(row, key) && !(isBlank(row[key]) && (spec.blank || blankIsNone(spec, key)));
      const regions = (value) => [value].flat().filter((r) => r !== undefined && r !== null && !isBlank(r));
      const TRACE = ['ids', 'links', 'items'];
      const listOf = (v) => (v === undefined || v === null ? [] : Array.isArray(v) ? v : [v]);
      const idText = (v) => (typeof v === 'number' && Number.isFinite(v) ? String(v) : v);
      const rowId = (v) => {
        const s = idText(v);
        return typeof s === 'string' && s.trim() !== '' ? s : null;
      };
      function itemRowsOf(d, links) {
        const listed = util.rows(d.items).filter((r) => util.isObject(r) && rowId(r.id) !== null);
        if (listed.length) return listed.map((r) => ({ ...r, id: rowId(r.id) }));
        const seen = new Set();
        const out = [];
        for (const l of links) {
          if (!util.isObject(l)) continue;
          const id = rowId(l.item);
          if (id !== null && !seen.has(id)) {
            seen.add(id);
            out.push({ id });
          }
        }
        return out;
      }
      function readHighlight(value, cards, links, items) {
        const none = { ids: [], links: [], items: [] };
        const no = (problem) => ({ ...none, problem: `"highlight" ${problem}` });
        if (value === undefined || value === null) return none;
        if (!util.isObject(value)) return no(`must be an object with "ids", "links" or "items", not ${show(value)}`);
        for (const key of Object.keys(value)) {
          if (!TRACE.includes(key)) return no(`takes ${oneOf(TRACE)}, not ${show(key)}${hint(key, TRACE)}`);
        }
        const read = {};
        for (const [key, what] of [['ids', 'card'], ['items', 'item'], ['links', 'link']]) {
          read[key] = listOf(value[key]).filter((x) => x !== null).map(idText);
          const bad = read[key].find((x) => !ID[0](x));
          if (bad !== undefined) return no(`"${key}" must be ${what} ids (text or numbers), not ${show(bad)}`);
        }
        const gone = read.ids.find((x) => !cards.includes(x));
        if (gone !== undefined) return no(`"ids" names ${show(gone)}, which is not an id in "cards"${hint(gone, cards)}`);
        const lost = read.items.find((x) => !items.includes(x));
        if (lost !== undefined) return no(`"items" names ${show(lost)}, which is not an item of this map${hint(lost, items)}`);
        if (!read.ids.length && !read.items.length && !read.links.length) return none;
        const alone = !read.ids.length;
        for (const id of read.links) {
          const link = links.find((l) => l.id === id);
          if (!link) return no(`"links" names ${show(id)}, which is not a link of this map${hint(id, links.map((l) => l.id))}`);
          if (alone) {
            read.ids.push(link.from, link.to);
            continue;
          }
          const away = [link.from, link.to].find((x) => !read.ids.includes(x));
          if (away !== undefined) return no(`"links" names ${show(id)}, whose card ${show(away)} is not one of its "ids"`);
        }
        return { ids: [...new Set(read.ids)], links: [...new Set(read.links)], items: [...new Set(read.items)] };
      }
      const traceable = (d) => {
        const links = listOf(d.links).filter(util.isObject);
        return {
          cards: listOf(d.nodes).filter(util.isObject).map((n) => idText(n.id)),
          links: links.map((l, k) => ({ id: String(l[LINKNO] ?? k + 1), from: idText(l.from), to: idText(l.to) })),
          items: [...new Set(itemRowsOf(d, links).map((r) => r.id))],
        };
      };

      const FILTER = ['kinds', 'statuses', 'column', 'values'];
      const noFilter = () => ({ kinds: [], statuses: [], column: null, values: [] });
      const inOrder = (list, all) => {
        const at = (x) => (all.includes(x) ? all.indexOf(x) : all.length);
        return [...new Set(list)].sort((a, b) => at(a) - at(b));
      };
      const settle = (f, m) => {
        const values = [...new Set(f.values)];
        return {
          kinds: inOrder(f.kinds, [...m.kinds.keys()]),
          statuses: inOrder(f.statuses, m.statuses.map((st) => st.id)),
          column: values.length ? f.column : null,
          values: inOrder(values, lensValues(m, f.column)),
        };
      };
      const sameFilter = (a, b) => JSON.stringify([a.kinds, a.statuses, a.column, a.values]) === JSON.stringify([b.kinds, b.statuses, b.column, b.values]);
      const wordsIn = (row, field) =>
        listOf(Object.hasOwn(row, field) ? row[field] : undefined)
          .map((x) => (util.isObject(x) ? x.id : x))
          .filter((x) => x !== null && x !== undefined && String(x).trim() !== '')
          .map(String);
      const lensValues = (m, field) => (field ? [...new Set(util.rows(m.source?.nodes).flatMap((n) => wordsIn(n, field)))] : []);
      function readFilter(value, m) {
        const no = (problem) => ({ ...noFilter(), problem: `"focus" ${problem}` });
        if (value === undefined || value === null) return noFilter();
        if (!util.isObject(value)) return no(`must be an object with ${oneOf(FILTER)}, not ${show(value)}`);
        const odd = Object.keys(value).find((k) => !FILTER.includes(k));
        if (odd !== undefined) return no(`takes ${oneOf(FILTER)}, not ${show(odd)}${hint(odd, FILTER)}`);
        const picks = {};
        for (const [key, known, what] of [['kinds', [...m.kinds.keys()], 'a kind'], ['statuses', m.statuses.map((st) => st.id), 'a status']]) {
          const ids = listOf(value[key]).filter((x) => x !== null).map(idText);
          const bad = ids.find((x) => !ID[0](x));
          if (bad !== undefined) return no(`"${key}" must be ids (text or numbers), not ${show(bad)}`);
          const gone = ids.find((x) => !known.includes(x));
          if (gone !== undefined) return no(`"${key}" names ${show(gone)}, which is not ${what} of this map${hint(gone, known)}`);
          picks[key] = ids;
        }
        const words = listOf(value.values).filter((x) => x !== null && x !== undefined);
        const odd2 = words.find((x) => !['string', 'number', 'boolean'].includes(typeof x));
        if (odd2 !== undefined) return no(`"values" must be words (text or numbers), not ${show(odd2)}`);
        if (value.column !== undefined && value.column !== null && typeof value.column !== 'string') return no(`"column" must be the name of a column (text), not ${show(value.column)}`);
        const values = words.map(String).filter((x) => x.trim() !== '');
        const column = text(value.column) || text(m.o.focus_column) || null;
        if (values.length && !column) return no('"values" need a "column" to look in: name one, or give the "focus_column" option');
        return settle({ ...picks, column, values }, m);
      }
      function filterOf(ctx, m) {
        const held = ctx.state.filter ?? noFilter();
        return settle(
          {
            ...held,
            kinds: held.kinds.filter((x) => m.kinds.has(x)),
            statuses: held.statuses.filter((x) => m.statuses.some((st) => st.id === x)),
          },
          m,
        );
      }
      function keepers(m, f) {
        const kinds = new Set(f.kinds);
        const statuses = new Set(f.statuses);
        const values = new Set(f.values);
        const active = kinds.size + statuses.size + values.size > 0;
        const real = m.real ?? m;
        const joined = new Set((real.every || real.links).filter((l) => kinds.has(l.kind.id)).flatMap((l) => [l.from, l.to]));
        const lit = (mark) => wordsIn(mark[ROW], f.column).some((w) => values.has(w));
        const card = (n) => (!kinds.size || joined.has(n)) && (!statuses.size || statuses.has(n.status)) && (!values.size || lit(n));
        const link = (l) => {
          if (kinds.size && !kinds.has(l.kind.id)) return false;
          if (statuses.size && !(statuses.has(l.from.status) && statuses.has(l.to.status))) return false;
          if (!values.size) return true;
          return wordsIn(l[ROW], f.column).length ? lit(l) : lit(l.from) && lit(l.to);
        };
        return { active, card: (n) => (n.pill ? n.cards.some(card) : card(n)), link: (l) => (l.of ? l.of.some(link) : link(l)) };
      }
      const filtered = (m) => ({ kinds: [...m.filter.kinds], statuses: [...m.filter.statuses], column: m.filter.column, values: [...m.filter.values] });
      const PLURAL = new Intl.PluralRules('en-GB');
      const WORDS = Object.freeze({
        cards: { one: '{n} card', other: '{n} cards' },
        links: { one: '{n} link', other: '{n} links' },
        stages: { one: '{n} stage', other: '{n} stages' },
        lanes: { one: '{n} lane', other: '{n} lanes' },
        items: { one: '{n} item', other: '{n} items' },
        inside: { one: '{n} link inside', other: '{n} links inside' },
        insideKpi: 'Inside',
        insideDetail: '{summary}: {list}',
        noStatus: 'no status',
        badgeCount: '{n}',
        more: '+{n}',
        unfold: 'Unfold',
        stage: 'stage',
        lane: 'lane',
        and: 'and',
        cardsHead: 'Cards:',
        pillLabel: '{cards} in {where}',
        pillName: '{unfold} {groups}. {title}. {cardsHead} {cards}.',
        pillMeta: '{where}, folded. Click it, or press Enter, to unfold.',
        pillCards: 'Cards:\n{names}',
        listMore: { one: 'and {n} more', other: 'and {n} more' },
        pickedInside: { one: '{n} picked inside', other: '{n} picked inside' },
        pickedOf: { one: '{n} of {m} picked', other: '{n} of {m} picked' },
        pickedOnly: { one: '{n} picked', other: '{n} picked' },
        pickedAll: { one: 'all {n} picked', other: 'all {n} picked' },
        cardPicked: '{card} (picked)',
        holdsCard: 'holds a picked card',
        inItem: 'part of the picked item',
        stayNos: { one: 'stay {at}', other: 'stays {at}' },
        keyVisits: 'Order the picked item ({item}) passes through the cards. Two numbers: it comes back.',
        keyCount: 'Items on this card.',
        moreItems: { one: '+{n} more', other: '+{n} more' },
        holdsItem: 'holds a picked item',
        pillMetaPicked: '{where}, folded, {picked}. Click it, or press Enter, to unfold.',
        pickItem: 'Pick item {name}',
        pickCard: 'Pick card {name}',
        pickItemsOf: 'Pick an item of this card:',
        pickCardsOf: 'Pick a card of this item:',
        linkPhrase: '{from} to {to}',
        linkPhraseLabelled: '{from} to {to}, {label}',
        pickLink: 'Pick link {from} to {to}',
        pickLinkLabelled: 'Pick link {from} to {to}, {label}',
        pickBundle: 'Pick the bundle of {n} links',
        pickPair: 'Pick {n} links, {from} to {to}',
        pickPairKind: 'Pick {n} links, {from} to {to}, {kind}',
        pickLinksOf: 'Pick a link of this card:',
        pickCardsOfLink: 'Pick a card of this link:',
        pickItemOfLink: 'Pick the item of this link:',
        pickLinksOfBundle: 'Pick a link of this bundle:',
        pickItemsOfBundle: 'Pick an item of this bundle:',
        panelName: 'Details',
        panelNameOf: 'Details: {title}',
        saidPicked: 'Picked {name}',
        bundleMembers: 'Links:\n{names}',
        foldedStage: 'in the folded stage {stage}',
        foldedLane: 'in the folded lane {lane}',
        foldedBoth: 'in the folded stage {stage} and lane {lane}',
        stayWarnItem: { one: '"links": {n} row names an unknown "item" (skipped)', other: '"links": {n} rows name an unknown "item" (skipped)' },
        stayWarnCard: { one: '"links": {n} row names an unknown card (skipped)', other: '"links": {n} rows name an unknown card (skipped)' },
        stayWarnStep: { one: '"links": {n} row names an unknown "moment" (skipped)', other: '"links": {n} rows name an unknown "moment" (skipped)' },
        stayWarnOrder: { one: '"links": {n} row has a "moment" before an earlier row\'s moment for that item', other: '"links": {n} rows have a "moment" before an earlier row\'s moment for that item' },
        stayWarnImplied: { one: '"links": {n} item starts from a card with no stay yet (added implied stays)', other: '"links": {n} items start from a card with no stay yet (added implied stays)' },
        stayWarnMore: ' and {n} more',
        linksUndrawn: { one: ' {n} link is not drawn here; the details of its cards name it.', other: ' {n} links are not drawn here; the details of their cards name them.' },
        routedFast: { one: 'A large map: its {n} link takes the fast routing and may cross cards. The option "routing" set to "fine" routes it around them.', other: 'A large map: its {n} links take the fast routing and may cross cards. The option "routing" set to "fine" routes each around them.' },
        stayWarnTableItem: { one: '"stays": {n} row names an unknown "item" (skipped)', other: '"stays": {n} rows name an unknown "item" (skipped)' },
        stayWarnTableCard: { one: '"stays": {n} row names an unknown card (skipped)', other: '"stays": {n} rows name an unknown card (skipped)' },
        stayWarnTableStep: { one: '"stays": {n} row names an unknown "moment" or "until_moment" (skipped)', other: '"stays": {n} rows name an unknown "moment" or "until_moment" (skipped)' },
        staysHead: 'Stays:\n{lines}',
        stayCard: '{card}',
        stayCardNote: '{card} ({note})',
        stayFrom: '{card}, from {start}',
        stayFromNote: '{card}, from {start} ({note})',
        stayUntil: '{card}, until {end}',
        stayUntilNote: '{card}, until {end} ({note})',
        staySpan: '{card}, {start} to {end}',
        staySpanNote: '{card}, {start} to {end} ({note})',
        hereNow: 'Here now: {items}',
        stayWarnTableOrder: { one: '"stays": {n} row has an "until_moment" before its "moment" (skipped)', other: '"stays": {n} rows have an "until_moment" before their "moment" (skipped)' },
      });
      function sayWord(key, values = {}) {
        const entry = WORDS[key];
        const tpl = typeof entry === 'string' ? entry : (entry[PLURAL.select(values.n ?? 0)] ?? entry.other);
        return tpl.replace(/\{(\w+)\}/g, (_, k) => String(values[k] ?? ''));
      }

      function filterWords(m) {
        const real = m.real ?? m;
        const cards = real.nodes.filter((n) => !(m.levels && n === m.target));
        if (!m.keep.active) return `Showing all ${sayWord('cards', { n: cards.length })}`;
        const links = real.links.length ? ` and ${real.links.filter(m.keep.link).length} of ${sayWord('links', { n: real.links.length })}` : '';
        return `Showing ${cards.filter(m.keep.card).length} of ${sayWord('cards', { n: cards.length })}${links}`;
      }
      function syncFilter(ctx, m, say) {
        const f = m.filter;
        for (const b of ctx.root.querySelectorAll('.v-sm-legbtn')) {
          const { group, id } = b.dataset;
          b.setAttribute('aria-pressed', String(group === 'values' ? f.column === text(m.o.focus_column) && f.values.includes(id) : f[group].includes(id)));
        }
        const pick = ctx.root.querySelector('.v-sm-lensselect');
        if (pick) {
          const mine = f.column === text(m.o.focus_column);
          if (mine && f.values.length === 1 && [...pick.options].some((o) => o.value === f.values[0] && !o.disabled)) pick.value = f.values[0];
          else if (mine && f.values.length > 1) pick.querySelector('[data-several]').selected = true;
          else pick.value = '';
        }
        const bar = ctx.select('.v-sm-filter');
        ctx.root.querySelector('.v-sm-showall')?.classList.toggle('v-sm-away', !m.keep.active);
        bar.hidden = !bar.querySelector('.v-sm-lens');
        if (say) {
          const words = filterWords(m);
          const live = ctx.select('.v-sm-filtersay');
          if (live.textContent !== words) live.textContent = words;
        }
      }
      function writeNotes(ctx, m) {
        if (m.empty) return;
        const notes = [...check(normalise(ctx.data), [m.filter.column].filter(Boolean)).notes, ...(m.drawNote ? [m.drawNote] : [])];
        ctx.select('.v-sm-notes').replaceChildren(...notes.map((text) => Object.assign(document.createElement('p'), { textContent: text })));
        ctx.state.warned ??= new Set();
        for (const text of notes.filter((x) => !ctx.state.warned.has(x))) {
          ctx.state.warned.add(text);
          console.warn(`stagemap stage-map: ${text}`);
        }
      }
      function setFilter(ctx, m, next, by, via = null, say = true) {
        const before = filterOf(ctx, m);
        if (sameFilter(before, next)) return;
        ctx.state.filter = next;
        m.filter = next;
        m.keep = keepers(m, next);
        m.apply();
        writeNotes(ctx, m);
        syncFilter(ctx, m, say);
        ctx.emit('stagemap:focus', {
          kinds: [...next.kinds],
          statuses: [...next.statuses],
          column: next.column,
          values: [...next.values],
          from: before,
          by,
          via,
        });
      }

      const MIN_COLUMNS = 1;
      const MAX_COLUMNS = 6;
      function columnsOf(v) {
        if (v === undefined || v === null) return 1;
        const word = typeof v === 'string' ? v.trim() : v;
        if (word === '') return 1;
        if (word === 'auto') return 'auto';
        const k = typeof word === 'string' && /^\d+$/.test(word) ? Number(word) : word;
        return Number.isInteger(k) && k >= MIN_COLUMNS && k <= MAX_COLUMNS ? k : null;
      }

      const STRAY = Symbol('the data has a field "nodes"');
      const LINKNO = Symbol('the id of a link');
      function linkIdsOf(rows) {
        const taken = new Set();
        const own = rows.map((row) => {
          const id = util.isObject(row) ? rowId(row.id) : null;
          if (id === null || taken.has(id)) return null;
          taken.add(id);
          return id;
        });
        return own.map((id, i) => {
          if (id !== null) return id;
          let name = String(i + 1);
          while (taken.has(name)) name = `row:${name}`;
          return name;
        });
      }
      const wordsGiven = (words) => Object.fromEntries(Object.entries(words).filter(([, word]) => !isBlank(word)));
      function highlightGiven(value) {
        const out = { ...value };
        for (const key of TRACE) {
          if (isBlank(out[key])) delete out[key];
          else if (Array.isArray(out[key])) out[key] = out[key].filter((x) => !isBlank(x));
        }
        return out;
      }
      function normalise(d) {
        if (!util.isObject(d)) return d;
        const out = { ...d };
        if (!(STRAY in d)) {
          out[STRAY] = Object.hasOwn(d, 'nodes');
          delete out.nodes;
          if (given(d, 'cards')) out.nodes = d.cards;
          delete out.cards;
        }
        const text = (row, key) => {
          const v = idText(row[key]);
          if (v !== row[key]) row[key] = v;
        };
        for (const name of Object.keys(LISTS)) {
          if (out[name] === undefined || out[name] === null) continue;
          const rows = util.isObject(out[name]) ? [out[name]] : out[name];
          if (!Array.isArray(rows)) continue;
          const linkIds = name === 'links' ? linkIdsOf(rows) : null;
          out[name] = rows.map((row, i) => {
            if (!util.isObject(row)) return row;
            const copy = { ...row };
            for (const key of ['id', 'status', ...Object.keys(JOINS[name] || {}), ...Object.keys(MANY[name] || {}), ...(name === 'stays' ? STAY_IDS : [])]) text(copy, key);
            for (const key of LISTS[name].optional) if (isBlank(copy[key]) && blankIsNone(LISTS[name], key)) delete copy[key];
            if (MANY[name]?.variants && typeof copy.variants === 'string' && !several(copy.variants).length) delete copy.variants;
            if (linkIds) copy[LINKNO] = linkIds[i];
            return copy;
          });
        }
        if (util.isObject(d.options)) {
          out.options = { ...d.options };
          for (const key of OPTIONS) if (isBlank(out.options[key])) delete out.options[key];
          if (util.isObject(out.options.status_labels)) out.options.status_labels = wordsGiven(out.options.status_labels);
          if (util.isObject(out.options.tone_labels)) out.options.tone_labels = wordsGiven(out.options.tone_labels);
          if (util.isObject(out.options.highlight)) out.options.highlight = highlightGiven(out.options.highlight);
          text(out.options, 'into');
          text(out.options, 'variant');
          text(out.options, 'moment');
          text(out.options, 'stage');
        }
        return out;
      }

      function check(d, readByName = []) {
        const p = [];
        const notes = new Map();
        const note = (key, text) => notes.set(key, text);
        const done = () => ({ problems: p, notes: [...notes.values()] });
        const { isObject } = util;
        if (!isObject(d)) {
          p.push(`the data must be an object with "options", "stages", "lanes" and "cards", not ${kind(d)}`);
          return done();
        }
        const said = (name) => (name === 'nodes' ? 'cards' : name);
        const lens = isObject(d.options) && typeof d.options.focus_column === 'string' ? d.options.focus_column.trim() : '';
        const relay = isObject(d.options) && d.options.layout === 'relay';
        const specOf = (name) => {
          if (!relay || (name !== 'lanes' && name !== 'nodes')) return LISTS[name];
          if (name === 'lanes') return { ...LISTS.lanes, min: 0 };
          return { ...LISTS.nodes, required: LISTS.nodes.required.filter((k) => k !== 'lane'), optional: [...LISTS.nodes.optional, 'lane'] };
        };
        const fields = ['options', ...Object.keys(LISTS).map(said)];
        if (d[STRAY]) note('|nodes', unused('The data', 'a field', 'fields', 'nodes', fields));
        for (const key of Object.keys(d)) {
          if (key === 'options' || key === 'cards' || Object.hasOwn(LISTS, key)) continue;
          note(`|${key}`, unused('The data', 'a field', 'fields', key, fields));
        }

        const allowedStatuses = [...STATUSES];
        for (const s of util.rows(d.statuses)) {
          const id = isObject(s) && s.id !== undefined && s.id !== null ? String(s.id) : '';
          if (id.trim() !== '' && !allowedStatuses.includes(id)) allowedStatuses.push(id);
        }
        const statusRule = [(v) => allowedStatuses.includes(v), `one of ${oneOf(allowedStatuses)}`];
        const ids = {};
        const rows = {};
        for (const [name, spec] of Object.keys(LISTS).map((k) => [k, specOf(k)])) {
          const value = d[name];
          rows[name] = [];
          if (value === undefined || value === null) {
            if (spec.min) {
              const near = name === 'nodes' && d[STRAY] ? 'nodes' : Object.keys(d).find((k) => k !== 'options' && !Object.hasOwn(LISTS, k) && typo(k, [said(name)]) !== null);
              p.push(`"${said(name)}" is missing; it must be a list of rows with ${oneOf(spec.required)}${near === undefined ? '' : `; the data has ${show(near)}`}`);
            }
            continue;
          }
          if (!Array.isArray(value)) {
            p.push(`"${said(name)}" must be a list of rows (records), not ${kind(value)}`);
            continue;
          }
          if (value.length < spec.min) p.push(`"${said(name)}" must have at least ${spec.min} row`);
          const seen = new Set();
          let whole = true;
          const known = [...spec.required, ...spec.optional];
          value.forEach((row, i) => {
            const at = `"${said(name)}" row ${i + 1}`;
            if (!isObject(row)) {
              p.push(`${at} must be an object with ${oneOf(spec.required)}, not ${show(row)}`);
              whole = false;
              return;
            }
            const lists = known.filter((k) => Array.isArray(row[k]));
            if (lists.length > 1) {
              p.push(`${at} holds a list in each of ${oneOf(lists)}, as if the table were given by column; give "${said(name)}" as a list of rows, one record for each row`);
              whole = false;
              return;
            }
            rows[name].push([row, i + 1]);
            const unknown = Object.keys(row).filter((k) => !known.includes(k));
            for (const key of unknown) {
              if (key !== lens && !readByName.includes(key)) note(`${name}|${key}`, unused(`"${said(name)}"`, 'a column', 'columns', key, known));
            }
            for (const key of spec.required) {
              if (!given(row, key)) {
                const near = unknown.find((k) => typo(k, [key]) !== null);
                p.push(`${at}: "${key}" is missing${near === undefined ? '' : `; the row has ${show(near)}`}`);
                continue;
              }
              const [ok, what, words] = (name === 'stays' && STAY_RULE[key]) || (key === 'status' ? statusRule : key === 'id' || JOINS[name]?.[key] ? ID : RULES[key] || TEXT);
              if (!ok(row[key])) p.push(`${at}: "${key}" must be ${what}, not ${show(row[key])}${words ? hint(row[key], words) : ''}`);
            }
            for (const key of spec.optional.filter((k) => filled(spec, row, k))) {
              const [ok, what, words] = (name === 'stays' && STAY_RULE[key]) || (key === 'status' ? statusRule : JOINS[name]?.[key] ? ID : RULES[key] || TEXT);
              if (!ok(row[key])) p.push(`${at}: "${key}" must be ${what}, not ${show(row[key])}${words ? hint(row[key], words) : ''}`);
            }
            if (name === 'links') {
              if (rowId(row.id) !== null && row[LINKNO] !== row.id && !notes.has('links|id'))
                note('links|id', `"links" row ${i + 1}: the id ${show(row.id)} is an earlier link's too, so this one is named ${show(row[LINKNO])}, from its row number.`);
            } else if (spec.required.includes('id') && !ID[0](row.id)) whole = false;
            else if (typeof row.id === 'string') {
              if (seen.has(row.id)) p.push(`${at}: the id ${show(row.id)} is used twice in "${said(name)}"`);
              seen.add(row.id);
            }
          });
          if (whole) ids[name] = seen;
        }

        const changed = new Map();
        for (const [row, n] of rows.changes) {
          if (!ID[0](row.moment) || !ID[0](row.card)) continue;
          const key = JSON.stringify([row.moment, row.card]);
          if (changed.has(key))
            p.push(`"changes" row ${n}: the card ${show(row.card)} is changed twice at the moment ${show(row.moment)} (rows ${changed.get(key)} and ${n})`);
          else changed.set(key, n);
        }

        const moments = new Set(momentRows(d).map((s) => s.id));
        const lost = rows.stays.flatMap(([row, n]) =>
          ['moment', 'until_moment'].filter((key) => filled(specOf('stays'), row, key) && !moments.has(row[key])).map((key) => `row ${n} ("${key}" ${show(row[key])})`),
        );
        if (lost.length)
          note(
            'stays|moment',
            `"stays": a "moment" or "until_moment" that is no id in "${util.rows(d.moments).length ? 'moments' : 'stages'}" leaves its stay out: ${lost.slice(0, 3).join(', ')}${lost.length > 3 ? sayWord('stayWarnMore', { n: lost.length - 3 }) : ''}.`,
          );

        const stayGroups = computeStays(d, null).groups;
        for (const kind of ['tableItem', 'tableCard', 'tableOrder'])
          if (stayGroups.get(kind)?.length) note(`stays|${kind}`, stayWarningLines(new Map([[kind, stayGroups.get(kind)]])).join(' '));

        const showable = (v) => typeof v === 'string' || (typeof v === 'number' && Number.isFinite(v)) || v instanceof Date;
        const unshown = rows.stays.flatMap(([row, n]) => ['note', 'start', 'end'].filter((key) => given(row, key) && !showable(row[key])).map((key) => `row ${n} ("${key}")`));
        if (unshown.length)
          note('stays|shown', `"stays": "note", "start" and "end" must be text, a number or a date, so these show nothing: ${unshown.slice(0, 3).join(', ')}${unshown.length > 3 ? sayWord('stayWarnMore', { n: unshown.length - 3 }) : ''}.`);

        if (given(d.options ?? {}, 'tone_labels')) {
          const labels = d.options.tone_labels;
          if (!isObject(labels)) p.push(`"options": "tone_labels" must be an object of tone words, such as { "blue": "North" }, not ${show(labels)}`);
          else
            for (const [tone, word] of Object.entries(labels)) {
              if (!TONES.includes(tone)) p.push(`"options": "tone_labels" names ${show(tone)}, which is not a tone: ${oneOf(TONES)}`);
              else if (typeof word !== 'string') p.push(`"options": "tone_labels": the word of ${show(tone)} must be text, not ${show(word)}`);
            }
        }

        const start = isObject(d.options) ? d.options : {};
        const strangers = (key, named, known, what) => {
          const lost = listOf(named).filter((x) => x !== null && !isBlank(x)).map((x) => String(idText(x))).filter((x) => !known.has(x));
          if (lost.length) note(`start|${key}`, `"options": "${key}" names ${lost.slice(0, 3).map(show).join(', ')}${lost.length > 3 ? sayWord('stayWarnMore', { n: lost.length - 3 }) : ''}, ${what}; the rest is used.`);
        };
        const idsOf = (list) => new Set(util.rows(list).filter(isObject).map((r) => String(idText(r.id))));
        if (given(start, 'selected')) {
          const asked = start.selected;
          if (!isObject(asked)) strangers('selected', asked, idsOf(d.nodes), 'no id in "cards"');
          else {
            const odd = Object.keys(asked).find((k) => !RECORD.includes(k) && k !== 'details');
            if (odd !== undefined) p.push(`"options": "selected" takes ${oneOf(RECORD)}, not ${show(odd)}${hint(odd, RECORD)}`);
            else if (given(asked, 'kind') && !PICK_KINDS.includes(asked.kind)) p.push(`"options": "selected": "kind" must be one of ${oneOf(PICK_KINDS)}, not ${show(asked.kind)}`);
            else {
              const { list, items, links, kind, mixed, stage } = selectArgs(asked);
              const rows = listOf(d.links).filter(isObject);
              if (mixed) p.push(`"options": "selected": its ids do not match its kind, or name more than one kind`);
              else if ((kind === 'item' && items.length > 1) || (kind === 'link' && links.length > 1)) p.push(`"options": "selected": a ${kind} pick takes one id, not ${items.length + links.length}`);
              else if (kind === 'bundle') note('start|selected', '"options": "selected": a bundle cannot be picked: it is how bundle_links and the folds draw several links.');
              else if (kind === 'card') strangers('selected', list, idsOf(d.nodes), 'no id in "cards"');
              else if (kind === 'item') strangers('selected', items, new Set(itemRowsOf(d, rows).map((r) => r.id)), 'no item of this map');
              else if (kind === 'link') strangers('selected', links, new Set(rows.map((l, k) => String(l[LINKNO] ?? k + 1))), 'no link of this map');
              strangers('stage', kind === 'stage' ? list : stage, idsOf(d.stages), 'no id in "stages"');
            }
          }
        }
        if (given(start, 'stage')) {
          if (!ID[0](idText(start.stage))) p.push(`"options": "stage" must be a stage's id (text or a number), not ${show(start.stage)}`);
          else strangers('stage', start.stage, idsOf(d.stages), 'no id in "stages"');
        }
        if (given(start, 'moment') && !ID[0](idText(start.moment))) p.push(`"options": "moment" must be a moment's id (text or a number), not ${show(start.moment)}`);
        else if (given(start, 'moment')) strangers('moment', start.moment, new Set(momentRows(d).map((r) => String(idText(r.id)))), 'no id of a moment');
        for (const [key, keys] of [['focus', FILTER], ['folded', ['stages', 'lanes']]]) {
          if (!given(start, key)) continue;
          if (!isObject(start[key])) p.push(`"options": "${key}" must be an object with ${oneOf(keys)}, not ${show(start[key])}`);
          else {
            const odd = Object.keys(start[key]).find((k) => !keys.includes(k));
            if (odd !== undefined) p.push(`"options": "${key}" takes ${oneOf(keys)}, not ${show(odd)}${hint(odd, keys)}`);
          }
        }
        if (isObject(start.folded)) {
          strangers('folded', start.folded.stages, idsOf(d.stages), 'no id in "stages"');
          strangers('folded', start.folded.lanes, idsOf(d.lanes), 'no id in "lanes"');
        }
        if (isObject(start.focus)) {
          strangers('focus', start.focus.kinds, idsOf(d.kinds), 'no id in "kinds"');
          strangers('focus', start.focus.statuses, new Set(allowedStatuses), 'no status of this map');
          const { column, values } = start.focus;
          if (column !== undefined && column !== null && typeof column !== 'string') p.push(`"options": "focus": "column" must be the name of a column (text), not ${show(column)}`);
          const words = listOf(values).filter((x) => x !== null && x !== undefined);
          const odd = words.find((x) => !['string', 'number', 'boolean'].includes(typeof x));
          if (odd !== undefined) p.push(`"options": "focus": "values" must be words (text or numbers), not ${show(odd)}`);
          else if (words.some((x) => String(x).trim() !== '') && !text(column) && !lens)
            p.push('"options": "focus": "values" need a "column" to look in: name one, or give the "focus_column" option');
        }

        const absent = new Map();
        const joins = (name, key, value, target, at) => {
          if (!ids[target] || typeof value !== 'string') return;
          if (!ids[target].has(value))
            p.push(`${at}: "${key}" is ${show(value)}, which is not an id in "${said(target)}"${hint(value, ids[target])}`);
        };
        const check = (name, row, n, key, target, values) => {
          if (d[target] === undefined || d[target] === null) {
            const k = `${name}|${key}`;
            if (!absent.has(k)) absent.set(k, [name, key, target, 0]);
            absent.get(k)[3]++;
            return;
          }
          const at = `"${said(name)}" row ${n}${typeof row.id === 'string' ? ` (${show(row.id)})` : ''}`;
          for (const one of values) joins(name, key, one, target, at);
        };
        for (const [name, fields] of Object.entries(JOINS)) {
          for (const [row, n] of rows[name]) {
            for (const [key, target] of Object.entries(fields)) {
              if (relay && name === 'nodes' && key === 'lane') continue;
              if (filled(specOf(name), row, key)) check(name, row, n, key, target, [row[key]]);
            }
          }
        }
        for (const [name, fields] of Object.entries(MANY)) {
          for (const [row, n] of rows[name]) {
            for (const [key, target] of Object.entries(fields)) {
              if (given(row, key) && typeof row[key] === 'string') check(name, row, n, key, target, several(row[key]));
            }
          }
        }
        for (const [name, key, target, count] of absent.values()) {
          if (specOf(target).min) continue;
          if (target === 'items') continue;
          const which = count === 1 ? '1 row gives' : `${count} rows give`;
          p.push(`"${said(name)}": ${which} a "${key}", but there is no "${said(target)}" list; add one or leave "${key}" out`);
        }

        const asked = isObject(d.options) ? d.options : {};
        const portraitGrid = orientationWord(asked.orientation) === 'portrait' && (asked.layout ?? 'grid') === 'grid';
        for (const [list, key, least, what, drawn, instead] of [
          ['stages', 'width', asked.layout === 'relay' ? PROFILE_DEFAULT.relay.minStage : STAGE_W_MIN, 'stage', 'wide', 'a stage is as tall as its cards need'],
          ['lanes', 'height', LANE_H_MIN, 'lane', 'high', 'a lane takes its width from the box'],
        ]) {
          if (portraitGrid) {
            const set = rows[list].filter(([row]) => sizeAsked(row, key, 0) !== null).map(([row]) => (typeof row.id === 'string' ? show(row.id) : 'a row without an id'));
            if (set.length) note(`${list}|${key}`, `The ${key} of the ${what}${set.length > 1 ? 's' : ''} ${set.join(', ')} is not read in portrait: ${instead}.`);
            continue;
          }
          const low = rows[list].filter(([row]) => sizeAsked(row, key, 0) !== null && sizeAsked(row, key, 0) < least).map(([row]) => (typeof row.id === 'string' ? show(row.id) : 'a row without an id'));
          if (low.length)
            note(`${list}|${key}`, `The ${key} of the ${what}${low.length > 1 ? 's' : ''} ${low.join(', ')} is under the least, ${least} px; ${low.length > 1 ? 'they are' : 'it is'} drawn ${least} px ${drawn}.`);
        }

        const o = d.options ?? {};
        if (!isObject(o)) {
          p.push(`"options" must be an object, not ${show(o)}`);
          return done();
        }
        for (const key of Object.keys(o)) {
          if (!OPTIONS.includes(key)) note(`options|${key}`, unused('"options"', 'a field', 'fields', key, OPTIONS));
        }
        for (const key of ['title', 'subtitle', 'intro', 'alt']) {
          if (given(o, key) && typeof o[key] !== 'string') p.push(`"options": "${key}" must be text, not ${show(o[key])}`);
        }
        if (given(o, 'layout') && !LAYOUTS.includes(o.layout))
          p.push(`"options": "layout" must be one of ${oneOf(LAYOUTS)}, not ${show(o.layout)}`);
        for (const key of ['legend', 'summary', 'full_screen', 'item_rows', 'item_bands', 'light_chain']) {
          if (given(o, key) && typeof o[key] !== 'boolean')
            p.push(`"options": "${key}" must be true or false, not ${show(o[key])}`);
        }
        for (const [key, words] of Object.entries(SWITCHES)) {
          if (given(o, key) && !isOn(o, key) && !isOff(o, key))
            p.push(`"options": "${key}" must be "${words[0]}" or "${words[1]}", not ${show(o[key])}${hint(o[key], words)}`);
        }
        if (given(o, 'item_rows_max') && !(Number.isInteger(o.item_rows_max) && o.item_rows_max >= 1))
          p.push(`"options": "item_rows_max" must be a whole number of 1 or more, not ${show(o.item_rows_max)}`);
        if (o.layout !== 'relay' && (o.item_rows === true || util.rows(d.nodes).some((n) => n?.item_rows === true || n?.item_rows === 'aligned')))
          note('item_rows|layout', 'Cards list their items in the relay layout only: "item_rows" and a card\'s "item_rows" draw nothing here.');
        for (const [key, rule] of Object.entries(util.motionRules)) {
          const problem = given(o, key) ? rule(o[key]) : '';
          if (problem) p.push(problem);
        }
        if (given(o, 'tone_labels_at') && !TONE_LABELS_AT.includes(o.tone_labels_at))
          p.push(`"options": "tone_labels_at" must be one of ${oneOf(TONE_LABELS_AT)}, not ${show(o.tone_labels_at)}${hint(o.tone_labels_at, TONE_LABELS_AT)}`);
        if (given(o, 'card_order') && String(o.card_order).trim() !== '' && !CARD_ORDERS.includes(o.card_order))
          note('options|card_order', `"options": "card_order" is drawn as "auto": ${show(o.card_order)} is not one of ${oneOf(CARD_ORDERS)}${hint(o.card_order, CARD_ORDERS)}`);
        if (given(o, 'routing') && !ROUTING.includes(o.routing))
          p.push(`"options": "routing" must be one of ${oneOf(ROUTING)}, not ${show(o.routing)}${hint(o.routing, ROUTING)}`);
        if (given(o, 'density') && !DENSITY.includes(densityWord(o.density)))
          p.push(`"options": "density" must be one of ${oneOf(DENSITY)}, not ${show(o.density)}${hint(o.density, DENSITY)}`);
        if (given(o, 'orientation') && !ORIENTATION.includes(orientationWord(o.orientation)))
          p.push(`"options": "orientation" must be one of ${oneOf(ORIENTATION)}, not ${show(o.orientation)}${hint(o.orientation, ORIENTATION)}`);
        if (columnsOf(o.cell_columns) === null)
          p.push(`"options": "cell_columns" must be a whole number from ${MIN_COLUMNS} to ${MAX_COLUMNS}, or "auto", not ${show(o.cell_columns)}`);
        for (const r of regions(o.hosted).filter((x) => !REGIONS.includes(x)))
          p.push(`"options": "hosted" must name only ${oneOf(REGIONS)}, not ${show(r)}${hint(r, REGIONS)}`);
        if (given(o, 'into')) joins('options', 'into', o.into, 'nodes', '"options"');
        if (given(o, 'variant')) {
          if (d.variants === undefined || d.variants === null)
            p.push(`"options": "variant" is ${show(o.variant)}, but there is no "variants" list`);
          else joins('options', 'variant', o.variant, 'variants', '"options"');
        }
        for (const key of ['into', 'variant']) {
          if (given(o, key) && typeof o[key] !== 'string') p.push(`"options": "${key}" must be an id (text)`);
        }
        if (given(o, 'highlight') && ids.nodes) {
          const { problem } = readHighlight(o.highlight, [...ids.nodes], traceable(d).links, traceable(d).items);
          if (problem) p.push(`"options": ${problem}`);
        }
        if (given(o, 'focus_column') && typeof o.focus_column !== 'string') p.push(`"options": "focus_column" must be the name of a card column (text), not ${show(o.focus_column)}`);
        if (lens && rows.nodes.length && !rows.nodes.some(([n]) => wordsIn(n, lens).length))
          note('focus_column', `"focus_column" names ${show(lens)}, which no card has; it picks nothing.`);
        if (given(o, 'outside_click') && !OUTSIDE_CLICK.includes(o.outside_click))
          p.push(`"options": "outside_click" must be one of ${oneOf(OUTSIDE_CLICK)}, not ${show(o.outside_click)}${hint(o.outside_click, OUTSIDE_CLICK)}`);
        if (given(o, 'status_labels')) {
          if (!isObject(o.status_labels)) {
            p.push(`"options": "status_labels" must be an object such as {"done": "Pass"}, not ${show(o.status_labels)}`);
          } else {
            for (const [key, word] of Object.entries(o.status_labels)) {
              if (!STATUSES.includes(key)) note(`status_labels|${key}`, unused('"options" "status_labels"', 'a word for', 'statuses', key, STATUSES));
              else if (word !== null && typeof word !== 'string') p.push(`"options": "status_labels" ${show(key)} must be text`);
            }
          }
        }
        if (o.layout === 'levels' && !given(o, 'into'))
          note('layout|levels', 'The levels layout draws the links that run into one card, the "into" option; none is given, so it draws no box for one and no links.');
        if (o.layout === 'dates') {
          const bare = rows.stages.filter(([row]) => !given(row, 'date')).map(([row]) => (typeof row.id === 'string' ? show(row.id) : 'a row without an id'));
          if (bare.length)
            note('layout|dates', `The dates layout names each stage by its "date"; ${bare.length > 1 ? 'the stages' : 'the stage'} ${bare.join(', ')} ${bare.length > 1 ? 'have' : 'has'} none, so no day is drawn over ${bare.length > 1 ? 'them' : 'it'}.`);
        }
        if (ids.zones && (!given(o, 'layout') || o.layout === 'grid')) {
          const at = new Map(rows.stages.map(([row], i) => [row.id, i]));
          const folded = (list) =>
            new Set(o.folded?.[list] !== undefined && o.folded[list] !== null ? listOf(o.folded[list]).map((x) => String(idText(x))) : rows[list].filter(([row]) => row.folded === true).map(([row]) => String(row.id)));
          const [shut, flat] = [folded('stages'), folded('lanes')];
          const always = rows.nodes
            .map(([row]) => row)
            .filter((row) => row.hidden !== true && !given(row, 'variants') && at.has(row.stage) && row.lane !== undefined && !shut.has(String(row.stage)) && !flat.has(String(row.lane)));
          for (const z of ids.zones) {
            for (const [lane, cards] of d3.group(always, (row) => row.lane)) {
              const mine = cards.filter((row) => row.zone === z).map((row) => at.get(row.stage));
              if (!mine.length) continue;
              const [first, last] = d3.extent(mine);
              const between = cards.find((row) => row.zone !== z && at.get(row.stage) > first && at.get(row.stage) < last);
              if (between)
                p.push(`"zones": ${show(z)} skips over a stage: in the lane ${show(lane)} its cards are in the stages ${show(rows.stages[first][0].id)} and ${show(rows.stages[last][0].id)}, and the card ${show(between.id)} between them is not in it. Add that card to the zone, move it, or make two zones.`);
            }
          }
        }
        if (ids.zones && rows.nodes.length) {
          for (const z of ids.zones) {
            if (!rows.nodes.some(([n]) => n.zone === z)) note(`zone|${z}`, `The zone ${show(z)} has no cards; it is not drawn.`);
          }
        }
        return done();
      }

      function validate(d) {
        return check(normalise(d)).problems;
      }

      const GLYPH = {
        done: 'M-3.6,0.2L-1.2,2.8L3.6,-2.6',
        active: 'M-3.2,0a3.2,3.2 0 1,0 6.4,0a3.2,3.2 0 1,0 -6.4,0M0,0V-3.2A3.2,3.2 0 0,1 3.2,0Z',
        waiting: 'M-3.2,0a3.2,3.2 0 1,0 6.4,0a3.2,3.2 0 1,0 -6.4,0M-0.6,0a0.6,0.6 0 1,0 1.2,0a0.6,0.6 0 1,0 -1.2,0',
        failed: 'M-3,-3L3,3M3,-3L-3,3',
        skipped: 'M-3.4,0H3.4',
      };
      const CIRCLE_MARKS = { skipped: 'M-3.2,0a3.2,3.2 0 1,0 6.4,0a3.2,3.2 0 1,0 -6.4,0M-2.3,2.3L2.3,-2.3' };
      const DOT_GLYPH = 'M-1.8,0a1.8,1.8 0 1,0 3.6,0a1.8,1.8 0 1,0 -3.6,0Z';
      const OWN_MARKS = [
        DOT_GLYPH,
        'M-2.6,-2.6H2.6V2.6H-2.6Z',
        'M0,-3.4L3.4,2.6H-3.4Z',
        'M0,-3.6L3.6,0L0,3.6L-3.6,0Z',
      ];
      const effectOf = (k) => {
        const w = k && typeof k.effect === 'string' ? k.effect.trim() : '';
        return EFFECTS.includes(w) ? w : 'move';
      };
      const DEFAULT_KIND = { id: '', label: 'link', line: 'solid', end: 'arrow', quiet: false, colour_from: null, effect: 'move' };

      function kindLines(kinds, links) {
        const endOf = (k) => k.end ?? 'arrow';
        const taken = new Set(kinds.filter((k) => k.line != null).map((k) => `${k.line} ${endOf(k)}`));
        if (links.some((l) => l.kind == null)) taken.add('solid arrow');
        return kinds.map((k) => {
          if (k.line != null) return k;
          const line = LINES.find((x) => !taken.has(`${x} ${endOf(k)}`)) ?? 'solid';
          taken.add(`${line} ${endOf(k)}`);
          return { ...k, line };
        });
      }
      const WARNED_ICONS = new Set();

      function drawGlyph(parent, st, x = 0, y = 0) {
        if (!st) return;
        if (st.iconNodes) {
          const g = parent.append('g').attr('class', 'v-sm-glyph');
          const t = x || y ? `translate(${x},${y}) scale(0.4167) translate(-12,-12)` : 'scale(0.4167) translate(-12,-12)';
          g.attr('transform', t);
          for (const node of st.iconNodes) g.node().append(node.cloneNode(true));
        } else {
          const path = parent.append('path');
          path.attr('class', st.isDot && !st.hollow ? 'v-sm-glyph v-sm-solid' : 'v-sm-glyph').attr('d', st.glyph);
          if (x || y) path.attr('transform', `translate(${x},${y})`);
        }
      }

      const statusLook = (st) =>
        st && !st.toneOverride && STATUSES.includes(st.id) ? statusClass(st.id) : toneClass(st?.tone || 'muted');

      const cardTone = (n) => n?.tone || n?.lane?.tone || null;

      function linkTone(l) {
        const k = l.kind;
        const end = k.colour_from === 'from' ? l.from : k.colour_from === 'to' ? l.to : null;
        return (end && cardTone(end)) || k.tone || null;
      }

      const text = (v) => (typeof v === 'string' ? v.trim() : '');
      const asText = (v) => (typeof v === 'string' ? v.trim() : typeof v === 'number' && Number.isFinite(v) ? String(v) : '');

      function motionDuration(el) {
        const style = getComputedStyle(el);
        const num = (name, fallback) => {
          const n = Number.parseFloat(style.getPropertyValue(name));
          return Number.isFinite(n) ? n : fallback;
        };
        return num('--stagemap-motion-base-m', 200) * num('--stagemap-motion-scale', 1) * num('--stagemap-motion-factor', 1);
      }

      const SHAPE_CAP = {
        target: 24,
        zone: 18,
        swatch: 5,
        band: 24,
        levelBand: 24,
        stageBg: 12,
        chosen: 24,
        foldHit: 12,
        edge: 2,
        chip: 8.5,
        foldChip: 8,
        badge: 8.5,
      };

      const SHAPE_PART = {
        card: 'card',
        levelCard: 'card',
        edge: 'card',
        chip: 'chip',
        foldChip: 'chip',
        badge: 'badge',
        pill: 'pill',
        foldBox: 'pill',
        band: 'band',
        levelBand: 'band',
        zone: 'zone',
        swatch: 'zone',
        stageBg: 'stage',
        chosen: 'stage',
        foldHit: 'stage',
        target: 'target',
      };

      const PART_TOKENS = {
        card: ['rx:var(--stagemap-stage-map-card-radius)', 'stroke-width:var(--stagemap-stage-map-card-stroke)'],
        chip: ['rx:var(--stagemap-stage-map-chip-radius)', 'stroke-width:var(--stagemap-stage-map-chip-stroke)'],
        badge: ['rx:var(--stagemap-stage-map-badge-radius)', 'stroke-width:var(--stagemap-stage-map-badge-stroke)'],
        pill: ['rx:var(--stagemap-stage-map-pill-radius)', 'stroke-width:var(--stagemap-stage-map-pill-stroke)'],
        band: ['rx:var(--stagemap-stage-map-band-radius)', 'stroke-width:var(--stagemap-stage-map-band-stroke)'],
        zone: ['rx:var(--stagemap-stage-map-zone-radius)', 'stroke-width:var(--stagemap-stage-map-zone-stroke)'],
        stage: ['rx:var(--stagemap-stage-map-stage-radius)', 'stroke-width:var(--stagemap-stage-map-stage-stroke)'],
        target: ['rx:var(--stagemap-stage-map-into-radius)', 'stroke-width:var(--stagemap-stage-map-into-stroke)'],
        link: [null, 'stroke-width:var(--stagemap-stage-map-link-stroke)'],
        look: ['rx:var(--stagemap-radius-m)', null],
      };

      function readPartTokens(root) {
        const radii = Object.create(null);
        const strokes = Object.create(null);
        const probe = root.ownerDocument.createElement('span');
        probe.style.cssText = 'display:none;border-top-style:solid';
        root.append(probe);
        try {
          const cs = getComputedStyle(probe);
          const read = (decl) => {
            if (!decl) return null;
            const name = decl.slice(decl.indexOf('--'), -1);
            probe.style.setProperty('border-top-width', `var(${name},11111px)`);
            probe.style.setProperty('padding-top', `var(${name},22222px)`);
            const bt = cs.borderTopWidth;
            const pt = cs.paddingTop;
            if (!bt || bt !== pt) return null;
            const px = Number.parseFloat(pt);
            return Number.isFinite(px) && px >= 0 ? px : null;
          };
          for (const [part, [radDecl, strokeDecl]] of Object.entries(PART_TOKENS)) {
            if (radDecl) radii[part] = read(radDecl);
            strokes[part] = read(strokeDecl);
          }
        } finally {
          probe.remove();
        }
        return { radii, strokes };
      }

      const rxOf = (m, key, height = Number.POSITIVE_INFINITY) => {
        const dflt = (m?.profile ?? PROFILE_DEFAULT).corners[key];
        const cap = SHAPE_CAP[key] ?? Number.POSITIVE_INFINITY;
        const part = SHAPE_PART[key];
        const raw = m?.radii?.[part] ?? m?.cardRadius ?? dflt;
        return Math.min(raw, cap, height / 2);
      };

      function drawEdge(g, m, x, y, h, inset, r) {
        const wide = 4;
        const off = (d) => (d >= r ? 0 : r - Math.sqrt(r * r - (r - d) * (r - d)));
        if (off(inset) <= 0.5) {
          g.append('rect').attr('class', 'v-sm-edge').attr('x', x).attr('y', y + inset).attr('width', wide).attr('height', h - 2 * inset).attr('rx', rxOf(m, 'edge'));
          return;
        }
        const top = Math.max(inset, r > wide ? r - Math.sqrt(r * r - (r - wide) * (r - wide)) : 0);
        const left = r1(x + off(top));
        const arc = `A ${r1(r)} ${r1(r)} 0 0 0`;
        g.append('path')
          .attr('class', 'v-sm-edge')
          .attr('d', `M ${x + wide} ${r1(y + top)} H ${left} ${arc} ${x} ${r1(y + r)} V ${r1(y + h - r)} ${arc} ${left} ${r1(y + h - top)} H ${x + wide} Z`);
      }

      const WARNED_MOVES = new Set();
      function fold(d, at) {
        const relay = d.options?.layout === 'relay';
        const nodes = util.rows(d.nodes);
        const all = util.rows(d.changes);
        if (!all.length) return { nodes, sig: '' };
        const place = new Map(util.rows(d.moments).map((s, k) => [s.id, k]));
        const todo = all
          .map((c, k) => [place.get(c.moment) ?? Number.POSITIVE_INFINITY, k, c])
          .filter(([k]) => k <= at)
          .sort((a, b) => a[0] - b[0] || a[1] - b[1]);
        const cards = new Map(nodes.map((n) => [n.id, { ...n }]));
        for (const [, , c] of todo) {
          const card = cards.get(c.card);
          if (!card) continue;
          if (text(c.status)) card.status = c.status;
          if (text(c.stage) && relay) {
            const said = `"changes": a row moves the card ${show(c.card)} to another stage, which the relay layout does not draw; hiding and status changes apply.`;
            if (!WARNED_MOVES.has(said)) {
              WARNED_MOVES.add(said);
              console.warn(`stagemap stage-map: ${said}`);
            }
          } else if (text(c.stage)) card.stage = c.stage;
          if (typeof c.hidden === 'boolean') card.hidden = c.hidden;
        }
        const out = nodes.map((n) => cards.get(n.id) ?? n);
        return { nodes: out, sig: out.map((n) => `${n.status}|${n.stage}|${n.hidden === true}`).join(';') };
      }

      const name = (m, hidden) =>
        text(m.o.alt) ||
        (text(m.o.title) && [text(m.o.title), hidden && stagemap.markdown.plain(text(m.o.subtitle))].filter(Boolean).join('. ')) ||
        'Stage map';

      const ROW = Symbol('row');
      const RELAY_LANE = '\u0000relay';

      function model(d, every = d) {
        const o = d.options ?? {};
        const byId = (rows) => new Map(rows.map((r, i) => [r.id, Object.assign(r, { i })]));
        const stages = byId(d.stages.map((s) => ({ ...s })));
        const relay = o.layout === 'relay';
        const lanes = byId(relay ? [{ id: RELAY_LANE, label: '' }] : d.lanes.map((l) => ({ ...l })));
        const kinds = byId(kindLines(d.kinds || [], every.links || []).map((k) => ({ ...k, end: k.end ?? 'arrow', quiet: k.quiet === true, strong: k.strong === true, colour_from: k.colour_from ?? null, effect: effectOf(k) })));
        const zones = byId((d.zones || []).map((z) => ({ ...z })));
        const nodes = byId(
          d.nodes.map((n) => ({ ...n, stage: stages.get(n.stage), lane: lanes.get(relay ? RELAY_LANE : n.lane), zone: zones.get(n.zone), pill: undefined, wide: undefined, next: undefined, [ROW]: n })),
        );
        const links = (d.links || []).map((l, i) => ({
          ...l,
          i,
          from: nodes.get(l.from),
          to: nodes.get(l.to),
          kind: kinds.get(l.kind) || DEFAULT_KIND,
          item: rowId(l.item),
          lid: l[LINKNO] ?? String(i + 1),
          of: undefined,
          [ROW]: l,
        }));
        const itemRows = itemRowsOf(d, links);
        const items = byId(itemRows.map((r) => ({ ...r, label: asText(r.label) || r.id, group: asText(r.group) || null })));
        const stayCards = stayCardsOf(every);
        holdItems([...nodes.values()], links, items, stayCards, relay && listsItems({ o, nodes: [...nodes.values()] }));
        const statusMap = new Map();
        const baseStatuses = STATUSES.map((id) => ({
          id,
          label: o.status_labels?.[id] || id,
          tone: null,
          toneOverride: false,
          glyph: GLYPH[id],
          iconName: null,
          iconNodes: null,
          isDot: false,
        }));
        for (const st of baseStatuses) statusMap.set(st.id, st);

        const customStatuses = [];
        for (const row of util.rows(d.statuses)) {
          if (!util.isObject(row) || row.id === undefined || row.id === null) continue;
          const id = String(row.id);
          if (!id.trim()) continue;

          let iconNodes = null;
          let iconName = null;
          let isUnknownIcon = false;
          if (given(row, 'icon') && typeof row.icon === 'string' && row.icon.trim()) {
            iconName = row.icon.trim();
            if (stagemap.icons.includes(iconName)) {
              const ic = stagemap.ui.icon(iconName);
              if (ic) iconNodes = [...ic.childNodes].map((n) => n.cloneNode(true));
            } else {
              isUnknownIcon = true;
              if (!WARNED_ICONS.has(iconName)) {
                WARNED_ICONS.add(iconName);
                console.warn(`stagemap stage-map: no icon "${iconName}" (icons: ${stagemap.icons.join(', ')})${util.iconHint?.(iconName) ?? ''}`);
              }
            }
          }

          if (statusMap.has(id)) {
            const existing = statusMap.get(id);
            if (given(row, 'appearance')) existing.appearance = row.appearance;
            if (given(row, 'label') && typeof row.label === 'string') {
              existing.label = row.label;
            }
            if (given(row, 'tone') && TONES.includes(row.tone)) {
              existing.tone = row.tone;
              existing.toneOverride = true;
            }
            if (iconNodes) {
              existing.iconNodes = iconNodes;
              existing.iconName = iconName;
              existing.glyph = null;
              existing.isDot = false;
            } else if (isUnknownIcon) {
              existing.iconNodes = null;
              existing.iconName = null;
              existing.glyph = DOT_GLYPH;
              existing.isDot = true;
            }
          } else {
            const hasTone = given(row, 'tone') && TONES.includes(row.tone);
            const tone = hasTone ? row.tone : 'muted';
            const label = given(row, 'label') && typeof row.label === 'string' ? row.label : id;
            const glyph = iconNodes ? null : DOT_GLYPH;
            const custom = {
              id,
              label,
              tone,
              toneOverride: true,
              glyph,
              iconName,
              iconNodes,
              isDot: !iconNodes,
              appearance: given(row, 'appearance') ? row.appearance : undefined,
            };
            statusMap.set(id, custom);
            customStatuses.push(custom);
          }
        }
        const statuses = [...baseStatuses, ...customStatuses];
        statuses
          .filter((st) => st.isDot)
          .forEach((st, k) => {
            st.glyph = OWN_MARKS[k % OWN_MARKS.length];
            st.hollow = Math.floor(k / OWN_MARKS.length) % 2 === 1;
          });
        const statusLookup = statusMap;
        const word = (status) => statusLookup.get(status)?.label || o.status_labels?.[status] || status;
        const panel = d.stages.some((s) => s.text || s.overline || s.snippet) || (d.moments || []).length > 0;
        const steps = momentRows(d).map((s, i) => ({ ...s, i, stage: stages.get(s.stage) }));
        for (const l of links) {
          const own = given(l, 'moment') ? steps.findIndex((s) => s.id === l.moment) : -1;
          const here = steps.findIndex((s) => s.stage === l.to.stage);
          const later = steps.findIndex((s) => s.stage && s.stage.i >= l.to.stage.i);
          l.at = [own, here, later].find((k) => k >= 0) ?? null;
        }
        const moves = relay ? [] : util.rows(d.changes).filter((c) => text(c.stage));
        let far = -1;
        for (const s of steps) {
          far = Math.max(
            far,
            s.stage ? s.stage.i : -1,
            ...links.filter((l) => l.at === s.i).map((l) => l.to.stage.i),
            ...moves.filter((c) => c.moment === s.id).map((c) => stages.get(c.stage)?.i ?? -1),
          );
          s.reach = far;
        }
        return {
          scale: d[SCALE] ?? 1,
          boxWidth: d[BOX] ?? null,
          o,
          stages: [...stages.values()],
          lanes: [...lanes.values()],
          nodes: [...nodes.values()],
          links,
          kinds,
          zones: [...zones.values()],
          statuses,
          statusLookup,
          word,
          panel,
          steps,
          levels: o.layout === 'levels',
          dates: o.layout === 'dates',
          relay,
          items: [...items.values()],
          itemById: items,
          stayCards,
          target: nodes.get(o.into) || null,
          variants: d.variants || [],
        };
      }

      const WARNED_STAYS = new Set();
      const STAY_WARN_KEY = {
        item: 'stayWarnItem',
        card: 'stayWarnCard',
        step: 'stayWarnStep',
        order: 'stayWarnOrder',
        implied: 'stayWarnImplied',
        tableItem: 'stayWarnTableItem',
        tableCard: 'stayWarnTableCard',
        tableStep: 'stayWarnTableStep',
        tableOrder: 'stayWarnTableOrder',
      };
      function stayWarningLines(groups) {
        const lines = [];
        for (const [kind, list] of groups) {
          if (list.length === 1) {
            lines.push(list[0].text);
            continue;
          }
          const head = sayWord(STAY_WARN_KEY[kind], { n: list.length });
          const first = list.slice(0, 3).map((e) => `row ${e.row} (item ${show(e.item)})`).join(', ');
          const rest = list.length > 3 ? sayWord('stayWarnMore', { n: list.length - 3 }) : '';
          lines.push(`${head}: ${first}${rest}.`);
        }
        return lines;
      }
      function computeStays(data, variant) {
        if (!util.isObject(data)) return { stays: [], notes: [], warnings: [], groups: new Map(), momentIds: [] };
        const d = normalise(data);
        const warnings = [];
        const groups = new Map();
        const warn = (kind, row, item, message) => {
          warnings.push(message);
          let list = groups.get(kind);
          if (!list) {
            list = [];
            groups.set(kind, list);
          }
          list.push({ row, item, text: message });
        };
        const rawNodes = Array.isArray(d.nodes) ? d.nodes : [];
        const rawLinks = Array.isArray(d.links) ? d.links : [];
        const rawMoments = momentRows(d);
        const rawKinds = Array.isArray(d.kinds) ? d.kinds : [];
        const hasItemsList = d.items !== undefined && d.items !== null;
        const vIds = Array.isArray(d.variants)
          ? d.variants.filter((v) => util.isObject(v) && rowId(v.id) !== null).map((v) => rowId(v.id))
          : [];
        const variantId =
          variant === undefined
            ? [d.options?.variant, vIds[0]].find((id) => typeof id === 'string' && vIds.includes(id)) || null
            : variant === null
              ? null
              : rowId(variant);
        const isLevels = d.options?.layout === 'levels';
        const targetId = isLevels && util.isObject(d.options) && given(d.options, 'into') ? rowId(d.options.into) : null;
        const keepRow = (row) => !variantId || !text(row.variants) || several(row.variants).includes(variantId);
        const cardSet = new Set();
        const keptCards = new Set();
        for (const n of rawNodes) {
          if (!util.isObject(n) || !given(n, 'id')) continue;
          const id = rowId(n.id);
          if (id === null) continue;
          cardSet.add(id);
          if ((isLevels && id === targetId) || keepRow(n)) keptCards.add(id);
        }
        const momentIds = rawMoments.map((s) => (util.isObject(s) && given(s, 'id') ? rowId(s.id) : null));
        const stepIndex = new Map();
        momentIds.forEach((id, i) => {
          if (id !== null && !stepIndex.has(id)) stepIndex.set(id, i);
        });
        const momentList = util.rows(d.moments).length ? 'moments' : 'stages';
        const kindEffect = new Map();
        for (const k of rawKinds) {
          if (!util.isObject(k) || !given(k, 'id')) continue;
          const id = rowId(k.id);
          if (id !== null) kindEffect.set(id, effectOf(k));
        }
        const itemOrder = [];
        const seenItems = new Set();
        const itemRows = hasItemsList ? itemRowsOf(d, []) : itemRowsOf(d, rawLinks);
        for (const it of itemRows) {
          if (!seenItems.has(it.id)) {
            seenItems.add(it.id);
            itemOrder.push(it.id);
          }
        }
        const knownItems = hasItemsList ? seenItems : null;
        const byItem = new Map();
        for (let idx = 0; idx < rawLinks.length; idx++) {
          const l = rawLinks[idx];
          if (!util.isObject(l)) continue;
          const itemId = given(l, 'item') ? rowId(l.item) : null;
          if (itemId === null) continue;
          const rowNum = idx + 1;
          const linkId = l[LINKNO] ?? String(rowNum);
          if (knownItems && !knownItems.has(itemId)) {
            warn('item', rowNum, itemId, `"links" row ${rowNum} (item ${show(itemId)}): "item" is ${show(itemId)}, which is not in "items"; skipped.`);
            continue;
          }
          const from = given(l, 'from') ? rowId(l.from) : null;
          const to = given(l, 'to') ? rowId(l.to) : null;
          if (from === null || !cardSet.has(from)) {
            warn('card', rowNum, itemId, `"links" row ${rowNum} (item ${show(itemId)}): "from" is ${show(from ?? '')}, which is not a card in this data; skipped.`);
            continue;
          }
          if (to === null || !cardSet.has(to)) {
            warn('card', rowNum, itemId, `"links" row ${rowNum} (item ${show(itemId)}): "to" is ${show(to ?? '')}, which is not a card in this data; skipped.`);
            continue;
          }
          const stepWord = given(l, 'moment') ? rowId(l.moment) : null;
          let ownStep = null;
          if (stepWord !== null) {
            if (!stepIndex.has(stepWord)) {
              warn('step', rowNum, itemId, `"links" row ${rowNum} (item ${show(itemId)}): "moment" is ${show(stepWord)}, which is not in "${momentList}"; skipped.`);
              continue;
            }
            ownStep = stepIndex.get(stepWord);
          }
          if (variantId && (!keepRow(l) || !keptCards.has(from) || !keptCards.has(to))) continue;
          const kindId = given(l, 'kind') ? rowId(l.kind) : null;
          const effect = kindId !== null ? (kindEffect.get(kindId) ?? 'move') : 'move';
          let list = byItem.get(itemId);
          if (!list) {
            list = [];
            byItem.set(itemId, list);
          }
          list.push({ linkId, from, to, ownStep, stepWord, effect, rowNum, step: -1 });
        }
        const tableBy = new Map();
        const rawStays = Array.isArray(d.stays) ? d.stays : [];
        const left = (v) => v === undefined || v === null || isBlank(v);
        const shown = (v) => (v instanceof Date ? (Number.isNaN(v.getTime()) ? null : v.toISOString()) : asText(v) || null);
        rawStays.forEach((r, idx) => {
          if (!util.isObject(r)) return;
          const rowNum = idx + 1;
          const itemId = given(r, 'item') ? rowId(r.item) : null;
          if (itemId === null) return;
          const at = `"stays" row ${rowNum} (item ${show(itemId)})`;
          if (!seenItems.has(itemId)) {
            warn('tableItem', rowNum, itemId, `${at}: "item" is ${show(itemId)}, which is not an item of this map; skipped.`);
            return;
          }
          const card = given(r, 'card') ? rowId(r.card) : null;
          if (card === null || !cardSet.has(card)) {
            warn('tableCard', rowNum, itemId, `${at}: "card" is ${show(card ?? '')}, which is not a card in this data; skipped.`);
            return;
          }
          const position = (key) => {
            if (left(r[key])) return { value: null };
            const found = stepIndex.get(rowId(r[key]));
            if (found !== undefined) return { value: found };
            warn('tableStep', rowNum, itemId, `${at}: "${key}" is ${show(r[key])}, which is not an id in "${momentList}"; skipped.`);
            return null;
          };
          const [step, until] = [position('moment'), position('until_moment')];
          if (!step || !until) return;
          if (until.value !== null && until.value < (step.value ?? -1)) {
            warn('tableOrder', rowNum, itemId, `${at}: "until_moment" ${show(momentIds[until.value])} is before "moment" ${show(momentIds[step.value])}; skipped.`);
            return;
          }
          if (!tableBy.has(itemId)) tableBy.set(itemId, []);
          tableBy.get(itemId).push({ card, step: step.value ?? -1, until: until.value, start: shown(r.start), end: shown(r.end), note: shown(r.note), status: shown(r.status), tone: shown(r.tone), keep: keptCards.has(card) });
        });
        const stays = [];
        const notes = [];
        for (const itemId of itemOrder) {
          const own = tableBy.get(itemId);
          if (own) {
            let n = 0;
            const been = new Set();
            for (const r of own) {
              if (!r.keep) continue;
              stays.push({
                item: itemId,
                card: r.card,
                seq: ++n,
                step: r.step,
                until_step: r.until,
                open: r.until === null,
                return: been.has(r.card),
                implied: false,
                ended: false,
                link_in: null,
                link_out: null,
                start: r.start,
                end: r.end,
                note: r.note,
                status: r.status,
                tone: r.tone,
              });
              been.add(r.card);
            }
            continue;
          }
          const list = byItem.get(itemId);
          if (!list || !list.length) continue;
          let prevStep = -1;
          let maxStep = -1;
          for (const link of list) {
            if (link.ownStep !== null) {
              if (link.ownStep < maxStep) {
                warn('order', link.rowNum, itemId, `"links" row ${link.rowNum} (item ${show(itemId)}): "moment" ${show(link.stepWord)} is before an earlier row's moment for this item.`);
              }
              link.step = link.ownStep;
              prevStep = link.ownStep;
              if (link.ownStep > maxStep) maxStep = link.ownStep;
            } else {
              link.step = prevStep;
            }
          }
          if (list.length > 1) list.sort((a, b) => a.step - b.step || a.rowNum - b.rowNum);
          let seq = 0;
          const openByCard = new Map();
          const visited = new Set();
          let warnedImplied = false;
          const openStay = (card, step, linkIn) => {
            const ret = visited.has(card);
            visited.add(card);
            const v = {
              item: itemId,
              card,
              seq: ++seq,
              step,
              until_step: null,
              open: true,
              return: ret,
              implied: false,
              ended: false,
              link_in: linkIn,
              link_out: null,
              start: null,
              end: null,
              note: null,
              status: null,
              tone: null,
            };
            stays.push(v);
            openByCard.set(card, v);
            return v;
          };
          const closeStay = (v, step, linkOut, ended = false) => {
            v.until_step = step;
            v.open = false;
            if (linkOut !== null) v.link_out = linkOut;
            if (ended) v.ended = true;
            openByCard.delete(v.card);
          };
          openStay(list[0].from, -1, null);
          for (const link of list) {
            const { from: F, to: T, step: s, linkId, effect } = link;
            if (effect === 'note' || effect === 'stay') {
              const target = openByCard.get(F) ?? openByCard.get(T) ?? null;
              notes.push({ item: itemId, seq: target ? target.seq : null, link: linkId, effect });
              continue;
            }
            const openF = openByCard.get(F);
            if (openF) {
              closeStay(openF, s, linkId);
            } else if (!visited.has(F)) {
              visited.add(F);
              stays.push({
                item: itemId,
                card: F,
                seq: ++seq,
                step: s,
                until_step: s,
                open: false,
                return: false,
                implied: true,
                ended: false,
                link_in: null,
                link_out: linkId,
                start: null,
                end: null,
                note: null,
                status: null,
                tone: null,
              });
              if (!warnedImplied) {
                warnedImplied = true;
                warn('implied', link.rowNum, itemId, `"links" row ${link.rowNum} (item ${show(itemId)}): starts from ${show(F)}, which has no stay yet; added an implied stay.`);
              }
            }
            if (!openByCard.get(T)) openStay(T, s, linkId);
            if (effect === 'end') {
              for (const [card, v] of openByCard) {
                v.until_step = s;
                v.open = false;
                if (card === T) v.ended = true;
                else v.link_out = linkId;
              }
              openByCard.clear();
            }
          }
        }
        return { stays, notes, warnings, groups, momentIds, tabled: tableBy };
      }
      const publicStays = ({ stays, momentIds }) =>
        stays.map((s) => ({
          item: s.item,
          card: s.card,
          seq: s.seq,
          moment: momentIds[s.step] ?? null,
          until_moment: s.until_step === null ? null : (momentIds[s.until_step] ?? null),
          open: s.open,
          return: s.return,
          implied: s.implied,
          ended: s.ended,
          link_in: s.link_in,
          link_out: s.link_out,
          start: s.start,
          end: s.end,
          note: s.note,
          status: s.status,
          tone: s.tone,
        }));
      function stayCardsOf(data) {
        const out = new Map();
        if (!Array.isArray(data?.stays) || !data.stays.length) return out;
        for (const [item, rows] of computeStays(data, null).tabled) out.set(item, new Set(rows.map((r) => r.card)));
        return out;
      }
      function holdItems(nodes, links, itemById, stayCards, byStays = false) {
        for (const n of nodes) Object.assign(n, { items: [], rowItems: [] });
        const linked = new Set(links.map((l) => l.item));
        for (const l of links) {
          if (l.item === null || !itemById.has(l.item)) continue;
          for (const n of [l.from, l.to]) {
            if (n && !n.items.includes(l.item)) n.items.push(l.item);
            if (n && !stayCards.has(l.item) && !n.rowItems.includes(l.item)) n.rowItems.push(l.item);
          }
        }
        for (const [item, cards] of stayCards) {
          if (!itemById.has(item)) continue;
          for (const n of nodes) {
            if (!cards.has(n.id)) continue;
            if (!n.rowItems.includes(item)) n.rowItems.push(item);
            if (byStays && !linked.has(item) && !n.items.includes(item)) n.items.push(item);
          }
        }
        for (const n of nodes) for (const list of [n.items, n.rowItems]) list.sort((a, b) => itemById.get(a).i - itemById.get(b).i);
      }
      function staysOf(data, variant) {
        const found = computeStays(data, variant);
        return { stays: publicStays(found), notes: found.notes, warnings: found.warnings };
      }

      const r1 = (v) => Math.round(v * 10) / 10;
      const pt = ([x, y]) => `${r1(x)},${r1(y)}`;
      const curve = (segs) =>
        segs
          .map(([p0, c1, c2, p], k) => `${k && Math.hypot(p0[0] - segs[k - 1][3][0], p0[1] - segs[k - 1][3][1]) < 0.01 ? '' : `M${pt(p0)}`}C${pt(c1)} ${pt(c2)} ${pt(p)}`)
          .join('');
      function routeSeg(kind, p, q, P = PROFILE_DEFAULT) {
        switch (P.route.form) {
          case 'curved':
          case 'right-angle':
          case 'straight':
          default:
            return kind === 'bend' ? [p, [(p[0] + q[0]) / 2, p[1]], [(p[0] + q[0]) / 2, q[1]], q] : [p, p, q, q];
        }
      }
      const bend = (p, q, P = PROFILE_DEFAULT) => routeSeg('bend', p, q, P);
      const straight = (p, q, P = PROFILE_DEFAULT) => routeSeg('straight', p, q, P);

      function bezier([p0, c1, c2, p3], t) {
        const u = 1 - t;
        const at = (k) => u * u * u * p0[k] + 3 * u * u * t * c1[k] + 3 * u * t * t * c2[k] + t * t * t * p3[k];
        return [at(0), at(1)];
      }

      const RAIL_GAP = 3.4;
      function rails(segs) {
        const runs = [];
        for (const [k, seg] of segs.entries()) {
          const joined = k && Math.hypot(seg[0][0] - segs[k - 1][3][0], seg[0][1] - segs[k - 1][3][1]) < 0.01;
          const pts = d3.range(joined ? 1 : 0, 17).map((t) => bezier(seg, t / 16));
          if (joined) runs[runs.length - 1].push(...pts);
          else runs.push(pts);
        }
        return [-1, 1].map((side) =>
          runs
            .map((run) => {
              const pts = run.filter((q, i) => !i || Math.hypot(q[0] - run[i - 1][0], q[1] - run[i - 1][1]) > 0.01);
              if (pts.length < 2) return '';
              const moved = pts.map((q, i) => {
                const [a, b] = [pts[Math.max(0, i - 1)], pts[Math.min(pts.length - 1, i + 1)]];
                const len = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1;
                const off = (side * RAIL_GAP) / 2;
                return [q[0] - ((b[1] - a[1]) / len) * off, q[1] + ((b[0] - a[0]) / len) * off];
              });
              return `M${moved.map(pt).join('L')}`;
            })
            .join(''),
        );
      }

      function linePath(g, k, segs, d = curve(segs)) {
        g.append('path').attr('class', `v-sm-link v-sm-${k.line}`).attr('d', d);
        if (k.line === 'double') for (const r of rails(segs)) g.append('path').attr('class', 'v-sm-rail').attr('d', r);
      }

      const WIDE_CHAR = /[\u1100-\u115F\u2E80-\u303E\u3041-\u33FF\u3400-\u4DBF\u4E00-\u9FFF\uA000-\uA4CF\uAC00-\uD7A3\uF900-\uFAFF\uFE30-\uFE4F\uFF00-\uFF60\uFFE0-\uFFE6\u{1F300}-\u{1FAFF}\u{20000}-\u{3FFFD}]/u;
      const EMOJI_CHAR = /[\u2600-\u27BF\u{1F000}-\u{1FAFF}]/u;
      const isWide = (c) => EMOJI_CHAR.test(c) || WIDE_CHAR.test(c);
      const SEGMENTER = typeof Intl.Segmenter === 'function' ? new Intl.Segmenter(undefined, { granularity: 'grapheme' }) : null;
      const lettersOf = (value) => {
        const s = String(value);
        return SEGMENTER && /[^\u0020-\u007E]/.test(s) ? Array.from(SEGMENTER.segment(s), (x) => x.segment) : [...s];
      };
      const cellsOf = (value) => {
        let n = 0;
        for (const c of lettersOf(value)) n += EMOJI_CHAR.test(c) ? 2.4 : WIDE_CHAR.test(c) ? 2 : 1;
        return n;
      };
      function piecesOf(value) {
        const out = [];
        for (const word of String(value).split(/\s+/).filter(Boolean)) {
          let run = '';
          let space = out.length > 0;
          const put = (piece) => {
            out.push({ piece, space });
            space = false;
          };
          for (const c of lettersOf(word)) {
            if (!isWide(c)) {
              run += c;
              continue;
            }
            if (run) put(run);
            run = '';
            put(c);
          }
          if (run) put(run);
        }
        return out;
      }
      function wrapTo(text, room, width) {
        const lines = [];
        let line = '';
        for (const { piece, space } of piecesOf(text)) {
          const next = line ? `${line}${space ? ' ' : ''}${piece}` : piece;
          if (width(next) <= room) {
            line = next;
            continue;
          }
          if (line) lines.push(line);
          const rest = lettersOf(piece);
          let from = 0;
          while (rest.length - from > 1 && width(rest.slice(from).join('')) > room) {
            let low = 1;
            let high = rest.length - from - 1;
            while (low < high) {
              const mid = Math.ceil((low + high) / 2);
              if (width(rest.slice(from, from + mid).join('')) <= room) low = mid;
              else high = mid - 1;
            }
            lines.push(rest.slice(from, from + low).join(''));
            from += low;
          }
          line = rest.slice(from).join('');
        }
        if (line) lines.push(line);
        return lines;
      }
      function cutTo(value, room) {
        let out = '';
        let n = 0;
        for (const c of lettersOf(value)) {
          n += cellsOf(c);
          if (out && n > room) break;
          out += c;
        }
        return out;
      }

      function fit(text, room, lines) {
        const max = Math.max(1, room);
        const all = wrapTo(text, max, cellsOf);
        const kept = all.slice(0, lines);
        if (all.length > lines) kept[kept.length - 1] = `${cutTo(kept[kept.length - 1], Math.max(1, max - 1)).trimEnd()}…`;
        return kept.length ? kept : [''];
      }

      const FLAG_TONE = 'warn';
      const FOLD_ROOM = 24;
      const flagFit = (s, room, P = PROFILE_DEFAULT) => {
        if (!s.flag) return { word: '', w: 0 };
        const word = fit(s.flag, Math.max(3, Math.floor((room - 14) / P.letters.flatSmall)), 1)[0];
        return { word, w: cellsOf(word) * P.letters.flatSmall + 14 };
      };
      function drawFlag(head, s, { word, w }, right, y, m) {
        if (!word) return;
        const g = head.append('g').attr('class', `v-sm-flag ${toneClass(s.tone || FLAG_TONE)}`).attr('data-part', 'badge');
        g.append('rect').attr('class', 'sm-chip-bg').attr('x', r1(right - w)).attr('y', y).attr('width', r1(w)).attr('height', 17).attr('rx', rxOf(m, 'badge'));
        g.append('text').attr('class', 'sm-chip-txt').attr('x', r1(right - w / 2)).attr('y', y + 12.2).attr('text-anchor', 'middle').text(word);
      }
      const LANE_LETTER = 7.2;
      const STAGE_LETTER = 7.4;
      function nameLines(m, name, room, letter, lines, cls) {
        const max = Math.max(1, Math.floor(room / letter));
        const drawn = (t) => (m.nameWidth ? m.nameWidth(t, cls) : cellsOf(t) * letter);
        const long = new Set();
        let cut = false;
        const words = piecesOf(name)
          .map(({ piece, space }) => {
            let word = piece;
            if (cellsOf(word) > max) {
              if (drawn(word) > room) {
                const letters = lettersOf(word);
                while (letters.length > 1 && drawn(`${letters.join('')}…`) > room) letters.pop();
                word = `${letters.join('')}…`;
                cut = true;
              }
              long.add(word);
            }
            return `${space ? ' ' : ''}${word}`;
          })
          .join('');
        const all = wrapTo(words, max, (t) => (long.has(t) ? Math.min(max, cellsOf(t)) : cellsOf(t)));
        const kept = all.slice(0, lines);
        if (all.length > lines) {
          const last = kept[kept.length - 1];
          kept[kept.length - 1] = long.has(last) && drawn(`${last}…`) <= room ? `${last}…` : `${cutTo(last, Math.max(1, max - 1)).trimEnd()}…`;
          cut = true;
        }
        return { lines: kept.length ? kept : [''], cut };
      }
      function nameColumn(m, P, width, portrait) {
        const usual = width < 560 ? P.sizes.labelWNarrow : P.sizes.labelW;
        if (!m.nameWidth) return usual;
        const spare = 18 + FOLD_ROOM;
        const [list, cls, letter] = portrait ? [m.stages, 'v-sm-stage', STAGE_LETTER] : [m.lanes ?? [], 'v-sm-lane', LANE_LETTER];
        const fitting = Math.floor((usual - spare) / (letter * P.zoomSmall));
        const long = list.flatMap((x) => piecesOf(x.label ?? '')).filter(({ piece }) => cellsOf(piece) > fitting);
        const need = Math.max(0, ...long.map(({ piece }) => Math.ceil(m.nameWidth(piece, cls)) + spare));
        return Math.max(usual, Math.min(Math.round(P.sizes.labelW * 1.5), need));
      }

      const headName = (m, s) => `Stage ${s.i + 1} of ${m.stages.length}: ${s.label}${text(s.subtitle) ? `, ${text(s.subtitle)}` : ''}${s.flag ? `, ${s.flag}` : ''}`;

      const LABEL_CHARS = 9;
      const LABEL_WIDEST = 22;
      const CORNER = 6;

      const EM_NARROW = new Set([...'iljtfrI.,:;\'"!|()[]']);
      const EM_WIDE = new Set([...'mwMW@%']);
      const EM_CAP = new Set([...'ABCDEFGHJKLNOPQRSTUVXYZ0123456789']);
      const emOf = (c) => (EMOJI_CHAR.test(c) ? 1.3 : WIDE_CHAR.test(c) ? 1 : c === ' ' ? 0.28 : EM_NARROW.has(c) ? 0.3 : c === 'M' || c === 'W' ? 0.92 : EM_WIDE.has(c) ? 0.82 : EM_CAP.has(c) ? 0.68 : 0.54);

      const deepFreeze = (obj) => {
        for (const v of Object.values(obj)) if (v && typeof v === 'object' && !Object.isFrozen(v)) deepFreeze(v);
        return Object.freeze(obj);
      };

      const DENSITIES_AUTO = { card: 64, lines: 5, minCard: 150, gap: 16, colGap: 12, name: 21, lane: 6, gutter: 34, gutterLabels: 66, alley: 22, alleyLabels: 34, alleyEdge: 18 };
      const PROFILE_DEFAULT = deepFreeze({
        zoom: 1,
        zoomSmall: 1,
        rows: {
          row: 20,
          line: 14,
          foot: 22,
          chip: 13,
          sub: 14,
          chipBox: 17,
          chipChar: 6.4,
          chipWrap: 7,
        },
        densities: {
          auto: DENSITIES_AUTO,
          compact: { card: 50, lines: 1, minCard: 132, gap: 8, colGap: 12, name: 19, lane: 6, gutter: 34, gutterLabels: 66, alley: 22, alleyLabels: 34, alleyEdge: 18 },
          comfortable: { card: 76, lines: 5, minCard: 176, gap: 20, colGap: 16, name: 24, lane: 10, gutter: 44, gutterLabels: 76, alley: 28, alleyLabels: 40, alleyEdge: 22 },
          fit: { ...DENSITIES_AUTO, fit: true },
        },
        pad: {
          left: 14,
          right: 8,
          chip: 12,
          who: 10,
          line: 16,
          nextLine: 15,
          pillHead: 6,
          pillChip: 26,
          pillMore: 10,
          pillInside: 4,
          pillGap: 6,
          badge: 14,
          labelX: 12,
          labelY: 6,
          labelLine: 12,
        },
        letters: {
          px: 13,
          heavy: 1.04,
          em: emOf,
          flatName: 7.3,
          flatSmall: 6.2,
          flatZone: 6.6,
          flatLabel: 6.3,
          smallPx: 11.5,
          headFit: 7.2,
        },
        gaps: {
          sharedGap: 22,
          gutterMax: 72,
          laneTop: 14,
          laneTail: 38,
          zoneRoom: 18,
          zoneRoomStack: 24,
          lvGap: 14,
          lvPad: 14,
          lvHead: 30,
          rail: 38,
          inset: 10,
          laneLine: 16,
        },
        relay: {
          pad: 14,
          gap: 32,
          gapMin: 24,
          gapMax: 96,
          cardGap: 10,
          listGap: 16,
          lane: 20,
          laneGap: 8,
          clear: 8,
          levelGap: 8,
          portPad: 7,
          bandHead: 24,
          bandGap: 12,
          minStage: 56,
          densities: {
            compact: { pitch: 46, single: 34, step: 9, packSingle: false },
            comfortable: { pitch: 52, single: 42, step: 9, packSingle: false },
            auto: { pitch: 64, single: 48, step: 10, packSingle: true },
          },
        },
        sizes: {
          head: 34,
          labelW: 116,
          labelWNarrow: 84,
          pillH: 28,
          pillW: 112,
          pillPitch: 18,
          fitMin: 120,
          fitMax: 260,
          relayMinCard: 88,
          relayLabelCard: 136,
          lvCard: 150,
          lvCardH: 50,
          badgeH: 17,
          pillMoreMin: 26,
        },
        zone: {
          landRoom: 16,
          landX: 10,
          landY: 14,
          landBoxX0: 9,
          landBoxY0: 2,
          landBoxRight: 11,
          landBoxBottom: 18,
          line: 12,
          portraitX: 6,
          portraitY: 15,
          portraitBoxX0: 3,
          portraitBoxY0: 5,
          portraitBoxRight: 5,
          portraitBoxBottom: 6,
          portraitBoxPad: 2,
          landPad: { behind: 9, ahead: 9, prev: 21, next: 9 },
          portraitPad: { behind: 8, ahead: 8, next: 8 },
          nameInset: 14,
          portraitFallbackRoom: 58,
        },
        route: {
          form: null,
          radius: 8,
          margin: 6,
          stub: 8,
          track: 5,
          approach: 16,
          clear: 6,
          pillClear: {
            landscape: { along: { near: 11, reach: 25 }, across: { near: 9, reach: 28 } },
            portrait: { along: { near: 38, reach: 15 }, across: { near: 28, reach: 9 } },
          },
          guardPad: 1,
          backClimb: 40,
          loopLand: { inset: 34, up: 30, out: 22, c2y: 6, endY: 14 },
          loopPortrait: { minY: 10, insetY: 34, insetX: 14, c1x: 6, c1y: 24, c2x: 42 },
          sameStageOut: 30,
          backDip: 26,
          gapOffset: 3,
        },
        outset: { x: 0, y: 0 },
        corners: {
          card: 7,
          levelCard: 6,
          target: 10,
          foldBox: 14,
          pill: 6,
          zone: 12,
          swatch: 4,
          band: 6,
          levelBand: 8,
          stageBg: 6,
          chosen: 6,
          foldHit: 5,
          edge: 2,
          chip: 8.5,
          foldChip: 8,
          badge: 8.5,
        },
      });
      const PORTRAIT_SUB = 190;
      const SUB_ROOM = 84;
      const subRoomOf = (words, room, P) => Math.max(4, Math.floor((room - (WIDE_CHAR.test(words) ? 12 : 0)) / P.rows.chipChar));
      const subLines = (s, room, P = PROFILE_DEFAULT) => (text(s.subtitle) ? whole(s.subtitle, subRoomOf(s.subtitle, room, P)).length : 0);
      const SCALE = Symbol('the font scale of the look');
      const BOX = Symbol('the width of the box the map is drawn in');
      const fontScaleOf = (el) => {
        const n = Number.parseFloat(getComputedStyle(el).getPropertyValue('--stagemap-font-scale'));
        return Number.isFinite(n) && n > 0 ? n : 1;
      };
      const SCALED = new WeakMap();
      function scaledProfile(base, s) {
        if (s === 1) return base;
        if (!SCALED.has(base)) SCALED.set(base, new Map());
        if (SCALED.get(base).has(s)) return SCALED.get(base).get(s);
        const grow = (px) => Math.max(12, px * s) / Math.max(12, px);
        const [zoom, zoomSmall] = [grow(13), grow(12)];
        const by = (part, factor, keys = Object.keys(part)) => ({ ...part, ...Object.fromEntries(keys.map((k) => [k, part[k] * factor])) });
        const out = deepFreeze({
          ...base,
          zoom,
          zoomSmall,
          rows: by(base.rows, zoomSmall),
          densities: Object.fromEntries(Object.entries(base.densities).map(([name, d]) => [name, by(d, zoom, ['card', 'name'])])),
          pad: by(by(base.pad, zoom, ['line']), zoomSmall, ['nextLine', 'labelLine']),
          letters: by(by(base.letters, zoom, ['px', 'flatName']), zoomSmall, ['flatSmall', 'flatZone', 'flatLabel', 'smallPx', 'headFit']),
          gaps: by(base.gaps, zoomSmall, ['laneLine', 'lvHead', 'zoneRoom', 'zoneRoomStack']),
          sizes: by(by(base.sizes, zoom, ['lvCardH']), zoomSmall, ['head', 'labelW', 'labelWNarrow', 'pillH', 'pillPitch', 'badgeH', 'relayLabelCard']),
          zone: by(base.zone, zoomSmall, ['line', 'landY', 'portraitY', 'landBoxBottom']),
          ...(base.relay && { relay: { ...by(base.relay, zoomSmall, ['lane', 'bandHead']), densities: Object.fromEntries(Object.entries(base.relay.densities).map(([name, d]) => [name, by(d, zoom, ['pitch', 'single'])])) } }),
        });
        SCALED.get(base).set(s, out);
        return out;
      }
      const ZONED = new WeakMap();
      function zoneProfile(m, base) {
        if (!m.zones?.length || m.dates || m.levels || isPortrait(m)) return base;
        const zp = base.zone ?? PROFILE_DEFAULT.zone;
        const room = Math.floor((densityOf(m, base).minCard + zp.landPad.behind + zp.landPad.ahead - zp.landRoom) / base.letters.flatZone);
        const lines = Math.max(1, ...m.zones.filter((z) => m.nodes.some((n) => n.zone === z || n.zone === z.id)).map((z) => (cellsOf(z.label) <= room ? 1 : Math.min(3, whole(z.label, room).length))));
        if (lines === 1) return base;
        if (!ZONED.has(base)) ZONED.set(base, new Map());
        if (!ZONED.get(base).has(lines)) {
          const more = (lines - 1) * zp.line;
          ZONED.get(base).set(lines, {
            ...base,
            gaps: { ...base.gaps, zoneRoom: base.gaps.zoneRoom + more, zoneRoomStack: base.gaps.zoneRoomStack + more },
            zone: { ...zp, lines, landBoxBottom: zp.landBoxBottom + more, landPad: { ...zp.landPad, prev: zp.landPad.prev + more } },
          });
        }
        return ZONED.get(base).get(lines);
      }
      function stageNameLines(m, P) {
        if (m.dates || m.levels || !m.boxWidth || isPortrait(m)) return 1;
        const look = lookOf(m);
        if (look.head === 'left') {
          if (m.leftHead?.base !== P) {
            const spans = look.headSpans?.(m, P) ?? columnSpans(m, P);
            const lines = m.stages.map((s, i) => headWords(m, s.label, headRoom(spans[i], flagFit(s, Number.MAX_SAFE_INTEGER, P).w), P).length);
            m.leftHead = { base: P, names: Math.max(1, ...lines) };
          }
          return m.leftHead.names;
        }
        const column = Math.max(densityOf(m, P).minCard, Math.floor((m.boxWidth - Math.max(P.sizes.labelW, nameColumn(m, P, m.boxWidth, false))) / Math.max(1, m.stages.length)) - densityOf(m, P).gutter);
        return Math.max(1, ...m.stages.map((s) => nameLines(m, s.label, column - 20 - FOLD_ROOM, STAGE_LETTER * P.zoomSmall, 3, 'v-sm-stage').lines.length));
      }
      const headLines = (m, P) => (m.headProfile?.profile === P ? m.headProfile.names : 1);
      const headRoom = (span, flagW) => span - (flagW ? flagW + 16 : 4);
      function columnSpans(m, P) {
        const D = densityOf(m, P);
        const column = Math.max(D.minCard, Math.floor((m.boxWidth - Math.max(P.sizes.labelW, nameColumn(m, P, m.boxWidth, false))) / Math.max(1, m.stages.length)) - D.gutter);
        return m.stages.map(() => column - FOLD_ROOM);
      }
      function relayHeadSpans(m, P) {
        const narrow = m.boxWidth - PANEL_W - 12;
        const beside = m.panel && !m.hosted?.has('stage') && narrow >= widthNeed(m, narrow, P);
        const { cardW, gap } = relayNeed(m, Math.max(MIN_ROOM, beside ? narrow : m.boxWidth), P);
        return cardW.map((w, i) => w + (i === cardW.length - 1 ? relayOf(P).pad : Math.ceil(gap / 2)));
      }
      const headWords = (m, label, room, P) =>
        wrapTo(label, Math.max(24, room), m.textWidth ? (t) => m.textWidth(t, 'v-sm-stage v-sm-stageleft') : (t) => cellsOf(t) * 8.2 * P.zoomSmall);
      function laneNameLines(m, P) {
        const room = densityOf(m, P).minCard - 18 - FOLD_ROOM;
        return Math.max(1, ...(m.lanes ?? []).map((lane) => nameLines(m, lane.label, room, LANE_LETTER * P.zoomSmall, 3, 'v-sm-lane').lines.length));
      }
      function profileOf(m) {
        const scaled = scaledProfile(visual._profile || PROFILE_DEFAULT, m?.scale ?? 1);
        const base = m?.stages ? zoneProfile(m, scaled) : scaled;
        if (!m?.stages) return base;
        const names = isPortrait(m) && !m.dates && !m.levels ? laneNameLines(m, base) : stageNameLines(m, base);
        if (names === 1 && !m.stages.some((s) => text(s.subtitle))) return base;
        if (m.headProfile?.base !== base) {
          const room = m.relay ? SUB_ROOM : densityOf(m, base).minCard;
          const spans = m.relay && m.boxWidth ? relayHeadSpans(m, base) : null;
          const lines = Math.max(...m.stages.map((s, i) => subLines(s, spans ? spans[i] - 4 : room, base)));
          m.headProfile = { base, profile: { ...base, sizes: { ...base.sizes, head: base.sizes.head + (lines + names - 1) * base.rows.sub } }, lines, names };
        }
        return m.headProfile.profile;
      }
      const subRoom = (m, P) => (m.headProfile?.profile === P ? m.headProfile.lines * P.rows.sub : 0);

      const SCREEN_SIDE = Object.freeze({ right: 0, bottom: 1, left: 2, top: 3 });
      const FRAME_SIDES = Object.freeze({
        landscape: Object.freeze({
          AHEAD: SCREEN_SIDE.right,
          NEXT: SCREEN_SIDE.bottom,
          BEHIND: SCREEN_SIDE.left,
          PREV: SCREEN_SIDE.top,
        }),
        portrait: Object.freeze({
          AHEAD: SCREEN_SIDE.bottom,
          NEXT: SCREEN_SIDE.right,
          BEHIND: SCREEN_SIDE.top,
          PREV: SCREEN_SIDE.left,
        }),
      });
      function sidesOf(orientation) {
        return visual._sides || FRAME_SIDES[orientation];
      }
      const isPortrait = (m) => !m.levels && !m.dates && !m.relay && orientationWord(m.o.orientation) === 'portrait';

      function zoneNameRoom(m, P, D) {
        const inset = (P.zone ?? PROFILE_DEFAULT.zone).nameInset;
        const words = m.zones.filter((z) => m.nodes.some((n) => n.zone === z)).flatMap((z) => piecesOf(z.label).map((p) => p.piece));
        const need = Math.ceil((d3.max(words, cellsOf) ?? 0) * P.letters.flatZone) + inset;
        return Math.max(P.gaps.gutterMax, Math.min(D.minCard, need));
      }

      function frameOf(m, P = profileOf(m), width = Number.POSITIVE_INFINITY) {
        const D = densityOf(m, P);
        const portrait = isPortrait(m);
        const orientation = portrait ? 'portrait' : 'landscape';
        const laneW = Math.max(nameColumn(m, P, width, portrait), portrait && m.stages.some((s) => text(s.subtitle)) ? PORTRAIT_SUB : 0);
        const nameRoom = portrait ? zoneNameRoom(m, P, D) : 0;
        const zp = P.zone ?? PROFILE_DEFAULT.zone;
        const pr = P.route ?? PROFILE_DEFAULT.route;
        const pc = pr.pillClear ?? PROFILE_DEFAULT.route.pillClear;
        return {
          orientation,
          bounded: portrait ? 'across' : 'along',
          sides: sidesOf(orientation),
          lead: portrait ? { along: P.sizes.head, across: laneW } : { along: laneW, across: P.sizes.head },
          card: portrait ? { along: D.card, across: D.minCard } : { along: D.minCard, across: D.card },
          gutter: {
            base: D.gutter,
            labels: D.gutterLabels,
          },
          pill: portrait ? { along: P.sizes.pillH, across: P.sizes.pillW } : { along: P.sizes.pillW, across: P.sizes.pillH },
          outset: portrait ? { along: P.outset.y, across: P.outset.x } : { along: P.outset.x, across: P.outset.y },
          margin: portrait
            ? { along: P.route.margin + P.outset.y, across: P.route.margin + P.outset.x }
            : { along: P.route.margin + P.outset.x, across: P.route.margin + P.outset.y },
          zoneRoom: portrait ? nameRoom : P.gaps.zoneRoom,
          zonePad: portrait ? { ...(zp.portraitPad ?? PROFILE_DEFAULT.zone.portraitPad), prev: nameRoom } : (zp.landPad ?? PROFILE_DEFAULT.zone.landPad),
          pillClear: portrait ? pc.portrait : pc.landscape,
        };
      }

      function labelLines(label) {
        for (let room = LABEL_CHARS; room <= LABEL_WIDEST; room++) {
          const all = whole(label, room);
          if (all.length <= 2) return all.length ? all : [''];
        }
        return fit(label, LABEL_WIDEST, 3);
      }
      function labelBox(label, F, P = PROFILE_DEFAULT, lane = false) {
        const lines = lane && cellsOf(label) <= 2 * LABEL_WIDEST ? [label] : labelLines(label);
        const w = Math.max(...lines.map(cellsOf)) * (P.letters.flatLabel ?? 6.3) + (P.pad.labelX ?? 12);
        const h = lines.length * (P.pad.labelLine ?? 12) + (P.pad.labelY ?? 6);
        const turned = F.orientation === 'portrait';
        return { lines, w, h, along: turned ? h : w, across: turned ? w : h };
      }

      function badgeBox(word, F, P = PROFILE_DEFAULT) {
        const w = Math.ceil(cellsOf(word) * P.letters.flatSmall + (P.pad.badge ?? 14));
        const h = P.sizes.badgeH ?? 17;
        const turned = F?.orientation === 'portrait';
        return { word, w, h, along: turned ? h : w, across: turned ? w : h };
      }

      function densityOf(m, P = profileOf(m)) {
        const word = densityWord(m.o.density);
        return m.levels || m.dates || !Object.hasOwn(P.densities, word) ? P.densities.auto : P.densities[word];
      }

      function measureOf(m, P = profileOf(m)) {
        if (m.measure && m.measureProfile === P) return m.measure;
        const seen = new Map();
        m.measureProfile = P;
        m.measure = (text) => {
          if (!seen.has(text)) seen.set(text, Math.ceil([...text].reduce((sum, c) => sum + P.letters.em(c), 0) * P.letters.px * P.letters.heavy));
          return seen.get(text);
        };
        return m.measure;
      }

      function cardSizes(m, P = profileOf(m), F = frameOf(m, P)) {
        const D = densityOf(m, P);
        if (m.sizes?.nodes === m.nodes && m.sizes.D === D && m.sizes.P === P && m.sizes.orientation === F.orientation) return m.sizes.list;
        const px = D.fit && F.bounded === 'along' ? measureOf(m, P) : null;
        const list = m.stages.map((s) => {
          const head = F.bounded === 'across' && text(s.subtitle) ? 44 + (s.flag ? 18 : 0) + subLines(s, PORTRAIT_SUB - 50, P) * P.rows.sub : 0;
          if (s.folded === true) return { along: Math.max(F.pill.along, head), pinned: true };
          if (F.bounded === 'across') return { along: Math.max(F.card.along, head), pinned: true };
          const own = sizeAsked(s, 'width', STAGE_W_MIN);
          if (own) return { along: own, pinned: true };
          if (!px) return { along: F.card.along, pinned: false };
          const longest = d3.max(m.nodes.filter((n) => n.stage === s && !n.pill), (n) => Math.max(px(n.label), footWidth(m, n, P))) ?? 0;
          return { along: Math.min(P.sizes.fitMax, Math.max(P.sizes.fitMin, longest + P.pad.left + P.pad.right)), pinned: true };
        });
        m.sizes = { nodes: m.nodes, D, P, orientation: F.orientation, list };
        return list;
      }

      function busiest(m, byLane = false) {
        const count = new Map();
        for (const n of m.nodes) {
          const key = `${n.lane.i}|${n.stage.i}`;
          count.set(key, n.stage.folded === true || n.lane.folded === true ? 1 : (count.get(key) || 0) + 1);
        }
        const most = (byLane ? m.lanes : m.stages).map(() => 1);
        for (const n of m.nodes) {
          const i = byLane ? n.lane.i : n.stage.i;
          most[i] = Math.max(most[i], count.get(`${n.lane.i}|${n.stage.i}`));
        }
        return most;
      }
      const stageMin = (c, gutter, colGap = PROFILE_DEFAULT.densities.auto.colGap, card = PROFILE_DEFAULT.densities.auto.minCard) => c * card + (c - 1) * colGap + gutter;
      function columnsPer(m, gutter, room, colGap, cards) {
        const g = typeof gutter === 'function' ? gutter : () => gutter;
        const want = columnsOf(m.o.cell_columns) ?? 1;
        const busy = busiest(m);
        if (want === 1) return busy.map(() => 1);
        const cols = busy.map((b) => Math.max(1, Math.min(want === 'auto' ? MAX_COLUMNS : want, b)));
        if (want === 'auto') {
          while (d3.sum(cols, (c, i) => stageMin(c, g(i), colGap, cards[i].along)) > room && Math.max(...cols) > 1) {
            let pick = -1;
            let minDensity = Infinity;
            for (let i = 0; i < cols.length; i++) {
              if (cols[i] > 1) {
                const density = busy[i] / (cols[i] - 1);
                if (density <= minDensity) {
                  minDensity = density;
                  pick = i;
                }
              }
            }
            cols[pick]--;
          }
        }
        return cols;
      }

      function gutterTracks(m) {
        const load = new Map();
        const add = (g, lo, hi, w) => {
          for (let i = lo; i <= hi; i++) load.set(`${g}|${i}`, (load.get(`${g}|${i}`) || 0) + w);
        };
        for (const l of m.links) {
          const a = l.from;
          const b = l.to;
          if (b.stage.i <= a.stage.i || a.lane === b.lane) continue;
          const lo = Math.min(a.lane.i, b.lane.i);
          const hi = Math.max(a.lane.i, b.lane.i);
          const first = a.stage.i + 1;
          if (first === b.stage.i) add(first, lo, hi, 1);
          else {
            add(first, lo, hi, 0.5);
            add(b.stage.i, lo, hi, 0.5);
          }
        }
        return Math.ceil(Math.max(0, ...load.values()));
      }

      function colGapFor(m, P = profileOf(m), F = frameOf(m, P)) {
        const D = densityOf(m, P);
        const oCol = F.bounded === 'across' ? F.outset.across : F.outset.along;
        if ((columnsOf(m.o.cell_columns) ?? 1) === 1) return Math.max(2 * oCol, D.colGap + 2 * oCol);
        const cell = (n) => `${n.lane.i}|${n.stage.i}`;
        const cards = new Map();
        for (const n of m.nodes) cards.set(cell(n), (cards.get(cell(n)) || 0) + 1);
        const wants = new Map();
        for (const l of m.links) {
          const { from: a, to: b } = l;
          if (a === b) continue;
          if (cards.get(cell(b)) > 1 && b.stage.i >= a.stage.i) wants.set(b, (wants.get(b) || 0) + 1);
          if (cards.get(cell(a)) > 1 && b.stage.i === a.stage.i) wants.set(a, (wants.get(a) || 0) + 1);
        }
        const arrives = m.links.some((l) => l.from !== l.to && cards.get(cell(l.to)) > 1);
        const base = Math.max(arrives ? P.route.approach + P.route.margin : 0, D.colGap + P.route.track * (Math.min(4, Math.max(1, ...wants.values())) - 1));
        return Math.max(2 * oCol, base + 2 * oCol);
      }

      function portraitAcross(m, width, room, P, F, fallback = false) {
        const D = densityOf(m, P);
        const oAcross = F.outset.across;
        const laneGap = Math.max(2 * oAcross, D.lane);
        const colGap = Math.max(colGapFor(m, P, F), room?.colGap ?? 0);
        const cells = d3.group(m.nodes, (n) => n.lane.i, (n) => n.stage.i);
        const backwards = m.links.filter((l) => l.to.stage.i < l.from.stage.i);
        const want = columnsOf(m.o.cell_columns) ?? 1;
        const busy = busiest(m, true);
        const px = D.fit ? measureOf(m, P) : null;
        const minCard = m.lanes.map((lane) => {
          if (lane.folded === true) return F.pill.across;
          if (!px) return F.card.across;
          const longest = d3.max(m.nodes.filter((n) => n.lane === lane && !n.pill), (n) => px(n.label)) ?? 0;
          return Math.min(P.sizes.fitMax, Math.max(P.sizes.fitMin, longest + P.pad.left + P.pad.right));
        });
        const laneBoxes = (cols) =>
          m.lanes.map((lane) => {
            const row = cells.get(lane.i) || new Map();
            const packed = [...row.values()].some((list) => cols[lane.i] > 1 && list.length > 1);
            const hasZone = [...row.values()].some((list) => list.some((n) => n.zone));
            const top = Math.max(
              hasZone ? P.gaps.laneTop + F.zoneRoom + oAcross : P.gaps.laneTop + oAcross,
              packed ? D.alleyEdge + oAcross : 0,
              lane.i === 0 ? (room?.top ?? 0) : 0,
            );
            const dips = backwards.some((l) => l.from.lane === lane || l.to.lane === lane);
            const tail = Math.max(
              room?.tails?.get(lane.i) ?? (room ? P.gaps.laneTop + oAcross : dips ? P.gaps.laneTail + oAcross : P.gaps.laneTop + oAcross),
              packed ? D.alleyEdge + oAcross : 0,
            );
            return { top, tail, packed };
          });
        const needFor = (cols) => {
          const boxes = laneBoxes(cols);
          const fixed =
            F.lead.across +
            d3.sum(m.lanes, (lane, i) => boxes[i].top + boxes[i].tail + laneGap + (lane.folded === true ? F.pill.across : (cols[i] - 1) * colGap));
          const cards = d3.sum(m.lanes, (lane, i) => (lane.folded === true ? 0 : cols[i] * minCard[i]));
          return { boxes, fixed, need: fixed + cards };
        };
        let cols = want === 1 ? busy.map(() => 1) : busy.map((b) => Math.max(1, Math.min(want === 'auto' ? MAX_COLUMNS : want, b)));
        if (want === 'auto') {
          while (needFor(cols).need > width && Math.max(...cols) > 1) {
            let pick = -1;
            let minDensity = Infinity;
            for (let i = 0; i < cols.length; i++) {
              if (cols[i] > 1) {
                const density = busy[i] / (cols[i] - 1);
                if (density <= minDensity) {
                  minDensity = density;
                  pick = i;
                }
              }
            }
            cols[pick]--;
          }
        } else if (fallback && want !== 1 && Number.isFinite(width) && needFor(cols).need > width) {
          cols = busy.map(() => 1);
        }
        const { boxes, fixed, need } = needFor(cols);
        const slots = d3.sum(m.lanes, (lane, i) => (lane.folded === true ? 0 : cols[i]));
        const avail = Number.isFinite(width) ? Math.floor((width - fixed) / Math.max(1, slots)) : F.card.across;
        const cardW = m.lanes.map((lane, i) => {
          if (lane.folded === true) return F.pill.across;
          if (D.fit) return need <= width ? minCard[i] : Math.min(P.sizes.fitMax, Math.max(P.sizes.fitMin, avail));
          return Math.min(P.sizes.fitMax, Math.max(F.card.across, avail));
        });
        return { cols, colGap, laneGap, boxes, cardW, need };
      }

      function gridNeed(m, width, P = profileOf(m), F = frameOf(m, P, width), room = null) {
        const D = densityOf(m, P);
        const oAlong = F.outset.along;
        const leadAlong = F.lead.along;
        const base = (m.links.some((l) => l.label && l.to.stage.i > l.from.stage.i) ? F.gutter.labels : F.gutter.base) + 2 * oAlong;
        const gutter = Math.max(2 * oAlong, base, Math.min(P.gaps.gutterMax + 2 * oAlong, 11 + P.route.track * gutterTracks(m) + 2 * oAlong), room?.gutter ?? 0);
        const gut = m.stages.map((_, i) => Math.max(gutter, i > 0 ? (room?.gutters?.get(i) ?? 0) : 0));
        const stageGutter = (i) => (gut[i] + (i + 1 < m.stages.length ? gut[i + 1] : gutter)) / 2;
        if (F.bounded === 'across') {
          const across = portraitAcross(m, width, room, P, F);
          const cards = cardSizes(m, P, F);
          return { leadAlong, leadAcross: F.lead.across, gutter, gut, colGap: across.colGap, cols: across.cols, mins: cards.map((c) => c.along + gutter), cards, across, need: across.need };
        }
        const colGap = Math.max(colGapFor(m, P, F), room?.colGap ?? 0);
        const cards = cardSizes(m, P, F);
        const cols = columnsPer(m, stageGutter, width - leadAlong, colGap, cards);
        const mins = cols.map((c, i) => stageMin(c, stageGutter(i), colGap, cards[i].along));
        return { leadAlong, leadAcross: F.lead.across, gutter, gut, colGap, cols, mins, cards, need: leadAlong + d3.sum(mins) };
      }

      const cardOrderOf = (m) => (m.o.card_order === 'data' ? 'data' : 'auto');
      function columnOrder(m, start, spec, at = () => null, bands = undefined) {
        const auto = cardOrderOf(m) === 'auto';
        const links = auto
          ? m.links
              .filter((l) => l.from !== l.to && l.to.stage.i > l.from.stage.i)
              .map((l) => {
                const a = at(l, l.from);
                const b = at(l, l.to);
                return { from: l.from.id, to: l.to.id, ...(a === null ? {} : { from_at: a }), ...(b === null ? {} : { to_at: b }) };
              })
          : [];
        const layers = start.map((col) => col.map((n) => n.id));
        const items = {};
        if (auto) for (const n of m.nodes) items[n.id] = spec(n);
        const key = JSON.stringify([layers, links, items, bands ?? null]);
        if (m.orderMemo?.key !== key) {
          let got = layers;
          if (auto) {
            const out = orderKit.stagemapOrder.order({ layers, links, items, ...(bands ? { bands } : {}) });
            if (!out.error) got = out.layers;
          }
          const byId = new Map();
          got.forEach((col) => {
            col.forEach((id, k) => {
              byId.set(id, k);
            });
          });
          m.orderMemo = { key, byId };
        }
        const byId = m.orderMemo.byId;
        return new Map(m.nodes.map((n) => [n, byId.get(n.id) ?? Number.POSITIVE_INFINITY]));
      }

      function orderedCells(m, portrait = isPortrait(m)) {
        const cells = d3.group(
          m.nodes,
          (n) => n.lane.i,
          (n) => n.stage.i,
        );
        const auto = cardOrderOf(m) === 'auto';
        if (auto && portrait) {
          pullOrder(m, cells);
          return cells;
        }
        for (const lanes of cells.values())
          for (const list of lanes.values()) {
            const lead = (n) => (n.zone ? d3.min(list.filter((o) => o.zone === n.zone), (o) => o.i) : n.i);
            list.sort((a, b) => lead(a) - lead(b) || a.i - b.i);
          }
        if (!auto) return cells;
        const start = m.stages.map((s) => m.lanes.flatMap((lane) => cells.get(lane.i)?.get(s.i) ?? []));
        const ranks = columnOrder(
          m,
          start,
          (n) => ({ band: String(n.lane.i), ...(n.zone ? { group: `${n.lane.i}|${n.zone.id}` } : {}) }),
          () => null,
          m.lanes.map((lane) => String(lane.i)),
        );
        for (const lanes of cells.values()) for (const list of lanes.values()) list.sort((a, b) => ranks.get(a) - ranks.get(b));
        return cells;
      }
      function pullOrder(m, cells) {
        const forward = m.links.filter((l) => l.to.stage.i > l.from.stage.i);
        const sources = new Map(m.nodes.map((n) => [n, forward.filter((l) => l.to === n).map((l) => l.from)]));
        const rank = new Map();
        for (const s of m.stages) {
          for (const lane of m.lanes) {
            const list = cells.get(lane.i)?.get(s.i);
            if (!list) continue;
            const pull = new Map(
              list.map((n) => {
                const from = sources.get(n).filter((f) => rank.has(f));
                return [n, from.length ? d3.mean(from, (f) => rank.get(f)) : lane.i * 1000 + n.i / 1000];
              }),
            );
            const group = (n) => (n.zone ? d3.min(list.filter((o) => o.zone === n.zone), (o) => pull.get(o)) : pull.get(n));
            const place = (n) => (n.zone ? m.zones.indexOf(n.zone) : m.zones.length);
            list.sort((a, b) => group(a) - group(b) || place(a) - place(b) || pull.get(a) - pull.get(b) || a.i - b.i);
            for (const [k, n] of list.entries()) rank.set(n, lane.i * 1000 + k);
          }
        }
      }

      const BUNDLE_MIN = 3;
      function cardRows(m) {
        const portrait = orientationWord(m.o.orientation) === 'portrait';
        const columns = columnsOf(m.o.cell_columns);
        const across = Number.isInteger(columns) ? columns : 1;
        const cells = d3.rollup(m.nodes, (list) => Math.ceil(list.length / across), (n) => (portrait ? n.stage : n.lane), (n) => (portrait ? n.lane : n.stage));
        return d3.sum([...cells.values()], (row) => d3.max(row.values()));
      }
      const routingOf = (m) => (m.o.routing === 'fine' || m.o.routing === 'fast' ? m.o.routing : m.links.length * cardRows(m) > ROUTE_LOAD ? 'fast' : 'fine');

      function bundleGroups(m) {
        if (!isOn(m.o, 'bundle_links')) return [];
        const loose = m.links.filter((l) => l.to.stage.i > l.from.stage.i && !l.label);
        const groups = [];
        for (const [from, kinds] of d3.group(loose, (l) => l.from, (l) => l.kind)) {
          for (const [kind, links] of kinds) if (links.length >= BUNDLE_MIN) groups.push({ from, kind, links, parts: [] });
        }
        return groups;
      }

      function foldTrunk(links, group, ids, shut) {
        const want = new Set(ids);
        const forward = links.filter((l) => l.to.stage.i > l.from.stage.i);
        const lead = forward.find((l) => want.has(l.lid));
        if (!lead) return false;
        const plain = (line) => !line[0].label || line.some((l) => l.label !== line[0].label);
        return group.some((from) =>
          [forward, forward.filter((l) => l.from.lane !== l.to.lane)].some((leaving) => {
            const same = leaving.filter((l) => from(l.from) === from(lead.from) && (l.kind.id ?? null) === (lead.kind.id ?? null));
            const lines = [...d3.group(same, (l) => `${l.to.stage.id}/${l.to.lane.id}`).values()].flatMap((cell) => {
              if (shut(cell[0].to)) return plain(cell) ? [cell] : [];
              return from === group[0] ? cell.filter((l) => !l.label).map((l) => [l]) : [...d3.group(cell, (l) => l.to.id).values()].filter(plain);
            });
            const held = lines.flat();
            return lines.length >= BUNDLE_MIN && held.length === want.size && held.every((l) => want.has(l.lid));
          }),
        );
      }

      function bundleRow(group, m, foot, P = profileOf(m), F = frameOf(m, P)) {
        const a = group.from;
        const l = group.links[0];
        const at = a.right ? l.aOut : l.yOut;
        const far = d3.max(group.links, (k) => k.to.stage.i);
        const between = m.nodes.filter((n) => n.stage.i > a.stage.i && n.stage.i < far);
        const clear = P.route.clear + F.outset.across;
        const free = (y) => between.every((n) => y < n.y - clear || y > n.y + n.h + clear);
        const gaps = m.lanes.slice(1).map((lane) => lane.y - 3);
        return [at, ...gaps.sort((u, v) => Math.abs(u - at) - Math.abs(v - at)), foot - 3].find(free) ?? null;
      }

      const GRID_PLACE = Object.freeze({ back: 1, within: 1 });
      function gridPlace(m, cells, F, D) {
        const R = F.sides;
        const portrait = F.bounded === 'across';
        const unitsOf = (list) => [...d3.group(list, (n) => (portrait ? n.col : n.row)).entries()].sort((p, q) => p[0] - q[0]).map((e) => e[1]);
        const items = [];
        const chains = [];
        const itemOf = new Map();
        const rowsOf = [];
        for (const lane of m.lanes) {
          if (lane.folded === true) continue;
          const lo = lane.y + lane.top;
          const hi = lane.y + lane.h - lane.tail;
          for (const list of (cells.get(lane.i) ?? new Map()).values()) {
            const rows = unitsOf(list);
            chains.push(
              rows.map((row, k) => {
                const n = row[0];
                const prev = k ? rows[k - 1][0] : null;
                items.push({ size: n.h, at: n.y, min: lo, max: hi - n.h, gap: prev ? n.y - prev.y - prev.h : 0, key: n.id });
                for (const c of row) itemOf.set(c, items.length - 1);
                rowsOf.push(row);
                return items.length - 1;
              }),
            );
          }
        }
        if (!items.length) return;
        const meet = (n, side) => {
          const dir = DIRS[frameDir(side, F)];
          if (dir[0] === 0) return dir[1] > 0 ? n.h : 0;
          return n.h / 2;
        };
        const ties = [];
        for (const l of m.links) {
          if (l.from === l.to) continue;
          const a = itemOf.get(l.from);
          const b = itemOf.get(l.to);
          if (a === undefined && b === undefined) continue;
          const { outSides, inSides } = sidesFor(l.from, l.to, R);
          const pa = meet(l.from, outSides[0][0]);
          const pb = meet(l.to, inSides[0][0]);
          if (l.to.stage.i < l.from.stage.i) {
            for (const [n, k, p] of [
              [l.from, a, pa],
              [l.to, b, pb],
            ])
              if (k !== undefined) ties.push({ a: k, a_at: p, b_at: n.lane.y + n.lane.h - n.lane.tail, weight: GRID_PLACE.back });
            continue;
          }
          const weight = l.to.stage === l.from.stage ? GRID_PLACE.within : 1;
          if (a === undefined) ties.push({ a: b, a_at: pb, b_at: l.from.y + pa, weight });
          else if (b === undefined) ties.push({ a, a_at: pa, b_at: l.to.y + pb, weight });
          else ties.push({ a, a_at: pa, b, b_at: pb, weight });
        }
        const got = placeKit.stagemapPlace.place({ items, chains, ties });
        if (got.error) return;
        rowsOf.forEach((row, k) => {
          const y = Math.round(got.at[k] * 64) / 64;
          for (const n of row) n.y = y;
        });
        for (const lane of m.lanes) {
          for (const [i, list] of cells.get(lane.i) ?? new Map()) {
            if (portrait) {
              const cols = unitsOf(list).map((col) => col[0]);
              const foot = lane.y + lane.h - D.alleyEdge / 2;
              for (const n of list) {
                const k = cols.findIndex((o) => o.col === n.col);
                n.aboveY = k > 0 ? (cols[k - 1].y + cols[k - 1].h + n.y) / 2 : lane.y + D.alleyEdge / 2;
                n.belowY = cols[k + 1] ? (n.y + n.h + cols[k + 1].y) / 2 : n.col < lane.cols - 1 ? Math.min(foot, n.y + n.h + lane.colGap / 2) : foot;
              }
              for (const a of m.alleys) {
                const [li, si, c] = a.key.split('|');
                const k = Number(c.slice(1));
                if (Number(li) !== lane.i || Number(si) !== i || !cols[k + 1]) continue;
                Object.assign(a, { y0: cols[k].y + cols[k].h, y1: cols[k + 1].y });
              }
              continue;
            }
            const rows = unitsOf(list).map((row) => row[0]);
            for (const n of list) {
              const r = rows.findIndex((o) => o.row === n.row);
              if (r > 0) n.aboveY = (rows[r - 1].y + rows[r - 1].h + n.y) / 2;
              n.belowY = r === rows.length - 1 ? n.y + n.h + D.alleyEdge / 2 : (n.y + n.h + rows[r + 1].y) / 2;
            }
            for (const a of m.alleys) {
              const [li, si, r] = a.key.split('|').map(Number);
              if (li !== lane.i || si !== i || !rows[r + 1]) continue;
              Object.assign(a, { y0: rows[r].y + rows[r].h, y1: rows[r + 1].y });
            }
          }
        }
      }

      function layoutGrid(m, width, room, P = profileOf(m), F = frameOf(m, P, width)) {
        const D = densityOf(m, P);
        const oAlong = F.outset.along;
        const oAcross = F.outset.across;
        const need = gridNeed(m, width, P, F, room);
        const { leadAlong, leadAcross, gutter, gut, colGap, cols, mins, cards: sizes } = need;
        const forward = m.links.filter((l) => l.to.stage.i > l.from.stage.i);
        const px = D.fit ? measureOf(m, P) : null;
        const perLetter = (n) => (px && n.label.length ? px(n.label) / cellsOf(n.label) : P.letters.flatName);
        const padH = P.pad.left + P.pad.right;
        const cells = orderedCells(m);
        const alley = m.links.some((l) => l.label) ? D.alleyLabels : D.alley;

        let W;
        let H;
        let cardAcross;
        if (F.bounded === 'across') {
          const across = portraitAcross(m, width, room, P, F, true);
          let y = leadAcross;
          for (const lane of m.lanes) {
            const b = across.boxes[lane.i];
            const ch = across.cardW[lane.i];
            const h = b.top + b.tail + (lane.folded === true ? F.pill.across : across.cols[lane.i] * ch + (across.cols[lane.i] - 1) * across.colGap);
            Object.assign(lane, { y, top: b.top, tail: b.tail, cols: across.cols[lane.i], cardW: ch, colGap: across.colGap, h });
            y += h + across.laneGap;
          }
          for (const n of m.nodes) if (!n.pill) n.lines = fit(n.label, Math.max(8, Math.floor((n.lane.cardW - padH) / perLetter(n))), D.lines);
          const cardAlong = F.card.along + (Math.max(1, ...m.nodes.filter((n) => !n.pill).map((n) => n.lines.length)) - 1) * P.pad.line + Math.max(0, ...m.nodes.map((n) => chipExtra(m, n, n.lane.cardW, P)));
          cardAcross = d3.max(m.lanes, (l) => l.cardW) ?? F.card.across;
          const linked = new Set(m.links.filter((l) => l.from !== l.to).flatMap((l) => [l.from, l.to]));
          m.alleys = [];
          m.alongAlleys = [];
          let x0 = leadAlong;
          for (const s of m.stages) {
            const cw = s.folded === true ? F.pill.along : cardAlong;
            const gBefore = gut[s.i];
            const gAfter = s.i + 1 < m.stages.length ? gut[s.i + 1] : gutter;
            const xl = x0 + gBefore / 2;
            let deepest = cw;
            for (const lane of m.lanes) {
              const list = cells.get(lane.i)?.get(s.i);
              if (!list) continue;
              const ch = lane.cardW;
              const many = lane.cols > 1 && list.length > 1;
              const cellAlley = list.length > 1 && list.some((n) => linked.has(n));
              const baseGap = Math.max(2 * oAlong, (cellAlley ? alley : D.gap) + 2 * oAlong);
              let at = 0;
              let c = 0;
              let r = 0;
              list.forEach((n, k) => {
                const zoned = k > 0 && n.zone !== list[k - 1].zone;
                const newRow = k > 0 && (!many || c === lane.cols || zoned);
                if (newRow) {
                  const key = `${lane.i}|${s.i}|${r}`;
                  const gap = Math.max(baseGap, room?.alongAlleys?.get(key) ?? 0);
                  const rowEnd = xl + at + cw;
                  at += cw + gap;
                  c = 0;
                  r++;
                  if (k > 0 && n.zone && zoned) at += F.zonePad.behind + F.zonePad.ahead;
                  m.alongAlleys.push({ key, x0: rowEnd, x1: xl + at, y0: lane.y, y1: lane.y + lane.h, gap });
                }
                Object.assign(n, { x: xl + at, y: lane.y + lane.top + c * (ch + lane.colGap), w: cw, h: ch, col: c, row: r });
                c++;
              });
              deepest = Math.max(deepest, at + cw);
              list.forEach((n) => {
                n.right = list.some((o) => o.row > n.row && o.col === n.col);
                n.aboveY = n.col > 0 ? n.y - lane.colGap / 2 : lane.y + D.alleyEdge / 2;
                n.belowY = n.col < lane.cols - 1 ? n.y + n.h + lane.colGap / 2 : lane.y + lane.h - D.alleyEdge / 2;
              });
            }
            Object.assign(s, { x: x0, w: gBefore / 2 + deepest + gAfter / 2, cols: 1, cardW: cw, colGap: across.colGap, xl, xr: xl + deepest });
            for (const lane of m.lanes) {
              if (lane.cols <= 1) continue;
              for (let c = 0; c < lane.cols - 1; c++) {
                const y0 = lane.y + lane.top + (c + 1) * lane.cardW + c * lane.colGap;
                m.alleys.push({ key: `${lane.i}|${s.i}|c${c}`, x0: s.xl, x1: s.xr, y0, y1: y0 + lane.colGap, gap: lane.colGap });
              }
            }
            x0 += s.w;
          }
          gridPlace(m, cells, F, D);
          const last = m.stages.at(-1);
          const loops = m.links.filter((l) => l.from === l.to && l.from.stage === last);
          const over = (d3.max(loops, (l) => loopEnd(l, m, P, F)) ?? x0) - x0;
          if (over > 0) {
            last.w += over;
            x0 += over;
          }
          const lastLane = m.lanes.at(-1);
          const laneLoops = m.links.filter((l) => l.from === l.to && l.from.lane === lastLane && l.label);
          const overAcross = (d3.max(laneLoops, (l) => route(l, m, null, P, F).mark[1] + labelBox(l.label, F, P).across / 2 + F.margin.across) ?? y) - y;
          if (overAcross > 0) {
            lastLane.h += overAcross;
            y += overAcross;
          }
          W = x0;
          H = y;
        } else {
          const spare = Math.max(0, width - leadAlong - d3.sum(mins));
          let widths = cols.some((c) => c > 1)
            ? mins.map((w) => Math.max(w, Math.floor(((width - leadAlong) * w) / d3.sum(mins))))
            : mins.map((w) => w + Math.floor(spare / m.stages.length));
          if (sizes.some((c) => c.pinned)) {
            const looseSum = d3.sum(mins.filter((_, i) => !sizes[i].pinned));
            const spare = width - leadAlong - d3.sum(mins.filter((_, i) => sizes[i].pinned));
            widths = mins.map((w, i) => (sizes[i].pinned ? w : Math.max(w, Math.floor((spare * w) / looseSum))));
          }
          W = leadAlong + d3.sum(widths);
          let x0 = leadAlong;
          for (const s of m.stages) {
            const c = cols[s.i];
            const gBefore = gut[s.i];
            const gAfter = s.i + 1 < m.stages.length ? gut[s.i + 1] : gutter;
            const sGutter = (gBefore + gAfter) / 2;
            const cardW = Math.floor((widths[s.i] - sGutter - (c - 1) * colGap) / c);
            Object.assign(s, { x: x0, w: widths[s.i], cols: c, cardW, colGap, xl: x0 + gBefore / 2, xr: x0 + gBefore / 2 + c * cardW + (c - 1) * colGap });
            x0 += widths[s.i];
          }
          for (const n of m.nodes) if (!n.pill) n.lines = fit(n.label, Math.max(8, Math.floor((n.stage.cardW - padH) / perLetter(n))), D.lines);
          cardAcross = F.card.across + (Math.max(1, ...m.nodes.filter((n) => !n.pill).map((n) => n.lines.length)) - 1) * P.pad.line + Math.max(0, ...m.nodes.map((n) => chipExtra(m, n, n.stage.cardW, P)));

          const wraps = (i, list) => m.stages[i].cols > 1 && (list.length > m.stages[i].cols || list.some((n) => n.zone !== list[0].zone));
          const columned = [...cells.values()].some((byStage) => [...byStage].some(([i, list]) => wraps(i, list)));
          const stacked = Math.max(2 * oAcross, (columned ? alley : D.gap) + 2 * oAcross, room?.gap ?? 0);
          const backwards = m.links.filter((l) => l.to.stage.i < l.from.stage.i);
          m.alleys = [];
          m.alongAlleys = [];
          let y = leadAcross;
          for (const lane of m.lanes) {
            const row = cells.get(lane.i) || new Map();
            const packed = [...row].some(([i, list]) => m.stages[i].cols > 1 && list.length > 1);
            const top = Math.max(
              [...row.values()].some((list) => list[0].zone) ? P.gaps.laneTop + F.zoneRoom + oAcross : P.gaps.laneTop + oAcross,
              packed ? D.alleyEdge + oAcross : 0,
              lane.i === 0 ? (room?.top ?? 0) : 0,
            );
            const dips = backwards.some((l) => l.from.lane === lane || l.to.lane === lane);
            const tail = Math.max(
              room?.tails?.get(lane.i) ?? (room ? P.gaps.laneTop + oAcross : dips ? P.gaps.laneTail + oAcross : P.gaps.laneTop + oAcross),
              packed ? D.alleyEdge + oAcross : 0,
            );
            const marked = m.alleys.length;
            const place = (ch) => {
              m.alleys.length = marked;
              let tallest = ch;
              const cellsOf = [];
              for (const [i, list] of row) {
                const s = m.stages[i];
                const many = s.cols > 1 && list.length > 1;
                const bottoms = [];
                const gaps = [];
                let at = top;
                let c = 0;
                let r = 0;
                list.forEach((n, k) => {
                  const zoned = k > 0 && n.zone !== list[k - 1].zone;
                  const newRow = k > 0 && (!many || c === s.cols || zoned);
                  if (newRow) {
                    const gap = Math.max(stacked, room?.alleys?.get(`${lane.i}|${i}|${r}`) ?? 0);
                    bottoms.push(y + at + ch);
                    gaps.push(gap);
                    at += ch + gap;
                    c = 0;
                    r++;
                  }
                  if (k > 0 && n.zone && zoned) at += F.zoneRoom;
                  if (newRow) m.alleys.push({ key: `${lane.i}|${i}|${r - 1}`, x0: s.x, x1: s.x + s.w, y0: bottoms.at(-1), y1: y + at, gap: gaps.at(-1) });
                  Object.assign(n, { x: s.xl + c * (s.cardW + colGap), y: y + at, w: s.cardW, h: ch, col: c, row: r });
                  c++;
                });
                bottoms.push(y + at + ch);
                tallest = Math.max(tallest, at + ch - top);
                cellsOf.push({ rows: bottoms.length, fixed: at + ch - top - bottoms.length * ch });
                list.forEach((n, k) => {
                  n.right = list[k + 1]?.row === n.row;
                  n.aboveY = n.row === 0 ? y + D.alleyEdge / 2 : bottoms[n.row - 1] + gaps[n.row - 1] / 2;
                  n.belowY = bottoms[n.row] + (n.row === bottoms.length - 1 ? D.alleyEdge : gaps[n.row]) / 2;
                });
              }
              return { tallest, cellsOf };
            };
            let placed = place(lane.folded === true ? F.pill.across : cardAcross);
            const asked = lane.folded === true ? null : sizeAsked(lane, 'height', LANE_H_MIN);
            if (asked && placed.cellsOf.length && top + placed.tallest + tail < asked) {
              const ch = Math.min(...placed.cellsOf.map((c) => Math.floor((asked - top - tail - c.fixed) / c.rows)));
              if (ch > cardAcross) placed = place(ch);
            }
            Object.assign(lane, { y, top, tail, h: Math.max(top + placed.tallest + tail, asked ?? 0) });
            y += lane.h + Math.max(2 * oAcross, D.lane);
          }
          H = y;
          gridPlace(m, cells, F, D);
        }

        const lift = (k, len) => (k - (len - 1) / 2) * Math.min(3, 12 / Math.max(1, len - 1));
        const foot = H;
        const groups = bundleGroups(m);
        m.bundles = [];
        for (const l of m.links) l.bundle = undefined;
        for (const n of m.nodes) {
          const spread = (slots, end, other, side) => {
            const got = portsKit.stagemapPorts.side({ length: 1, slots: Math.max(1, slots.length), ends: slots.map((slot, k) => ({ id: k, toward: [other(slot).y, other(slot).x] })) });
            slots.forEach((slot, j) => {
              const k = got.ends[j].slot;
              for (const l of slot) {
                l[end] = n.y + (n.h * (k + 1)) / (slots.length + 1);
                l[side.x] = n.x + (n.w * (k + 1)) / (slots.length + 1);
                l[side.alley] = n[side.edge] - lift(k, slots.length);
              }
            });
          };
          spread(forward.filter((l) => l.to === n).map((l) => [l]), 'yIn', (slot) => slot[0].from, { x: 'xIn', alley: 'aIn', edge: 'aboveY' });
          const out = forward.filter((l) => l.from === n);
          let mine = groups.filter((g) => g.from === n);
          for (;;) {
            const bundled = new Set(mine.flatMap((g) => g.links));
            const slots = [...out.filter((l) => !bundled.has(l)).map((l) => [l]), ...mine.map((g) => g.links)];
            const reach = (slot) => (slot.length > 1 ? { x: d3.mean(slot, (l) => l.to.x), y: d3.mean(slot, (l) => l.to.y) } : slot[0].to);
            spread(slots, 'yOut', reach, { x: 'xOut', alley: 'aOut', edge: 'belowY' });
            for (const g of mine) g.y = bundleRow(g, m, foot, P, F);
            const apart = mine.filter((g) => g.y === null);
            if (!apart.length) break;
            mine = mine.filter((g) => !apart.includes(g));
          }
          for (const g of mine) {
            g.lastMax = d3.max(g.links, (l) => l.to.stage.x);
            for (const l of g.links) l.bundle = g;
            m.bundles.push(g);
          }
        }
        return { W, H, leadAlong, leadAcross, cardAcross, cols: need.cols };
      }

      function loopEnd(l, m, P, F) {
        const { segs, spots } = route(l, m, null, P, F);
        const curveEnd = d3.max(d3.range(17), (k) => bezier(segs[0], k / 16)[0]);
        const labelEnd = l.label ? d3.max(spots, ([x]) => x) + labelBox(l.label, F, P).along / 2 : curveEnd;
        return Math.max(curveEnd, labelEnd) + F.margin.along;
      }

      function route(l, m, grid, P = profileOf(m), F = frameOf(m, P)) {
        const a = l.from;
        const b = l.to;
        const pr = P.route ?? PROFILE_DEFAULT.route;
        if (a === b) {
          if (F.orientation === 'portrait') {
            const lp = pr.loopPortrait ?? PROFILE_DEFAULT.route.loopPortrait;
            const y = Math.max(a.y + lp.minY, a.y + a.h - lp.insetY);
            const reachX = (-lp.insetX + 3 * lp.c1x + 3 * lp.c2x) / 8;
            const extra = l.label ? Math.max(0, Math.ceil(((labelBox(l.label, F, P).along / 2 + 6 - reachX) * 4) / 3)) : 0;
            const seg = [[a.x + a.w - lp.insetX, a.y + a.h], [a.x + a.w + lp.c1x + extra, a.y + a.h + lp.c1y], [a.x + a.w + lp.c2x + extra, y], [a.x + a.w, y]];
            return { segs: [seg], mark: bezier(seg, 0.5), spots: along(seg) };
          }
          const ll = pr.loopLand ?? PROFILE_DEFAULT.route.loopLand;
          const up = ll.up + (l.label && labelBox(l.label, F, P).h > 20 ? 16 : 0);
          const x = a.x + a.w - ll.inset;
          const seg = [[x, a.y], [x, a.y - up], [a.x + a.w + ll.out, a.y - ll.c2y], [a.x + a.w, a.y + ll.endY]];
          return { segs: [seg], mark: bezier(seg, 0.5), spots: along(seg) };
        }
        if (b.stage.i === a.stage.i) {
          const out = pr.sameStageOut ?? 30;
          const p0 = [a.x + a.w, a.y + a.h / 2];
          const p3 = [b.x + b.w, b.y + b.h / 2];
          const seg = [p0, [p0[0] + out, p0[1]], [p3[0] + out, p3[1]], p3];
          return { segs: [seg], mark: bezier(seg, 0.5), spots: along(seg) };
        }
        if (b.stage.i < a.stage.i) {
          const p0 = [a.x + a.w / 2, a.y + a.h];
          const p3 = [b.x + b.w / 2, b.y + b.h];
          const dip = Math.max(p0[1], p3[1]) + (pr.backDip ?? 26);
          const seg = [p0, [p0[0], dip], [p3[0], dip], p3];
          return { segs: [seg], mark: bezier(seg, 0.5), spots: along(seg) };
        }
        let p0 = [a.x + a.w, l.yOut];
        const before = [];
        if (a.right) {
          const r = Math.min(CORNER, (a.stage.xr - l.xOut) / 2);
          p0 = [a.stage.xr, l.aOut];
          before.push([[l.xOut, a.y + a.h], [l.xOut, l.aOut], [l.xOut, l.aOut], [l.xOut + r, l.aOut]], straight([l.xOut + r, l.aOut], p0, P));
        }
        let p3 = [b.x, l.yIn];
        const after = [];
        const behindBlocked = F.bounded === 'across' ? b.row > 0 : b.col > 0;
        if (behindBlocked) {
          const left = b.stage.xl;
          const r = Math.min(CORNER, (l.xIn - left) / 2);
          p3 = [left, l.aIn];
          after.push(straight(p3, [l.xIn - r, l.aIn], P), [[l.xIn - r, l.aIn], [l.xIn, l.aIn], [l.xIn, l.aIn], [l.xIn, b.y]]);
        }
        const alleys = [before[1], after[0]].filter(Boolean);
        const first = m.stages[a.stage.i + 1].x;
        const last = b.stage.x;
        const group = l.bundle;
        if (group) {
          const y = group.y;
          const run = (to) => (to > first ? [straight([first, y], [to, y], P)] : []);
          const stem = [...before, bend(p0, [first, y], P)];
          const branch = [bend([last, y], p3, P), ...after];
          return { segs: [...stem, ...run(last), ...branch], trunk: [...stem, ...run(group.lastMax)], branch, mark: [first, y], spots: [] };
        }
        if (first === last) {
          const seg = bend(p0, p3, P);
          return { segs: [...before, seg, ...after], mark: [first, (p0[1] + p3[1]) / 2], spots: [...along(seg), ...alleys.flatMap(along)] };
        }
        const between = m.nodes.filter((n) => n.stage.i > a.stage.i && n.stage.i < b.stage.i);
        const clear = P.route.clear + F.outset.across;
        const free = (y) => between.every((n) => y < n.y - clear || y > n.y + n.h + clear);
        const gapOff = pr.gapOffset ?? 3;
        const gaps = m.lanes.slice(1).map((lane) => lane.y - gapOff);
        const y = [p3[1], p0[1], ...gaps.sort((u, v) => Math.abs(u - p3[1]) - Math.abs(v - p3[1])), grid.H - gapOff].find(free);
        return {
          segs: [...before, bend(p0, [first, y], P), straight([first, y], [last, y], P), bend([last, y], p3, P), ...after],
          mark: [first, y],
          spots: [[first, y], ...[0.25, 0.5, 0.75].map((f) => [first + (last - first) * f, y]), ...alleys.flatMap(along)],
        };
      }

      const GR = { bend: 14, cross: 24, reuse: 1, reusePortrait: 16, tree: 0.1, wrongSide: 40, endOn: 400, slotBias: 3, interior: 1.2, back: 5, slots: 7, share: 60, head: 8, pill: 2, guard: 12, window: 160, hw: 2 };
      const DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]];
      const frameDir = (side, F) => (F?.orientation === 'portrait' ? side ^ 1 : side);
      const lerpPt = (p, q, t) => [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t];
      const thirds = (p, q) => [p, lerpPt(p, q, 1 / 3), lerpPt(p, q, 2 / 3), q];

      function spaced(list, gap) {
        const out = [];
        for (const v of [...list].sort((a, b) => a - b)) if (!out.length || v - out[out.length - 1] >= gap) out.push(v);
        return out;
      }

      function roundPoly(pts, P = PROFILE_DEFAULT) {
        const clean = pts.filter((p, i) => i === 0 || Math.hypot(p[0] - pts[i - 1][0], p[1] - pts[i - 1][1]) > 0.01);
        const Q = [clean[0]];
        for (let i = 1; i < clean.length - 1; i++) {
          const u = [clean[i][0] - clean[i - 1][0], clean[i][1] - clean[i - 1][1]];
          const v = [clean[i + 1][0] - clean[i][0], clean[i + 1][1] - clean[i][1]];
          if (Math.abs(u[0] * v[1] - u[1] * v[0]) > 1e-6) Q.push(clean[i]);
        }
        Q.push(clean[clean.length - 1]);
        const segs = [];
        let cur = Q[0];
        const rad = P.route.form === null ? P.route.radius : P.route.radius;
        for (let i = 1; i < Q.length - 1; i++) {
          const a = Q[i - 1];
          const v = Q[i];
          const b = Q[i + 1];
          const l1 = Math.hypot(v[0] - a[0], v[1] - a[1]);
          const l2 = Math.hypot(b[0] - v[0], b[1] - v[1]);
          const r = Math.min(rad, l1 / 2, l2 / 2);
          const u1 = [(v[0] - a[0]) / l1, (v[1] - a[1]) / l1];
          const u2 = [(b[0] - v[0]) / l2, (b[1] - v[1]) / l2];
          const from = [v[0] - u1[0] * r, v[1] - u1[1] * r];
          const to = [v[0] + u2[0] * r, v[1] + u2[1] * r];
          if (Math.hypot(from[0] - cur[0], from[1] - cur[1]) > 0.3) segs.push(thirds(cur, from));
          const k = 0.5523 * r;
          segs.push([from, [from[0] + u1[0] * k, from[1] + u1[1] * k], [to[0] - u2[0] * k, to[1] - u2[1] * k], to]);
          cur = to;
        }
        segs.push(thirds(cur, Q[Q.length - 1]));
        return { segs, poly: Q };
      }

      function gridTracks(m, P = profileOf(m), F = frameOf(m, P)) {
        const portrait = F.orientation === 'portrait';
        const { stub, track: baseTrack, approach } = P.route;
        const track = portrait ? baseTrack + 1 : baseTrack;
        const marginAlong = F.margin.along;
        const marginAcross = F.margin.across;
        const oAlong = F.outset.along;
        const xsRaw = [];
        const ysRaw = [];
        const even = (out, from, to, inset) => {
          const room = to - from - 2 * inset;
          const n = room < 0 ? 1 : Math.floor(room / track) + 1;
          for (let k = 0; k < n; k++) out.push(n === 1 ? (from + to) / 2 : from + inset + (room * k) / (n - 1));
        };
        const within = (s) => m.links.some((l) => l.from !== l.to && l.from.stage === s && l.to.stage === s);
        const marginPts = (edge, dir) => {
          for (const off of [stub + oAlong, approach + oAlong]) xsRaw.push(edge + dir * off);
        };
        for (const s of m.stages) {
          const left = s.xl;
          const own = within(s) ? m.nodes.filter((n) => n.stage === s) : null;
          const narrow = (px) => px < stub + approach + 2 * oAlong;
          if (s.i === 0 && own && narrow(left - s.x)) marginPts(d3.min(own, (n) => n.x), -1);
          else even(xsRaw, s.i > 0 ? m.stages[s.i - 1].xr : s.x, left, stub + oAlong);
          if (s.i === m.stages.length - 1) {
            if (own && narrow(s.x + s.w - s.xr)) marginPts(d3.max(own, (n) => n.x + n.w), 1);
            else even(xsRaw, s.xr, s.x + s.w, stub + oAlong);
          }
          for (let c = 0; c < s.cols - 1; c++) {
            const x0 = left + (c + 1) * s.cardW + c * s.colGap;
            even(xsRaw, x0, x0 + s.colGap, marginAlong);
          }
        }
        const deg = new Map();
        for (const l of m.links) if (l.from !== l.to) for (const n of [l.from, l.to]) deg.set(n, (deg.get(n) ?? 0) + 1);
        const slotCount = (n, len) => {
          const fits = Math.max(2, Math.floor(len / GR.head) - 1);
          return Math.min(n.pill ? fits : Math.min(GR.slots, fits), Math.max(3, deg.get(n) ?? 0));
        };
        for (const n of m.nodes) {
          n.slotEnd = slotCount(n, n.h);
          n.slotFlank = F.orientation === 'portrait' ? slotCount(n, n.w) : n.slotEnd;
          for (let k = 1; k <= n.slotFlank; k++) xsRaw.push(n.x + (n.w * k) / (n.slotFlank + 1));
          for (let k = 1; k <= n.slotEnd; k++) ysRaw.push(n.y + (n.h * k) / (n.slotEnd + 1));
        }
        for (const [, byStage] of d3.group(m.nodes, (n) => n.lane.i, (n) => n.stage.i)) {
          for (const [, list] of byStage) {
            const rows = [...d3.group(list, (n) => n.row)].sort((p, q) => p[0] - q[0]);
            for (let k = 1; k < rows.length; k++) {
              if (F.bounded === 'across') even(xsRaw, d3.max(rows[k - 1][1], (n) => n.x + n.w), d3.min(rows[k][1], (n) => n.x), marginAlong);
              else even(ysRaw, d3.max(rows[k - 1][1], (n) => n.y + n.h), d3.min(rows[k][1], (n) => n.y), marginAcross);
            }
          }
        }
        if (F.bounded === 'across') {
          for (const lane of m.lanes) {
            for (let c = 0; c < (lane.cols ?? 1) - 1; c++) {
              const y0 = lane.y + lane.top + (c + 1) * lane.cardW + c * lane.colGap;
              even(ysRaw, y0, y0 + lane.colGap, marginAcross);
            }
          }
          for (const [, byStage] of d3.group(m.nodes, (n) => n.lane.i, (n) => n.stage.i)) {
            for (const [, list] of byStage) {
              const cols = [...d3.group(list, (n) => n.col)].sort((p, q) => p[0] - q[0]);
              for (let k = 1; k < cols.length; k++) even(ysRaw, d3.max(cols[k - 1][1], (n) => n.y + n.h), d3.min(cols[k][1], (n) => n.y), marginAcross);
            }
          }
        }
        const under = new Map();
        let above = m.lanes[0].y - 3;
        for (const lane of m.lanes) {
          const list = m.nodes.filter((n) => n.lane === lane);
          even(ysRaw, above, list.length ? d3.min(list, (n) => n.y) : lane.y + lane.h, marginAcross);
          above = list.length ? d3.max(list, (n) => n.y + n.h) : lane.y;
          under.set(lane, above);
        }
        const last = m.lanes[m.lanes.length - 1];
        even(ysRaw, above, last.y + last.h + 9, marginAcross);
        const xs = spaced(xsRaw.map((v) => Math.round(v * 2) / 2), track);
        const ys = spaced(ysRaw.map((v) => Math.round(v * 2) / 2), track);
        const NX = xs.length;
        const NY = ys.length;
        const blockedNode = new Uint8Array(NX * NY);
        const blockedH = new Uint8Array(NX * NY);
        const blockedV = new Uint8Array(NX * NY);
        const nameNode = new Uint8Array(NX * NY);
        const nameH = new Uint8Array(NX * NY);
        const nameV = new Uint8Array(NX * NY);
        const past = (list, v) => d3.bisectRight(list, v);
        const reached = (list, v) => d3.bisectLeft(list, v);
        const markBox = (node, h, v, x0, x1, y0, y1) => {
          const i0 = past(xs, x0);
          const i1 = reached(xs, x1);
          const j0 = past(ys, y0);
          const j1 = reached(ys, y1);
          for (let j = j0; j < j1; j++) {
            for (let i = i0; i < i1; i++) node[j * NX + i] = 1;
            for (let i = Math.max(0, i0 - 1); i < Math.min(i1, NX - 1); i++) h[j * NX + i] = 1;
          }
          for (let j = Math.max(0, j0 - 1); j < Math.min(j1, NY - 1); j++) {
            for (let i = i0; i < i1; i++) v[j * NX + i] = 1;
          }
        };
        for (const n of m.nodes) markBox(blockedNode, blockedH, blockedV, n.x - marginAlong, n.x + n.w + marginAlong, n.y - marginAcross, n.y + n.h + marginAcross);
        const zClear = track - 0.25;
        for (const z of m.zones) {
          if (!m.nodes.some((n) => n.zone === z)) continue;
          const boxes = zoneBoxes(z, m.nodes, F, P);
          for (const b of boxes) {
            const [nx0, ny0, nx1, ny1] = zoneLabelLayout(z, b, F, P).box;
            markBox(nameNode, nameH, nameV, nx0, nx1, ny0, ny1);
          }
          if (portrait) {
            boxes.forEach((b) => {
              for (let j = 0; j < NY; j++) {
                if (Math.abs(ys[j] - b.y0) >= zClear && Math.abs(ys[j] - b.y1) >= zClear) continue;
                for (let i = 0; i + 1 < NX; i++) {
                  if (xs[i + 1] > b.x0 - zClear && xs[i] < b.x1 + zClear) blockedH[j * NX + i] = 1;
                }
              }
              for (let i = 0; i < NX; i++) {
                if (Math.abs(xs[i] - b.x0) >= zClear && Math.abs(xs[i] - b.x1) >= zClear) continue;
                for (let j = 0; j + 1 < NY; j++) {
                  if (ys[j + 1] > b.y0 - zClear && ys[j] < b.y1 + zClear) blockedV[j * NX + i] = 1;
                }
              }
            });
          }
        }
        const inside = new Uint8Array(NX);
        for (const n of m.nodes) inside.fill(1, past(xs, n.x), reached(xs, n.x + n.w));
        const tail = new Uint8Array(NY);
        for (let j = 0; j < NY; j++) {
          const lane = m.lanes.find((ln) => ys[j] >= ln.y - 3 && ys[j] <= ln.y + ln.h + 3.5);
          if (lane && ys[j] >= under.get(lane) + marginAcross - 0.5) tail[j] = 1;
        }
        const tight = new Uint8Array(NX * NY);
        const tightV = new Uint8Array(NX * NY);
        const { along: pcAlong, across: pcAcross } = F.pillClear;
        for (const n of m.nodes) {
          const mark = (out, y0, y1, reach) => {
            const i0 = past(xs, n.x - reach);
            const i1 = reached(xs, n.x + n.w + reach);
            for (let j = past(ys, y0); j < reached(ys, y1); j++) {
              for (let i = i0; i < i1; i++) out[j * NX + i] = 1;
            }
          };
          mark(tight, n.y - pcAlong.near, n.y + pcAlong.near, pcAlong.reach);
          mark(tight, n.y + n.h - pcAlong.near, n.y + n.h + pcAlong.near, pcAlong.reach);
          mark(tightV, n.y - pcAcross.near, n.y + n.h + pcAcross.near, pcAcross.reach);
        }
        return { xs, ys, NX, NY, blockedNode, blockedH, blockedV, nameNode, nameH, nameV, inside, tail, tight, tightV };
      }

      function portsOf(n, side, other, F = null) {
        const list = [];
        const endFacing = DIRS[frameDir(side, F)][0] !== 0;
        const count = endFacing ? n.slotEnd : n.slotFlank;
        for (let k = 1; k <= count; k++) {
          const at = endFacing ? n.y + (n.h * k) / (count + 1) : n.x + (n.w * k) / (count + 1);
          const bias = Math.abs(at - (endFacing ? other.y + other.h / 2 : other.x + other.w / 2)) / 100;
          list.push({ side, slot: k - 1, at, bias });
        }
        return list;
      }

      function sidesFor(a, b, R = FRAME_SIDES.landscape, wrongSide = GR.wrongSide) {
        if (b.stage.i > a.stage.i) return { outSides: [[R.AHEAD, 0], [R.NEXT, wrongSide], [R.PREV, wrongSide]], inSides: [[R.BEHIND, 0], [R.PREV, GR.endOn], [R.NEXT, GR.endOn]] };
        if (b.stage.i < a.stage.i) return { outSides: [[R.NEXT, 0]], inSides: [[R.AHEAD, 0], [R.NEXT, GR.endOn]] };
        if (Math.abs(a.y - b.y) < a.h / 2) {
          const e = b.x > a.x ? R.AHEAD : R.BEHIND;
          const opp = e === R.AHEAD ? R.BEHIND : R.AHEAD;
          return { outSides: [[e, 0], [R.NEXT, wrongSide], [R.PREV, wrongSide]], inSides: [[opp, 0], [R.NEXT, GR.endOn], [R.PREV, GR.endOn]] };
        }
        const down = b.y > a.y;
        return { outSides: [[R.AHEAD, 0], [R.BEHIND, 6], [down ? R.NEXT : R.PREV, wrongSide]], inSides: [[R.AHEAD, 0], [R.BEHIND, 6], [down ? R.PREV : R.NEXT, GR.endOn]], stacked: down ? 'down' : 'up' };
      }

      function slotsFor(links, R = FRAME_SIDES.landscape, F = null, wrongSide = GR.wrongSide) {
        const groups = new Map();
        links.forEach((l, i) => {
          if (l.from === l.to) return;
          const { outSides, inSides, stacked } = sidesFor(l.from, l.to, R, wrongSide);
          for (const [role, n, other, side] of [['o', l.from, l.to, outSides[0][0]], ['i', l.to, l.from, inSides[0][0]]]) {
            const key = `${n.id}:${role}:${side}`;
            if (!groups.has(key)) groups.set(key, { across: [], above: [], below: [] });
            groups.get(key)[!stacked ? 'across' : other.y > n.y ? 'below' : 'above'].push({ id: `${i}:${role}`, n, side, other, i, down: other.y > n.y });
          }
        });
        const slots = new Map();
        for (const { across, above, below } of groups.values()) {
          const { n, side } = across[0] ?? above[0] ?? below[0];
          const endFacing = DIRS[frameDir(side, F)][0] !== 0;
          const count = endFacing ? n.slotEnd : n.slotFlank;
          const far = (e) => [Math.abs(e.other.y - n.y), e.i];
          const at = (e) => (endFacing ? [e.other.y, e.other.x] : [e.other.x, e.other.y]);
          const ends = [
            ...above.map((e) => ({ id: e.id, edge: 'start', toward: far(e) })),
            ...below.map((e) => ({ id: e.id, edge: 'end', toward: far(e) })),
            ...across.sort((p, q) => p.i - q.i).map((e) => ({ id: e.id, toward: [at(e)[0], e.down ? -at(e)[1] : at(e)[1]] })),
          ];
          for (const e of portsKit.stagemapPorts.side({ length: 1, slots: count, ends }).ends) slots.set(e.id, e.slot);
        }
        return slots;
      }

      const sharedStart = (p, q) => {
        let k = 0;
        while (k < p.length && k < q.length && p[k][0] === q[k][0] && p[k][1] === q[k][1]) k++;
        return k;
      };

      function routeGridAll(m, grid, links, P = profileOf(m), F = frameOf(m, P)) {
        const R = F.sides;
        const G = gridTracks(m, P, F);
        const { xs, ys, NX, NY } = G;
        const idx = (i, j) => j * NX + i;
        const near = (arr, v) => {
          let lo = 0;
          let hi = arr.length - 1;
          while (lo < hi) {
            const mid = (lo + hi) >> 1;
            if (arr[mid] < v) lo = mid + 1;
            else hi = mid;
          }
          return lo;
        };
        const nearest = (arr, v) => {
          const k = near(arr, v);
          return k > 0 && v - arr[k - 1] < arr[k] - v ? k - 1 : k;
        };
        const gcost = new Float64Array(NX * NY * 4).fill(Infinity);
        const from = new Int32Array(NX * NY * 4).fill(-1);
        const portrait = F.orientation === 'portrait';
        const usedH = new Uint16Array(NX * NY);
        const usedV = new Uint16Array(NX * NY);
        const passH = new Uint16Array(NX * NY);
        const passV = new Uint16Array(NX * NY);
        const pr = P.route ?? PROFILE_DEFAULT.route;
        const pillGuard = portrait ? new Uint8Array(NX * NY) : null;
        const reusePen = portrait ? GR.reusePortrait : GR.reuse;
        const portUse = new Map();
        const gapPorts = [];
        const sameGap = (n, fDir, edge, at, role, u) => {
          if (u.n === n || u.end === (role === 'i') || u.dir !== (fDir + 2) % 4) return false;
          const axis = DIRS[fDir][0] !== 0 ? 0 : 1;
          const d = DIRS[fDir][axis];
          if ((u.edge[axis] - edge[axis]) * d <= 0) return false;
          if (axis === 0 && Math.abs(u.n.stage.i - n.stage.i) > 1) return false;
          if (axis === 1 && Math.abs(u.n.lane.i - n.lane.i) > 1) return false;
          const lo = Math.min(edge[axis], u.edge[axis]);
          const hi = Math.max(edge[axis], u.edge[axis]);
          return !m.nodes.some((k) => {
            if (k === n || k === u.n) return false;
            const [k0, k1] = axis === 0 ? [k.x, k.x + k.w] : [k.y, k.y + k.h];
            const [o0, o1] = axis === 0 ? [k.y, k.y + k.h] : [k.x, k.x + k.w];
            return k0 < hi && k1 > lo && o0 < at + 4 && o1 > at - 4;
          });
        };
        const taken = (n, fDir, edge, key, at, role, kind) =>
          d3.sum(portUse.get(key) ?? [], (u) => {
            const gap = Math.abs(u.at - at);
            if (gap < 0.5) return u.kind === kind ? 1 : 1.6;
            return gap < GR.head - 0.1 && (u.end || role === 'i') ? 0.4 : 0;
          }) +
          d3.sum(gapPorts, (u) => (Math.abs(u.at - at) < GR.head - 0.1 && sameGap(n, fDir, edge, at, role, u) ? 0.4 : 0));
        const take = (port, end, kind) => {
          portUse.set(port.key, [...(portUse.get(port.key) ?? []), { at: port.at, end, kind }]);
          gapPorts.push({ n: port.n, dir: port.dir, edge: port.edge, at: port.at, end });
        };
        const D = densityOf(m, P);
        const aspect = (F.card.across / F.card.along) / (D.card / D.minCard);
        const wrongSide = Math.round(GR.wrongSide * aspect);
        const winPad = Math.round(GR.window * Math.max(1, F.card.across / D.card));
        const wanted = slotsFor(links, R, F, wrongSide);
        const STATES = 2 ** 24;
        let heap = new Float64Array(1 << 16);
        let size = 0;
        const push = (f, st) => {
          const key = Math.round(f * 16) * STATES + st;
          if (size === heap.length) {
            const more = new Float64Array(size * 2);
            more.set(heap);
            heap = more;
          }
          let c = size++;
          while (c > 0) {
            const p = (c - 1) >> 1;
            const up = heap[p];
            if (up <= key) break;
            heap[c] = up;
            c = p;
          }
          heap[c] = key;
        };
        const pop = () => {
          const top = heap[0];
          const last = heap[--size];
          if (size) {
            let c = 0;
            for (;;) {
              let k = 2 * c + 1;
              if (k >= size) break;
              if (k + 1 < size && heap[k + 1] < heap[k]) k++;
              const v = heap[k];
              if (v >= last) break;
              heap[c] = v;
              c = k;
            }
            heap[c] = last;
          }
          return top;
        };
        const hx = new Float64Array(NX);
        const hy = new Float64Array(NY);
        const isGoal = new Uint8Array(NX * NY);
        const DX = Int8Array.from(DIRS, (dir) => dir[0]);
        const DY = Int8Array.from(DIRS, (dir) => dir[1]);
        const { bend: gBend, cross: gCross, tree: gTree, back: gBack, pill: gPill, interior: gInterior, hw: gHw } = GR;
        const { blockedNode, blockedH, blockedV, nameNode, nameH, nameV, tail, inside, tight, tightV } = G;
        const aheadDir = DIRS[frameDir(R.AHEAD, F)][0];
        const paths = new Array(links.length);
        const trees = new Map();
        const reach = (k) => Math.abs(k.from.x - k.to.x) + Math.abs(k.from.y - k.to.y);
        const order = links
          .map((l, i) => ({ l, i, len: reach(l), key: l.bundle ? d3.max(l.bundle.links, reach) : reach(l), group: l.bundle ? m.bundles.indexOf(l.bundle) : -1 }))
          .sort((a, b) => a.key - b.key || a.group - b.group || b.len - a.len || a.i - b.i);
        const undone = new Set();
        for (const { l, i } of order) {
          const a = l.from;
          const b = l.to;
          if (a === b || m.routing === 'fast' || visual._direct) {
            paths[i] = route(l, m, grid, P, F);
            continue;
          }
          const back = b.stage.i < a.stage.i;
          const fwd = b.stage.i > a.stage.i;
          const tree = l.bundle ? (trees.get(l.bundle) ?? trees.set(l.bundle, { H: new Set(), V: new Set(), start: null, members: [] }).get(l.bundle)) : null;
          const { outSides, inSides } = sidesFor(a, b, R, wrongSide);
          const minY = back ? Math.min(a.y + a.h, b.y + b.h) + 4 : -Infinity;
          const findRoute = (allowName) => {
            const ports = (n, sides, other, role, slack = 2.5) => {
              const clear = role === 'i' ? P.route.approach + F.outset.along : 3.5;
              const want = wanted.get(`${i}:${role}`);
              const out = [];
              for (const [side, pen] of sides) {
                const fDir = frameDir(side, F);
                const [dx, dy] = DIRS[fDir];
                for (const p of portsOf(n, side, other, F)) {
                  let I;
                  let J;
                  let edge;
                  if (dx !== 0) {
                    J = nearest(ys, p.at);
                    if (Math.abs(ys[J] - p.at) > slack) continue;
                    if (dx > 0) {
                      I = near(xs, n.x + n.w + clear);
                      if (xs[I] < n.x + n.w + clear) continue;
                      edge = [n.x + n.w, ys[J]];
                    } else {
                      I = near(xs, n.x - clear);
                      if (xs[I] > n.x - clear) I--;
                      edge = [n.x, ys[J]];
                    }
                  } else {
                    I = nearest(xs, p.at);
                    if (Math.abs(xs[I] - p.at) > slack) continue;
                    if (dy > 0) {
                      J = near(ys, n.y + n.h + 3.5);
                      if (ys[J] < n.y + n.h + 3.5) continue;
                      edge = [xs[I], n.y + n.h];
                    } else {
                      J = near(ys, n.y - 3.5);
                      if (ys[J] > n.y - 3.5) J--;
                      edge = [xs[I], n.y];
                    }
                  }
                  if (I < 0 || J < 0 || I >= NX || J >= NY || G.blockedNode[idx(I, J)] || (!allowName && nameNode[idx(I, J)])) continue;
                  const stubLen = Math.abs(xs[I] - edge[0]) + Math.abs(ys[J] - edge[1]);
                  if (stubLen > 40) continue;
                  const key = `${n.id}:${side}`;
                  const at = dx !== 0 ? edge[1] : edge[0];
                  const used = taken(n, fDir, edge, key, at, role, l.kind);
                  const place = pen ? p.bias * GR.slotBias : Math.abs(p.slot - want) * GR.slotBias;
                  out.push({ n, I, J, dir: fDir, edge, cost: pen + stubLen + place + used * GR.share, key, at, used: pen ? Infinity : used });
                }
              }
              const fewest = Math.min(...out.map((p) => p.used));
              if (fewest > 0 && fewest < Infinity && slack < P.route.track) return ports(n, sides, other, role, P.route.track);
              return out.filter((p) => p.used === Infinity || p.used <= fewest);
            };
            const S = tree?.start ? [tree.start] : ports(a, outSides, b, 'o');
            const T = ports(b, inSides, a, 'i');
            if (!S.length || !T.length) return null;
            const goals = new Map();
            for (const t of T) {
              const k = idx(t.I, t.J);
              if (!goals.has(k)) goals.set(k, []);
              goals.get(k).push(t);
            }
            const box = [Math.min(...T.map((t) => xs[t.I])), Math.max(...T.map((t) => xs[t.I])), Math.min(...T.map((t) => ys[t.J])), Math.max(...T.map((t) => ys[t.J]))];
            for (let I = 0; I < NX; I++) hx[I] = Math.max(0, box[0] - xs[I], xs[I] - box[1]);
            for (let J = 0; J < NY; J++) hy[J] = Math.max(0, box[2] - ys[J], ys[J] - box[3]);
            const ends = [...S, ...T];
            const windows = [winPad, Infinity].map((pad) => [Math.min(...ends.map((e) => xs[e.I])) - pad, Math.max(...ends.map((e) => xs[e.I])) + pad, Math.min(...ends.map((e) => ys[e.J])) - pad, Math.max(...ends.map((e) => ys[e.J])) + pad]);
            let goal = -1;
            let goalPort = null;
            let startOf = null;
            let chain = [];
            for (const t of T) isGoal[idx(t.I, t.J)] = 1;
            const labelled = Boolean(l.label);
            for (const win of windows) {
              const touched = [];
              size = 0;
              const iLo = d3.bisectLeft(xs, win[0]);
              const iHi = d3.bisectRight(xs, win[1]) - 1;
              const jLo = d3.bisectLeft(ys, win[2]);
              const jHi = d3.bisectRight(ys, win[3]) - 1;
              startOf = new Map();
              for (const s of S) {
                const st = idx(s.I, s.J) * 4 + s.dir;
                if (gcost[st] > s.cost) {
                  if (gcost[st] === Infinity) touched.push(st);
                  gcost[st] = s.cost;
                  startOf.set(st, s);
                  push(s.cost + gHw * (hx[s.I] + hy[s.J]), st);
                }
              }
              let best = Infinity;
              goal = -1;
              while (size) {
                const key = pop();
                const st = key % STATES;
                const f16 = (key - st) / STATES;
                if (f16 / 16 >= best) break;
                const node = st >> 2;
                const d = st & 3;
                const I = node % NX;
                const J = (node / NX) | 0;
                const gc = gcost[st];
                if (Math.round((gc + gHw * (hx[I] + hy[J])) * 16) < f16) continue;
                if (isGoal[node]) {
                  for (const t of goals.get(node)) {
                    if (d === t.dir) continue;
                    const total = gc + t.cost + (d === (t.dir + 2) % 4 ? 0 : gBend);
                    if (total < best) {
                      best = total;
                      goal = st;
                      goalPort = t;
                    }
                  }
                }
                const xI = xs[I];
                const yJ = ys[J];
                for (let nd = 0; nd < 4; nd++) {
                  if (nd === (d + 2) % 4) continue;
                  const ndx = DX[nd];
                  const I2 = I + ndx;
                  const J2 = J + DY[nd];
                  if (I2 < iLo || I2 > iHi || J2 < jLo || J2 > jHi) continue;
                  const n2 = J2 * NX + I2;
                  if (blockedNode[n2] || (!allowName && nameNode[n2])) continue;
                  const alongStep = ndx !== 0;
                  const lo = nd < 2 ? node : n2;
                  if (alongStep ? (blockedH[lo] || (!allowName && nameH[lo])) : (blockedV[lo] || (!allowName && nameV[lo]))) continue;
                  const x2 = xs[I2];
                  const climbs = back && (aheadDir > 0 ? x2 > b.x + b.w && x2 <= b.x + b.w + (pr.backClimb ?? 40) : x2 < b.x && x2 >= b.x - (pr.backClimb ?? 40));
                  if (ys[J2] < minY && !climbs) continue;
                  const len = Math.abs(x2 - xI) + Math.abs(ys[J2] - yJ);
                  const own = tree ? (alongStep ? tree.H : tree.V).has(lo) : false;
                  let c = gc + len * (own ? gTree : 1 + reusePen * (alongStep ? usedH[lo] : usedV[lo]));
                  if (nd !== d) c += gBend;
                  else if (!own && (alongStep ? passV[node] : passH[node])) c += gCross;
                  if (fwd && alongStep && tail[J2]) c += len * 2;
                  if (back && alongStep && !tail[J2]) c += len * gBack;
                  if (labelled && (alongStep ? tight : tightV)[n2]) c += len * gPill;
                  if (pillGuard && pillGuard[n2]) c += len * GR.guard;
                  if (!alongStep && inside[I]) c += len * gInterior;
                  const s2 = n2 * 4 + nd;
                  if (c < gcost[s2]) {
                    if (gcost[s2] === Infinity) touched.push(s2);
                    gcost[s2] = c;
                    from[s2] = st;
                    push(c + gHw * (hx[I2] + hy[J2]), s2);
                  }
                }
              }
              chain = [];
              if (goal >= 0) for (let s = goal; s >= 0; s = from[s]) chain.push(s);
              for (const s of touched) {
                gcost[s] = Infinity;
                from[s] = -1;
              }
              if (goal >= 0) break;
            }
            for (const t of T) isGoal[idx(t.I, t.J)] = 0;
            return goal >= 0 ? { chain, goalPort, startOf } : null;
          };
          const found = findRoute(false) ?? findRoute(true);
          if (!found) {
            paths[i] = route(l, m, grid, P, F);
            if (l.bundle) undone.add(l.bundle);
            continue;
          }
          const { chain, goalPort, startOf } = found;
          chain.reverse();
          const nodes = chain.map((s) => [xs[(s >> 2) % NX], ys[((s >> 2) / NX) | 0]]);
          const first = startOf.get(chain[0]);
          if (tree && !tree.start) tree.start = { ...first, cost: 0 };
          if (!tree || !tree.members.length) take(first, false, l.kind);
          take(goalPort, true, l.kind);
          const ownH = pillGuard ? new Set() : null;
          const ownV = pillGuard ? new Set() : null;
          for (let k = 1; k < chain.length; k++) {
            const node = chain[k] >> 2;
            const d = chain[k] & 3;
            const prev = chain[k - 1] >> 2;
            const [dx, dy] = DIRS[d];
            const lo = dx + dy > 0 ? prev : node;
            const alongStep = dx !== 0;
            const steps = alongStep ? tree?.H : tree?.V;
            if (steps?.has(lo)) continue;
            steps?.add(lo);
            (alongStep ? usedH : usedV)[lo]++;
            (alongStep ? ownH : ownV)?.add(lo);
            if (k + 1 < chain.length && (chain[k + 1] & 3) === d) (alongStep ? passH : passV)[node]++;
          }
          const inward = (goalPort.dir + 2) % 4;
          const [di, dj] = DIRS[inward];
          const used = di ? usedH : usedV;
          const pass = di ? passH : passV;
          const straight = (chain[chain.length - 1] & 3) === inward;
          for (let I = goalPort.I, J = goalPort.J; ; I += di, J += dj) {
            if (straight || I !== goalPort.I || J !== goalPort.J) pass[idx(I, J)]++;
            const I2 = I + di;
            const J2 = J + dj;
            if (I2 < 0 || J2 < 0 || I2 >= NX || J2 >= NY || G.blockedNode[idx(I2, J2)]) break;
            used[di + dj > 0 ? idx(I, J) : idx(I2, J2)]++;
          }
          const pts = [first.edge, ...nodes, goalPort.edge];
          if (tree) {
            tree.members.push({ i, pts });
            continue;
          }
          const rounded = roundPoly(pts, P);
          const pl = rounded.poly;
          const legs = [];
          for (let k = 1; k < pl.length; k++) legs.push({ p: pl[k - 1], q: pl[k], len: Math.hypot(pl[k][0] - pl[k - 1][0], pl[k][1] - pl[k - 1][1]) });
          const long = legs.filter((leg) => leg.len >= 2 * P.route.radius).sort((p, q) => q.len - p.len);
          const spots = [...long.map((leg) => lerpPt(leg.p, leg.q, 0.5)), ...long.filter((leg) => leg.len >= 40).flatMap((leg) => [lerpPt(leg.p, leg.q, 0.35), lerpPt(leg.p, leg.q, 0.65)])];
          if (!spots.length) spots.push(lerpPt(pl[0], pl[pl.length - 1], 0.5));
          paths[i] = { segs: rounded.segs, mark: spots[0], spots, poly: pl };
          if (pillGuard && l.label) {
            const { along: lw, across: lh } = labelBox(l.label, F, P);
            const allSpots = [...spots, ...labelSpots({ poly: pl })];
            const fitsNode = (s) => !m.nodes.some((n) => s[0] + lw / 2 > n.x - 2 && s[0] - lw / 2 < n.x + n.w + 2 && s[1] + lh / 2 > n.y - 2 && s[1] - lh / 2 < n.y + n.h + 2);
            const fitsUsed = (s) => {
              const [ax0, ax1, ay0, ay1] = [s[0] - lw / 2 - 1, s[0] + lw / 2 + 1, s[1] - lh / 2 - 1, s[1] + lh / 2 + 1];
              for (let gj = 0; gj < NY; gj++) {
                if (ys[gj] < ay0 || ys[gj] > ay1) continue;
                for (let gi = 0; gi + 1 < NX; gi++) {
                  const lo = idx(gi, gj);
                  if (usedH[lo] > (ownH.has(lo) ? 1 : 0) && xs[gi + 1] > ax0 && xs[gi] < ax1) return false;
                }
              }
              for (let gi = 0; gi < NX; gi++) {
                if (xs[gi] < ax0 || xs[gi] > ax1) continue;
                for (let gj = 0; gj + 1 < NY; gj++) {
                  const lo = idx(gi, gj);
                  if (usedV[lo] > (ownV.has(lo) ? 1 : 0) && ys[gj + 1] > ay0 && ys[gj] < ay1) return false;
                }
              }
              return true;
            };
            const at = allSpots.find((s) => fitsNode(s) && fitsUsed(s)) ?? allSpots.find(fitsNode) ?? spots[0];
            if (at) {
              const pad = P.route.track + (pr.guardPad ?? 1);
              for (let gj = 0; gj < NY; gj++) {
                if (ys[gj] < at[1] - lh / 2 - pad || ys[gj] > at[1] + lh / 2 + pad) continue;
                for (let gi = 0; gi < NX; gi++) {
                  if (xs[gi] >= at[0] - lw / 2 - pad && xs[gi] <= at[0] + lw / 2 + pad) pillGuard[idx(gi, gj)] = 1;
                }
              }
            }
          }
        }
        for (const [group, tree] of trees) {
          const here = tree.members;
          if (undone.has(group) || here.length < group.links.filter((l) => links.includes(l)).length) {
            for (const l of group.links) if (links.includes(l)) paths[links.indexOf(l)] = route(l, m, grid, P, F);
            continue;
          }
          const straight = (pts, p) => {
            const u = [pts[p][0] - pts[p - 1][0], pts[p][1] - pts[p - 1][1]];
            const v = [pts[p + 1][0] - pts[p][0], pts[p + 1][1] - pts[p][1]];
            return Math.abs(u[0] * v[1] - u[1] * v[0]) < 1e-6 && u[0] * v[0] + u[1] * v[1] > 0;
          };
          for (const mm of here) {
            let p = Math.max(0, ...here.filter((o) => o !== mm).map((o) => sharedStart(mm.pts, o.pts) - 1));
            while (p > 0 && p < mm.pts.length - 1 && !straight(mm.pts, p)) p--;
            mm.split = Math.min(p, mm.pts.length - 2);
          }
          const prefixes = here.filter((mm) => mm.split >= 1).sort((p, q) => q.split - p.split || p.i - q.i).map((mm) => mm.pts.slice(0, mm.split + 1));
          const drawn = [];
          const trunk = [];
          for (const pre of prefixes) {
            const have = Math.max(0, ...drawn.map((d) => sharedStart(pre, d)));
            if (have >= pre.length) continue;
            drawn.push(pre);
            if (pre.length - Math.max(0, have - 1) >= 2) trunk.push(...roundPoly(pre.slice(Math.max(0, have - 1)), P).segs);
          }
          const hand = prefixes.length ? prefixes[prefixes.length - 1].at(-1) : null;
          for (const mm of here) {
            const rounded = roundPoly(mm.pts, P);
            paths[mm.i] = { segs: rounded.segs, trunk, branch: roundPoly(mm.pts.slice(mm.split), P).segs, mark: hand ?? mm.pts[Math.min(1, mm.pts.length - 1)], spots: [], poly: mm.pts };
          }
        }
        return paths;
      }

      function demandOf(m, paths, P = profileOf(m), F = frameOf(m, P)) {
        const marginAcross = F.margin.across;
        const marginAlong = F.margin.along;
        const track = P.route.track;
        const runs = [];
        const crossRuns = [];
        const seen = new Set();
        const seenCross = new Set();
        for (const path of paths) {
          const pl = path.poly ?? [];
          for (let k = 1; k < pl.length; k++) {
            const run = [pl[k][1], Math.min(pl[k][0], pl[k - 1][0]), Math.max(pl[k][0], pl[k - 1][0])];
            if (pl[k][1] === pl[k - 1][1] && run[2] - run[1] >= 3 && !seen.has(run.join())) {
              seen.add(run.join());
              runs.push(run);
            }
            const cRun = [pl[k][0], Math.min(pl[k][1], pl[k - 1][1]), Math.max(pl[k][1], pl[k - 1][1])];
            if (pl[k][0] === pl[k - 1][0] && cRun[2] - cRun[1] >= 3 && !seenCross.has(cRun.join())) {
              seenCross.add(cRun.join());
              crossRuns.push(cRun);
            }
          }
        }
        runs.sort((p, q) => p[0] - q[0]);
        crossRuns.sort((p, q) => p[0] - q[0]);
        const peakIn = (list, y0, y1, loPad, hiPad, x0 = -Infinity, x1 = Infinity, cap = 8) => {
          const here = [];
          const from = d3.bisector((run) => run[0]).right(list, y0 + loPad - 0.5);
          for (let k = from; k < list.length && list[k][0] < y1 - hiPad + 0.5; k++) {
            if (list[k][2] - x0 > 3 && x1 - list[k][1] > 3) here.push(list[k]);
          }
          const ends = here.flatMap(([, a, b]) => [[a, 1], [b, -1]]).sort((p, q) => p[0] - q[0] || p[1] - q[1]);
          let now = 0;
          let most = 0;
          for (const [, step] of ends) {
            now += step;
            most = Math.max(most, now);
          }
          return Math.min(cap, most);
        };
        const askFor = (rows) => 2 * marginAcross + track * Math.max(0, rows - 1);
        const out = { tails: new Map(), alleys: new Map(), gutters: new Map(), alongAlleys: new Map(), colGap: 0, gutter: 0, top: 0, grew: false };
        const edges = m.lanes.map((lane) => {
          const list = m.nodes.filter((n) => n.lane === lane);
          return { top: list.length ? d3.min(list, (n) => n.y) : lane.y + lane.h, bottom: list.length ? d3.max(list, (n) => n.y + n.h) : lane.y };
        });
        m.lanes.forEach((lane, i) => {
          const end = i + 1 < m.lanes.length ? edges[i + 1].top : lane.y + lane.h + 9;
          const gap = askFor(peakIn(runs, edges[i].bottom, end, marginAcross, marginAcross)) - (end - edges[i].bottom);
          if (gap > 0.5) {
            out.tails.set(lane.i, lane.tail + gap);
            out.grew = true;
          }
        });
        const roof = askFor(peakIn(runs, m.lanes[0].y - 3, edges[0].top, marginAcross, marginAcross)) - (edges[0].top - (m.lanes[0].y - 3));
        if (roof > 0.5) {
          out.top = m.lanes[0].top + roof;
          out.grew = true;
        }
        for (const a of m.alleys) {
          const gap = askFor(peakIn(runs, a.y0, a.y1, marginAcross, marginAcross, a.x0, a.x1)) - (a.y1 - a.y0);
          if (gap > 0.5) {
            out.alleys.set(a.key, a.gap + gap);
            out.grew = true;
          }
        }
        if (F.orientation === 'portrait') {
          const askAlong = (cols, lo, hi) => lo + hi + track * Math.max(0, cols - 1);
          for (let i = 1; i < m.stages.length; i++) {
            const x0 = m.stages[i - 1].xr;
            const x1 = m.stages[i].xl;
            const lo = P.route.stub + F.outset.along;
            const hi = P.route.approach + F.outset.along;
            const want = askAlong(peakIn(crossRuns, x0, x1, lo, hi), lo, hi);
            if (want > x1 - x0 + 0.5) {
              out.gutters.set(i, want);
              out.grew = true;
            }
          }
          for (const a of m.alongAlleys ?? []) {
            const want = askAlong(peakIn(crossRuns, a.x0, a.x1, marginAlong, P.route.approach + F.outset.along, a.y0, a.y1, 6), marginAlong, P.route.approach + F.outset.along);
            if (want > a.x1 - a.x0 + 0.5) {
              out.alongAlleys.set(a.key, want);
              out.grew = true;
            }
          }
        }
        return out;
      }

      function pillDemand(m, failed, out, P = profileOf(m), F = frameOf(m, P)) {
        const portrait = F.orientation === 'portrait';
        const oAcross = F.outset.across;
        const oAlong = F.outset.along;
        let grew = false;
        const mark = () => {
          out.grew = true;
          grew = true;
        };
        const grow = (box, other, axis) => Math.max(0, Math.min(box[axis + 2], other[axis + 2]) - Math.max(box[axis], other[axis]));
        const addTail = (lane, px) => {
          const cur = out.tails.get(lane.i) ?? lane.tail;
          out.tails.set(lane.i, Math.max(cur, lane.tail + px));
          mark();
        };
        for (const { l, spot, lw, lh, box, blockers } of failed) {
          const [x0, y0, x1, y1] = box;
          const [sx, sy] = spot;
          const endPad = END_MARKS[l.kind.end].pad;
          const overY = d3.max(blockers, (o) => grow(box, o, 1)) ?? 0;
          const overX = d3.max(blockers, (o) => grow(box, o, 0)) ?? 0;
          if (l.from === l.to) {
            const a = l.from;
            if (!portrait) {
              const step = Math.ceil(Math.max(4, overY + 4));
              if (a.row > 0) {
                const al = m.alleys.filter((al) => al.x0 <= a.x + 2 && al.x1 >= a.x + a.w - 2 && al.y1 <= a.y + 2).at(-1);
                if (al) {
                  out.alleys.set(al.key, Math.max(out.alleys.get(al.key) ?? al.gap, al.gap + step));
                  mark();
                }
              } else if (a.lane.i > 0) {
                addTail(m.lanes[a.lane.i - 1], step);
              } else {
                out.top = Math.max(out.top, a.lane.top + step);
                mark();
              }
            } else {
              const stepY = Math.ceil(Math.max(4, overY + 4));
              const stepX = Math.ceil(Math.max(4, overX + 4));
              const hitX = blockers.some((o) => o[0] >= a.x + a.w - 2);
              const hitY = blockers.some((o) => o[1] >= a.y + a.h - 2);
              if (hitX) {
                const al = (m.alongAlleys ?? []).find((k) => Math.abs(k.x0 - (a.x + a.w)) <= 4 && a.y >= k.y0 - 4 && a.y <= k.y1 + 4);
                if (al) {
                  out.alongAlleys.set(al.key, Math.max(out.alongAlleys.get(al.key) ?? al.gap, al.gap + stepX));
                  mark();
                } else if (a.stage.i + 1 < m.stages.length) {
                  const cur = m.stages[a.stage.i + 1].xl - a.stage.xr;
                  out.gutters.set(a.stage.i + 1, Math.max(out.gutters.get(a.stage.i + 1) ?? cur, cur + stepX));
                  mark();
                }
              }
              if (hitY || (!hitX && overY >= overX)) {
                if (a.col < a.lane.cols - 1) {
                  const key = `${a.lane.i}|${a.stage.i}|c${a.col}`;
                  out.alleys.set(key, Math.max(out.alleys.get(key) ?? a.lane.colGap, a.lane.colGap + stepY));
                  out.colGap = Math.max(out.colGap, a.lane.colGap + stepY);
                  mark();
                } else {
                  addTail(a.lane, stepY);
                }
              } else if (!hitX && a.stage.i + 1 < m.stages.length) {
                const cur = m.stages[a.stage.i + 1].xl - a.stage.xr;
                out.gutters.set(a.stage.i + 1, Math.max(out.gutters.get(a.stage.i + 1) ?? cur, cur + stepX));
                mark();
              }
            }
            continue;
          }
          const hitCard = blockers.filter((o) => !o.isPill);
          const hitPill = blockers.filter((o) => o.isPill);
          const gIdxLand = !portrait
            ? m.stages.findIndex((s, i) => {
                if (i <= 0) return false;
                const prev = m.stages[i - 1];
                if (sx >= prev.xr - 6 && sx <= s.xl + 6) return true;
                return (
                  l.from.stage.i !== l.to.stage.i &&
                  x1 >= prev.xr - 2 &&
                  x0 <= s.xl + 2 &&
                  hitCard.some((o) => sy >= o[1] - 2 && sy <= o[3] + 2 && (o[2] <= prev.xr + 4 || o[0] >= s.xl - 4))
                );
              })
            : -1;
          const hCardAcross = hitCard.some((o) => sy >= o[1] - 2 && sy <= o[3] + 2);
          const inStageGutter = gIdxLand > 0;
          if (inStageGutter && hitCard.length) {
            const cur = m.stages[gIdxLand].xl - m.stages[gIdxLand - 1].xr;
            if (hCardAcross && lw + (endPad ? endPad + 2 : 4) > cur) {
              const need = Math.max(
                overX > 0 ? cur + Math.ceil(overX + 4) : 0,
                Math.ceil(lw + 4 + (endPad ? endPad + 6 : 0) + 2 * oAlong),
              );
              if (need > cur) {
                out.gutters.set(gIdxLand, Math.max(out.gutters.get(gIdxLand) ?? cur, need));
                mark();
                continue;
              }
            }
          }
          const inAlley = !inStageGutter ? m.alleys.find((al) => sx >= al.x0 - 4 && sx <= al.x1 + 4 && sy >= al.y0 - 4 && sy <= al.y1 + 4) : null;
          if (inAlley && (overY > 0 || hitPill.length)) {
            const need = Math.ceil(lh + 4 + endPad + (hitPill.length ? overY + 4 : 0));
            if (need > inAlley.gap) {
              out.alleys.set(inAlley.key, Math.max(out.alleys.get(inAlley.key) ?? inAlley.gap, need));
              if (portrait) out.colGap = Math.max(out.colGap, need);
              mark();
              continue;
            }
          }
          if (!portrait && l.from.stage === l.to.stage && l.from.lane === l.to.lane && l.from.row === l.to.row && l.from.stage.cols > 1) {
            const need = Math.ceil(lw + 4 + endPad + 2 * oAlong);
            if (need > l.from.stage.colGap) {
              out.colGap = Math.max(out.colGap, need);
              mark();
              continue;
            }
          }
          if (portrait) {
            const inAlong = (m.alongAlleys ?? []).find((al) => sx >= al.x0 - 4 && sx <= al.x1 + 4 && sy >= al.y0 - 4 && sy <= al.y1 + 4);
            if (inAlong && (overX > 0 || hitPill.length)) {
              const need = Math.ceil(lw + 4 + endPad + (hitPill.length ? overX + 4 : 0));
              if (need > inAlong.gap) {
                out.alongAlleys.set(inAlong.key, Math.max(out.alongAlleys.get(inAlong.key) ?? inAlong.gap, need));
                mark();
                continue;
              }
            }
            const gIdx = m.stages.findIndex((s, i) => i > 0 && sx >= m.stages[i - 1].xr - 6 && sx <= s.xl + 6);
            if (gIdx > 0 && (overX > 0 || hitPill.length)) {
              const cur = m.stages[gIdx].xl - m.stages[gIdx - 1].xr;
              const need = Math.max(cur + Math.ceil(overX + 6), Math.ceil(lw + 4 + endPad + 2 * oAlong));
              if (need > cur) {
                out.gutters.set(gIdx, Math.max(out.gutters.get(gIdx) ?? cur, need));
                mark();
                continue;
              }
            }
          }
          const laneIdx = m.lanes.findIndex((ln, idx) => idx + 1 < m.lanes.length && sy >= ln.y + ln.h - ln.tail - 4 && sy <= m.lanes[idx + 1].y + m.lanes[idx + 1].top + 4);
          if (laneIdx >= 0 && (!inStageGutter || !hitCard.length || l.from.stage === l.to.stage) && (hitPill.length || overY > 0)) {
            const ln = m.lanes[laneIdx];
            const step = hitPill.length ? Math.ceil(2 * (overY + 6)) : Math.ceil(overY + 4 + endPad + 2 * oAcross);
            addTail(ln, step);
            continue;
          }
          if (hitCard.length && !inStageGutter) {
            const ln = m.lanes.find((k) => sy >= k.y && sy <= k.y + k.h);
            if (ln) addTail(ln, Math.ceil(lh + 4));
            else out.top = Math.max(out.top, m.lanes[0].top + Math.ceil(lh + 4));
            mark();
          }
        }
        return grew;
      }

      function countDemand(m, counts, out) {
        let grew = false;
        for (const { spot: [sx], box, blockers } of counts) {
          const i = m.stages.findIndex((s, k) => k > 0 && sx >= m.stages[k - 1].xr - 6 && sx <= s.xl + 6);
          if (i <= 0) continue;
          const cur = m.stages[i].xl - m.stages[i - 1].xr;
          const overX = d3.max(blockers, (o) => Math.min(box[2], o[2]) - Math.max(box[0], o[0]));
          const need = cur + Math.ceil(overX + 4);
          if (need > (out.gutters.get(i) ?? cur)) {
            out.gutters.set(i, need);
            out.grew = true;
            grew = true;
          }
        }
        return grew;
      }

      const PILL_AGAIN = 3;
      function routeGrid(m, width, P = profileOf(m), F = frameOf(m, P, width)) {
        m.routing = routingOf(m);
        const room = { tails: new Map(), alleys: new Map(), gutters: new Map(), alongAlleys: new Map(), colGap: 0, gutter: 0, top: 0 };
        const back = m.links.filter((l) => l.to.stage.i < l.from.stage.i);
        const oAcross = F.outset.across;
        for (const lane of m.lanes) {
          const mine = back.filter((l) => l.from.lane === lane || l.to.lane === lane);
          const peak = Math.max(0, ...mine.map((l) => mine.filter((k) => Math.max(k.from.stage.i, k.to.stage.i) >= Math.min(l.from.stage.i, l.to.stage.i) && Math.min(k.from.stage.i, k.to.stage.i) <= Math.max(l.from.stage.i, l.to.stage.i)).length));
          room.tails.set(lane.i, Math.max(P.gaps.laneTop + oAcross, P.route.track * peak - 13 + oAcross));
        }
        const hasLabels = m.links.some((l) => l.label && !l.offLine);
        let grid;
        let paths;
        let zoneList = null;
        let labeled = false;
        let pillPasses = 0;
        for (let pass = 0; pass < 4; pass++) {
          grid = layoutGrid(m, width, room, P, F);
          paths = routeGridAll(m, grid, m.links, P, F);
          const more = demandOf(m, paths, P, F);
          const trackGrew = more.grew;
          if (hasLabels && (!trackGrew || pass >= 1)) {
            zoneList = m.zones.filter((k) => m.nodes.some((n) => n.zone === k)).map((z) => [z, zoneBoxes(z, m.nodes, F, P)]);
            const failed = placeLabels(m, paths, F, zoneList, P);
            labeled = true;
            const asks = failed.length + failed.counts.length;
            if (asks && pass < 3 && (!pillPasses || asks <= PILL_AGAIN)) {
              const pillGrew = pillDemand(m, failed, more, P, F);
              if (countDemand(m, failed.counts, more) || pillGrew) {
                labeled = false;
                pillPasses++;
              }
            } else if (pass >= 1 && !pillPasses) {
              break;
            }
          } else {
            labeled = false;
            if (pass >= 1 && !pillPasses) break;
          }
          if (!more.grew) break;
          for (const [k, v] of more.tails) room.tails.set(k, Math.max(room.tails.get(k) ?? 0, v));
          for (const [k, v] of more.alleys) room.alleys.set(k, Math.max(room.alleys.get(k) ?? 0, v));
          for (const [k, v] of more.gutters) room.gutters.set(k, Math.max(room.gutters.get(k) ?? 0, v));
          for (const [k, v] of more.alongAlleys) room.alongAlleys.set(k, Math.max(room.alongAlleys.get(k) ?? 0, v));
          if (trackGrew) {
            room.gap = Math.min(P.gaps.sharedGap + 2 * oAcross, Math.max(0, ...more.alleys.values()));
            if (F.orientation === 'portrait' && more.alleys.size) room.colGap = Math.max(room.colGap, room.gap);
          }
          if (more.colGap) room.colGap = Math.max(room.colGap, more.colGap);
          if (more.gutter) room.gutter = Math.max(room.gutter, more.gutter);
          room.top = Math.max(room.top, more.top);
        }
        return { grid, paths, zoneList, labeled, room };
      }

      const along = (seg) => [0.5, 0.35, 0.65, 0.2, 0.8].map((t) => bezier(seg, t));

      const LABEL_STEP = 4;
      const MARK_WEIGHT = 8;
      function labelSpots(path) {
        const on = [];
        const pl = path.poly ?? [];
        if (pl.length) {
          for (let k = 1; k < pl.length; k++) {
            const [p, q] = [pl[k - 1], pl[k]];
            const len = Math.hypot(q[0] - p[0], q[1] - p[1]);
            for (let d = LABEL_STEP; d < len; d += LABEL_STEP) on.push(lerpPt(p, q, d / len));
          }
        } else {
          for (const seg of path.segs ?? []) {
            const len = Math.hypot(seg[3][0] - seg[0][0], seg[3][1] - seg[0][1]) + Math.hypot(seg[1][0] - seg[0][0], seg[1][1] - seg[0][1]);
            const steps = Math.max(8, Math.ceil(len / LABEL_STEP));
            for (let k = 1; k < steps; k++) on.push(bezier(seg, k / steps));
          }
        }
        return on.map((at, i) => [Math.abs(i - (on.length - 1) / 2), at]).sort((a, b) => a[0] - b[0]).map((x) => x[1]);
      }
      function placeLabels(m, paths, F = null, zones = [], P = profileOf(m)) {
        const frame = F ?? { orientation: 'landscape' };
        const boxes = m.nodes.map((n) => [n.x - 2, n.y - 2, n.x + n.w + 2, n.y + n.h + 2]);
        if (!F) for (const [z, zboxes] of zones) for (const b of zboxes) boxes.push(zoneLabelLayout(z, b, null, P).box);
        if (!F) boxes.push(...(m.bandBoxes ?? []));
        const pic =
          F && m.stages?.length && m.lanes?.length
            ? [
                F.lead.along,
                0,
                m.stages.at(-1).x + m.stages.at(-1).w,
                m.lanes.at(-1).y + m.lanes.at(-1).h + Math.max(2 * F.outset.across, densityOf(m, P).lane),
              ]
            : null;
        const outOfPic = (b) => (pic ? b[0] < pic[0] || b[1] < pic[1] || b[2] > pic[2] || b[3] > pic[3] : false);
        const marks = [];
        const ownMarks = new Map();
        for (const [i, l] of m.links.entries()) {
          if (l.kind.end === 'none') continue;
          const segs = paths[i].segs;
          const [x, y] = segs[segs.length - 1][3];
          const turn = (endAngle(segs) * Math.PI) / 180;
          const back = END_MARKS[l.kind.end].take;
          const [cx, cy] = [x - Math.cos(turn) * back, y - Math.sin(turn) * back];
          marks.push([cx - 4.5, cy - 4.5, cx + 4.5, cy + 4.5]);
          if (back) ownMarks.set(i, [cx - 7, cy - 7, cx + 7, cy + 7]);
        }
        const points = paths.map((path) => path.segs.flatMap((seg) => d3.range(17).map((k) => bezier(seg, k / 16))));
        const CELL = 48;
        const keyOf = (i, j) => i * 100000 + j;
        const cellsOf = (b, take) => {
          for (let i = Math.floor(b[0] / CELL); i <= Math.floor(b[2] / CELL); i++)
            for (let j = Math.floor(b[1] / CELL); j <= Math.floor(b[3] / CELL); j++) take(keyOf(i, j));
        };
        const into = (map, key, value) => {
          const list = map.get(key);
          if (list) list.push(value);
          else map.set(key, [value]);
        };
        const boxIndex = (list = []) => {
          const cells = new Map();
          const held = [];
          const add = (box) => {
            const n = held.push(box) - 1;
            cellsOf(box, (key) => into(cells, key, n));
          };
          list.forEach(add);
          const around = (b) => {
            const found = new Set();
            cellsOf(b, (key) => {
              for (const n of cells.get(key) ?? []) found.add(n);
            });
            return [...found].sort((x, y) => x - y).map((n) => held[n]);
          };
          return { add, around };
        };
        const cardsAndLabels = boxIndex(boxes);
        const endMarks = boxIndex(marks);
        const linePoints = new Map();
        if (m.links.some((l) => l.label && !l.offLine))
          points.forEach((list, j) => {
            for (const [x, y] of list) into(linePoints, keyOf(Math.floor(x / CELL), Math.floor(y / CELL)), [x, y, j]);
          });
        const over = (b, list) => {
          let sum = 0;
          for (let k = 0; k < list.length; k++) {
            const o = list[k];
            const ox = Math.min(b[2], o[2]) - Math.max(b[0], o[0]);
            if (ox > 0) {
              const oy = Math.min(b[3], o[3]) - Math.max(b[1], o[1]);
              if (oy > 0) sum += ox * oy;
            }
          }
          return sum;
        };
        const failed = [];
        failed.counts = [];
        m.links.forEach((l, i) => {
          if (!l.label || l.offLine) return;
          const path = paths[i];
          const { lines, w, h, along: lw, across: lh } = labelBox(l.label, frame, P, Boolean(l.onLane));
          const box = ([x, y]) => [x - lw / 2, y - lh / 2, x + lw / 2, y + lh / 2];
          const cover = (b) => over(b, cardsAndLabels.around(b)) + MARK_WEIGHT * over(b, endMarks.around(b));
          const crossed = (b) => {
            const through = new Set();
            cellsOf(b, (key) => {
              for (const [x, y, j] of linePoints.get(key) ?? []) if (j !== i && x > b[0] && x < b[2] && y > b[1] && y < b[3]) through.add(j);
            });
            return through.size;
          };
          const ownMark = ownMarks.get(i);
          const ownClear = (b) => !ownMark || over(b, [ownMark]) === 0;
          const hits = (b) => cover(b) > 0 || crossed(b) > 0 || outOfPic(b);
          let spot = path.spots.find((s) => !hits(box(s)) && ownClear(box(s)));
          if (!spot && path.spots.length) {
            const all = [...path.spots, ...labelSpots(path)];
            const inside = all.filter((s) => !outOfPic(box(s)));
            const pool = inside.length ? inside : all;
            const boxesPool = pool.map(box);
            const covers = boxesPool.map((b) => cover(b));
            const clearIdx = [];
            for (let k = 0; k < pool.length; k++) if (covers[k] === 0) clearIdx.push(k);
            if (clearIdx.length) {
              let firstNoCross = -1;
              let minCross = Infinity;
              let minIdx = -1;
              for (let m0 = 0; m0 < clearIdx.length; m0++) {
                const k = clearIdx[m0];
                const b = boxesPool[k];
                const cr = crossed(b);
                if (cr === 0) {
                  if (ownClear(b)) {
                    spot = pool[k];
                    break;
                  }
                  if (firstNoCross < 0) firstNoCross = k;
                }
                if (cr < minCross) {
                  minCross = cr;
                  minIdx = k;
                }
              }
              if (!spot) {
                if (firstNoCross >= 0) spot = pool[firstNoCross];
                else spot = frame.orientation === 'portrait' ? pool[minIdx] : pool[clearIdx[0]];
              }
            } else {
              let bestScore = Infinity;
              let bestIdx = 0;
              for (let k = 0; k < pool.length; k++) {
                const baseScore = covers[k] * 1000;
                if (baseScore >= bestScore) continue;
                const score = baseScore + crossed(boxesPool[k]);
                if (score < bestScore) {
                  bestScore = score;
                  bestIdx = k;
                }
              }
              spot = pool[bestIdx];
            }
          }
          spot ??= path.spots[0] ?? path.mark;
          const b = box(spot);
          const blockers = boxes.filter((o) => Math.min(b[2], o[2]) > Math.max(b[0], o[0]) && Math.min(b[3], o[3]) > Math.max(b[1], o[1]));
          if (blockers.length) failed.push({ l, spot, lw, lh, box: b, blockers });
          Object.assign(path, { mark: spot, lines, w, h });
          const pb = [b[0], b[1], b[2], b[3]];
          pb.isPill = true;
          cardsAndLabels.add(pb);
          boxes.push(pb);
        });
        if (F) for (const [z, zboxes] of zones) for (const b of zboxes) boxes.push(zoneLabelLayout(z, b, F, P).box);
        const isStraight = ([p, c1, c2, q]) => {
          const dx = q[0] - p[0];
          const dy = q[1] - p[1];
          const len = Math.hypot(dx, dy);
          if (len < 0.01) return Math.hypot(c1[0] - p[0], c1[1] - p[1]) < 0.01 && Math.hypot(c2[0] - q[0], c2[1] - q[1]) < 0.01;
          const onLine = (pt) => {
            const t = (pt[0] - p[0]) * dx + (pt[1] - p[1]) * dy;
            return Math.abs((pt[0] - p[0]) * dy - (pt[1] - p[1]) * dx) <= 0.01 * len && t >= -0.01 * len && t <= len * len + 0.01 * len;
          };
          return onLine(c1) && onLine(c2);
        };
        const segHits = ([p, q], [x0, y0, x1, y1]) => {
          let t0 = 0;
          let t1 = 1;
          const dx = q[0] - p[0];
          const dy = q[1] - p[1];
          for (const [c, r] of [[-dx, p[0] - x0], [dx, x1 - p[0]], [-dy, p[1] - y0], [dy, y1 - p[1]]]) {
            if (Math.abs(c) < 1e-9) {
              if (r < 0) return false;
            } else {
              const t = r / c;
              if (c < 0) { if (t > t1) return false; if (t > t0) t0 = t; }
              else { if (t < t0) return false; if (t < t1) t1 = t; }
            }
          }
          return t0 <= t1;
        };
        const within = (b) => ([x, y]) => x > b[0] && x < b[2] && y > b[1] && y < b[3];
        const meets = (b, dots, segs) => dots.some(within(b)) || segs.some((seg) => isStraight(seg) && segHits([seg[0], seg[3]], b));
        const hitsLink = (b, own) => paths.some((p, j) => !own.has(j) && meets(b, points[j], p.segs));
        const fine = (segs) => segs.flatMap((seg) => d3.range(Math.ceil(flowLength([seg]) / 2) + 1).map((k, _, all) => bezier(seg, k / Math.max(1, all.length - 1))));
        const stemSpot = (path, own, box, free) => {
          const line = fine(path.segs);
          const back = line.slice(0, d3.leastIndex(line, ([x, y]) => Math.hypot(x - path.mark[0], y - path.mark[1]))).reverse();
          if (!back.length) return;
          const all = back.map(box);
          const area = [d3.min(all, (b) => b[0]) - 2, d3.min(all, (b) => b[1]) - 2, d3.max(all, (b) => b[2]) + 2, d3.max(all, (b) => b[3]) + 2];
          const close = (list) => list.filter((o) => over(area, [o]) > 0);
          const [cards, ends] = [close(boxes), close(marks)];
          const others = paths.map((_, j) => j).filter((j) => !own.has(j));
          const dots = others.flatMap((j) => points[j].filter(within(area)));
          const segs = others.flatMap((j) => paths[j].segs.filter((seg) => isStraight(seg) && segHits([seg[0], seg[3]], area)));
          const members = [...own].map((j) => fine(paths[j].segs).filter(within(area)));
          const branches = [...own].flatMap((j) => fine(paths[j].branch).filter(within(area)));
          return back.find((s) => {
            const b = box(s);
            const wide = [b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2];
            if (!free(s) || over(b, cards) > 0 || over(b, ends) > 0 || meets(wide, dots, segs) || branches.some(within(b))) return false;
            return members.every((list) => list.some(([x, y]) => Math.hypot(x - s[0], y - s[1]) < 2));
          });
        };
        const hitBox = ([x, y], w = 0, h = 0) => {
          const [a, c] = [Math.max(MARK_HIT, w), Math.max(MARK_HIT, h)];
          const [along, across] = frame.orientation === 'portrait' ? [c, a] : [a, c];
          return [x - along / 2, y - across / 2, x + along / 2, y + across / 2];
        };
        const hits = m.links.flatMap((l, i) => (l.label && !l.offLine && paths[i].lines ? [hitBox(paths[i].mark, paths[i].w, paths[i].h)] : []));
        const bare = [];
        const seenBundles = new Set();
        const crowded = [];
        const put = (path, at, word, w, h, box) => {
          path.badge = { at, word, w, h };
          boxes.push(box(at));
          hits.push(hitBox(at, w, h));
        };
        m.links.forEach((l, i) => {
          if (l.label && !l.offLine && !l.pair) return;
          const group = l.bundle;
          if (group && seenBundles.has(group)) return;
          const count = group ? d3.sum(group.links, (k) => k.of?.length ?? 1) : (l.of?.length ?? 1);
          if (count < 2) return;
          if (group) seenBundles.add(group);
          const path = paths[i];
          const { word, w, h, along: bw, across: bh } = badgeBox(sayWord('badgeCount', { n: count }), frame, P);
          const box = ([x, y]) => [x - bw / 2, y - bh / 2, x + bw / 2, y + bh / 2];
          const own = group ? new Set(m.links.map((k, j) => (k.bundle === group ? j : -1)).filter((j) => j >= 0)) : new Set([i]);
          const near = ([x, y]) => Math.hypot(x - path.mark[0], y - path.mark[1]);
          const candidates = group ? [path.mark] : [path.mark, ...path.spots, ...(l.pair ? fine(path.segs).filter((_, k) => k % 3 === 0).sort((a, b) => near(a) - near(b)).slice(0, PAIR_SPOTS) : [])];
          const free = (b) => (l.pair ? !boxes.some((o, k) => { const [x0, y0, x1, y1] = k < m.nodes.length ? [o[0] + 3, o[1] + 3, o[2] - 3, o[3] - 3] : o; return Math.min(b[2], x1) > Math.max(b[0], x0) && Math.min(b[3], y1) > Math.max(b[1], y0); }) : over(b, boxes) === 0);
          const spot =
            candidates.find((s) => s && free(box(s)) && over(box(s), marks) === 0 && over(hitBox(s, w, h), hits) === 0 && !hitsLink(box(s), own)) ??
            (l.pair ? candidates.find((s) => s && free(box(s)) && over(box(s), marks) === 0 && over(box(s), hits) === 0 && !hitsLink(box(s), own)) : undefined) ??
            (l.pair ? candidates.find((s) => s && free(box(s)) && over(box(s), marks) === 0) : undefined);
          if (spot) put(path, spot, word, w, h, box);
          else if (group) crowded.push({ path, own, word, w, h, box });
          else bare.push({ path, own });
        });
        for (const { path, own, word, w, h, box } of crowded) {
          const spot = stemSpot(path, own, box, (s) => over(hitBox(s, w, h), hits) === 0);
          if (spot) put(path, spot, word, w, h, box);
          else {
            bare.push({ path, own });
            const target = hitBox(path.mark, w, h);
            const pills = boxes.filter((o) => o.isPill && over(target, [o]) > 0);
            const rest = boxes.filter((o) => !o.isPill);
            if (pills.length && over(box(path.mark), rest) === 0 && over(box(path.mark), marks) === 0 && !hitsLink(box(path.mark), own)) failed.counts.push({ spot: path.mark, box: target, blockers: pills });
          }
        }
        const DOT_OVER = 6;
        const cardsBy = [0, DOT_OVER].map((into) => m.nodes.map((n) => [n.x + into, n.y + into, n.x + n.w - into, n.y + n.h - into]));
        for (const { path, own } of bare) {
          const near = ([x, y]) => Math.hypot(x - path.mark[0], y - path.mark[1]);
          const others = [...own].map((j) => fine(paths[j].segs));
          const shared = own.size > 1 ? (s) => others.every((list) => list.some(([x, y]) => Math.hypot(x - s[0], y - s[1]) < 2)) : () => true;
          const free = (cards) => (s) => over(hitBox(s), hits) === 0 && over(hitBox(s), cards) === 0;
          const line = [path.mark, ...fine(path.segs).sort((a, b) => near(a) - near(b)).filter(shared)];
          path.dot = line.find(free(cardsBy[0])) ?? line.find(free(cardsBy[1])) ?? null;
          if (path.dot) hits.push(hitBox(path.dot));
        }
        return failed;
      }

      const ownParts = (l) => (l.bundle ? (l.parts ?? []).slice(0, 1) : (l.parts ?? []));

      function endAngle(segs) {
        for (let k = segs.length - 1; k >= 0; k--) {
          const [p0, c1, c2, end] = segs[k];
          for (const at of [c2, c1, p0]) if (Math.hypot(end[0] - at[0], end[1] - at[1]) > 0.01) return (Math.atan2(end[1] - at[1], end[0] - at[0]) * 180) / Math.PI;
        }
        return 0;
      }

      const touches = (m, l, n) => {
        if (!n) return false;
        if (m.itemPick && !n.pill && n.items.includes(m.itemPick)) return inChain(m, l);
        if (m.chain?.card === n) return (l.of ?? [l]).some((x) => m.chain.links.has(x.lid));
        return l.from === n || l.to === n || Boolean(l.of?.some((x) => x.from === n || x.to === n)) || (m.relay && !n.pill && (l.of ?? [l]).some((x) => x.item !== null && n.items.includes(x.item)));
      };

      function chainOf(links, ids) {
        const out = new Set();
        for (const [near, far] of [['from', 'to'], ['to', 'from']]) {
          const by = d3.group(links, (l) => String(l[near].id));
          const seen = new Set(ids);
          const queue = [...ids];
          while (queue.length) {
            for (const l of by.get(queue.pop()) ?? []) {
              out.add(l.lid);
              const next = String(l[far].id);
              if (seen.has(next)) continue;
              seen.add(next);
              queue.push(next);
            }
          }
        }
        return out;
      }

      const inChain = (m, l) => l.item === m.itemPick || Boolean(l.of?.some((x) => x.item === m.itemPick));
      const inLinkPick = (m, l) => m.linkPick.has(l.lid) || Boolean(l.of?.some((x) => m.linkPick.has(x.lid)));

      const FLOW_ALL = 40;
      const FLOW_CAPSULE = 6;
      const PAIR_DOTS = 6;
      const PAIR_SPOTS = 80;

      const flowLength = (segs) =>
        d3.sum(segs, ([a, b, c, e]) => (Math.hypot(e[0] - a[0], e[1] - a[1]) + Math.hypot(b[0] - a[0], b[1] - a[1]) + Math.hypot(c[0] - b[0], c[1] - b[1]) + Math.hypot(e[0] - c[0], e[1] - c[1])) / 2);

      function flowDot(one, l, path) {
        if (!l.flow) return;
        const len = Math.max(40, flowLength(path.segs));
        const on = Math.round((FLOW_CAPSULE * 1000) / len) / 10;
        const phase = ((l.flow.k + 1) * 0.6180339887) % 1;
        const dot = one.append('g').attr('class', 'v-sm-flow').attr('aria-hidden', 'true');
        dot.style('--len', String(r1(len))).style('--phase', phase.toFixed(3)).style('--on', String(on)).style('--off', String(r1(100 - on)));
        const count = l.pair ? Math.min(PAIR_DOTS, l.of.length) : 1;
        for (let j = 0; j < count; j++) {
          const one = dot.append('g');
          if (j) one.style('--phase', ((phase + j / count) % 1).toFixed(3));
          for (const part of ['halo', 'core']) one.append('path').attr('class', `v-sm-flow-${part}`).attr('d', l.d).attr('pathLength', 100);
        }
        l.flow.el = dot.node();
      }

      function flowSync(ctx, m) {
        if (!m.flow || m.links.length <= FLOW_ALL) return;
        const step = m.player ? (ctx.state.player?.i ?? -1) : -1;
        for (const l of m.links) {
          if (!l.flow?.el) continue;
          l.flow.el.classList.toggle('v-sm-flowon', touches(m, l, m.shown));
          l.flow.el.classList.toggle('v-sm-flowstep', step >= 0 && playsAt(l, step));
        }
      }

      function flowPause(ctx, drawn) {
        const box = actionsBox(ctx);
        let button = box?.querySelector('.sm-pause') ?? null;
        if (!drawn || !box) {
          button?.remove();
          ctx.root.classList.remove('sm-paused');
          return;
        }
        if (!button) {
          ui.pauseButton(ctx, box);
          button = box.querySelector('.sm-pause');
          if (!button) return;
          button.dataset.k = 'pause';
          button.addEventListener('click', () => {
            ctx.state.flowPaused = ctx.root.classList.contains('sm-paused');
          });
        }
        const paused = ctx.state.flowPaused === true;
        ctx.root.classList.toggle('sm-paused', paused);
        button.setAttribute('aria-pressed', String(paused));
        button.textContent = paused ? 'Play animation' : 'Pause animation';
      }

      const flowState = (ctx, m) => (m?.flow ? (ctx.root.classList.contains('sm-paused') ? 'paused' : 'running') : 'off');

      function drawLink(g, l, path) {
        const k = l.kind;
        const tone = linkTone(l);
        const looks = [tone && toneClass(tone), k.quiet && 'v-sm-quiet', k.strong && 'v-sm-strong'].filter(Boolean);
        const one = g.append('g').attr('class', looks.join(' ') || null).attr('data-part', 'link');
        l.parts = [one.node()];
        l.d = curve(path.segs);
        const group = l.bundle;
        if (group && !group.parts.length) {
          const trunkTone = k.colour_from === 'to' ? k.tone : tone;
          const trunkLooks = [trunkTone && toneClass(trunkTone), k.quiet && 'v-sm-quiet', k.strong && 'v-sm-strong'].filter(Boolean);
          const trunk = g.append('g').attr('class', ['v-sm-trunk', ...trunkLooks].join(' ')).attr('data-part', 'link');
          linePath(trunk, k, path.trunk);
          group.parts.push(trunk.node());
        }
        if (group) l.parts.push(group.parts[0]);
        if (group) linePath(one, k, path.branch);
        else linePath(one, k, path.segs, l.d);
        const end = path.segs[path.segs.length - 1][3];
        const angle = endAngle(path.segs);
        END_MARKS[k.end].draw?.(one, end, angle);
        flowDot(one, l, path);
      }

      function drawMark(g, l, path, m) {
        const [x, y] = path.mark;
        const group = l.bundle;
        if (group?.parts.length > 1) {
          l.parts.push(group.parts[1]);
          return;
        }
        const tone = group && l.kind.colour_from === 'to' ? l.kind.tone : linkTone(l);
        const one = g.append('g').attr('class', [tone && toneClass(tone), l.kind.quiet && 'v-sm-quiet'].filter(Boolean).join(' ') || null);
        l.parts.push(one.node());
        group?.parts.push(one.node());
        const drawBadge = () => {
          const { at: [bx, by], word, w, h } = path.badge;
          const badge = one.append('g').attr('class', `v-sm-badge${tone ? '' : ` ${toneClass('muted')}`}${l.pair ? ' v-sm-pairbadge' : ''}`).attr('data-part', 'badge');
          badge.append('rect').attr('class', 'sm-chip-bg').attr('x', r1(bx - w / 2)).attr('y', r1(by - h / 2)).attr('width', r1(w)).attr('height', h).attr('rx', rxOf(m, 'badge', h));
          badge.append('text').attr('class', 'sm-chip-txt').attr('x', r1(bx)).attr('y', r1(by + 3.7)).attr('text-anchor', 'middle').text(word);
          m.pickMarks.push({ ...pickTarget(l, group), badge: true, x: bx, y: by, w, h });
        };
        if (!l.label || l.offLine) {
          if (path.badge) drawBadge();
          else {
            const target = pickTarget(l, group);
            const bundle = isBundleKey(target.key);
            const [cx, cy] = path.dot ?? path.mark;
            if (bundle ? path.dot !== null : l.to.stage.i > l.from.stage.i) one.append('circle').attr('class', bundle ? 'v-sm-hand v-sm-bundledot' : 'v-sm-hand').attr('cx', r1(cx)).attr('cy', r1(cy)).attr('r', 2.6);
            if (bundle && path.dot !== null) m.pickMarks.push({ ...target, badge: true, x: cx, y: cy, w: 0, h: 0 });
          }
          return;
        }
        const { lines, w, h } = path;
        one
          .append('rect')
          .attr('class', 'v-sm-pill')
          .attr('x', r1(x - w / 2))
          .attr('y', r1(y - h / 2))
          .attr('width', r1(w))
          .attr('height', h)
          .attr('rx', rxOf(m, 'pill', h));
        const text = one.append('text').attr('class', 'v-sm-pilltxt').attr('text-anchor', 'middle');
        lines.forEach((line, k) => {
          text.append('tspan').attr('x', r1(x)).attr('y', r1(y - h / 2 + 12 * m.profile.zoomSmall + k * m.profile.pad.labelLine)).text(line);
        });
        m.pickMarks.push({ ...pickTarget(l, null), badge: false, x, y, w, h });
        if (l.pair && path.badge) drawBadge();
      }

      function pickTarget(l, trunk) {
        const members = trunk ? trunk.links.flatMap((k) => k.of ?? [k]) : (l.of ?? [l]);
        if (members.length > 1) {
          const key = bundleKey(trunk ? 'trunk' : l.pair ? 'pair' : 'fold', members.map((k) => k.lid));
          if (!trunk && l.pair) return { key, name: sayWord(l.kind.id ? 'pickPairKind' : 'pickPair', { n: members.length, from: l.from.label, to: l.to.label, kind: l.kind.label }) };
          return { key, name: sayWord('pickBundle', { n: members.length }) };
        }
        return { key: linkKey(members[0].lid), name: linkName(members[0]) };
      }

      const MARK_HIT = 24;
      function drawPickMarks(svg, m) {
        if (!m.pickMarks.length) return;
        const group = svg.append('g').attr('class', 'v-sm-linkpicks');
        for (const t of m.pickMarks) {
          const [w, h] = [Math.max(MARK_HIT, t.w), Math.max(MARK_HIT, t.h)];
          const one = group.append('g').attr('class', 'v-sm-linkpick').attr('role', 'button').attr('tabindex', t.badge ? 0 : -1).attr('aria-label', t.name).attr('aria-pressed', 'false').attr('data-mark', t.key);
          one.append('rect').attr('class', 'v-sm-hit').attr('x', r1(t.x - w / 2)).attr('y', r1(t.y - h / 2)).attr('width', r1(w)).attr('height', r1(h)).attr('rx', rxOf(m, t.badge ? 'badge' : 'pill', h));
        }
      }

      function zoneBoxes(z, nodes, F = null, P = PROFILE_DEFAULT) {
        const pad = F ? F.zonePad : (P.zone?.landPad ?? PROFILE_DEFAULT.zone.landPad);
        const members = nodes.filter((n) => n.zone === z);
        const box = (list) => ({
          x0: Math.min(...list.map((n) => n.x)) - pad.behind,
          x1: Math.max(...list.map((n) => n.x + n.w)) + pad.ahead,
          y0: Math.min(...list.map((n) => n.y)) - pad.prev,
          y1: Math.max(...list.map((n) => n.y + n.h)) + pad.next,
        });
        const covers = (b) =>
          nodes.some((n) => n.zone !== z && n.x < b.x1 && n.x + n.w > b.x0 && n.y < b.y1 && n.y + n.h > b.y0);
        const whole = box(members);
        if (!covers(whole)) return [whole];
        const runs = [];
        for (const [i, list] of d3.groups(members, (n) => n.lane.i).sort((a, b) => a[0] - b[0])) {
          const last = runs[runs.length - 1];
          if (last && last.lane === i - 1) Object.assign(last, { lane: i, list: [...last.list, ...list] });
          else runs.push({ lane: i, list });
        }
        return runs.flatMap((r) => {
          const b = box(r.list);
          if (!covers(b)) return [b];
          return d3.groups(r.list, (n) => n.lane.i).flatMap(([, list]) => {
            const lane = box(list);
            if (!covers(lane)) return [lane];
            const runs = [];
            for (const [, cell] of d3.groups(list, (n) => n.stage.i).sort((a, b) => a[0] - b[0])) {
              if (runs.length && !covers(box([...runs.at(-1), ...cell]))) runs.at(-1).push(...cell);
              else runs.push([...cell]);
            }
            return runs.map(box);
          });
        });
      }

      function relayZoneBoxes(z, m, P) {
        return m.stages.flatMap((s) => {
          const column = m.nodes.filter((n) => n.stage === s).sort((a, b) => a.y - b.y);
          const runs = [];
          column.forEach((n, k) => {
            if (n.zone !== z) return;
            if (k > 0 && column[k - 1].zone === z) runs.at(-1).push(n);
            else runs.push([n]);
          });
          return runs.map((run) => zoneBoxes(z, run, null, P)[0]);
        });
      }

      function zoneLabelLines(z, F, P = PROFILE_DEFAULT, maxLines = 3) {
        const zp = P.zone ?? PROFILE_DEFAULT.zone;
        const room = F ? F.zonePad.prev - (zp.nameInset ?? 14) : (zp.portraitFallbackRoom ?? 58);
        return fit(z.label, Math.max(4, Math.floor(room / P.letters.flatZone)), maxLines);
      }

      function zoneLabelLayout(z, b, F = null, P = PROFILE_DEFAULT, screen = false) {
        const zp = P.zone ?? PROFILE_DEFAULT.zone;
        if (F?.orientation === 'portrait') {
          const pitch = zp.line ?? 12;
          const zoneH = screen ? b.y1 - b.y0 : b.x1 - b.x0;
          const maxLines = Math.max(1, Math.floor((zoneH - (zp.portraitY ?? 15) - (zp.portraitBoxBottom ?? 6)) / pitch) + 1);
          const lines = zoneLabelLines(z, F, P, maxLines);
          const maxW = Math.max(0, ...lines.map((s) => s.length)) * P.letters.flatZone + (zp.portraitBoxPad ?? 2);
          return {
            portrait: true,
            lines,
            x: b.x0 + (zp.portraitX ?? 6),
            y: b.y0 + (zp.portraitY ?? 15),
            pitch,
            box: [
              b.x0 + (zp.portraitBoxX0 ?? 3),
              b.y0 + (zp.portraitBoxY0 ?? 5),
              b.x0 + (zp.portraitBoxRight ?? 5) + lines.length * pitch,
              b.y0 + (zp.portraitBoxBottom ?? 6) + maxW,
            ],
          };
        }
        const lines = fit(z.label, Math.floor((b.x1 - b.x0 - (zp.landRoom ?? 16)) / P.letters.flatZone), zp.lines ?? 1);
        return {
          portrait: false,
          lines,
          x: b.x0 + (zp.landX ?? 10),
          y: b.y0 + (zp.landY ?? 14),
          pitch: zp.line ?? 12,
          box: [
            b.x0 + (zp.landBoxX0 ?? 9),
            b.y0 + (zp.landBoxY0 ?? 2),
            b.x0 + (zp.landBoxRight ?? 11) + Math.max(...lines.map(cellsOf)) * P.letters.flatZone,
            b.y0 + (zp.landBoxBottom ?? 18),
          ],
        };
      }

      function drawZone(parent, z, boxes, m, P = profileOf(m), F = null, each = false) {
        const g = parent.append('g').attr('class', z.tone ? `v-sm-toned ${toneClass(z.tone)}` : null);
        boxes.forEach((b, k) => {
          g.append('rect').attr('class', 'v-sm-zone').attr('x', b.x0).attr('y', b.y0).attr('width', b.x1 - b.x0).attr('height', b.y1 - b.y0).attr('rx', rxOf(m, 'zone'));
          if (k === 0 || each) {
            const spec = zoneLabelLayout(z, b, F, P, true);
            const t = g.append('text').attr('class', 'v-sm-zonelabel');
            if (spec.portrait || spec.lines.length > 1) {
              spec.lines.forEach((line, j) => {
                t.append('tspan').attr('x', spec.x).attr('y', spec.y + j * spec.pitch).text(line);
              });
            } else {
              t.attr('x', spec.x).attr('y', spec.y).text(spec.lines[0]);
            }
          }
        });
      }

      function orient(m, grid, paths, zones, F) {
        const portrait = F?.orientation === 'portrait';
        const swap = ([x, y]) => [y, x];
        const segs = (list) => list?.map((seg) => seg.map(swap));
        if (portrait) {
          for (const n of m.nodes) [n.x, n.y, n.w, n.h] = [n.y, n.x, n.h, n.w];
        }
        const W = portrait ? grid.H : grid.W;
        const H = portrait ? grid.W : grid.H;
        const leadX = portrait ? grid.leadAcross : grid.leadAlong;
        const leadY = portrait ? grid.leadAlong : grid.leadAcross;
        const lanes = m.lanes.map((lane) =>
          portrait
            ? {
                lane,
                bandA: { x: lane.y, y: 0, w: lane.h, h: leadY + 12 },
                bandB: { x: lane.y, y: leadY - 12, w: lane.h, h: H - leadY + 12 },
                rxSpan: lane.h,
                textX: lane.y + 10,
                textY: 22,
                textRoom: lane.h - 18 - FOLD_ROOM,
                maxLines: m.headProfile?.names ?? 1,
                fold: [lane.y + lane.h - 16, 17],
              }
            : {
                lane,
                bandA: { x: 0, y: lane.y, w: W, h: lane.h },
                bandB: { x: leadX - 12, y: lane.y, w: W, h: lane.h },
                rxSpan: lane.h,
                textX: 10,
                textY: lane.y + 22,
                textRoom: leadX - 18 - FOLD_ROOM,
                maxLines: lane.folded === true ? 1 : Math.max(3, Math.min(NAME_LINES + 1, Math.floor((lane.h - 14) / 15))),
                fold: [leadX - 16, lane.y + 17],
              },
        );
        const stages = m.stages.map((s) =>
          portrait
            ? {
                stage: s,
                chosen: { x: leadX - 4, y: s.x, w: W - leadX - 2, h: s.w },
                div: { x1: 6, x2: W - 6, y1: s.x, y2: s.x },
                bg: { x: 4, y: s.x + 4, w: leadX - 16, h: s.w - 8 },
                fold: [17, s.x + s.w / 2],
              }
            : {
                stage: s,
                chosen: { x: s.x, y: leadY - 4, w: s.w, h: H - leadY - 2 },
                div: { x1: s.x, x2: s.x, y1: leadY - 6, y2: H - 6 },
                bg: { x: s.x + 8, y: 4, w: s.w - 16, h: 24 + subRoom(m, m.profile) + (headLines(m, m.profile) - 1) * m.profile.rows.sub },
                fold: [s.x + 20, 16],
              },
        );
        return {
          grid: {
            W,
            H,
            labelW: leadX,
            head: leadY,
            portrait,
            namesView: portrait ? `0 0 ${W} ${leadY}` : `0 0 ${leadX} ${H}`,
            namesW: portrait ? W : leadX,
            namesH: portrait ? leadY : null,
            picView: portrait ? `0 ${leadY} ${W} ${H - leadY}` : `${leadX} 0 ${W - leadX} ${H}`,
            picW: portrait ? W : W - leadX,
            picH: portrait ? H - leadY : null,
            headBar: portrait
              ? { bg: { x: 0, y: leadY, w: leadX - 8, h: H - leadY }, line: { x1: leadX - 8.5, x2: leadX - 8.5, y1: leadY, y2: H } }
              : { bg: { x: leadX, y: 0, w: W - leadX, h: leadY }, line: { x1: leadX, x2: W, y1: leadY - 0.5, y2: leadY - 0.5 } },
            lanes,
            stages,
          },
          paths: portrait
            ? paths.map((p) => ({
                ...p,
                segs: segs(p.segs),
                trunk: segs(p.trunk),
                branch: segs(p.branch),
                mark: swap(p.mark),
                badge: p.badge ? { ...p.badge, at: swap(p.badge.at) } : undefined,
                dot: p.dot && swap(p.dot),
                spots: p.spots.map(swap),
                poly: p.poly?.map(swap),
              }))
            : paths,
          zones: portrait ? zones.map(([z, boxes]) => [z, boxes.map((b) => ({ x0: b.y0, x1: b.y1, y0: b.x0, y1: b.x1 }))]) : zones,
        };
      }

      function drawGrid(ctx, m, width, P = profileOf(m)) {
        if (!m.nodes.length) {
          m.gridH = P.sizes.head + 48;
          const svg = d3.create('svg').attr('role', 'group').attr('aria-label', name(m));
          svg.append('text').attr('class', 'v-sm-who').attr('x', 12).attr('y', 28).text(m.variant ? 'No cards in this variant' : 'No cards');
          svg.attr('viewBox', `0 0 ${width} 48`).attr('width', width).style('width', `${width}px`);
          return { names: d3.create('svg').attr('aria-hidden', 'true').attr('width', 0), svg, cards: d3.selectAll([]), heads: d3.selectAll([]) };
        }
        const F = frameOf(m, P, width);
        const { grid, paths, zoneList: routedZones, labeled, room } = routeGrid(m, width, P, F);
        if (F.bounded === 'along') m.gridRoom = { room, cols: grid.cols, P, orientation: F.orientation };
        const zoneList = routedZones ?? m.zones.filter((k) => m.nodes.some((n) => n.zone === k)).map((z) => [z, zoneBoxes(z, m.nodes, F, P)]);
        if (!labeled) placeLabels(m, paths, F, zoneList, P);
        const screen = orient(m, grid, paths, zoneList, F);
        const G = screen.grid;
        m.gridH = G.H;
        const names = d3.create('svg');
        const svg = d3.create('svg').attr('role', 'group').attr('aria-label', name(m));
        const back = svg.append('g').attr('aria-hidden', 'true');
        for (const item of G.lanes) {
          const { lane, bandA, bandB, rxSpan, textX, textY, textRoom, maxLines, fold } = item;
          for (const [s, b] of [
            [names, bandA],
            [back, bandB],
          ])
            s.append('rect').attr('class', 'v-sm-band').attr('aria-hidden', 'true').attr('x', b.x).attr('y', b.y).attr('width', b.w).attr('height', b.h).attr('rx', rxOf(m, 'band', rxSpan));
          const one = names.append('g');
          const label = one.append('text').attr('class', 'v-sm-lane').attr('aria-hidden', 'true');
          const { lines, cut } = nameLines(m, lane.label, textRoom, LANE_LETTER * P.zoomSmall, maxLines, 'v-sm-lane');
          lines.forEach((line, k) => {
            label.append('tspan').attr('x', textX).attr('y', textY + k * 15 * P.zoomSmall).text(line);
          });
          if (cut) label.append('title').text(lane.label);
          drawFoldButton(ctx, one, 'lane', lane, fold[0], fold[1], m);
          lane.nameH = 22 + (lines.length - 1) * 15 + 8;
          lane.nameEl = one.node();
        }
        for (const { stage: s, chosen, div } of G.stages) {
          if (s.shade) back.append('rect').attr('class', 'v-sm-shade').attr('x', chosen.x).attr('y', chosen.y).attr('width', chosen.w).attr('height', chosen.h);
          if (m.panel)
            back.append('rect').attr('class', 'v-sm-chosen').attr('data-col', s.id).attr('x', chosen.x).attr('y', chosen.y).attr('width', chosen.w).attr('height', chosen.h);
          if (s.i > 0)
            if (lookOf(m).frame !== 'open') back.append('line').attr('class', 'v-sm-divider').attr('x1', div.x1).attr('x2', div.x2).attr('y1', div.y1).attr('y2', div.y2);
        }
        const zones = svg.append('g').attr('aria-hidden', 'true');
        for (const [z, boxes] of screen.zones) drawZone(zones, z, boxes, m, P, F, true);
        const links = svg.append('g').attr('aria-hidden', 'true');
        for (const [i, l] of m.links.entries()) drawLink(links, l, screen.paths[i]);
        const cards = drawCards(svg, m, false, P);
        const marks = svg.append('g').attr('aria-hidden', 'true');
        m.pickMarks = [];
        for (const [i, l] of m.links.entries()) drawMark(marks, l, screen.paths[i], m);
        svg.append('g').attr('class', 'v-sm-dots').attr('aria-hidden', 'true');
        drawPickMarks(svg, m);
        const heads = drawHeads(ctx, m, svg, G.labelW, G.W, true, P, G);
        names.attr('viewBox', G.namesView).attr('width', G.namesW).style('width', `${G.namesW}px`);
        if (G.namesH !== null) names.attr('height', G.namesH);
        svg.attr('viewBox', G.picView).attr('width', G.picW).style('width', `${G.picW}px`);
        if (G.picH !== null) svg.attr('height', G.picH);
        return { names, svg, cards: cards.sort((a, b) => a.stage.i - b.stage.i || a.lane.i - b.lane.i || a.row - b.row || a.col - b.col), heads };
      }

      function drawHeads(ctx, m, svg, labelW, W, folding = true, P = profileOf(m), screenGrid = null) {
        const portrait = screenGrid?.portrait ?? false;
        const bar = screenGrid?.headBar ?? { bg: { x: labelW, y: 0, w: W - labelW, h: P.sizes.head }, line: { x1: labelW, x2: W, y1: P.sizes.head - 0.5, y2: P.sizes.head - 0.5 } };
        const sub = subRoom(m, P);
        const stageItems = screenGrid?.stages ?? m.stages.map((s) => ({ stage: s, bg: { x: s.x + 8, y: 4, w: s.w - 16, h: 24 + sub + (headLines(m, P) - 1) * P.rows.sub }, fold: [s.x + 20, 16] }));
        const byStage = new Map(stageItems.map((it) => [it.stage, it]));
        const headRow = svg.append('g').attr('class', 'v-sm-headrow');
        headRow
          .append('rect')
          .attr('class', 'v-sm-headbg')
          .attr('x', bar.bg.x)
          .attr('y', bar.bg.y)
          .attr('width', bar.bg.w)
          .attr('height', bar.bg.h)
          .attr('aria-hidden', 'true');
        headRow
          .append('line')
          .attr('class', 'v-sm-headline')
          .attr('x1', bar.line.x1)
          .attr('x2', bar.line.x2)
          .attr('y1', bar.line.y1)
          .attr('y2', bar.line.y2)
          .attr('aria-hidden', 'true');
        const heads = headRow
          .selectAll('g')
          .data(m.stages)
          .join('g')
          .attr('class', m.panel ? 'v-sm-head v-sm-stagebtn' : 'v-sm-head')
          .attr('data-stage', (s) => s.id)
          .attr('data-part', 'stage-header');
        heads
          .append('rect')
          .attr('class', 'v-sm-stagebg')
          .attr('x', (s) => byStage.get(s).bg.x)
          .attr('y', (s) => byStage.get(s).bg.y)
          .attr('width', (s) => byStage.get(s).bg.w)
          .attr('height', (s) => byStage.get(s).bg.h)
          .attr('rx', rxOf(m, 'stageBg'));
        const flagged = (s) => {
          const bg = byStage.get(s).bg;
          return flagFit(s, portrait ? bg.w - 24 : bg.w / 2, P);
        };
        if (portrait) {
          heads.each(function (s) {
            const g = d3.select(this);
            const bg = byStage.get(s).bg;
            const mid = bg.y + bg.h / 2;
            const flag = flagged(s);
            const pitch = 14 * P.zoomSmall;
            const flagH = flag.word ? 21 : 0;
            const subH = subLines(s, bg.w - 34, P) * P.rows.sub;
            const stacks = flagH + subH > 0;
            const most = stacks ? Math.floor((bg.h - flagH - subH - 2) / pitch) : Math.floor(bg.h / pitch) - 2;
            const { lines, cut } = nameLines(m, s.label, bg.w - 26, STAGE_LETTER * P.zoomSmall, Math.max(1, Math.min(4, most)), 'v-sm-stage');
            const t = g.append('text').attr('class', 'v-sm-stage');
            const under = mid - (lines.length * pitch + flagH + subH) / 2 + lines.length * pitch;
            const first = stacks ? under - lines.length * pitch + 11 * P.zoomSmall : mid - 3 - Math.max(0, lines.length - 2) * (pitch / 2);
            if (lines.length === 1) t.attr('x', 30).attr('y', stacks ? first : mid + 4).text(lines[0]);
            else for (const [k, line] of lines.entries()) t.append('tspan').attr('x', 30).attr('y', first + k * pitch).text(line);
            if (cut) t.append('title').text(s.label);
            drawFlag(g, s, flag, 30 + flag.w, under + 2, m);
            subtitle(g, s, 30, under + flagH + 11 * P.zoomSmall, bg.w - 34, 'start', P);
          });
        } else {
          const reserved = headLines(m, P);
          const left = lookOf(m).head === 'left';
          const wordX = (s) => {
            if (!left) return s.x + (s.w - flagged(s).w + FOLD_ROOM) / 2;
            return folding ? s.x + 12 + FOLD_ROOM : (s.headX ?? s.x + P.pad.left);
          };
          heads
            .append('text')
            .attr('class', left ? 'v-sm-stage v-sm-stageleft' : 'v-sm-stage')
            .each(function (s) {
              const { lines, cut } = left
                ? { lines: headWords(m, s.label, headRoom(s.x + s.w - wordX(s), flagged(s).w), P) }
                : nameLines(m, s.label, s.w - 20 - FOLD_ROOM - flagged(s).w, STAGE_LETTER * P.zoomSmall, reserved, 'v-sm-stage');
              const words = lined(d3.select(this), lines, wordX(s), P.sizes.head - sub - 14 * P.zoomSmall - (reserved - 1) * P.rows.sub, P.rows.sub);
              words.attr('text-anchor', left ? 'start' : 'middle');
              if (cut) words.append('title').text(s.label);
            });
          heads.each(function (s) {
            drawFlag(d3.select(this), s, flagged(s), s.x + s.w - 12, 7.5, m);
            subtitle(d3.select(this), s, left ? wordX(s) : s.x + s.w / 2, P.sizes.head - sub, left ? s.x + s.w - wordX(s) - 4 : s.w - 8, left ? 'start' : 'middle', P);
          });
        }
        if (m.panel)
          heads
            .attr('role', 'button')
            .attr('tabindex', 0)
            .attr('aria-pressed', 'false')
            .attr('aria-label', (s) => headName(m, s));
        if (folding) for (const it of stageItems) drawFoldButton(ctx, headRow, 'stage', it.stage, it.fold[0], it.fold[1], m);
        return heads;
      }

      function subtitle(g, s, x, y, room, anchor, P) {
        if (!text(s.subtitle)) return;
        const words = g.append('text').attr('class', 'v-sm-stagesub').attr('text-anchor', anchor);
        whole(s.subtitle, subRoomOf(s.subtitle, room, P)).forEach((line, k) => {
          words.append('tspan').attr('x', x).attr('y', y + k * P.rows.sub).text(line);
        });
      }

      const RELAY_PORT = 14;

      const ROW_GAP = 8;
      const ROW_EXTRA = 40;
      const ROW_INSET = 4;
      const listing = (m, n) => {
        if (!m.relay || n.pill || !n.rowItems.length) return null;
        if (n.item_rows === 'aligned') return 'aligned';
        return n.item_rows === true || (n.item_rows !== false && m.o.item_rows === true) ? 'list' : null;
      };
      const headH = (n, P) => (n.bare ? ROW_INSET : 0) || (n.listed ? (n.dy ?? 0) : 0) + n.lines.length * P.pad.line + ((n.over?.length ?? 0) + (n.toned?.length ?? 0)) * P.pad.nextLine + 12;
      const footH = (n, P) => (n.status || (n.subtitle && !n.over?.length) ? P.rows.foot + Math.max(0, (n.say?.length ?? 1) - 1) * P.rows.chip : 0);
      function rowText(m, n, id, P) {
        const aligned = n.listed === 'aligned';
        const room = n.w - P.pad.left - 13 - P.pad.who - (aligned ? 2 * ROW_INSET : 0);
        const label = String(m.itemById.get(id).label);
        const { note, tone, status } = m.rowAt ? m.rowAt(String(n.id), id, -1) : { note: '', tone: null, status: null };
        const name = (s) => m.textWidth(s, 'v-sm-rowname');
        const words = (s) => m.textWidth(s, tone ? 'v-sm-rownote v-sm-toned' : 'v-sm-rownote');
        if (name(label) + (note ? ROW_GAP + words(note) : 0) <= room) return { names: [label], under: 0, room: note ? room - name(label) - ROW_GAP : room, h: P.rows.row };
        if (aligned && note && n.w < P.sizes.relayLabelCard) {
          const across = n.w - 2 * (6 + ROW_INSET);
          const under = status ? 1 : 0;
          return { names: [], under, room: across, alone: true, h: P.rows.row + (wrapTo(note, across, words).length - 1 + under) * P.rows.line };
        }
        const names = wrapTo(label, room, name);
        const lines = note ? wrapTo(note, room, words).length : 0;
        return { names, under: names.length, room, h: P.rows.row + (names.length + lines - 1) * P.rows.line };
      }
      function rowPlan(m, n, rowOf, P, wanted = null) {
        const mine = n.rowItems.filter((id) => rowOf.has(id)).sort((a, b) => rowOf.get(a) - rowOf.get(b));
        const max = given(m.o, 'item_rows_max') ? Number(m.o.item_rows_max) : Number.POSITIVE_INFINITY;
        const shown = mine.slice(0, max);
        const ys = new Map();
        const rows = new Map();
        let y = headH(n, P);
        for (const id of shown) {
          const row = rowText(m, n, id, P);
          const top = Math.max(y, wanted ? wanted(rowOf.get(id)) - P.rows.row / 2 : 0);
          rows.set(id, { ...row, top });
          ys.set(id, top + P.rows.row / 2);
          y = top + row.h;
        }
        const hidden = mine.length - shown.length;
        let more = null;
        if (hidden) {
          more = y + P.rows.row / 2;
          y += P.rows.row;
        }
        const free = y;
        y += n.loose * RELAY_PORT;
        return { ys, rows, more, free, hidden, count: mine.length, h: y + footH(n, P) + 4 };
      }

      const listsItems = (m) => m.o.item_rows === true || (m.real ?? m).nodes.some((n) => n.item_rows === true || n.item_rows === 'aligned');
      function relayRows(m) {
        const real = m.real ?? m;
        const lists = listsItems(m);
        const used = new Set([...real.links.map((l) => l.item), ...(lists ? real.nodes.flatMap((n) => n.rowItems) : [])].filter((x) => x !== null));
        const rows = m.items.filter((it) => used.has(it.id));
        if (m.o.item_bands !== true) return rows;
        const first = new Map();
        for (const it of rows) if (!first.has(text(it.group))) first.set(text(it.group), first.size);
        return rows
          .map((it, k) => [it, k])
          .sort((a, b) => first.get(text(a[0].group)) - first.get(text(b[0].group)) || a[1] - b[1])
          .map((p) => p[0]);
      }

      const relayOf = (P) => P.relay ?? PROFILE_DEFAULT.relay;
      const relayDensity = (m, P) => {
        const R = relayOf(P);
        const word = densityWord(m.o.density);
        return Object.hasOwn(R.densities, word) ? R.densities[word] : R.densities.auto;
      };

      function relayNeed(m, width = Number.POSITIVE_INFINITY, P = profileOf(m)) {
        const D = densityOf(m, P);
        const R = relayOf(P);
        const k = m.stages.length;
        const spans = Math.max(0, k - 1);
        const ends = 2 * R.pad;
        const forward = m.links.filter((l) => l.label && !relayBack(l));
        const labels = forward.length > 0;
        const pill = d3.max(forward, (l) => labelBox(l.label, { orientation: 'landscape' }, P).w) ?? 0;
        const gapLabels = Math.max(R.gap, Math.ceil(pill) + 24);
        const px = D.fit ? measureOf(m, P) : null;
        const padH = P.pad.left + P.pad.right;
        const pinned = m.stages.map((s) => sizeAsked(s, 'width', R.minStage));
        const want = m.stages.map((s, i) => {
          if (pinned[i]) return pinned[i];
          const rows = m.nodes.some((n) => n.stage === s && listing(m, n)) ? D.minCard + ROW_EXTRA : 0;
          if (!px) return Math.max(rows, D.minCard);
          const longest = d3.max(m.nodes.filter((n) => n.stage === s), (n) => px(n.label)) ?? 0;
          return Math.max(rows, Math.min(P.sizes.fitMax, Math.max(P.sizes.fitMin, longest + padH)));
        });
        const total = d3.sum(want);
        const gap0 = labels ? gapLabels : R.gap;
        const need = total + gap0 * spans + ends;
        const share = (room, least) => {
          const floor = want.map((w) => Math.min(w, least));
          const held = new Set();
          for (;;) {
            const free = want.map((w, i) => i).filter((i) => !held.has(i));
            const left = room - d3.sum([...held], (i) => floor[i]);
            const of = d3.sum(free, (i) => want[i]);
            const under = free.filter((i) => Math.floor((want[i] * left) / of) < floor[i]);
            if (!under.length || !free.length) {
              return want.map((w, i) => (held.has(i) ? floor[i] : Math.min(w, Math.floor((w * left) / of))));
            }
            for (const i of under) held.add(i);
          }
        };
        if (width >= need) {
          const loose = D.fit ? [] : want.map((w, i) => i).filter((i) => !pinned[i]);
          const spare = width - need;
          const each = loose.length ? Math.floor(spare / 2 / loose.length) : 0;
          const cardW = want.map((w, i) => w + (loose.includes(i) ? each : 0));
          const gap = spans ? Math.min(Math.max(gap0, R.gapMax), gap0 + Math.floor((spare - each * loose.length) / spans)) : gap0;
          return { gap, cardW, need, onLines: labels };
        }
        const listed = m.nodes.some((n) => listing(m, n)) ? ROW_EXTRA : 0;
        if (labels && (width - ends) / k >= gapLabels + P.sizes.relayLabelCard + listed)
          return { gap: gapLabels, cardW: share(width - ends - gapLabels * spans, P.sizes.relayLabelCard), need, onLines: true };
        if (width >= total + R.gap * spans + ends) return { gap: R.gap, cardW: want, need, onLines: false };
        const gap = Math.max(R.gapMin, Math.min(R.gap, Math.round((width / k) * 0.3)));
        return { gap, cardW: share(width - ends - gap * spans, P.sizes.relayMinCard), need, onLines: false };
      }

      const relayForward = (l) => l.to.stage.i > l.from.stage.i;
      const sameStage = (l, n) => l.from !== l.to && l.from.stage === l.to.stage && (l.from === n || l.to === n);
      const relayBack = (l) => l.to.stage.i < l.from.stage.i;
      const relayWordsFoot = (n, D, P) => D.name + (n.lines.length - 1) * P.pad.line + ((n.next?.length ?? 0) + (n.over?.length ?? 0) + (n.toned?.length ?? 0)) * P.pad.nextLine;
      function relayCardHeight(n, ports, D, Rd, R, P) {
        const words = relayWordsFoot(n, D, P) + (n.status ? (n.say?.length || 1) * P.pad.nextLine : 0) + D.name - 10 * P.zoom;
        const ends = n.rows.length > 1 || Rd.packSingle ? (ports - 1) * Rd.step + 2 * R.portPad : 0;
        const h = Math.ceil(Math.max(Rd.single, words, ends));
        n.dy = n.oneLine || h > Rd.single ? 0 : Math.max(0, Math.floor((h - words) / 2));
        return h;
      }

      function relayRowYs(m, rows, top, D, Rd, R, P, W = 0) {
        const rowY = [];
        const bands = [];
        let y = top;
        const banded = m.o.item_bands === true && rows.some((it) => text(it.group));
        const wide = (t) => (m.textWidth ? m.textWidth(t, 'v-sm-bandname') : cellsOf(t) * P.letters.flatSmall);
        const groupOfRow = rows.map((it) => (banded ? text(it.group) : ''));
        const stack = (list) => Math.max(0, ...d3.rollup(list, (l) => d3.sum(l, (n) => n.h + (n.listed ? R.listGap : R.cardGap)), (n) => n.stage).values());
        const nameRoom = Math.min(W - R.pad - 20, ...m.stages.map((s) => s.cardW - 14));
        const hang = (n) => (n.listed ? n.rows[0] : d3.mean(n.rows));
        const close = (b, r) => {
          const own = m.nodes.filter((n) => n.rows.length && n.rows.every((k) => k >= b.r0 && k < r));
          const held = [];
          for (const [stage, mine] of d3.group(own, (n) => n.stage)) {
            const [lo, hi] = d3.extent(mine, hang);
            held.push(...m.nodes.filter((n) => n.stage === stage && n.rows.length && hang(n) >= lo && hang(n) <= hi));
          }
          y = Math.max(y, b.y0 + b.head + stack(held));
          Object.assign(b, { y1: y, open: false });
        };
        rows.forEach((it, r) => {
          const group = groupOfRow[r];
          if (banded && group !== (bands.at(-1)?.open ? bands.at(-1).label : '')) {
            const last = bands.at(-1);
            if (last?.open) close(last, r);
            if (r > 0) y += R.bandGap;
            if (group) {
              const lines = wrapTo(group, Math.max(40, nameRoom), wide);
              const head = R.bandHead + (lines.length - 1) * P.pad.nextLine;
              bands.push({ label: group, lines, w: d3.max(lines, wide), y0: y, head, open: true, r0: r });
              y += head;
            }
          }
          const own = m.nodes.filter((n) => !n.listed && n.rows.length === 1 && n.rows[0] === r);
          const byStage = d3.group(own, (n) => n.stage);
          const slots = Math.max(1, ...[...byStage.values()].map((list) => list.length));
          const stacked = Math.max(0, ...[...byStage.values()].map((list) => d3.sum(list, (n) => n.h + R.cardGap)));
          const first = Math.max(Rd.pitch, ...own.map((n) => n.h + R.cardGap));
          const aligned = Math.max(0, ...m.nodes.filter((n) => n.listed === 'aligned').map((n) => (n.plan.rows.get(it.id)?.h ?? 0) + R.cardGap));
          rowY.push(y + Math.max(first, aligned) / 2);
          y += Math.max(Rd.pitch * slots, stacked, aligned, first);
        });
        if (bands.at(-1)?.open) close(bands.at(-1), rows.length);
        const holds = new Map();
        const bandOf = new Map(bands.map((b) => [b.label, b]));
        for (const n of m.nodes) {
          if (!n.rows.length || !n.rows.every((r) => groupOfRow[r])) continue;
          const groups = [...new Set(n.rows.map((r) => groupOfRow[r]))];
          if (groups.length !== 1) continue;
          const b = bandOf.get(groups[0]);
          holds.set(n, { min: b.y0 + b.head, max: b.y1 - n.h - R.cardGap });
        }
        const floor = bands[0]?.r0 === 0 ? bands[0].y0 + bands[0].head : null;
        return { rowY, bottom: y, bands, holds, floor };
      }

      function relayPlaceColumn(m, s, rowY, foot, rowOf, top, R, P, ranks) {
        const nodes = m.nodes.filter((n) => n.stage === s);
        const fixed = [];
        for (const n of nodes.filter((x) => x.listed === 'aligned').sort((a, b) => a.rows[0] - b.rows[0] || a.i - b.i)) {
          const prev = fixed.at(-1);
          const room = prev && n.zone && prev.zone !== n.zone ? P.gaps.zoneRoom + (prev.zone ? 6 : 0) : 0;
          n.y = Math.max(rowY[n.rows[0]] - headH(n, P) - P.rows.row / 2, prev ? prev.y + prev.h + R.listGap + room : Number.NEGATIVE_INFINITY);
          n.plan = rowPlan(m, n, rowOf, P, (r) => rowY[r] - n.y);
          n.h = n.plan.h;
          n.x = s.left;
          fixed.push(n);
        }
        const wants = (n) => {
          if (!n.rows.length) return null;
          if (n.listed) return Math.max(top, rowY[n.rows[0]] - headH(n, P) - P.rows.row / 2);
          return d3.mean(n.rows, (r) => rowY[r]) - n.h / 2;
        };
        const rest = nodes
          .filter((n) => n.listed !== 'aligned')
          .map((n) => ({ n, at: wants(n) }))
          .sort((a, b) => ranks.get(a.n) - ranks.get(b.n));
        let cursor = Number.NEGATIVE_INFINITY;
        let above = null;
        for (const { n, at } of rest) {
          const gap = n.listed || above?.listed ? R.listGap : R.cardGap;
          const starts = Boolean(n.zone) && above?.zone !== n.zone;
          const room = starts && above ? P.gaps.zoneRoom + (above.zone ? 6 : 0) : 0;
          let y = Math.max(top, at === null ? foot : at, cursor + gap + room);
          for (const a of fixed) if (y < a.y + a.h + gap && y + n.h + gap > a.y) y = a.y + a.h + gap + (n.zone && a.zone !== n.zone ? P.gaps.zoneRoom : 0);
          Object.assign(n, { x: s.left, y });
          cursor = y + n.h;
          above = n;
        }
      }

      const RELAY_PLACE = Object.freeze({ back: 0.5, centre: 0.25, compact: 0.05 });
      function relayPlace(m, top, R, P, holds = new Map(), floor = null) {
        const W = RELAY_PLACE;
        const gapOf = (a, b) => (b.listed || (a.listed && a.listed !== 'aligned') ? R.listGap : R.cardGap) + (b.zone && a.zone !== b.zone ? P.gaps.zoneRoom + (a.zone ? 6 : 0) : 0);
        const meet = (n, l) => {
          if (!n.plan) return n.h / 2;
          if (l.item !== null && n.plan.ys.has(l.item)) return n.plan.ys.get(l.item);
          if (l.item !== null && n.rowItems.includes(l.item) && n.plan.more !== null) return n.plan.more;
          return n.plan.free + RELAY_PORT / 2;
        };
        const items = [];
        const chains = [];
        const index = new Map();
        const first = new Set();
        for (const s of m.stages) {
          const col = m.nodes.filter((n) => n.stage === s).sort((a, b) => a.y - b.y);
          if (col.length) first.add(col[0]);
          chains.push(
            col.map((n, k) => {
              const fixed = n.listed === 'aligned';
              const h = fixed ? null : holds.get(n);
              index.set(n, items.length);
              items.push({
                size: n.h,
                at: n.y,
                fixed,
                key: n.id,
                gap: k ? Math.min(gapOf(col[k - 1], n), Math.max(0, n.y - col[k - 1].y - col[k - 1].h)) : 0,
                ...(h && h.max >= h.min ? { min: h.min, max: h.max } : {}),
              });
              return items.length - 1;
            }),
          );
        }
        const weight = (l) => Math.sqrt(l.of?.length ?? 1);
        const ties = [];
        for (const l of m.links) {
          if (l.from === l.to) continue;
          const a = index.get(l.from);
          const b = index.get(l.to);
          const level = { a, a_at: meet(l.from, l), b, b_at: meet(l.to, l), weight: weight(l) };
          if (relayForward(l)) ties.push(level);
          else if (relayBack(l)) {
            if (l.from.stage.i - l.to.stage.i === 1 && !first.has(l.to)) ties.push(level);
            else if (W.back > 0) {
              ties.push({ a, a_at: meet(l.from, l), b_at: top, weight: weight(l) * W.back });
              ties.push({ a: b, a_at: first.has(l.to) ? 0 : meet(l.to, l), b_at: top, weight: weight(l) * W.back });
            }
          } else ties.push(level);
        }
        if (W.centre > 0) {
          const axis = items.length;
          items.push({ size: 0, key: '' });
          for (const chain of chains) {
            if (!chain.length || chain.some((i) => items[i].fixed)) continue;
            const off = [0];
            for (let k = 1; k < chain.length; k++) off.push(off[k - 1] + items[chain[k - 1]].size + items[chain[k]].gap);
            const height = off.at(-1) + items[chain.at(-1)].size;
            ties.push({ a: chain[0], a_at: height / 2, b: axis, b_at: 0, weight: W.centre });
            ties.push({ a: chain.at(-1), a_at: height / 2 - off.at(-1), b: axis, b_at: 0, weight: W.centre });
          }
        }
        const foot = Math.max(top, ...m.nodes.map((n) => n.y + n.h), ...[...holds].filter(([n, h]) => n.listed !== 'aligned' && h.max >= h.min).map(([n, h]) => h.max + n.h));
        const spec = { items, chains, ties, start: floor ?? top, end: foot, compact: W.compact };
        let got = placeKit.stagemapPlace.place(spec);
        if (got.error && holds.size) got = placeKit.stagemapPlace.place({ ...spec, items: items.map((it) => (it.min === undefined ? it : { ...it, min: Math.min(it.min, it.at), max: Math.max(it.max, it.at) })) });
        if (got.error) got = placeKit.stagemapPlace.place({ ...spec, items: items.map(({ min, max, ...it }) => it) });
        if (got.error) return;
        for (const [n, i] of index) n.y = Math.round(got.at[i] * 64) / 64;
      }

      const placeKit = {};
      ((root) => {
        const TINY = 1e-9;
        const RANGE = 1e6;

        function graph() {
          const edges = [];
          let nodes = 1;
          return {
            node() {
              return nodes++;
            },
            edge(t, h, d, w = 0) {
              edges.push({ t, h, d, w });
            },
            get nodes() {
              return nodes;
            },
            edges,
          };
        }

        function heap() {
          const a = [];
          const less = (i, j) => a[i][0] < a[j][0] || (a[i][0] === a[j][0] && a[i][1] < a[j][1]);
          const swap = (i, j) => ([a[i], a[j]] = [a[j], a[i]]);
          return {
            push(k, v) {
              a.push([k, v]);
              for (let i = a.length - 1; i > 0; ) {
                const p = (i - 1) >> 1;
                if (!less(i, p)) break;
                swap(i, p);
                i = p;
              }
            },
            peek() {
              return a[0];
            },
            pop() {
              const top = a[0];
              const last = a.pop();
              if (a.length) {
                a[0] = last;
                for (let i = 0; ; ) {
                  const l = 2 * i + 1;
                  const r = l + 1;
                  let m = i;
                  if (l < a.length && less(l, m)) m = l;
                  if (r < a.length && less(r, m)) m = r;
                  if (m === i) break;
                  swap(i, m);
                  i = m;
                }
              }
              return top;
            },
            get size() {
              return a.length;
            },
          };
        }

        function feasible(n, edges, given) {
          const r = Float64Array.from(given);
          const out = Array.from({ length: n }, () => []);
          const fed = new Uint8Array(n);
          edges.forEach((e, k) => {
            out[e.t].push(k);
            fed[e.h] = 1;
          });
          const queued = new Uint8Array(n);
          const count = new Uint32Array(n);
          let queue = [];
          for (let v = 0; v < n; v++)
            if (fed[v] || v === 0) {
              queued[v] = 1;
              queue.push(v);
            }
          while (queue.length) {
            const next = [];
            for (const v of queue) {
              queued[v] = 0;
              for (const k of out[v]) {
                const e = edges[k];
                const want = r[v] + e.d;
                if (want > r[e.h] + 1e-12 * Math.max(1, Math.abs(want))) {
                  r[e.h] = want;
                  if (!queued[e.h]) {
                    if (++count[e.h] > n) return null;
                    queued[e.h] = 1;
                    next.push(e.h);
                  }
                }
              }
            }
            queue = next;
          }
          for (let v = 1; v < n; v++)
            if (!fed[v]) {
              let least = Number.POSITIVE_INFINITY;
              for (const k of out[v]) least = Math.min(least, r[edges[k].h] - edges[k].d);
              r[v] = least;
            }
          return r;
        }

        function simplex(n, edges, r, cap, tol) {
          const m = edges.length;
          const slack = (k) => r[edges[k].h] - r[edges[k].t] - edges[k].d;
          const touch = Array.from({ length: n }, () => []);
          edges.forEach((e, k) => {
            touch[e.t].push(k);
            touch[e.h].push(k);
          });
          const net = new Float64Array(n);
          for (const e of edges) {
            net[e.t] += e.w;
            net[e.h] -= e.w;
          }

          const inTree = new Uint8Array(n);
          const treeEdge = new Uint8Array(m);
          const base = new Float64Array(n);
          let shift = 0;
          let joined = 0;
          const at = (v) => (inTree[v] ? base[v] + shift : r[v]);
          const outward = heap();
          const inward = heap();
          const join = (v, via) => {
            const stack = [[v, via]];
            while (stack.length) {
              const [u, k] = stack.pop();
              if (inTree[u]) continue;
              base[u] = r[u] - shift;
              inTree[u] = 1;
              joined += 1;
              if (k >= 0) treeEdge[k] = 1;
              for (const j of touch[u]) {
                const e = edges[j];
                const other = e.t === u ? e.h : e.t;
                if (inTree[other]) continue;
                if (Math.abs(at(e.h) - at(e.t) - e.d) <= TINY) stack.push([other, j]);
                else if (e.t === u) outward.push(r[e.h] - base[u] - e.d, j);
                else inward.push(base[u] - r[e.t] - e.d, j);
              }
            }
          };
          join(0, -1);
          while (joined < n) {
            while (outward.size && inTree[edges[outward.peek()[1]].h]) outward.pop();
            while (inward.size && inTree[edges[inward.peek()[1]].t]) inward.pop();
            const o = outward.size ? outward.peek()[0] - shift : Number.POSITIVE_INFINITY;
            const i = inward.size ? inward.peek()[0] + shift : Number.POSITIVE_INFINITY;
            if (o === Number.POSITIVE_INFINITY && i === Number.POSITIVE_INFINITY)
              return { pivots: 0, optimal: false, apart: true };
            if (o <= i) {
              shift += o;
              const k = outward.pop()[1];
              join(edges[k].h, k);
            } else {
              shift -= i;
              const k = inward.pop()[1];
              join(edges[k].t, k);
            }
          }
          for (let v = 0; v < n; v++) r[v] = base[v] + shift;

          const parent = new Int32Array(n);
          const low = new Int32Array(n);
          const lim = new Int32Array(n);
          const sub = new Float64Array(n);
          const headA = new Int32Array(n);
          const nextA = new Int32Array(2 * n);
          const edgeA = new Int32Array(2 * n);
          const stackV = new Int32Array(n);
          const stackI = new Int32Array(n);
          const seen = new Uint8Array(n);
          const shape = () => {
            headA.fill(-1);
            let count = 0;
            for (let k = 0; k < m; k++)
              if (treeEdge[k]) {
                const e = edges[k];
                edgeA[count] = k;
                nextA[count] = headA[e.t];
                headA[e.t] = count++;
                edgeA[count] = k;
                nextA[count] = headA[e.h];
                headA[e.h] = count++;
              }
            parent.fill(-1);
            seen.fill(0);
            let next = 1;
            let sp = 1;
            stackV[0] = 0;
            stackI[0] = headA[0];
            seen[0] = 1;
            low[0] = next;
            while (sp) {
              const v = stackV[sp - 1];
              const j = stackI[sp - 1];
              if (j >= 0) {
                stackI[sp - 1] = nextA[j];
                const k = edgeA[j];
                const u = edges[k].t === v ? edges[k].h : edges[k].t;
                if (seen[u]) continue;
                seen[u] = 1;
                parent[u] = k;
                low[u] = next;
                stackV[sp] = u;
                stackI[sp] = headA[u];
                sp += 1;
              } else {
                sp -= 1;
                lim[v] = next++;
                let total = net[v];
                for (let jj = headA[v]; jj >= 0; jj = nextA[jj]) {
                  const k = edgeA[jj];
                  const u = edges[k].t === v ? edges[k].h : edges[k].t;
                  if (parent[u] === k) total += sub[u];
                }
                sub[v] = total;
              }
            }
          };
          const child = (k) => (parent[edges[k].t] === k ? edges[k].t : edges[k].h);
          const cut = (k) => (edges[k].t === child(k) ? sub[child(k)] : -sub[child(k)]);
          const under = (u, v) => low[v] <= lim[u] && lim[u] <= lim[v];

          shape();
          let pivots = 0;
          let from = 0;
          while (pivots < cap) {
            let leave = -1;
            for (let s = 0; s < m; s++) {
              const k = (from + s) % m;
              if (treeEdge[k] && cut(k) < -tol) {
                leave = k;
                break;
              }
            }
            if (leave < 0) return { pivots, optimal: true };
            from = (leave + 1) % m;
            const c = child(leave);
            const tailSide = edges[leave].t === c;
            let enter = -1;
            let least = Number.POSITIVE_INFINITY;
            for (let k = 0; k < m; k++) {
              if (treeEdge[k]) continue;
              const e = edges[k];
              const crosses = tailSide ? !under(e.t, c) && under(e.h, c) : under(e.t, c) && !under(e.h, c);
              if (!crosses) continue;
              const s = Math.max(0, slack(k));
              if (s < least) {
                least = s;
                enter = k;
              }
            }
            if (enter < 0) return { pivots, optimal: false, unbounded: true };
            const move = tailSide ? -least : least;
            if (move) for (let v = 0; v < n; v++) if (under(v, c)) r[v] += move;
            treeEdge[leave] = 0;
            treeEdge[enter] = 1;
            shape();
            pivots += 1;
          }
          return { pivots, optimal: false };
        }

        function place(input) {
          const spec = input && typeof input === 'object' ? input : {};
          const notes = [];
          const items = Array.isArray(spec.items) ? spec.items : [];
          const tiesIn = Array.isArray(spec.ties) ? spec.ties : [];
          const n = items.length;
          const num = (x, fallback) => (typeof x === 'number' && Number.isFinite(x) ? x : fallback);
          const gap = Math.max(0, num(spec.gap, 0));
          if (num(spec.gap, 0) < 0) notes.push('gap is below 0: taken as 0');
          const start = num(spec.start, Number.NEGATIVE_INFINITY);
          const end = num(spec.end, Number.POSITIVE_INFINITY);
          const compact = Math.max(0, num(spec.compact, 0));
          const nearest = spec.nearest === 'start' ? 'start' : 'at';
          const stay = Math.max(0, num(spec.stay, 0));
          const size = items.map((it, i) => {
            const s = num(it?.size, null);
            if (s === null || s < 0) notes.push(`items[${i}].size is not a size of 0 or more: taken as 0`);
            return Math.max(0, s ?? 0);
          });
          const ok = (i) => Number.isInteger(i) && i >= 0 && i < n;

          const fixedAt = items.map((it, i) => {
            if (!it?.fixed) return null;
            const at = num(it.at, null);
            if (at === null) notes.push(`items[${i}] is fixed but has no number at: left free`);
            return at;
          });
          const isFixed = (i) => fixedAt[i] !== null;

          const weightOf = (t) =>
            t?.weight === undefined || t?.weight === null
              ? 1
              : typeof t.weight === 'number' && Number.isFinite(t.weight) && t.weight > 0
                ? t.weight
                : null;
          const valid = tiesIn.map((t, k) => {
            const w = weightOf(t);
            const a = t?.a;
            const b = t?.b ?? null;
            const pa = num(t?.a_at, null);
            const pb = num(t?.b_at, null);
            if (!ok(a) || (b !== null && !ok(b)) || pa === null || pb === null || w === null || a === b) {
              notes.push(
                `ties[${k}] is skipped: it needs an item a, a number a_at, a number b_at, another item b or none, and a weight over 0`,
              );
              return null;
            }
            return { a, b, pa, pb, w };
          });

          let heaviest = Math.max(compact, stay);
          for (const t of valid) if (t) heaviest = Math.max(heaviest, t.w);
          const floorW = heaviest / RANGE;
          valid.forEach((t, k) => {
            if (t && t.w < floorW) {
              notes.push(`ties[${k}] weighs under a millionth of the heaviest term: skipped`);
              valid[k] = null;
            }
          });
          let least = Number.POSITIVE_INFINITY;
          for (const t of valid) if (t) least = Math.min(least, t.w);
          if (compact) least = Math.min(least, compact);
          if (stay) least = Math.min(least, stay);
          const scale = Number.isFinite(least) ? 1 / least : 1;

          const g = graph();
          const node = items.map(() => g.node());

          const chained = new Int32Array(n).fill(-1);
          const chainList = [];
          (Array.isArray(spec.chains) ? spec.chains : []).forEach((chain, c) => {
            const list = [];
            for (const i of Array.isArray(chain) ? chain : []) {
              if (!ok(i)) notes.push(`chains[${c}] names ${JSON.stringify(i)}, not an item: skipped`);
              else if (chained[i] >= 0 || list.includes(i))
                notes.push(`chains[${c}] names item ${i} again: only its first place counts`);
              else list.push(i);
            }
            for (const i of list) chained[i] = c;
            list.forEach((i, k) => {
              if (!k) return;
              if (num(items[i]?.gap, 0) < 0) notes.push(`items[${i}].gap is below 0: taken as 0`);
              g.edge(node[list[k - 1]], node[i], size[list[k - 1]] + Math.max(0, num(items[i]?.gap, gap)));
            });
            chainList.push(list);
          });

          let reach = 0;
          const seen = (x) => {
            if (typeof x === 'number' && Number.isFinite(x)) reach = Math.max(reach, Math.abs(x));
          };
          [spec.start, spec.end].forEach(seen);
          for (const it of items) [it?.at, it?.min, it?.max, it?.was, it?.size, it?.gap].forEach(seen);
          for (const t of tiesIn) [t?.a_at, t?.b_at].forEach(seen);
          let span = 0;
          for (let i = 0; i < n; i++) span += size[i] + gap;
          const FAR = 4 * (reach + span) + 1;

          const range = Math.max(1, Number.isFinite(end - start) ? end - start : 2 * (reach + span));
          const settle = 1 / (8 * (n + 1) * range);
          const rank = new Float64Array(n);
          {
            const keyed = items.map((it, i) => [it?.key === undefined || it?.key === null ? null : String(it.key), i]);
            keyed.sort((p, q) =>
              p[0] === q[0] ? p[1] - q[1] : p[0] === null ? 1 : q[0] === null ? -1 : p[0] < q[0] ? -1 : 1,
            );
            keyed.forEach(([, i], k) => {
              rank[i] = k;
            });
          }
          const settleOf = (i) => settle * (1 + rank[i] / (n + 1));
          if (n && settle < 1e-14)
            notes.push(
              'the frame is too long for the tie-break to be told from rounding: places of equal cost are not settled',
            );

          const lo = new Float64Array(n);
          const hi = new Float64Array(n);
          const homes = [];
          items.forEach((it, i) => {
            const v = node[i];
            if (isFixed(i)) {
              const at = fixedAt[i];
              if (at < start || at + size[i] > end) notes.push(`items[${i}] is fixed outside the frame: it stays there`);
              g.edge(0, v, at);
              g.edge(v, 0, -at);
              lo[i] = at;
              hi[i] = at;
              return;
            }
            let l = Math.max(start, num(it?.min, Number.NEGATIVE_INFINITY));
            let h = Math.min(end - size[i], num(it?.max, Number.POSITIVE_INFINITY));
            if (start > end - size[i]) notes.push(`items[${i}] is longer than the frame from start to end`);
            else if (
              l > h
            ) {
              notes.push(`items[${i}] has a floor over its ceiling: both are dropped`);
              l = start;
              h = end - size[i];
            }
            lo[i] = l;
            hi[i] = h;
            const home =
              nearest === 'at' ? num(it?.at, Number.isFinite(start) ? null : 0) : Number.isFinite(start) ? null : 0;
            g.edge(0, v, Number.isFinite(l) ? l : -FAR, home === null ? settleOf(i) : 0);
            if (home !== null) homes.push([i, home]);
            if (Number.isFinite(h)) g.edge(v, 0, -h);
          });

          const apart = (u, pu, v, pv, w) => {
            const z = g.node();
            g.edge(z, u, -pu, w);
            g.edge(z, v, -pv, w);
          };
          const merged = new Map();
          for (const t of valid) {
            if (!t) continue;
            let { a, b, pa, pb } = t;
            if (b !== null && isFixed(b)) {
              pb += fixedAt[b];
              b = null;
            }
            if (isFixed(a)) {
              if (b === null) continue;
              [a, pa, b, pb] = [b, pb, null, pa + fixedAt[a]];
            }
            if (b !== null && b < a) [a, pa, b, pb] = [b, pb, a, pa];
            const key = b === null ? `${a}|p|${pb - pa}` : `${a}|${b}|${pa - pb}`;
            const had = merged.get(key);
            if (had) had.w += t.w;
            else merged.set(key, { a, pa, b, pb, w: t.w });
          }
          for (const t of merged.values()) {
            if (t.b === null) apart(node[t.a], t.pa, 0, t.pb, t.w * scale);
            else apart(node[t.a], t.pa, node[t.b], t.pb, t.w * scale);
          }
          for (const [i, home] of homes) apart(node[i], 0, 0, home, settleOf(i));
          if (stay)
            items.forEach((it, i) => {
              const was = num(it?.was, null);
              if (was !== null && !isFixed(i)) apart(node[i], 0, 0, was, stay * scale);
            });

          const moving = [];
          const leading = [];
          for (const list of chainList) {
            const free = list.filter((i) => !isFixed(i));
            if (free.length) {
              moving.push(free.at(-1));
              leading.push(free[0]);
            }
          }
          for (let i = 0; i < n; i++)
            if (chained[i] < 0 && !isFixed(i)) {
              moving.push(i);
              leading.push(i);
            }
          if (compact && moving.length) {
            const H = g.node();
            for (const i of moving) g.edge(node[i], H, size[i]);
            if (Number.isFinite(start)) g.edge(0, H, -FAR, compact * scale);
            else {
              const L = g.node();
              for (const i of leading) g.edge(L, node[i], 0);
              g.edge(L, H, -FAR, compact * scale);
            }
          }

          const given = new Float64Array(g.nodes);
          items.forEach((it, i) => {
            given[node[i]] = num(it?.at, 0);
          });
          const r = feasible(g.nodes, g.edges, given);
          if (!r)
            return {
              at: items.map((it) => num(it?.at, 0)),
              error: 'no places keep every constraint: the floors, ceilings, fixed items and gaps contradict each other',
              notes,
            };
          const cap = Math.max(0, Math.floor(num(spec.pivots, 3 * g.nodes + 1000)));
          let tieBreak = Number.POSITIVE_INFINITY;
          for (let i = 0; i < n; i++) if (!isFixed(i)) tieBreak = Math.min(tieBreak, settleOf(i));
          const run = simplex(g.nodes, g.edges, r, cap, Math.min(TINY, tieBreak / 4));
          const at = node.map((v, i) => (isFixed(i) ? fixedAt[i] : Math.min(hi[i], Math.max(lo[i], r[v] - r[0]))));

          let cost = 0;
          const where = (i, p) => (i === null ? p : at[i] + p);
          tiesIn.forEach((t) => {
            const w = weightOf(t);
            if (
              ok(t?.a) &&
              (t.b == null || ok(t.b)) &&
              t.a !== t.b &&
              w !== null &&
              Number.isFinite(t.a_at) &&
              Number.isFinite(t.b_at)
            )
              cost += w * Math.abs(where(t.a, t.a_at) - where(t.b ?? null, t.b_at));
          });
          if (compact && moving.length) {
            let first = Number.POSITIVE_INFINITY;
            let last = Number.NEGATIVE_INFINITY;
            for (let i = 0; i < n; i++)
              if (!isFixed(i)) {
                first = Math.min(first, at[i]);
                last = Math.max(last, at[i] + size[i]);
              }
            cost += compact * (last - (Number.isFinite(start) ? start : first));
          }
          if (stay)
            items.forEach((it, i) => {
              if (Number.isFinite(it?.was) && !isFixed(i)) cost += stay * Math.abs(at[i] - it.was);
            });
          if (run.apart) notes.push('the constraint graph is not connected: places are left as found');
          return { at, cost, pivots: run.pivots, optimal: run.optimal, notes };
        }

        root.stagemapPlace = { place, version: '0.2.0' };
      })(placeKit);

      const orderKit = {};
      ((root) => {
        const SWEEPS = 24;
        const STALL = 6;
        const SWAP_PASSES = 64;

        const isObj = (x) => x !== null && typeof x === 'object' && !Array.isArray(x);
        const idOf = (x) => {
          if (typeof x === 'number' && Number.isFinite(x)) return String(x);
          if (typeof x === 'string' && x.trim() !== '') return x;
          return null;
        };
        const num = (x) => (typeof x === 'number' && Number.isFinite(x) ? x : null);
        const has = (o, k) => isObj(o) && Object.hasOwn(o, k);
        const blank = (x) => x === undefined || x === null || (typeof x === 'string' && x.trim() === '');

        function read(spec, notes) {
          if (!isObj(spec)) return { error: 'the spec is not an object' };
          if (!Array.isArray(spec.layers)) return { error: 'layers is not a list' };
          const items = isObj(spec.items) ? spec.items : {};
          if (spec.items !== undefined && spec.items !== null && !isObj(spec.items))
            notes.push('items is not an object: ignored');
          const seen = new Map();
          const layers = [];
          for (let li = 0; li < spec.layers.length; li++) {
            const list = spec.layers[li];
            const layer = [];
            if (!Array.isArray(list)) {
              if (list !== null && list !== undefined) notes.push(`layer ${li} is not a list: taken as empty`);
              layers.push(layer);
              continue;
            }
            for (const raw of list) {
              const id = idOf(raw);
              if (id === null) {
                notes.push(`layer ${li}: an item with no id (${JSON.stringify(raw) ?? String(raw)}) skipped`);
                continue;
              }
              if (seen.has(id)) {
                notes.push(`item ${id} is listed twice: the second (layer ${li}) skipped`);
                continue;
              }
              const it = has(items, id) ? items[id] : null;
              const band =
                it && it.band !== undefined && it.band !== null && String(it.band).trim() !== '' ? String(it.band) : '';
              const group = it && idOf(it.group) !== null ? idOf(it.group) : null;
              if (it && !blank(it.group) && group === null)
                notes.push(`item ${id}: group is not text or a number: taken as no group`);
              if (it && it.fixed !== undefined && it.fixed !== null && typeof it.fixed !== 'boolean')
                notes.push(`item ${id}: fixed is not true or false: taken as false`);
              const node = {
                id,
                real: true,
                layer: li,
                band,
                bandNo: 0,
                group,
                gkey: null,
                fixed: it?.fixed === true,
                frozen: false,
                pos: 0,
                start: 0,
                left: [],
                right: [],
              };
              seen.set(id, node);
              layer.push(node);
            }
            layers.push(layer);
          }
          for (const id of Object.keys(items))
            if (!seen.has(id)) notes.push(`items names ${id}, which is in no layer: ignored`);
          if (!seen.size) return { error: 'no layer holds an item' };

          const bandNo = new Map();
          if (Array.isArray(spec.bands)) {
            for (const b of spec.bands) {
              const key = b === undefined || b === null || String(b).trim() === '' ? null : String(b);
              if (key === null) notes.push('bands: a blank entry skipped');
              else if (bandNo.has(key)) notes.push(`bands: ${key} is listed twice`);
              else bandNo.set(key, bandNo.size + 1);
            }
            bandNo.set('', 0);
          } else if (spec.bands !== undefined && spec.bands !== null)
            notes.push('bands is not a list: bands in the order they first appear');
          const listed = bandNo.size;
          for (const layer of layers) for (const n of layer) if (!bandNo.has(n.band)) bandNo.set(n.band, bandNo.size);
          if (listed && bandNo.size > listed)
            notes.push(`${bandNo.size - listed} band(s) not in bands: put after those listed`);
          let gathered = 0;
          layers.forEach((layer, li) => {
            for (const n of layer) n.bandNo = bandNo.get(n.band);
            const byBand = [...layer].sort((a, b) => a.bandNo - b.bandNo);
            const out = [];
            let k = 0;
            while (k < byBand.length) {
              const band = byBand[k].bandNo;
              const run = [];
              while (k < byBand.length && byBand[k].bandNo === band) run.push(byBand[k++]);
              const members = new Map();
              for (const n of run) {
                if (n.group === null) continue;
                if (!members.has(n.group)) members.set(n.group, []);
                members.get(n.group).push(n);
              }
              for (const n of run)
                n.gkey = n.group !== null && members.get(n.group).length > 1 ? `${band}\u0000${n.group}` : null;
              const held = new Set(run.filter((n) => n.fixed && n.gkey !== null).map((n) => n.gkey));
              for (const n of run) n.frozen = n.fixed || (n.gkey !== null && held.has(n.gkey));
              const done = new Set();
              for (const n of run) {
                if (n.gkey === null) out.push(n);
                else if (!done.has(n.gkey)) {
                  done.add(n.gkey);
                  for (const o of members.get(n.group)) out.push(o);
                }
              }
            }
            if (out.some((n, i) => n !== layer[i])) gathered++;
            layers[li] = out;
          });
          if (gathered) notes.push(`${gathered} layer(s) had a band or a group apart: gathered at its first item`);
          for (const layer of layers)
            layer.forEach((n, i) => {
              n.pos = i;
              n.start = i;
            });

          const links = [];
          const skipped = { unknown: 0, back: 0, same: 0, loop: 0, weight: 0, bad: 0 };
          const badAt = { from_at: 0, to_at: 0 };
          const merged = new Map();
          for (const l of Array.isArray(spec.links) ? spec.links : []) {
            const a = isObj(l) ? seen.get(idOf(l.from)) : null;
            const b = isObj(l) ? seen.get(idOf(l.to)) : null;
            let w = isObj(l) && l.weight !== undefined && l.weight !== null ? num(l.weight) : 1;
            if (w !== null && w <= 0) w = null;
            const why = !isObj(l)
              ? 'bad'
              : !a || !b
                ? 'unknown'
                : a === b
                  ? 'loop'
                  : a.layer === b.layer
                    ? 'same'
                    : b.layer < a.layer
                      ? 'back'
                      : w === null
                        ? 'weight'
                        : null;
            if (why) {
              skipped[why]++;
              continue;
            }
            for (const name of ['from_at', 'to_at']) if (!blank(l[name]) && num(l[name]) === null) badAt[name]++;
            const fa = num(l.from_at) ?? 0;
            const ta = num(l.to_at) ?? 0;
            const key = `${a.id}\u0000${b.id}\u0000${fa}\u0000${ta}`;
            if (merged.has(key)) merged.get(key).w += w;
            else {
              const link = { a, b, fa, ta, w };
              merged.set(key, link);
              links.push(link);
            }
          }
          if (spec.links !== undefined && spec.links !== null && !Array.isArray(spec.links))
            notes.push('links is not a list: no links');
          if (skipped.bad) notes.push(`${skipped.bad} link(s) not an object: skipped`);
          if (skipped.unknown) notes.push(`${skipped.unknown} link(s) to an id in no layer: skipped`);
          if (skipped.loop) notes.push(`${skipped.loop} link(s) from an item to itself: skipped`);
          if (skipped.same) notes.push(`${skipped.same} link(s) within one layer: not counted`);
          if (skipped.back) notes.push(`${skipped.back} link(s) back to an earlier layer: not counted`);
          for (const name of ['from_at', 'to_at'])
            if (badAt[name]) notes.push(`${badAt[name]} link(s) with a ${name} that is not a number: 0 used`);
          if (skipped.weight) notes.push(`${skipped.weight} link(s) with a weight that is not a positive number: skipped`);
          return { layers, links };
        }

        function build(g) {
          const stand = g.layers.map(() => []);
          const real = g.layers.flat();
          for (const n of real) {
            n.left = [];
            n.right = [];
          }
          for (const l of g.links) {
            let prev = l.a;
            let prevAt = l.fa;
            for (let li = l.a.layer + 1; li <= l.b.layer; li++) {
              const last = li === l.b.layer;
              const n = last
                ? l.b
                : {
                    id: null,
                    real: false,
                    layer: li,
                    band: null,
                    bandNo: -1,
                    group: null,
                    gkey: null,
                    fixed: false,
                    frozen: false,
                    pos: 0,
                    start: -1,
                    left: [],
                    right: [],
                  };
              const at = last ? l.ta : 0;
              const seg = { u: prev, ua: prevAt, v: n, va: at, w: l.w, uf: 0, vf: 0 };
              prev.right.push(seg);
              n.left.push(seg);
              if (!last) stand[li].push(n);
              prev = n;
              prevAt = 0;
            }
          }
          const fractions = (n, side, end, at) => {
            const segs = n[side];
            const values = [...new Set(segs.map((s) => s[at]))].sort((x, y) => x - y);
            const rank = new Map(values.map((v, i) => [v, i / values.length]));
            for (const s of segs) s[end] = rank.get(s[at]);
          };
          for (const n of [...real, ...stand.flat()]) {
            fractions(n, 'right', 'uf', 'ua');
            fractions(n, 'left', 'vf', 'va');
          }
          return stand;
        }

        function crossBetween(leftLayer) {
          const segs = [];
          for (const n of leftLayer) for (const s of n.right) segs.push(s);
          if (segs.length < 2) return 0;
          const lk = (s) => s.u.pos + s.uf;
          const rk = (s) => s.v.pos + s.vf;
          const rights = [...new Set(segs.map(rk))].sort((x, y) => y - x);
          const at = new Map(rights.map((v, i) => [v, i + 1]));
          segs.sort((x, y) => lk(x) - lk(y) || rk(x) - rk(y));
          const tree = new Float64Array(rights.length + 1);
          let total = 0;
          for (const s of segs) {
            const r = at.get(rk(s));
            let above = 0;
            for (let i = r - 1; i > 0; i -= i & -i) above += tree[i];
            total += s.w * above;
            for (let i = r; i <= rights.length; i += i & -i) tree[i] += s.w;
          }
          return Number.isFinite(total) ? total : Number.NaN;
        }
        const crossAll = (L) => {
          let c = 0;
          for (let i = 0; i + 1 < L.length; i++) c += crossBetween(L[i]);
          return c;
        };

        function pairCross(u, v) {
          let c = 0;
          for (const a of u.left) for (const b of v.left) if (a.u.pos + a.uf > b.u.pos + b.uf) c += a.w * b.w;
          for (const a of u.right) for (const b of v.right) if (a.v.pos + a.vf > b.v.pos + b.vf) c += a.w * b.w;
          return c;
        }

        function canSwap(L, k) {
          const u = L[k];
          const v = L[k + 1];
          if (u.real && v.real) {
            if (u.bandNo !== v.bandNo) return false;
            if (u.frozen || v.frozen) return false;
          }
          if (u.gkey !== v.gkey) {
            if (u.gkey !== null && k > 0 && L[k - 1].gkey === u.gkey) return false;
            if (v.gkey !== null && k + 2 < L.length && L[k + 2].gkey === v.gkey) return false;
          }
          return true;
        }
        const swap = (L, k) => {
          const u = L[k];
          L[k] = L[k + 1];
          L[k + 1] = u;
          L[k].pos = k;
          L[k + 1].pos = k + 1;
        };

        function transpose(layers, only) {
          let made = 0;
          for (let pass = 0; pass < SWAP_PASSES; pass++) {
            let better = false;
            for (const L of layers) {
              for (let k = 0; k + 1 < L.length; k++) {
                if (only === 'stand' && L[k].real && L[k + 1].real) continue;
                if (!canSwap(L, k)) continue;
                if (pairCross(L[k + 1], L[k]) < pairCross(L[k], L[k + 1])) {
                  swap(L, k);
                  better = true;
                  made++;
                }
              }
            }
            if (!better) break;
          }
          return made;
        }

        function median(n, side, size) {
          const segs = n[side];
          if (!segs.length) return null;
          const pts = segs.map((s) => {
            const o = side === 'left' ? s.u : s.v;
            return [(o.pos + 0.5) / size, s.w];
          });
          pts.sort((a, b) => a[0] - b[0]);
          let total = pts.reduce((t, p) => t + p[1], 0);
          if (!Number.isFinite(total * 2)) {
            for (const p of pts) p[1] = Math.min(p[1], Number.MAX_VALUE);
            while (!Number.isFinite(total * 2)) {
              for (const p of pts) p[1] /= 2;
              total = pts.reduce((t, p) => t + p[1], 0);
            }
          }
          let run = 0;
          for (let i = 0; i < pts.length; i++) {
            run += pts[i][1];
            if (run * 2 > total) return pts[i][0];
            if (run * 2 === total && i + 1 < pts.length) return (pts[i][0] + pts[i + 1][0]) / 2;
          }
          return pts[pts.length - 1][0];
        }

        function sortBand(run, val) {
          const units = [];
          for (const n of run) {
            if (n.gkey !== null && units.length && units[units.length - 1][0].gkey === n.gkey)
              units[units.length - 1].push(n);
            else units.push([n]);
          }
          const key = (u) => u.reduce((t, n) => t + val.get(n), 0) / u.length;
          for (const u of units) if (!u.some((n) => n.fixed)) u.sort((a, b) => val.get(a) - val.get(b) || a.pos - b.pos);
          if (!run.some((n) => n.fixed)) {
            units.sort((a, b) => key(a) - key(b) || a[0].pos - b[0].pos);
            return units.flat();
          }
          const out = new Array(run.length).fill(null);
          let base = 0;
          const free = [];
          for (const u of units) {
            if (u.some((n) => n.fixed))
              u.forEach((n, i) => {
                out[base + i] = n;
              });
            else free.push(u);
            base += u.length;
          }
          free.sort((a, b) => key(a) - key(b) || a[0].pos - b[0].pos);
          let at = 0;
          while (free.length) {
            while (at < out.length && out[at] !== null) at++;
            let room = 0;
            while (at + room < out.length && out[at + room] === null) room++;
            const k = free.findIndex((u) => u.length <= room);
            if (k < 0) return run;
            const u = free.splice(k, 1)[0];
            u.forEach((n, i) => {
              out[at + i] = n;
            });
            at += u.length;
          }
          return out.includes(null) ? run : out;
        }

        function sortLayer(L, side, size) {
          const val = new Map();
          for (const n of L) val.set(n, median(n, side, size) ?? (n.pos + 0.5) / L.length);
          const reals = L.filter((n) => n.real);
          const stands = L.filter((n) => !n.real).sort((a, b) => val.get(a) - val.get(b) || a.pos - b.pos);
          const sorted = [];
          let k = 0;
          while (k < reals.length) {
            const band = reals[k].bandNo;
            const run = [];
            while (k < reals.length && reals[k].bandNo === band) run.push(reals[k++]);
            sorted.push(...sortBand(run, val));
          }
          const out = [];
          let j = 0;
          for (let i = 0; i < sorted.length; i++) {
            const inside = i > 0 && sorted[i].gkey !== null && sorted[i - 1].gkey === sorted[i].gkey;
            if (!inside) while (j < stands.length && val.get(stands[j]) < val.get(sorted[i])) out.push(stands[j++]);
            out.push(sorted[i]);
          }
          while (j < stands.length) out.push(stands[j++]);
          out.forEach((n, i) => {
            L[i] = n;
            n.pos = i;
          });
        }

        function seatStands(layers) {
          const hold = (L, side, size) => {
            const val = new Map();
            for (const n of L) if (!n.real) val.set(n, median(n, side, size) ?? (n.pos + 0.5) / L.length);
            const reals = L.filter((n) => n.real);
            const stands = L.filter((n) => !n.real).sort((a, b) => val.get(a) - val.get(b) || a.pos - b.pos);
            const out = [];
            let j = 0;
            reals.forEach((r, i) => {
              const inside = i > 0 && r.gkey !== null && reals[i - 1].gkey === r.gkey;
              const here = median(r, side, size) ?? (r.pos + 0.5) / L.length;
              if (!inside) while (j < stands.length && val.get(stands[j]) < here) out.push(stands[j++]);
              out.push(r);
            });
            while (j < stands.length) out.push(stands[j++]);
            out.forEach((n, i) => {
              L[i] = n;
              n.pos = i;
            });
          };
          for (let i = 1; i < layers.length; i++)
            if (layers[i].some((n) => !n.real)) hold(layers[i], 'left', layers[i - 1].length);
          for (let i = layers.length - 2; i >= 0; i--)
            if (layers[i].some((n) => !n.real)) hold(layers[i], 'right', layers[i + 1].length);
          transpose(layers, 'stand');
        }

        function arrange(stand, realOrder) {
          const layers = realOrder.map((reals, li) => {
            const L = [...reals, ...stand[li]];
            L.forEach((n, i) => {
              n.pos = i;
            });
            return L;
          });
          seatStands(layers);
          return layers;
        }
        const realsOf = (layers) => layers.map((L) => L.filter((n) => n.real));
        const scored = (stand, realOrder) => {
          const layers = arrange(stand, realOrder);
          return { layers, crossings: crossAll(layers) };
        };

        const RESTARTS = 8;

        function search(stand, from, sweeps, out) {
          const layers = from.layers;
          let bestC = from.crossings;
          let best = null;
          let stall = 0;
          for (let it = 0; it < sweeps && bestC > 0; it++) {
            out.sweeps++;
            if (it % 2 === 0) for (let i = 1; i < layers.length; i++) sortLayer(layers[i], 'left', layers[i - 1].length);
            else for (let i = layers.length - 2; i >= 0; i--) sortLayer(layers[i], 'right', layers[i + 1].length);
            transpose(layers, 'all');
            const c = crossAll(layers);
            if (c < bestC) {
              bestC = c;
              best = realsOf(layers);
              stall = 0;
            } else if (++stall >= STALL) break;
          }
          if (!best) return null;
          const found = scored(stand, best);
          if (found.crossings >= from.crossings) return null;
          const back = scored(stand, realsOf(settle(found.layers)));
          return back.crossings <= found.crossings ? back : scored(stand, best);
        }

        function run(spec, notes) {
          const g = read(spec, notes);
          if (g.error) return { error: g.error };
          const stand = build(g);
          const sweeps = Number.isInteger(spec.sweeps) && spec.sweeps >= 0 ? spec.sweeps : SWEEPS;
          if (spec.sweeps !== undefined && spec.sweeps !== null && sweeps !== spec.sweeps)
            notes.push(`sweeps is not a whole number of 0 or more: ${SWEEPS} used`);
          let now = scored(
            stand,
            g.layers.map((L) => [...L]),
          );
          const out = { start: now.crossings, best: realsOf(now.layers), bestC: now.crossings, sweeps: 0, restarts: 0 };
          if (g.layers.length < 2) return out;
          for (let r = 0; r < RESTARTS && now.crossings > 0; r++) {
            const next = search(stand, now, sweeps, out);
            if (!next) break;
            out.restarts++;
            now = next;
            out.best = realsOf(now.layers);
            out.bestC = now.crossings;
            now = scored(stand, out.best);
          }
          if (out.restarts === RESTARTS)
            notes.push(`stopped after ${RESTARTS} searches that each found fewer crossings: running again may find more`);
          return out;
        }

        function settle(layers) {
          for (let pass = 0; pass < SWAP_PASSES; pass++) {
            let moved = false;
            for (const L of layers) {
              for (let k = 0; k + 1 < L.length; k++) {
                const u = L[k];
                const v = L[k + 1];
                if (!u.real || !v.real || u.start < v.start || !canSwap(L, k)) continue;
                if (pairCross(v, u) <= pairCross(u, v)) {
                  swap(L, k);
                  moved = true;
                }
              }
            }
            if (!moved) break;
          }
          return layers;
        }

        const overflow = (notes, ...counts) => {
          if (counts.some((c) => !Number.isFinite(c)))
            notes.push('a link weight so large that sums overflow: crossings not counted');
        };

        function order(spec) {
          const notes = [];
          try {
            const r = run(spec, notes);
            if (r.error) return { layers: [], crossings: 0, start: 0, moved: 0, sweeps: 0, notes, error: r.error };
            const layers = r.best.map((L) => L.map((n) => n.id));
            overflow(notes, r.bestC, r.start);
            const moved = r.best.reduce((t, L) => t + L.filter((n, i) => n.start !== i).length, 0);
            return { layers, crossings: r.bestC, start: r.start, moved, sweeps: r.sweeps, notes };
          } catch (e) {
            notes.push(`internal error: ${e?.message}`);
            const layers = Array.isArray(spec?.layers)
              ? Array.from(spec.layers, (L) => (Array.isArray(L) ? L.map(idOf).filter((x) => x !== null) : []))
              : [];
            return { layers, crossings: null, start: null, moved: 0, sweeps: 0, notes, error: 'internal error' };
          }
        }

        function count(spec) {
          const notes = [];
          try {
            const g = read(spec, notes);
            if (g.error) return { crossings: 0, notes, error: g.error };
            const stand = build(g);
            const crossings = scored(
              stand,
              g.layers.map((L) => [...L]),
            ).crossings;
            overflow(notes, crossings);
            return { crossings, notes };
          } catch (e) {
            notes.push(`internal error: ${e?.message}`);
            return { crossings: null, notes, error: 'internal error' };
          }
        }

        root.stagemapOrder = { order, count, version: '0.1.0' };
      })(orderKit);

      const portsKit = {};
      ((root) => {
        const isObj = (x) => x !== null && typeof x === 'object' && !Array.isArray(x);
        const num = (x) => (typeof x === 'number' && Number.isFinite(x) ? x : null);
        const idOf = (x) => {
          if (typeof x === 'number' && Number.isFinite(x)) return String(x);
          if (typeof x === 'string' && x.trim() !== '') return x;
          return null;
        };
        const within = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
        const left = (x) => x === undefined || x === null || (typeof x === 'string' && x.trim() === '');

        const towardOf = (x) => {
          if (num(x) !== null) return [x];
          if (Array.isArray(x) && x.length && x.every((v) => num(v) !== null)) return x;
          return null;
        };
        const byToward = (p, q) => {
          if (p.toward === null || q.toward === null) return (p.toward === null) - (q.toward === null) || p.i - q.i;
          for (let k = 0; k < Math.max(p.toward.length, q.toward.length); k++) {
            const a = p.toward[k];
            const b = q.toward[k];
            if (a === undefined || b === undefined) return a === undefined ? -1 : 1;
            if (a !== b) return a - b;
          }
          return p.i - q.i;
        };

        function read(spec, notes) {
          if (!isObj(spec)) {
            notes.push('spec is not an object: no ends');
            return { length: 0, list: [], mode: 'step', step: 0, pad: 0, from: null };
          }
          let length = num(spec.length);
          if (length === null || length < 0) {
            notes.push('length is not a number of 0 or more: 0 used');
            length = 0;
          }
          const mode = left(spec.slots) ? 'step' : 'slots';
          let slots = 1;
          if (mode === 'slots') {
            if (Number.isInteger(spec.slots) && spec.slots >= 1) slots = spec.slots;
            else notes.push('slots is not a whole number of 1 or more: 1 used');
          }
          const amount = (name) => {
            if (left(spec[name])) return 0;
            const v = num(spec[name]);
            if (v === null || v < 0) {
              notes.push(`${name} is not a number of 0 or more: 0 used`);
              return 0;
            }
            return v;
          };
          const step = amount('step');
          const pad = amount('pad');
          let from = null;
          if (!left(spec.from)) {
            from = num(spec.from);
            if (from === null) notes.push('from is not a number: the free ends are centred');
            else if (from < 0 || from > length) {
              notes.push('from is outside the side: moved to its nearest end');
              from = within(from, 0, length);
            }
          }
          if (mode === 'slots' && (!left(spec.step) || !left(spec.pad) || from !== null))
            notes.push('step, pad and from are not used with slots');

          const list = [];
          const seen = new Set();
          const skipped = { bad: 0, id: 0, repeat: 0, toward: 0, edge: 0, at: 0, pinned: 0, outside: 0 };
          if (!left(spec.ends) && !Array.isArray(spec.ends)) notes.push('ends is not a list: no ends');
          for (const e of Array.isArray(spec.ends) ? spec.ends : []) {
            if (!isObj(e)) {
              skipped.bad++;
              continue;
            }
            const id = idOf(e.id);
            if (id === null) {
              skipped.id++;
              continue;
            }
            if (seen.has(id)) {
              skipped.repeat++;
              continue;
            }
            seen.add(id);
            const toward = towardOf(e.toward);
            if (toward === null && !left(e.toward)) skipped.toward++;
            let edge = null;
            if (!left(e.edge)) {
              if ((e.edge === 'start' || e.edge === 'end') && mode === 'slots') edge = e.edge;
              else skipped.edge++;
            }
            let at = null;
            if (!left(e.at)) {
              at = num(e.at);
              if (at === null) skipped.at++;
              else if (mode === 'slots') {
                skipped.pinned++;
                at = null;
              } else if (at < 0 || at > length) {
                skipped.outside++;
                at = within(at, 0, length);
              }
            }
            list.push({ id, i: list.length, toward, edge, at });
          }
          if (skipped.bad) notes.push(`${skipped.bad} end(s) not an object: skipped`);
          if (skipped.id) notes.push(`${skipped.id} end(s) with no id: skipped`);
          if (skipped.repeat) notes.push(`${skipped.repeat} end(s) with an id given before: skipped`);
          if (skipped.toward)
            notes.push(
              `${skipped.toward} end(s) with a toward that is not a number or a list of numbers: left out of the order`,
            );
          if (skipped.edge)
            notes.push(`${skipped.edge} end(s) with an edge that is not 'start' or 'end' with slots: ignored`);
          if (skipped.at) notes.push(`${skipped.at} end(s) with an at that is not a number: free`);
          if (skipped.pinned) notes.push(`${skipped.pinned} end(s) pinned with slots: at is not used with slots, free`);
          if (skipped.outside) notes.push(`${skipped.outside} end(s) pinned outside the side: moved to its nearest end`);
          return { length, list, mode, slots, step, pad, from };
        }

        function bySlots(g) {
          const { length, slots, list } = g;
          const place = (k) => (length * (k + 1)) / (slots + 1);
          const start = list.filter((e) => e.edge === 'start').sort(byToward);
          const end = list.filter((e) => e.edge === 'end').sort(byToward);
          const spread = list.filter((e) => e.edge === null).sort(byToward);
          start.forEach((e, k) => {
            e.slot = within(k, 0, slots - 1);
          });
          end.forEach((e, k) => {
            e.slot = within(slots - 1 - k, 0, slots - 1);
          });
          const along = [...start, ...spread, ...[...end].reverse()];
          if (list.length > slots && start.length + end.length <= slots) {
            const room = slots - start.length - end.length;
            spread.forEach((e, k) => {
              e.slot = room > 0 ? start.length + Math.floor((k * room) / spread.length) : within(start.length, 0, slots - 1);
            });
          } else if (list.length > slots) {
            along.forEach((e, k) => {
              e.slot = Math.floor((k * slots) / along.length);
            });
          } else {
            spread.forEach((e, k) => {
              const even = Math.round(((k + 1) * (slots + 1)) / (spread.length + 1)) - 1;
              e.slot = within(within(even, start.length + k, slots - end.length - spread.length + k), 0, slots - 1);
            });
          }
          for (const e of list) {
            e.at = place(e.slot);
            e.key = e.at;
          }
          return along;
        }

        function bySteps(g, notes) {
          const { length, list, step, pad, from } = g;
          const sorted = [...list].sort(byToward);
          const free = sorted.filter((e) => e.at === null);
          const inner = Math.max(0, Math.min(length - 2 * pad, (free.length - 1) * step));
          let reach = step;
          if (from !== null && free.length && from + (free.length - 0.5) * step > length) {
            reach = (length - from) / free.length;
            notes.push(`free ends do not fit between from and the end of the side at step ${step}: step ${reach} used`);
          }
          free.forEach((e, k) => {
            if (from !== null) e.at = from + (k + 0.5) * reach;
            else if (free.length <= 1) e.at = length / 2;
            else e.at = length / 2 - inner / 2 + (k * inner) / (free.length - 1);
          });
          const mid = free.length ? (free[0].at + free[free.length - 1].at) / 2 : 0;
          for (const e of sorted) e.key = free.includes(e) ? mid : e.at;
          return sorted;
        }

        function side(spec) {
          const notes = [];
          try {
            const g = read(spec, notes);
            const ruled = g.mode === 'slots' ? bySlots(g) : bySteps(g, notes);
            const sorted = ruled
              .map((e, k) => [e, k])
              .sort((p, q) => p[0].at - q[0].at || p[1] - q[1])
              .map((x) => x[0]);
            const rank = new Map(sorted.map((e, k) => [e, k]));
            const ends = g.list.map((e) => ({
              id: e.id,
              at: e.at,
              rank: rank.get(e),
              key: e.key,
              ...(g.mode === 'slots' ? { slot: e.slot } : {}),
            }));
            return { ends, order: sorted.map((e) => e.id), notes };
          } catch (err) {
            notes.push(`internal error: ${err?.message}`);
            return { ends: [], order: [], notes, error: 'internal error' };
          }
        }

        root.stagemapPorts = { side, version: '0.1.0' };
      })(portsKit);

      function relayPorts(m, rowOf, Rd, R) {
        const farY = (l, n) => {
          if (Number.isFinite(l.detour)) return l.detour;
          const o = l.from === n ? l.to : l.from;
          return o.plan && l.item !== null && o.plan.ys.has(l.item) ? o.y + o.plan.ys.get(l.item) : o.y + o.h / 2;
        };
        for (const n of m.nodes) {
          const back = (l) => (relayBack(l) && l.lane >= 0 ? -1e6 + l.lane : 0);
          const left = m.links.filter((l) => (l.to === n && relayForward(l)) || (l.from === n && relayBack(l)));
          const right = m.links.filter((l) => (l.from === n && relayForward(l)) || (l.to === n && l.side === 'right') || (sameStage(l, n) && !l.upright));
          const rowAt = (l) => (n.plan && l.item !== null && rowOf.has(l.item) && n.rowItems.includes(l.item) ? (n.plan.ys.get(l.item) ?? n.plan.more) : null);
          const meet = (side) => {
            const one = !n.plan && n.rows.length <= 1 && !Rd.packSingle;
            const ends = [...side.entries()]
              .sort((p, q) => p[1].i - q[1].i)
              .map(([k, l]) => {
                const y = rowAt(l);
                return y !== null ? { id: k, at: y } : { id: k, toward: [back(l), farY(l, n)] };
              });
            const spec = n.plan ? { from: n.plan.free, step: RELAY_PORT } : one ? { step: 0 } : { step: Rd.step, pad: R.portPad };
            const got = portsKit.stagemapPorts.side({ length: n.h, ends, ...spec });
            const atOf = new Map(got.ends.map((e) => [e.id, e.at]));
            side.forEach((l, k) => {
              l[l.from === n ? 'yOut' : 'yIn'] = n.y + atOf.get(String(k));
            });
          };
          meet(left);
          meet(right);
        }
      }
      function layoutRelay(m, width, P = profileOf(m)) {
        const D = densityOf(m, P);
        const R = relayOf(P);
        const Rd = relayDensity(m, P);
        const oy = P.outset.y;
        const { gap, cardW, onLines } = relayNeed(m, width, P);
        for (const l of m.links) l.offLine = !onLines && Boolean(l.label) && !relayBack(l);
        let x0 = R.pad;
        for (const s of m.stages) {
          const cw = cardW[s.i];
          const half = Math.floor(gap / 2);
          const x = s.i === 0 ? 0 : x0 - half;
          const xr = s.i === m.stages.length - 1 ? x0 + cw + R.pad : x0 + cw + gap - half;
          Object.assign(s, { x, w: xr - x, cols: 1, cardW: cw, colGap: 0, left: x0, xr: x0 + cw, headX: x0 });
          x0 += cw + gap;
        }
        const W = m.stages.length ? m.stages.at(-1).x + m.stages.at(-1).w : 0;
        const px = D.fit ? measureOf(m, P) : null;
        const perLetter = (n) => (px && n.label.length ? px(n.label) / cellsOf(n.label) : P.letters.flatName);
        const padH = P.pad.left + P.pad.right;
        const rows = relayRows(m);
        const rowOf = new Map(rows.map((it, r) => [it.id, r]));
        const row = (l) => (l.item !== null && rowOf.has(l.item) ? rowOf.get(l.item) : null);
        for (const n of m.nodes) {
          const mine = m.links.filter((l) => l.from === n || l.to === n);
          n.rows = [...new Set(mine.flatMap((l) => (l.of ?? [l]).map(row)).filter((r) => r !== null))].sort((a, b) => a - b);
          const held = [...new Set((n.rowItems ?? []).map((id) => rowOf.get(id)).filter((r) => r !== undefined))].sort((a, b) => a - b);
          n.w = n.stage.cardW;
          Object.assign(n, { col: 0, row: 0, right: false });
          n.lines = fit(n.label, Math.max(8, Math.floor((n.w - padH) / perLetter(n))), D.lines);
          chipExtra(m, n, n.w, P);
          n.listed = n.rows.length || held.length ? listing(m, n) : null;
          if (n.listed) n.rows = held;
          n.bare = n.listed === 'aligned' && text(n.label).toLowerCase() === text(n.stage.label).toLowerCase() && !text(n.subtitle) && !n.toned.length;
          const wide = (line) => m.textWidth(line, 'v-sm-name');
          const fits = (room) => !m.textWidth || Math.max(0, ...piecesOf(n.label).map((p) => wide(p.piece))) <= room;
          let beside = n.listed ? 28 : 0;
          n.dy = 0;
          if (beside && !fits(n.w - padH - beside * P.zoomSmall) && fits(n.w - padH)) {
            n.dy = Math.round(18 * P.zoomSmall);
            beside = 0;
          }
          {
            if (beside) n.lines = fit(n.label, Math.max(8, Math.floor((n.w - padH - beside) / perLetter(n))), D.lines);
            const room = n.w - padH - beside * P.zoomSmall;
            if (m.textWidth && n.lines.some((line) => wide(line) > room)) {
              const all = wrapTo(n.label, room, wide);
              n.lines = all.slice(0, D.lines);
              if (all.length > D.lines) {
                let line = n.lines[D.lines - 1];
                const less = (s) => cutTo(s, cellsOf(s) - 1).trimEnd();
                while (wide(`${line}…`) > room) {
                  const cut = less(line);
                  if (cut === line) break;
                  line = cut;
                }
                n.lines[D.lines - 1] = `${line}…`;
              }
            }
          }
          if (n.bare) Object.assign(n, { lines: [], dy: 0 });
          const noRow = (l) => l.item === null || !rowOf.has(l.item) || !n.rowItems.includes(l.item);
          const side = (left) => m.links.filter((l) => noRow(l) && (left ? (l.to === n && relayForward(l)) || (l.from === n && relayBack(l)) : (l.from === n && relayForward(l)) || (l.to === n && relayBack(l)) || sameStage(l, n))).length;
          n.loose = n.listed ? Math.max(side(true), side(false)) : 0;
          n.plan = n.listed ? rowPlan(m, n, rowOf, P) : null;
          const ins = mine.filter((l) => (l.to === n && relayForward(l)) || (l.from === n && relayBack(l))).length;
          const outs = mine.filter((l) => (l.from === n && relayForward(l)) || (l.to === n && relayBack(l)) || sameStage(l, n)).length;
          n.h = n.plan ? n.plan.h : relayCardHeight(n, Math.max(ins, outs), D, Rd, R, P);
        }
        const zoned = m.nodes.some((n) => n.zone);
        const above = Math.max(0, ...m.nodes.filter((n) => n.listed === 'aligned').map((n) => headH(n, P) + P.rows.row / 2 - Rd.pitch / 2));
        const lanes = P.sizes.head + 4;
        let top = lanes + 12 + (zoned ? P.gaps.zoneRoom : 0) + oy + above;
        const { rowY, bottom: foot, bands, holds, floor } = relayRowYs(m, rows, top, D, Rd, R, P, W);
        const start = m.stages.map((s) => m.nodes.filter((n) => n.stage === s).sort((a, b) => (a.rows[0] ?? Number.POSITIVE_INFINITY) - (b.rows[0] ?? Number.POSITIVE_INFINITY) || a.i - b.i));
        const grouped = m.o.item_bands === true;
        const rowBand = (r) => `${grouped && text(rows[r].group) ? 'band' : 'loose'}${bands.filter((b) => b.r0 <= r).length}`;
        const bandOf = (n) => (!n.rows.length ? 'foot' : rowBand(n.rows[0]));
        const ranks = columnOrder(
          m,
          start,
          (n) => ({ band: bandOf(n), ...(n.zone ? { group: n.zone.id } : {}), ...(n.listed ? { fixed: true } : {}) }),
          (l, n) => {
            if (!n.plan) return null;
            const r = l.item === null ? -1 : [...n.plan.ys.keys()].indexOf(l.item);
            return r >= 0 ? r : n.plan.ys.size;
          },
          [...new Set([...rows.keys()].map(rowBand)), 'foot'],
        );
        for (const s of m.stages) relayPlaceColumn(m, s, rowY, foot, rowOf, floor ?? top, R, P, ranks);
        relayPlace(m, top, R, P, holds, floor);
        const over = (b) => m.nodes.some((n) => n !== b && n.stage === b.stage && n.y < b.y);
        for (const l of m.links) {
          l.side = relayBack(l) ? (over(l.to) ? 'right' : 'top') : null;
          l.lane = null;
          l.onLane = false;
          l.upright = false;
          if (l.from !== l.to && l.from.stage === l.to.stage) {
            const [hi, lo] = l.from.y < l.to.y ? [l.from, l.to] : [l.to, l.from];
            l.upright = !m.nodes.some((n) => n.stage === hi.stage && n !== hi && n !== lo && n.y >= hi.y + hi.h && n.y + n.h <= lo.y);
          }
        }
        const span = (l) => l.from.stage.i - l.to.stage.i;
        const backs = m.links.filter((l) => relayBack(l) && !(l.side === 'right' && span(l) === 1)).sort((a, b) => span(b) - span(a) || (row(a) ?? 1e9) - (row(b) ?? 1e9) || a.i - b.i);
        backs.forEach((l, k) => {
          l.lane = k;
          l.onLane = true;
        });
        for (const l of m.links) {
          if (!relayBack(l) || l.lane !== null) continue;
          l.lane = -1;
          if (l.label) l.offLine = labelBox(l.label, { orientation: 'landscape' }, P).w + 24 > gap;
        }
        const pillH = d3.max(backs.filter((l) => l.label), (l) => labelBox(l.label, { orientation: 'landscape' }, P, true).h) ?? 0;
        const laneH = Math.max(R.lane, pillH + 4);
        const down = backs.length ? backs.length * laneH + R.laneGap - 12 : 0;
        if (down) {
          top += down;
          for (const n of m.nodes) n.y += down;
          for (const b of bands) Object.assign(b, { y0: b.y0 + down, y1: b.y1 + down });
        }
        for (const l of m.links) l.detour = undefined;
        relayPorts(m, rowOf, Rd, R);
        const bottom = Math.max(top, ...m.nodes.map((n) => n.y + n.h));
        for (const b of bands) {
          const bottom = b.y0 + b.head - 4;
          const covers = (x) => m.nodes.some((n) => n.x < x + b.w + 4 && n.x + n.w > x - 4 && n.y < bottom && n.y + n.h > b.y0);
          const fits = (x) => x + b.w <= W - R.pad / 2 && !covers(x);
          const columns = m.stages.map((s, k) => [k ? s.left + 10 : R.pad / 2 + 10, s.left + s.cardW]);
          const gaps = [R.pad / 2 + 10, ...m.nodes.map((n) => n.x + n.w + 8).sort((p, q) => p - q)];
          b.x = columns.find(([x, end]) => x + b.w <= end + 4 && fits(x))?.[0] ?? gaps.find(fits) ?? R.pad / 2 + 10;
        }
        m.bandBoxes = bands.map((b) => [b.x - 4, b.y0, b.x + b.w + 4, b.y0 + b.head - 4]);
        return { W, H: Math.max(bottom, d3.max(bands, (b) => b.y1) ?? 0) + 24 + oy, labelW: 0, top, lanes, laneH, gap, rows, row, bands, ports: () => relayPorts(m, rowOf, Rd, R) };
      }

      const RELAY_PASSES = 3;
      function routeRelay(m, width, P = profileOf(m)) {
        const grid = layoutRelay(m, width, P);
        const R = relayOf(P);
        const levels = [];
        const freeY = (i0, i1, want) => {
          const pad = (P.zone ?? PROFILE_DEFAULT.zone).landPad;
          const cards = m.nodes
            .filter((n) => n.stage.i > i0 && n.stage.i < i1)
            .map((n) => [n.y - R.clear - (n.zone ? pad.prev : 0), n.y + n.h + R.clear + (n.zone ? pad.next : 0)])
            .sort((a, b) => a[0] - b[0]);
          const merged = [];
          for (const c of cards) {
            if (merged.length && c[0] <= merged.at(-1)[1]) merged.at(-1)[1] = Math.max(merged.at(-1)[1], c[1]);
            else merged.push([...c]);
          }
          const free = [];
          let from = grid.top - R.clear;
          for (const [a, b] of merged) {
            if (a > from) free.push([from, a]);
            from = Math.max(from, b);
          }
          free.push([from, Number.POSITIVE_INFINITY]);
          const near = levels.filter((v) => v.i0 < i1 && v.i1 > i0).map((v) => v.y);
          const ok = (y) => near.every((v) => Math.abs(v - y) >= R.levelGap);
          let best = null;
          for (const [lo, hi] of free) {
            const at = Math.min(hi, Math.max(lo, want));
            const tries = [at, ...near.flatMap((v) => [v - R.levelGap, v + R.levelGap])].filter((y) => y >= lo && y <= hi && ok(y));
            for (const y of tries) if (best === null || Math.abs(y - want) < Math.abs(best - want)) best = y;
          }
          const y = best ?? free.at(-1)[0] + R.levelGap * (near.length + 1);
          levels.push({ y, i0, i1 });
          return y;
        };
        const inGap = (i, k, of, toward) => {
          const [lo, hi] = [m.stages[i - 1].xr + 4, m.stages[i].left - 4];
          const step = Math.min(6, (hi - lo) / Math.max(2, of + 1));
          return toward > 0 ? hi - 4 - k * step : lo + 4 + k * step;
        };
        const turn = (p, q, first) => {
          const [dx, dy] = [q[0] - p[0], q[1] - p[1]];
          return first ? [p, [p[0] + dx * 0.55, p[1]], [q[0], q[1] - dy * 0.55], q] : [p, [p[0], p[1] + dy * 0.55], [q[0] - dx * 0.55, q[1]], q];
        };
        const draw = () => {
          levels.length = 0;
          for (const l of m.links) l.level = undefined;
          return m.links.map((l) => {
            const a = l.from;
            const b = l.to;
            let segs;
            let mid;
            if (a === b) {
              const x = a.x + a.w - 34;
              segs = [[[x, a.y], [x, a.y - 30], [a.x + a.w + 22, a.y - 6], [a.x + a.w, a.y + 14]]];
              mid = 0;
            } else if (b.stage === a.stage && l.upright) {
              const down = a.y < b.y;
              const p0 = [a.x + a.w / 2, down ? a.y + a.h : a.y];
              const p3 = [b.x + b.w / 2, down ? b.y : b.y + b.h];
              const my = (p0[1] + p3[1]) / 2;
              segs = [[p0, [p0[0], my], [p3[0], my], p3]];
              mid = 0;
            } else if (b.stage === a.stage) {
              const p0 = [a.x + a.w, l.yOut ?? a.y + a.h / 2];
              const p3 = [b.x + b.w, l.yIn ?? b.y + b.h / 2];
              segs = [[p0, [p0[0] + 30, p0[1]], [p3[0] + 30, p3[1]], p3]];
              mid = 0;
            } else if (relayBack(l) && l.lane < 0) {
              segs = [bend([a.x, l.yOut ?? a.y + a.h / 2], [b.x + b.w, l.yIn ?? b.y + b.h / 2], P)];
              mid = 0;
            } else if (relayBack(l)) {
              const ly = grid.lanes + (l.lane + 0.5) * grid.laneH;
              const p0 = [a.x, l.yOut ?? a.y + a.h / 2];
              const up = m.links.filter((o) => o.lane >= 0 && o.from.stage === a.stage).sort((u, v) => u.lane - v.lane);
              const cx = inGap(a.stage.i, up.indexOf(l), up.length, 1);
              const down = m.links.filter((o) => o.lane >= 0 && o.side === 'right' && o.to.stage === b.stage).sort((u, v) => u.lane - v.lane);
              const into = m.links.filter((o) => o.side === 'top' && o.to === b).sort((u, v) => u.lane - v.lane);
              const xd = l.side === 'right' ? inGap(b.stage.i + 1, down.indexOf(l), down.length, -1) : b.x + b.w * (0.24 + (0.42 * into.indexOf(l)) / Math.max(1, into.length));
              const run = Math.max(0, cx - xd);
              const r = Math.max(2, Math.min(10, (p0[1] - ly) / 3, (p0[0] - cx) / 1.5));
              const R2 = Math.max(1, Math.min(28, (p0[1] - ly) / 2, run / 2));
              const rise = [turn(p0, [cx, p0[1] - r], true), straight([cx, p0[1] - r], [cx, ly + R2], P), turn([cx, ly + R2], [cx - R2, ly], false)];
              let land;
              if (l.side === 'right') {
                const p3 = [b.x + b.w, l.yIn ?? b.y + b.h / 2];
                const rr = Math.max(0, Math.min(10, (p3[1] - ly) / 2, (xd - p3[0]) / 1.5, run - R2));
                land = [straight([cx - R2, ly], [xd + rr, ly], P), turn([xd + rr, ly], [xd, ly + rr], true), straight([xd, ly + rr], [xd, p3[1] - rr], P), turn([xd, p3[1] - rr], p3, false)];
              } else {
                const rr = Math.max(0, Math.min(28, (b.y - ly) * 0.6, run - R2));
                land = [straight([cx - R2, ly], [xd + rr, ly], P), turn([xd + rr, ly], [xd, ly + rr], true), straight([xd, ly + rr], [xd, b.y], P)];
              }
              segs = [...rise, ...land];
              mid = 3;
            } else {
              const p0 = [a.x + a.w, l.yOut ?? a.y + a.h / 2];
              const p3 = [b.x, l.yIn ?? b.y + b.h / 2];
              if (b.stage.i - a.stage.i > 1) {
                const want = b.plan || b.rows.length <= 1 ? p3[1] : (p0[1] + p3[1]) / 2;
                const y = freeY(a.stage.i, b.stage.i, want);
                l.level = y;
                const q1 = [Math.max(p0[0] + 4, m.stages[a.stage.i + 1].left - 6), y];
                const q2 = [Math.min(p3[0] - 4, m.stages[b.stage.i - 1].xr + 6), y];
                segs = [bend(p0, q1, P), straight(q1, q2, P), bend(q2, p3, P)];
                mid = 1;
              } else {
                segs = [bend(p0, p3, P)];
                mid = 0;
              }
            }
            const poly = segs.flatMap((seg, k) => d3.range(k ? 1 : 0, 9).map((t) => bezier(seg, t / 8)));
            const spots = [...along(segs[mid]), ...segs.filter((_, k) => k !== mid).flatMap(along)];
            return { segs, spots, poly, mark: spots[0] };
          });
        };
        let paths = draw();
        for (let pass = 1; pass < RELAY_PASSES; pass++) {
          const skips = m.links.filter((l) => Number.isFinite(l.level));
          if (!skips.length || skips.every((l) => l.detour === l.level)) break;
          for (const l of skips) l.detour = l.level;
          grid.ports();
          paths = draw();
        }
        return { grid, paths };
      }

      function drawRelay(ctx, m, width, P = profileOf(m)) {
        if (!m.nodes.length) return drawGrid(ctx, m, width, P);
        const { grid, paths } = routeRelay(m, width, P);
        const boxed = m.zones.filter((k) => m.nodes.some((n) => n.zone === k)).map((z) => [z, relayZoneBoxes(z, m, P)]);
        placeLabels(m, paths, null, boxed, P);
        for (const [i, l] of m.links.entries()) if (l.label && !l.offLine && paths[i].w) paths[i].mark = [Math.max(paths[i].mark[0], paths[i].w / 2 + 2), paths[i].mark[1]];
        const reach = (k) => d3.max(paths, (p, i) => Math.max(d3.max(p.poly, (q) => q[k]), m.links[i].label && !m.links[i].offLine && p.w ? p.mark[k] + (k ? p.h : p.w) / 2 : 0)) ?? 0;
        const W = Math.ceil(Math.max(grid.W, reach(0) + 4));
        const H = Math.ceil(Math.max(grid.H, reach(1) + 24 + P.outset.y));
        m.gridH = H;
        const names = d3.create('svg').attr('aria-hidden', 'true').attr('width', 0);
        const svg = d3.create('svg').attr('role', 'group').attr('aria-label', name(m));
        const back = svg.append('g').attr('aria-hidden', 'true');
        const R = relayOf(P);
        for (const b of grid.bands) {
          back.append('rect').attr('class', 'v-sm-band v-sm-itemband').attr('x', R.pad / 2).attr('y', b.y0).attr('width', W - R.pad).attr('height', b.y1 - b.y0).attr('rx', rxOf(m, 'band', b.y1 - b.y0));
          const name = back.append('text').attr('class', 'v-sm-bandname');
          b.lines.forEach((line, k) => {
            name.append('tspan').attr('x', b.x).attr('y', b.y0 + 16 * P.zoomSmall + k * P.pad.nextLine).text(line);
          });
        }
        for (const s of m.stages) {
          const around = Math.max(2, Math.min(8, Math.floor(grid.gap / 2) - 4));
          if (s.shade) back.append('rect').attr('class', 'v-sm-shade').attr('x', s.left - around).attr('y', P.sizes.head - 4).attr('width', s.cardW + 2 * around).attr('height', H - P.sizes.head - 2);
          if (m.panel)
            back.append('rect').attr('class', 'v-sm-chosen').attr('data-col', s.id).attr('x', s.x).attr('y', P.sizes.head - 4).attr('width', s.w).attr('height', H - P.sizes.head - 2);
          if (s.i > 0 && lookOf(m).frame !== 'open') back.append('line').attr('class', 'v-sm-divider').attr('x1', s.x).attr('x2', s.x).attr('y1', P.sizes.head - 6).attr('y2', H - 6);
        }
        const zones = svg.append('g').attr('aria-hidden', 'true');
        for (const [z, boxes] of boxed) drawZone(zones, z, boxes, m, P, null, true);
        const links = svg.append('g').attr('aria-hidden', 'true');
        for (const [i, l] of m.links.entries()) drawLink(links, l, paths[i]);
        const cards = drawCards(svg, m, false, P);
        const marks = svg.append('g').attr('aria-hidden', 'true');
        m.pickMarks = [];
        for (const [i, l] of m.links.entries()) drawMark(marks, l, paths[i], m);
        svg.append('g').attr('class', 'v-sm-dots').attr('aria-hidden', 'true');
        drawPickMarks(svg, m);
        const heads = drawHeads(ctx, m, svg, 0, W, false, P);
        svg.attr('viewBox', `0 0 ${W} ${H}`).attr('width', W).style('width', `${W}px`);
        return { names, svg, cards: cards.sort((a, b) => a.stage.i - b.stage.i || a.y - b.y || a.x - b.x), heads };
      }

      function drawCards(svg, m, stacked = false, P = profileOf(m)) {
        const D = densityOf(m, P);
        const cards = svg
          .append('g')
          .selectAll('g')
          .data(m.nodes)
          .join('g')
          .attr('data-card', (n) => n.id)
          .attr('data-part', (n) => (n.pill ? null : 'card'))
          .attr('class', (n) => `v-sm-node sm-item ${toneClass((n.wide ? null : cardTone(n)) || (n.pill ? 'muted' : 'accent'))}${n.milestone ? ' v-sm-milestone' : ''}${n.pill ? ' v-sm-foldpill' : ''}${holdsPick(m, n) ? ' v-sm-holds' : ''}${n.pill ? '' : apClass(m, n)}`);
        cards.each(function (n) {
          const c = d3.select(this);
          if (n.pill) {
            drawPill(c, m, n, stacked, P);
            return;
          }
          c.append('rect').attr('class', 'v-sm-card').attr('x', n.x).attr('y', n.y).attr('width', n.w).attr('height', n.h).attr('rx', rxOf(m, 'card', n.h));
          drawTint(c, m, n);
          if (n.oneLine && !stacked) {
            const words = c.append('text').attr('class', 'v-sm-name').attr('x', n.x + P.pad.left).attr('y', n.y + n.h / 2 + 4.5 * P.zoomSmall);
            words.append('tspan').text(n.label);
            if (n.subtitle) words.append('tspan').attr('class', 'v-sm-after').attr('dx', LINE_GAP).text(n.subtitle);
            return;
          }
          drawEdge(c, m, n.x, n.y, n.h, 5, rxOf(m, 'card', n.h));
          const ny = n.y + (m.relay ? (n.dy ?? 0) : 0);
          const name = c.append('text').attr('class', 'v-sm-name');
          n.lines.forEach((line, k) => {
            name.append('tspan').attr('x', n.x + P.pad.left).attr('y', ny + D.name + k * P.pad.line).text(line);
          });
          if (n.next) {
            const next = c.append('text').attr('class', 'v-sm-who');
            n.next.forEach((line, k) => {
              next.append('tspan').attr('x', n.x + P.pad.left).attr('y', ny + D.name - 1 + n.lines.length * P.pad.line + k * P.pad.nextLine).text(line);
            });
          }
          for (const [cls, lines, after] of [['v-sm-who v-sm-subline', n.over, 0], ['v-sm-who v-sm-toneline', n.toned, n.over?.length ?? 0]]) {
            if (!lines?.length) continue;
            const words = c.append('text').attr('class', cls);
            lines.forEach((line, k) => {
              words.append('tspan').attr('x', n.x + P.pad.left).attr('y', ny + D.name - 1 + n.lines.length * P.pad.line + ((n.next?.length ?? 0) + after + k) * P.pad.nextLine).text(line);
            });
          }
          if (n.listed) drawRows(c, m, n, P);
          const cy = n.y + n.h - (n.listed ? P.rows.foot : 24 * P.zoomSmall);
          let left = n.x + P.pad.left;
          if (n.status && m.relay) {
            const st = m.statusLookup.get(n.status);
            const word = st?.label || m.word(n.status);
            const step = n.listed ? P.rows.chip : P.pad.nextLine;
            const y = n.listed ? cy - (n.say.length - 1) * P.rows.chip + 12.2 * P.zoomSmall : ny + D.name - 1 + n.lines.length * P.pad.line + ((n.next?.length ?? 0) + (n.over?.length ?? 0) + (n.toned?.length ?? 0)) * P.pad.nextLine;
            const line = c.append('g').attr('class', statusLook(st)).attr('data-part', 'chip');
            drawGlyph(line, st, n.x + P.pad.left + 4, y - 4 * P.zoomSmall);
            if (!n.statusBare)
              (n.say.length ? n.say : [word]).forEach((t, k) => {
                line.append('text').attr('class', 'sm-chip-txt v-sm-statusword').attr('x', n.x + P.pad.left + 13).attr('y', y + k * step).text(t);
              });
          } else if (n.status) {
            const st = m.statusLookup.get(n.status);
            const word = st?.label || m.word(n.status);
            const say = n.say?.length ? n.say : [word];
            const extra = (say.length - 1) * P.rows.chip;
            const cw = say.length > 1 ? n.w - (P.pad.chip + P.pad.right) : cellsOf(word) * P.rows.chipChar + 26;
            const chip = c.append('g').attr('class', statusLook(st)).attr('data-part', 'chip');
            chip.append('rect').attr('class', 'sm-chip-bg').attr('x', n.x + P.pad.chip).attr('y', cy - extra).attr('width', cw).attr('height', P.rows.chipBox + extra).attr('rx', rxOf(m, 'chip'));
            drawGlyph(chip, st, n.x + P.pad.chip + 10, cy - extra + P.rows.chipBox / 2);
            say.forEach((line, k) => {
              chip.append('text').attr('class', 'sm-chip-txt').attr('x', n.x + P.pad.chip + 18).attr('y', cy - extra + 12.2 * P.zoomSmall + k * P.rows.chip).text(line);
            });
            left = n.x + P.pad.chip + cw + 8;
          }
          const room = Math.floor((n.x + n.w - P.pad.who - left) / P.letters.flatSmall);
          if (n.subtitle && !n.over?.length && room >= 4 && lookOf(m).text !== 'lines')
            c.append('text').attr('class', 'v-sm-who').attr('x', n.x + n.w - P.pad.who).attr('y', cy + 12.5 * P.zoomSmall).attr('text-anchor', 'end').text(fit(n.subtitle, room, 1)[0]);
        });
        return cards;
      }

      function chipLines(m, n, cardW, P) {
        if (!n.status || n.pill) return [];
        const word = m.statusLookup.get(n.status)?.label || m.word(n.status);
        const room = cardW - P.pad.chip - P.pad.right - 26;
        if (m.relay) {
          const room = cardW - P.pad.left - P.pad.right - 13;
          const wide = m.textWidth ? (t) => m.textWidth(t, 'sm-chip-txt') : (t) => cellsOf(t) * P.rows.chipChar;
          n.statusBare = piecesOf(word).some((p) => wide(p.piece) > room);
          return n.statusBare ? [word] : wrapTo(word, room, wide);
        }
        return cellsOf(word) * P.rows.chipChar <= room ? [word] : whole(word, Math.floor(room / P.rows.chipWrap));
      }
      const toneLines = (m, n, cardW, P) => (!n.pill && toneOnCards(m) && toneWord(m, n) ? whole(toneWord(m, n), Math.floor((cardW - P.pad.left - P.pad.right) / P.letters.flatSmall)) : []);
      const LINE_GAP = 10;
      function oneLine(m, n, cardW, P) {
        if (lookOf(m).text !== 'lines' || n.pill || n.status || n.toned.length || n.next?.length || listing(m, n)) return false;
        if (cardTone(n) && !appearanceOf(m, n).includes('fill')) return false;
        const wide = (words, name, letter) => (m.textWidth ? m.textWidth(words, name) : cellsOf(words) * letter);
        const after = n.subtitle ? LINE_GAP + wide(n.subtitle, 'v-sm-who', P.letters.flatSmall) : 0;
        return wide(n.label, 'v-sm-name', P.letters.flatName) + after <= cardW - P.pad.left - P.pad.right;
      }
      function footWidth(m, n, P) {
        if (!n.subtitle || lookOf(m).text === 'lines') return 0;
        const chip = n.status ? cellsOf(m.statusLookup.get(n.status)?.label || m.word(n.status)) * P.rows.chipChar + 26 + P.pad.chip + 8 : P.pad.left;
        return Math.ceil(chip + cellsOf(n.subtitle) * P.letters.flatSmall) + 1 + P.pad.who - P.pad.left - P.pad.right;
      }
      function subOver(m, n, cardW, P) {
        if (!n.subtitle || n.pill || n.oneLine) return [];
        if (lookOf(m).text === 'lines') {
          const wide = m.textWidth ? (t) => m.textWidth(t, 'v-sm-who') : (t) => cellsOf(t) * P.letters.flatSmall;
          return wrapTo(n.subtitle, cardW - P.pad.left - P.pad.right, wide);
        }
        let left = P.pad.left;
        if (n.status) {
          const word = m.statusLookup.get(n.status)?.label || m.word(n.status);
          left = P.pad.chip + (n.say.length > 1 ? cardW - (P.pad.chip + P.pad.right) : cellsOf(word) * P.rows.chipChar + 26) + 8;
        }
        return cellsOf(n.subtitle) <= Math.floor((cardW - P.pad.who - left) / P.letters.flatSmall) ? [] : fit(n.subtitle, Math.floor((cardW - P.pad.left - P.pad.right) / P.letters.flatSmall), SUB_LINES);
      }
      function chipExtra(m, n, cardW, P) {
        n.say = chipLines(m, n, cardW, P);
        n.toned = toneLines(m, n, cardW, P);
        n.oneLine = oneLine(m, n, cardW, P);
        n.over = subOver(m, n, cardW, P);
        return Math.max(0, n.say.length - 1) * P.rows.chip + (n.over.length + n.toned.length) * P.pad.nextLine;
      }

      function drawRows(c, m, n, P) {
        const { ys, more, hidden, count } = n.plan;
        const slots = n.listed === 'aligned';
        const inset = slots ? ROW_INSET : 0;
        const right = n.x + n.w - P.pad.who - inset;
        if (!n.bare) {
          const chip = c.append('g').attr('class', 'v-sm-count');
          const w = Math.max(18, String(count).length * P.rows.chipChar + 12);
          chip.append('rect').attr('x', right - w).attr('y', n.y + 6).attr('width', w).attr('height', 16 * P.zoomSmall).attr('rx', rxOf(m, 'badge'));
          chip.append('text').attr('x', right - w / 2).attr('y', n.y + 6 + 11.5 * P.zoomSmall).attr('text-anchor', 'middle').text(count);
        }
        const line = (y) => c.append('line').attr('class', 'v-sm-rowline').attr('x1', n.x + 5).attr('x2', n.x + n.w).attr('y1', n.y + y).attr('y2', n.y + y);
        for (const [id, y] of ys) {
          const { top, names, under, room, h, alone } = n.plan.rows.get(id);
          const mid = n.x + 5 + inset + (n.w - 6 - 2 * inset) / 2;
          if (!slots) line(top);
          const item = m.itemById.get(id);
          const row = c.append('g').attr('class', `v-sm-row${m.itemPick === id ? ' v-sm-rowon' : ''}`).attr('data-row', id);
          row.append('rect').attr('class', slots ? 'v-sm-rowfill v-sm-slot' : 'v-sm-rowfill').attr('rx', rxOf(m, 'chip')).attr('x', n.x + 5 + inset).attr('y', n.y + top + 1).attr('width', n.w - 6 - 2 * inset).attr('height', h - 2);
          row.append('g').attr('class', 'v-sm-rowmark').attr('transform', `translate(${alone ? mid : n.x + P.pad.left + 4 + inset},${n.y + y})`);
          const label = row.append('text').attr('class', 'v-sm-rowname');
          names.forEach((words, k) => {
            label.append('tspan').attr('x', n.x + P.pad.left + 13 + inset).attr('y', n.y + y + 4 * P.zoomSmall + k * P.rows.line).text(words);
          });
          row.append('text').attr('class', 'v-sm-rownote').attr('x', alone ? mid : right).attr('y', n.y + y + 4 * P.zoomSmall + under * P.rows.line).attr('text-anchor', alone ? 'middle' : 'end').attr('data-room', room);
          if (m.canItem?.(id) !== false) {
            row.append('rect').attr('class', 'v-sm-rowhit').attr('data-mark', itemKey(id)).attr('rx', rxOf(m, 'chip')).attr('x', n.x).attr('y', n.y + top).attr('width', n.w).attr('height', h);
          }
        }
        if (more !== null) {
          line(more - P.rows.row / 2);
          c.append('text').attr('class', 'v-sm-rowmore').attr('x', n.x + P.pad.left).attr('y', n.y + more + 4 * P.zoomSmall).text(sayWord('moreItems', { n: hidden }));
        }
        if (footH(n, P)) line(n.h - footH(n, P) - 4);
      }

      const toneOnCards = (m) => m.o.tone_labels_at !== 'key';
      const toneWord = (m, n) => {
        const words = m.o.tone_labels ?? {};
        const tone = cardTone(n);
        return tone && Object.hasOwn(words, tone) ? words[tone] : null;
      };
      function drawTint(c, m, n, box = n, rx = rxOf(m, 'card', n.h)) {
        const words = appearanceOf(m, n);
        const wash = (look) =>
          c.append('rect').attr('class', `v-sm-wash ${look}`).attr('x', box.x).attr('y', box.y).attr('width', box.w).attr('height', box.h).attr('rx', rx);
        if (words.includes('fill')) wash('v-sm-washfill');
        if (words.includes('tint') && n.status) wash(statusLook(m.statusLookup.get(n.status)));
      }
      function washHtml(el, m, n) {
        const words = appearanceOf(m, n);
        const looks = [words.includes('fill') && toneClass(cardTone(n) || 'accent'), words.includes('tint') && n.status && statusLook(m.statusLookup.get(n.status))];
        for (const look of looks.filter(Boolean)) {
          const wash = el.appendChild(document.createElement('span'));
          wash.className = `v-sm-hwash ${look}`;
          wash.setAttribute('aria-hidden', 'true');
        }
      }

      const STACK_BELOW = 500;
      const MIN_ROOM = 200;
      const PANEL_W = 320;

      function relayBlocks(m) {
        const lists = listsItems(m);
        return relayRows(m).map((it) => {
          const own = m.links.filter((l) => l.item === it.id);
          const steps = [];
          const links = [];
          if (lists && m.stayCards?.has(it.id)) {
            const at = [...m.stayCards.get(it.id)].map((id) => m.nodes.find((n) => n.id === id)).filter(Boolean);
            at.forEach((card, k) => {
              const link = k ? own.find((l) => l.from === at[k - 1] && l.to === card) ?? null : null;
              if (link) links.push(link);
              steps.push({ card, link });
            });
          } else {
            links.push(...own);
            for (const l of own) {
              if (steps.at(-1)?.card !== l.from) steps.push({ card: l.from, link: null });
              steps.push({ card: l.to, link: l });
            }
          }
          const cards = [...new Set(steps.map((s) => s.card))];
          return { id: it.id, label: it.label, group: it.group, text: text(it.text) || null, block: true, pill: false, items: [it.id], links, steps, cards, rows: [] };
        });
      }
      const leadCard = (b) => b.cards.reduce((a, n) => (n.stage.i < a.stage.i ? n : a), b.cards[0]);
      const linkWords = (l) => [l.kind.id ? l.kind.label : '', l.label ? asText(l.label) : ''].filter(Boolean).join(': ');

      function drawList(ctx, m) {
        const list = d3.create('div').attr('class', 'v-sm-list').attr('role', 'group').attr('aria-label', name(m));
        const tag = (el, cls, words) => Object.assign(document.createElement(el), { className: cls, ...(words === undefined ? {} : { textContent: words }) });
        const cardLine = (n) => {
          const li = tag('li', `v-sm-bcard${apClass(m, n)}`);
          li.append(tag('span', 'v-sm-bname', n.label));
          if (text(n.subtitle)) li.append(tag('span', 'v-sm-bsub', text(n.subtitle)));
          const st = n.status ? m.statusLookup.get(n.status) : null;
          if (st) li.append(statusChip(st));
          else if (n.status) {
            const chip = tag('span', 'v-sm-chip', m.word(n.status));
            chip.dataset.part = 'chip';
            li.append(chip);
          }
          if (toneOnCards(m) && toneWord(m, n)) li.append(tag('span', 'v-sm-toneword', toneWord(m, n)));
          washHtml(li, m, n);
          return li;
        };
        const blocks = relayBlocks(m);
        const pairOf = new Map(isOff(m.o, 'bundle_links') ? [] : pairLines(m, m.links).flatMap((g) => g.map((l) => [l, g.length])));
        const banded = m.o.item_bands === true;
        const cards = list
          .selectAll('div.v-sm-block')
          .data(blocks)
          .join('div')
          .attr('class', 'v-sm-block sm-item')
          .attr('data-item', (b) => b.id);
        cards.each(function (b) {
          const head = this.appendChild(tag('div', 'v-sm-bhead'));
          head.append(tag('span', 'v-sm-btitle', b.label));
          const status = m.itemById.get(b.id)?.status;
          if (status && m.statusLookup.get(status)) head.append(statusChip(m.statusLookup.get(status)));
          if (b.group && !banded) head.append(tag('span', 'v-sm-bgroup', b.group));
          const ol = this.appendChild(tag('ol', 'v-sm-bsteps'));
          ol.setAttribute('role', 'list');
          for (const s of b.steps) {
            if (s.link) {
              const how = ol.appendChild(tag('li', `v-sm-bhow${s.link.kind.id ? ` ${toneClass(linkTone(s.link) || 'muted')}` : ''}`));
              how.append(tag('span', 'v-sm-barrow', '↓'));
              const words = linkWords(s.link);
              if (words) how.append(tag('span', 'v-sm-bwords', words));
              if (pairOf.has(s.link)) {
                const count = how.appendChild(tag('span', 'v-sm-bcount', sayWord('badgeCount', { n: pairOf.get(s.link) })));
                count.setAttribute('aria-hidden', 'true');
                how.append(tag('span', 'sm-sr', sayWord('links', { n: pairOf.get(s.link) })));
              }
              b.rows.push({ el: how, link: s.link });
            }
            const li = ol.appendChild(cardLine(s.card));
            if (listing(m, s.card)) Object.assign(li.appendChild(tag('span', 'v-sm-bnote')).dataset, { card: s.card.id, item: b.id });
            b.rows.push({ el: li, link: s.link });
          }
        });
        if (banded)
          cards.each(function (b, k) {
            if (text(b.group) && text(b.group) !== text(blocks[k - 1]?.group)) this.before(tag('p', 'v-sm-listband', text(b.group)));
          });
        const held = new Set(blocks.flatMap((b) => b.cards));
        const loose = m.nodes.filter((n) => !held.has(n));
        if (loose.length) {
          const box = list.node().appendChild(tag('div', 'v-sm-loose'));
          box.append(tag('p', 'v-sm-btitle', 'Not on an item'));
          const ul = box.appendChild(tag('ul', 'v-sm-bsteps'));
          ul.setAttribute('role', 'list');
          for (const n of loose) ul.append(cardLine(n));
        }
        return { names: d3.create('svg').attr('aria-hidden', 'true').attr('width', 0), svg: list, cards, heads: d3.selectAll([]) };
      }
      const whole = (text, room) => wrapTo(text, Math.max(1, room), cellsOf);

      function layoutStack(m, width, P = profileOf(m)) {
        const D = densityOf(m, P);
        const { ox, oy } = { ox: P.outset.x, oy: P.outset.y };
        const cells = orderedCells(m);
        const left = P.gaps.rail + P.gaps.inset + ox;
        const cardW = width - left - (P.gaps.inset + ox);
        const padH = P.pad.left + P.pad.right;
        const chars = Math.max(8, Math.floor((cardW - padH) / P.letters.flatName));
        const nextChars = Math.max(8, Math.floor((cardW - padH) / P.letters.flatSmall));
        for (const n of m.nodes) {
          const next = m.links.filter((l) => l.from === n && l.to !== n).map((l) => `${l.to.label}${l.label ? ` (${l.label})` : ''}`);
          n.lines = n.pill ? [] : fit(n.label, chars, NAME_LINES);
          n.next = next.length && !n.pill ? fit(`→ ${next.join(', ')}`, nextChars, SUB_LINES) : [];
        }
        const bands = [];
        const cardGap = Math.max(2 * oy, D.gap + 2 * oy);
        let y = 0;
        for (const s of m.stages) {
          const flag = flagFit(s, (width - P.gaps.rail - 20) / 2, P);
          const lines = whole(s.label, Math.floor((width - P.gaps.rail - 20 - FOLD_ROOM - flag.w) / (7.4 * P.zoomSmall)));
          const under = subLines(s, width - P.gaps.rail - 20, P);
          Object.assign(s, { x: P.gaps.rail, w: width - P.gaps.rail - 1, y, lines, flag_: flag, headH: 12 + lines.length * P.gaps.laneLine + under * P.rows.sub });
          y += s.headH + 6;
          for (const lane of m.lanes) {
            const list = cells.get(lane.i)?.get(s.i);
            if (!list) continue;
            const names = list.some((n) => n.wide) ? [] : whole(lane.label, Math.floor((cardW - 8 - FOLD_ROOM) / (7.2 * P.zoomSmall)));
            const top = y;
            let at = top + 12 + names.length * P.gaps.laneLine + oy;
            list.forEach((n, k) => {
              if (n.zone && n.zone !== list[k - 1]?.zone) at += P.gaps.zoneRoomStack;
              const h = n.pill ? Math.max(P.sizes.pillH, pillRows(m, n, cardW - 16 - 16 - 46, 3, P, true).length * P.sizes.pillPitch + 10) : D.card + (n.lines.length - 1) * P.pad.line + n.next.length * P.pad.nextLine + chipExtra(m, n, cardW, P);
              Object.assign(n, { x: left, y: at, w: cardW, h });
              at += h + cardGap;
            });
            const h = at - cardGap + P.gaps.inset + oy - top;
            bands.push({ lane, names, y: top, h, button: names.length > 0 && !bands.some((b) => b.lane === lane && b.button) });
            y += h + 6;
          }
          s.h = y - s.y;
          y += 10;
        }
        for (const n of m.nodes) {
          const ends = [
            ...m.links.filter((l) => l.from === n).map((l) => ({ l, end: 'yOut', other: l.to })),
            ...m.links.filter((l) => l.to === n).map((l) => ({ l, end: 'yIn', other: l.from })),
          ].sort((a, b) => a.other.y - b.other.y);
          ends.forEach(({ l, end }, k) => {
            l[end] = n.y + (n.h * (k + 1)) / (ends.length + 1);
          });
        }
        return { W: width, H: y, bands };
      }

      function routeStack(l) {
        const reach = Math.min(44, 14 + Math.abs(l.yIn - l.yOut) / 40) / 0.75;
        const x = l.from.x;
        return { segs: [[[x, l.yOut], [x - reach, l.yOut], [x - reach, l.yIn], [x, l.yIn]]] };
      }

      function drawStack(ctx, m, width, P = profileOf(m)) {
        const { W, H, bands } = layoutStack(m, width, P);
        m.gridH = H;
        const svg = d3.create('svg').attr('role', 'group').attr('aria-label', name(m));
        const back = svg.append('g').attr('aria-hidden', 'true');
        for (const s of m.stages) {
          if (s.shade) back.append('rect').attr('class', 'v-sm-shade').attr('x', s.x).attr('y', s.y).attr('width', s.w).attr('height', s.h).attr('rx', rxOf(m, 'chosen'));
          if (m.panel)
            back.append('rect').attr('class', 'v-sm-chosen').attr('data-col', s.id).attr('x', s.x).attr('y', s.y).attr('width', s.w).attr('height', s.h).attr('rx', rxOf(m, 'chosen'));
        }
        for (const { lane, names, y, h } of bands) {
          back.append('rect').attr('class', 'v-sm-band').attr('x', P.gaps.rail).attr('y', y).attr('width', W - P.gaps.rail).attr('height', h).attr('rx', rxOf(m, 'band', h));
        }
        const zones = svg.append('g').attr('aria-hidden', 'true');
        for (const z of m.zones.filter((k) => m.nodes.some((n) => n.zone === k))) {
          for (const s of m.stages) {
            const here = m.nodes.filter((n) => n.stage === s);
            if (here.some((n) => n.zone === z)) drawZone(zones, z, zoneBoxes(z, here, null, P), m, P, null, true);
          }
        }
        const laneNames = svg.append('g').attr('aria-hidden', 'true');
        for (const { names, y } of bands) {
          const name = laneNames.append('text').attr('class', 'v-sm-lane');
          names.forEach((line, k) => {
            name.append('tspan').attr('x', P.gaps.rail + P.gaps.inset).attr('y', y + 20 + k * P.gaps.laneLine).text(line);
          });
        }
        const links = svg.append('g').attr('aria-hidden', 'true');
        for (const l of m.links) drawLink(links, l, routeStack(l));
        const cards = drawCards(svg, m, true, P);
        for (const { lane, y, button } of bands) if (button) drawFoldButton(ctx, svg, 'lane', lane, W - 16, y + 17, m);
        svg.append('g').attr('class', 'v-sm-dots').attr('aria-hidden', 'true');
        const headRow = svg.append('g').attr('class', 'v-sm-headrow');
        const heads = headRow
          .selectAll('g')
          .data(m.stages)
          .join('g')
          .attr('class', m.panel ? 'v-sm-head v-sm-stagebtn' : 'v-sm-head')
          .attr('data-stage', (s) => s.id)
          .attr('data-part', 'stage-header');
        heads
          .append('rect')
          .attr('class', 'v-sm-headbg')
          .attr('x', 0)
          .attr('y', (s) => s.y)
          .attr('width', W)
          .attr('height', (s) => s.headH + 1)
          .attr('aria-hidden', 'true');
        heads
          .append('line')
          .attr('class', 'v-sm-headline')
          .attr('x1', 0)
          .attr('x2', W)
          .attr('y1', (s) => s.y + s.headH + 0.5)
          .attr('y2', (s) => s.y + s.headH + 0.5)
          .attr('aria-hidden', 'true');
        heads
          .append('rect')
          .attr('class', 'v-sm-stagebg')
          .attr('x', (s) => s.x)
          .attr('y', (s) => s.y)
          .attr('width', (s) => s.w)
          .attr('height', (s) => s.headH)
          .attr('rx', (s) => rxOf(m, 'stageBg', s.headH));
        heads.each(function (s) {
          s.headEl = this;
          const label = d3.select(this).append('text').attr('class', 'v-sm-stage').attr('text-anchor', 'middle');
          s.lines.forEach((line, k) => {
            label.append('tspan').attr('x', s.x + (s.w - s.flag_.w + FOLD_ROOM) / 2).attr('y', s.y + 19 + k * P.gaps.laneLine).text(line);
          });
          drawFlag(d3.select(this), s, s.flag_, s.x + s.w - 6, s.y + 5, m);
          subtitle(d3.select(this), s, s.x + s.w / 2, s.y + 19 + s.lines.length * P.gaps.laneLine, s.w - 20, 'middle', P);
        });
        if (m.panel)
          heads
            .attr('role', 'button')
            .attr('tabindex', 0)
            .attr('aria-pressed', 'false')
            .attr('aria-label', (s) => headName(m, s));
        for (const s of m.stages) s.foldEl = drawFoldButton(ctx, headRow, 'stage', s, s.x + 20, s.y + 15, m).node();
        svg.attr('viewBox', `0 0 ${W} ${H}`).attr('width', W).style('width', `${W}px`);
        return {
          names: d3.create('svg').attr('aria-hidden', 'true').attr('width', 0),
          svg,
          cards: cards.sort((a, b) => a.stage.i - b.stage.i || a.y - b.y),
          heads,
        };
      }

      const LV_EMPTY = 18;

      const cardCount = (m) => (m.real ?? m).nodes.length - (m.levels && m.target ? 1 : 0);

      function inVariant(m, id) {
        if (!id) return;
        const keep = (row) => !row.variants || several(row.variants).includes(id);
        m.nodes = m.nodes.filter((n) => (m.levels && n === m.target) || keep(n));
        m.links = m.links.filter((l) => keep(l) && m.nodes.includes(l.from) && m.nodes.includes(l.to));
        holdItems(m.nodes, m.links, m.itemById, m.stayCards, m.relay && listsItems(m));
      }

      function layoutLevels(m, width, P = profileOf(m)) {
        const t = m.target;
        const wide = width >= 640;
        const boxW = t ? (wide ? Math.max(200, Math.min(300, Math.round(width * 0.28))) : width) : 0;
        const bandW = t ? (wide ? width - boxW - 64 : width - 24) : width;
        const padX = P.gaps.lvPad + P.outset.x;
        const padY = P.gaps.lvPad + P.outset.y;
        const gapX = Math.max(2 * P.outset.x, P.gaps.lvGap + 2 * P.outset.x);
        const gapY = Math.max(2 * P.outset.y, P.gaps.lvGap + 2 * P.outset.y);
        const per = Math.max(1, Math.floor((bandW - 2 * padX + gapX) / (P.sizes.lvCard + gapX)));
        const cardW = (bandW - 2 * padX - (per - 1) * gapX) / per;
        for (const n of m.nodes) {
          n.lines = n === t ? [] : fit(n.label, Math.floor((cardW - (n.status ? 40 : 20)) / (7.6 * P.zoomSmall)), NAME_LINES);
          n.over = n === t || !n.subtitle ? [] : fit(n.subtitle, Math.floor((cardW - 20) / P.letters.flatSmall), SUB_LINES);
          n.toned = n === t ? [] : toneLines(m, n, cardW, P);
        }
        const cardH = P.sizes.lvCardH + Math.max(0, ...m.nodes.map((n) => Math.max(0, n.lines.length - 1) * P.pad.line + (Math.max(0, n.over.length - 1) + n.toned.length) * P.pad.nextLine));
        let y = 0;
        for (const [k, lane] of m.lanes.entries()) {
          lane.head = fit(`Level ${k + 1}: ${lane.label}`, Math.floor((bandW - 2 * P.gaps.lvPad) / (7 * P.zoomSmall)), 3);
          const headH = P.gaps.lvHead + (lane.head.length - 1) * 16 * P.zoomSmall;
          const list = m.nodes.filter((n) => n.lane === lane && n !== t).sort((a, b) => a.stage.i - b.stage.i || a.i - b.i);
          const rows = Math.ceil(list.length / per);
          list.forEach((n, k) => {
            const x = padX + (k % per) * (cardW + gapX);
            Object.assign(n, { x, y: y + headH + P.outset.y + Math.floor(k / per) * (cardH + gapY), w: cardW, h: cardH });
          });
          Object.assign(lane, { y, h: headH + (rows ? P.outset.y + rows * (cardH + gapY) - gapY : LV_EMPTY) + padY, empty: !rows });
          y += lane.h + 8;
        }
        const bandsH = y - 8;
        const arrivals = t ? [...new Set(m.links.filter((l) => l.to === t).map((l) => l.from))] : [];
        const title = t ? fit(t.label, Math.floor((boxW - 32) / (7.4 * P.zoomSmall)), 2 * NAME_LINES) : [];
        const said = arrivals.map((n) => fit(n.label, Math.floor((boxW - 44) / (7.2 * P.zoomSmall)), NAME_LINES));
        const listH = 46 + (Math.max(0, title.length - 1)) * P.pad.line + Math.max(1, d3.sum(said, (lines) => lines.length)) * 19 * P.zoomSmall + 12;
        const box = !t
          ? null
          : wide
            ? { x: width - boxW, y: 0, w: boxW, h: Math.max(bandsH, listH) }
            : { x: 0, y: bandsH + 40, w: width, h: listH };
        if (t) Object.assign(t, box);
        const H = !t ? bandsH : wide ? box.h : box.y + box.h;
        return { W: width, H, bandW, box, wide, arrivals, title, said, gapX, gapY };
      }

      function routeLevel(l, lv, P = PROFILE_DEFAULT) {
        const c = l.from;
        const { box, bandW, wide, gapX, gapY } = lv;
        const p0 = [c.x + c.w, c.y + c.h / 2];
        const gy = c.y + c.h + gapY / 2;
        const q1 = [c.x + c.w + gapX / 2, gy];
        const first = [p0, [q1[0], p0[1]], [q1[0], p0[1]], q1];
        if (wide) {
          const port = [box.x, l.port];
          return { segs: [first, straight(q1, [bandW, gy], P), bend([bandW, gy], port, P)] };
        }
        const x = bandW + 12;
        const top = box.y - 18;
        const port = [l.port, box.y];
        return {
          segs: [first, straight(q1, [x, gy], P), straight([x, gy], [x, top], P), [[x, top], [x, box.y - 4], [port[0], top + 4], port]],
        };
      }

      function lined(el, lines, x, y, pitch) {
        el.attr('x', x).attr('y', y);
        if (lines.length === 1) return el.text(lines[0]);
        lines.forEach((line, k) => {
          el.append('tspan').attr('x', x).attr('y', y + k * pitch).text(line);
        });
        return el;
      }

      function drawLevels(ctx, m, width, P = profileOf(m)) {
        const lv = layoutLevels(m, width, P);
        const { W, H, bandW, box, wide } = lv;
        const t = m.target;
        const svg = d3.create('svg').attr('role', 'group').attr('aria-label', name(m));
        const back = svg.append('g').attr('aria-hidden', 'true');
        m.lanes.forEach((lane, k) => {
          const g = back.append('g').attr('class', toneClass(lane.tone || 'accent'));
          g.append('rect').attr('class', 'v-sm-levelband').attr('x', 0).attr('y', lane.y).attr('width', bandW).attr('height', lane.h).attr('rx', rxOf(m, 'levelBand', lane.h));
          drawEdge(g, m, 0, lane.y, lane.h, 6, rxOf(m, 'levelBand', lane.h));
          g.append('text')
            .attr('class', 'v-sm-level')
            .attr('x', P.gaps.lvPad)
            .attr('y', lane.y + 20)
            .call((el) => lined(el, lane.head, P.gaps.lvPad, lane.y + 20, 16 * P.zoomSmall));
          if (lane.empty)
            g.append('text')
              .attr('class', 'v-sm-who')
              .attr('x', P.gaps.lvPad)
              .attr('y', lane.y + P.gaps.lvHead + (lane.head.length - 1) * 16 * P.zoomSmall + 12)
              .text(m.variant ? 'No cards in this variant' : 'No cards');
        });
        const into = m.links;
        into.sort((a, b) => (wide ? a.from.y - b.from.y || a.from.x - b.from.x : a.from.x - b.from.x || a.from.y - b.from.y));
        into.forEach((l, k) => {
          l.port = wide ? box.y + 42 + ((box.h - 58) * (k + 1)) / (into.length + 1) : box.x + 16 + ((box.w - 32) * (k + 1)) / (into.length + 1);
        });
        const links = svg.append('g').attr('aria-hidden', 'true');
        for (const l of into) drawLink(links, l, routeLevel(l, lv, P));

        const marks = m.nodes.filter((n) => n !== t);
        const cards = svg
          .append('g')
          .selectAll('g')
          .data(t ? [...marks, t] : marks)
          .join('g')
          .attr('data-card', (n) => n.id)
          .attr('data-part', (n) => (n === t ? null : 'card'))
          .attr('class', (n) => `v-sm-node sm-item ${toneClass(cardTone(n) || 'accent')}${n === t ? ' v-sm-targetbox' : ''}${apClass(m, n)}`);
        cards.each(function (n) {
          const c = d3.select(this);
          if (n === t) return;
          c.append('rect').attr('class', 'v-sm-card').attr('x', n.x).attr('y', n.y).attr('width', n.w).attr('height', n.h).attr('rx', rxOf(m, 'levelCard', n.h));
          drawTint(c, m, n, n, rxOf(m, 'levelCard', n.h));
          lined(c.append('text').attr('class', 'v-sm-lvname'), n.lines, n.x + 10, n.y + 20, P.pad.line);
          const under = n.y + 38 * P.zoomSmall + (n.lines.length - 1) * P.pad.line;
          if (n.over.length) lined(c.append('text').attr('class', 'v-sm-who'), n.over, n.x + 10, under, P.pad.nextLine);
          if (n.toned.length) lined(c.append('text').attr('class', 'v-sm-who v-sm-toneline'), n.toned, n.x + 10, under + n.over.length * P.pad.nextLine, P.pad.nextLine);
          if (n.status) {
            const st = m.statusLookup.get(n.status);
            const g = c.append('g').attr('class', statusLook(st));
            drawGlyph(g, st, n.x + n.w - 14, n.y + 15);
          }
        });
        m.arrivals = [];
        if (t) {
          const g = cards.filter((n) => n === t);
          g.append('rect').attr('class', 'v-sm-target').attr('x', box.x).attr('y', box.y).attr('width', box.w).attr('height', box.h).attr('rx', rxOf(m, 'target', box.h));
          drawTint(g, m, t, box, rxOf(m, 'target', box.h));
          lined(g.append('text').attr('class', 'v-sm-name'), lv.title, box.x + 16, box.y + 24, P.pad.line);
          let at19 = box.y + 52 + (lv.title.length - 1) * P.pad.line;
          lv.arrivals.forEach((n, k) => {
            const at = d3.min(into.filter((l) => l.from === n), (l) => l.at) ?? null;
            const line = lined(g.append('text').attr('class', 'v-sm-arrived'), lv.said[k].map((words, j) => (j ? words : `✓ ${words}`)), box.x + 16, at19, 19 * P.zoomSmall);
            at19 += lv.said[k].length * 19 * P.zoomSmall;
            m.arrivals.push({ el: line.node(), at });
          });
          if (!lv.arrivals.length)
            g.append('text').attr('class', 'v-sm-who').attr('x', box.x + 16).attr('y', box.y + 52).text('Nothing links into it yet.');
        }
        svg.append('g').attr('class', 'v-sm-dots').attr('aria-hidden', 'true');
        svg.attr('viewBox', `0 0 ${W} ${H}`).attr('width', W).style('width', `${W}px`);
        const order = (a, b) => (a === t) - (b === t) || a.lane.i - b.lane.i || a.y - b.y || a.x - b.x;
        return { names: d3.create('svg').attr('aria-hidden', 'true').attr('width', 0), svg, cards: cards.sort(order), heads: d3.selectAll([]) };
      }

      function variantSwitch(ctx, m) {
        const host = ctx.select('.v-sm-variants');
        if (!host) return;
        const place = ctx.state;
        const active = ctx.root.ownerDocument.activeElement;
        const was = host.contains(active) ? active.dataset.variant : undefined;
        const wantFocus = place.variantFocus ?? was;
        place.variantFocus = undefined;
        host.replaceChildren();
        if (!m.variants.length) return;
        host.append(Object.assign(document.createElement('span'), { className: 'sm-count', textContent: 'Variant' }));
        for (const v of m.variants) {
          const b = Object.assign(document.createElement('button'), { type: 'button', className: 'sm-btn', textContent: v.label });
          b.dataset.variant = v.id;
          b.setAttribute('aria-pressed', String(v.id === m.variant));
          b.addEventListener('click', (e) => {
            e.stopPropagation();
            if (v.id === m.variant) return;
            place.variant = v.id;
            place.variantBy = { by: 'reader', via: e.detail === 0 ? 'key' : 'click' };
            place.variantFocus = v.id;
            ctx.redraw();
          });
          host.append(b);
          if (wantFocus === v.id) b.focus({ preventScroll: true });
        }
        if (cardCount(m) < m.allCards) {
          const note = `Showing ${cardCount(m)} of ${m.allCards} cards. The written text still covers all ${m.allCards}.`;
          host.append(Object.assign(document.createElement('span'), { className: 'sm-count v-sm-varnote', textContent: note }));
        }
      }

      const fmtDay = (date) =>
        date ? new Date(`${date}T00:00:00Z`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', timeZone: 'UTC' }) : '';

      function drawDates(ctx, m, width) {
        const box = ctx.select('.v-sm-picture');
        box.classList.add('v-sm-table');
        box.style.setProperty('--lane-w', `${width <= 560 ? 104 : 150}px`);
        const laneW = width <= 560 ? 104 : 150;
        const inner = box.clientWidth || width - 2;
        const whole = Math.max(1, Math.floor((inner - laneW) / 120));
        const dayW = (inner - laneW) / Math.min(whole, m.stages.length);
        const table = d3
          .create('table')
          .attr('class', 'v-sm-dates')
          .attr('aria-label', name(m))
          .style('--lane-w', `${laneW}px`)
          .style('--days', m.stages.length)
          .style('--day-w', `${dayW}px`);
        const head = table.append('thead').append('tr');
        head.append('th').attr('scope', 'col').attr('class', 'v-sm-rowhead').text('Lane');
        const heads = head
          .selectAll('th.v-sm-colhead')
          .data(m.stages)
          .join('th')
          .attr('scope', 'col')
          .attr('class', 'v-sm-colhead')
          .attr('data-col', (s) => s.id)
          .append(m.panel ? 'button' : 'span')
          .attr('class', 'v-sm-head')
          .attr('data-stage', (s) => s.id)
          .attr('data-part', 'stage-header');
        if (m.panel) heads.attr('type', 'button').attr('aria-pressed', 'false');
        heads.append('span').text((s) => s.label);
        heads.filter((s) => text(s.subtitle)).append('small').attr('class', 'v-sm-stagesub').text((s) => text(s.subtitle));
        heads.filter((s) => s.date).append('small').text((s) => fmtDay(s.date));
        heads.filter((s) => s.flag).append((s) => {
          const el = toneChip(s.flag, { tone: s.tone || FLAG_TONE });
          el.dataset.part = 'badge';
          return el;
        });
        const body = table.append('tbody');
        const chips = [];
        m.lanes.forEach((lane, k) => {
          const tr = body.append('tr');
          const name = tr.append('th').attr('scope', 'row').attr('class', `v-sm-rowhead ${toneClass(lane.tone || 'accent')}`);
          name.append('span').attr('class', 'v-sm-num').text(String(k + 1).padStart(2, '0'));
          name.append('span').text(lane.label);
          for (const s of m.stages) {
            const td = tr.append('td').attr('data-col', s.id);
            const here = m.nodes.filter((n) => n.lane === lane && n.stage === s);
            if (!here.length) td.append('span').attr('class', 'v-sm-none').attr('aria-hidden', 'true').text('–');
            const boxes = new Map();
            const order = (n) => (n.zone ? m.zones.indexOf(n.zone) : m.zones.length);
            for (const n of [...here].sort((a, b) => order(a) - order(b))) {
              if (n.zone && !boxes.has(n.zone)) {
                const box = td.append('div').attr('class', n.zone.tone ? `v-sm-zonecell v-sm-toned ${toneClass(n.zone.tone)}` : 'v-sm-zonecell');
                box.append('span').attr('class', 'v-sm-zonename').text(n.zone.label);
                boxes.set(n.zone, box);
              }
              const st = n.status ? m.statusLookup.get(n.status) : null;
              const look = st ? statusLook(st) : toneClass(cardTone(n) || 'accent');
              const chip = (boxes.get(n.zone) ?? td)
                .append('span')
                .datum(n)
                .attr('data-card', n.id)
                .attr('data-part', 'card')
                .attr('class', `v-sm-chip sm-item ${look}${n.milestone ? ' v-sm-mile' : ''}${apClass(m, n)}`);
              if (n.status) {
                const svg = chip.append('svg').attr('viewBox', '-5 -5 10 10').attr('aria-hidden', 'true');
                drawGlyph(svg, st, 0, 0);
              }
              const words = st?.isDot ? chip.append('span').attr('class', 'v-sm-chipbody') : chip;
              words.append('span').attr('class', 'v-sm-chiptext').text(n.label);
              if (st?.isDot) words.append('span').attr('class', 'v-sm-chipword').text(st.label);
              if (toneOnCards(m) && toneWord(m, n)) chip.append('span').attr('class', 'v-sm-toneword').text(toneWord(m, n));
              washHtml(chip.node(), m, n);
              chips.push(chip.node());
            }
          }
        });
        return { names: d3.create('svg').attr('aria-hidden', 'true').attr('width', 0), svg: table, cards: d3.selectAll(chips), heads };
      }

      function lineSet(spec, last) {
        const out = new Set();
        for (const part of String(spec || '').split(',')) {
          const [a, b = a] = part.split('-').map((s) => Number(s.trim()));
          if (!Number.isInteger(a) || !Number.isInteger(b)) continue;
          for (let k = Math.max(1, Math.min(a, b)); k <= Math.min(last, Math.max(a, b)); k++) out.add(k);
        }
        return out;
      }

      function writePanel(ctx, m, entry) {
        const q = ctx.select;
        q('.v-sm-panel').hidden = !m.panel || m.hosted.has('stage') || (!entry && m.levels);
        q('.v-sm-kicker').textContent = entry ? entry.overline || '' : '';
        q('.v-sm-ptitle').textContent = entry ? entry.label || entry.title : 'Choose a stage';
        if (entry?.flag) q('.v-sm-ptitle').append(' ', toneChip(entry.flag, { tone: entry.tone || FLAG_TONE }));
        stagemap.markdown(
          q('.v-sm-ptext'),
          entry ? (entry.text ?? null) : `Choose a stage in the picture${m.player && !m.hosted.has('moments') ? ', or a moment below it,' : ''} to see what happens there.`,
          { field: entry ? (entry.textField ?? 'stages.text') : null, id: entry?.id ?? null },
        );
        const file = q('.v-sm-file');
        const code = entry?.snippet;
        file.hidden = !code;
        q('.v-sm-panel').classList.toggle('v-sm-two', Boolean(code));
        if (!code) return;
        const lines = code.split('\n');
        const marked = lineSet(entry.snippet_lines, lines.length);
        q('.v-sm-fname').textContent = entry.snippet_title || 'Snippet';
        q('.v-sm-fnote').textContent = marked.size
          ? `Marked lines: ${String(entry.snippet_lines).replace(/\s*-\s*/g, ' to ')}.`
          : '';
        q('.v-sm-code').setAttribute('aria-label', entry.snippet_title || 'Snippet');
        q('.v-sm-code code').replaceChildren(
          ...lines.map((line, k) => {
            const span = document.createElement('span');
            span.dataset.n = k + 1;
            span.textContent = line || ' ';
            if (marked.has(k + 1)) span.className = 'v-sm-hl';
            return span;
          }),
        );
      }

      function tieScroll(ctx, names, picture) {
        names.scrollLeft = picture.scrollLeft;
        for (const [from, to] of [
          [picture, names],
          [names, picture],
        ]) {
          const follow = () => {
            to.scrollLeft = from.scrollLeft;
          };
          from.addEventListener('scroll', follow, { passive: true });
          ctx.cleanup(() => from.removeEventListener('scroll', follow));
        }
      }

      function reveal(ctx, id) {
        const box = ctx.select('.v-sm-picture');
        const head = [...box.querySelectorAll('.v-sm-head')].find((el) => el.dataset.stage === id);
        if (!head) return;
        if (!ctx.select('.v-sm-frame')?.classList.contains('v-sm-portrait')) {
          ui.reveal(box, head);
          return;
        }
        const host = scrollHost(ctx, true);
        if (!host) return;
        const view = host.getBoundingClientRect();
        const top = view.top + host.clientTop + (ctx.select('.v-sm-lanes')?.offsetHeight ?? 0);
        const bottom = view.top + host.clientTop + host.clientHeight;
        const row = head.getBoundingClientRect();
        let by = 0;
        if (row.height > bottom - top || row.top < top) by = row.top - top;
        else if (row.bottom > bottom) by = row.bottom - bottom;
        if (Math.abs(by) < 1) return;
        const smooth = !stagemap.reducedMotion() && motionDuration(ctx.root) > 0;
        host.scrollTo({ top: host.scrollTop + by, behavior: smooth ? 'smooth' : 'auto' });
      }

      const STAGE_RECORD = [['overline', 'kicker'], ['text', 'text'], ['flag', 'flag'], ['tone', 'tone'], ['snippet_title', 'file'], ['snippet', 'code'], ['snippet_lines', 'highlight']];
      const stageDetails = (s) => {
        const out = { title: s.label };
        for (const [field, key] of STAGE_RECORD) if (given(s, field)) out[key] = field === 'tone' ? kitTone(s.tone) : s[field];
        return out;
      };

      function selections(ctx) {
        ctx.state.selected ??= { card: null, stage: null };
        const told = ctx.state.selected;
        const now = { ...told };
        const changed = new Map();
        let held = 0;
        const pickShape = (kind, one, was = null) => {
          const stage = kind === 'stage';
          return {
            kind: kind === 'card' ? (one?.kind ?? was ?? 'card') : kind,
            id: stage ? null : (one?.id ?? null),
            ids: stage ? [] : [...(one?.ids ?? [])],
            stage: stage ? (one?.id ?? null) : null,
            items: stage ? [] : [...(one?.items ?? [])],
            links: stage ? [] : [...(one?.links ?? [])],
          };
        };
        const say = (kind, one, by, still = null, from = null, via = null, was = null) => {
          const record = pickShape(kind, one, was);
          ctx.emit('stagemap:select', {
            kind: record.kind,
            id: record.id,
            ids: record.ids,
            stage: record.stage,
            items: record.items,
            links: record.links,
            from,
            label: one?.details?.title ?? null,
            details: outward(one?.details),
            about: null,
            still: still && { ...still, details: outward(still.details) },
            by,
            via,
          });
        };
        const flush = () => {
          if (held > 0) held--;
          if (held > 0) return;
          const said = [...changed];
          changed.clear();
          Object.assign(told, now);
          if (said.length === 2 && !now.card && !now.stage) {
            const first = said.find(([kind]) => kind === 'card') ?? said[0];
            say('all', null, said[0][1].by, null, first[1].from, said[0][1].via);
            return;
          }
          for (const [kind, { by, via, from, was }] of said) {
            const other = kind === 'card' ? 'stage' : 'card';
            const stays = !now[kind] && now[other] ? { ...pickShape(other, now[other]), details: now[other].details } : null;
            say(kind, now[kind], by, stays, from, via, was);
          }
        };
        const differs = (a, b) => a.kind !== b.kind || a.id !== b.id || JSON.stringify([a.details, a.ids, a.items, a.links]) !== JSON.stringify([b.details, b.ids, b.items, b.links]);
        const leadOf = (one) => (one?.kind === 'item' ? (one.items[0] ?? null) : one?.kind === 'link' ? (one.links[0] ?? null) : (one?.id ?? null));
        const set = (kind, one, by, via = null) => {
          const before = changed.get(kind);
          changed.set(kind, { by, via, from: before?.from ?? leadOf(now[kind]), was: before?.was ?? now[kind]?.kind ?? null });
          now[kind] = one;
          if (!held) flush();
        };
        return {
          now,
          flush,
          hold() {
            held++;
          },
          set,
          sync(kind, one, by = 'data', via = null) {
            const was = now[kind];
            if (!one && !was) return;
            if (!one || (was && differs(was, one))) set(kind, one, by, via);
            else now[kind] = one;
          },
        };
      }

      function stageButtons(ctx, m, buttons, refresh, resting, said, letGoAll, stagePick) {
        const place = ctx.state;
        const paint = () => {
          const chosen = stagePick.value;
          const rest = chosen ? null : resting();
          const id = chosen || rest?.id || null;
          ctx.select('.v-sm-body').classList.toggle('v-sm-reading', Boolean(chosen));
          for (const b of buttons.nodes()) b.setAttribute('aria-pressed', String(b.dataset.stage === id));
          for (const el of ctx.select('.v-sm-picture').querySelectorAll('[data-col]'))
            el.classList.toggle('v-sm-on', el.dataset.col === id);
          const stage = m.stages.find((s) => s.id === id);
          writePanel(ctx, m, (chosen ? null : rest?.entry) || stage || null);
          refresh();
        };
        const show = (chosen, by = 'reader', via = null) => {
          said.hold();
          if (chosen) stagePick.set(chosen, { by, via });
          else stagePick.clear({ by, via });
          paint();
          said.flush();
        };
        const choose = (id, by, via = null) => {
          show(id, by, via);
          if (id) reveal(ctx, id);
        };
        const again = (s) => stagePick.value === s.id;
        buttons
          .on('click', (e, s) => {
            const via = e.detail === 0 ? 'key' : 'click';
            if (again(s)) letGoAll(via);
            else choose(s.id, 'reader', via);
          })
          .on('keydown', (e, s) => {
            if ((e.key === 'Enter' || e.key === ' ') && e.currentTarget.tagName !== 'BUTTON') {
              e.preventDefault();
              if (again(s)) letGoAll('key');
              else choose(s.id, 'reader', 'key');
            }
          });
        const panel = ctx.select('.v-sm-panel');
        ctx.outside((e) => {
          if (buttons.nodes().some((b) => b.contains(e.target))) {
            if (place.cardPick.values.length) paint();
            return;
          }
          if (m.o.outside_click === 'keep' && !ctx.root.contains(e.target)) return;
          if (onHostControl(ctx.root, e)) return;
          if (stagePick.value === null || panel.contains(e.target)) return;
          if (ctx.root.contains(e.target) && e.target.closest('.sm-item, .v-sm-foldbtn, .v-sm-tools, .v-sm-steps, .v-sm-caption, .v-sm-picks, .v-sm-linkpick')) return;
          show(null, 'reader', e.detail === 0 ? 'key' : 'click');
        });
        ctx.cleanup(() => {
          place.stageFocus = buttons.nodes().find((b) => b === document.activeElement)?.dataset.stage;
        });
        paint();
        const back = buttons.nodes().find((b) => b.dataset.stage === place.stageFocus);
        place.stageFocus = undefined;
        back?.focus({ preventScroll: true });
        return { show, choose, paint };
      }

      const stepEntry = (s) =>
        s.stage
          ? { ...s.stage, overline: s.overline || s.stage.overline, ...(s.snippet ? { snippet_title: s.snippet_title, snippet: s.snippet, snippet_lines: s.snippet_lines } : {}) }
          : {
              id: s.id,
              textField: 'moments.text',
              overline: s.overline,
              title: s.label,
              text: s.text,
              snippet_title: s.snippet_title,
              snippet: s.snippet,
              snippet_lines: s.snippet_lines,
            };

      function changesAt(m, i) {
        const was = new Map(fold(m.source, i - 1).nodes.map((n) => [n.id, n]));
        const here = new Set((m.real ?? m).nodes.map((n) => n.id));
        const stage = (id) => m.stages.find((x) => x.id === id)?.label ?? id;
        const list = (words) => (words.length > 1 ? `${words.slice(0, -1).join(', ')} and ${words.at(-1)}` : words[0]);
        const said = [];
        for (const n of fold(m.source, i).nodes) {
          const before = was.get(n.id);
          const gone = n.hidden === true;
          if (!before || (gone && before.hidden === true) || (!gone && !here.has(n.id))) continue;
          const parts = gone ? ['hidden'] : [];
          if (!gone && before.hidden === true) parts.push('shown again');
          if (!gone && n.status !== before.status && n.status) parts.push(`now ${m.word(n.status)}`);
          if (!gone && n.stage !== before.stage) parts.push(`moved to ${stage(n.stage)}`);
          if (parts.length) said.push(`${n.label}, ${list(parts)}`);
        }
        return said.length ? ` Changed: ${said.join('; ')}.` : '';
      }

      function holdMoment(ctx, id, by, via = null) {
        const from = ctx.state.moment ?? null;
        if (id === from) return;
        ctx.state.moment = id;
        ctx.emit('stagemap:moment', { moment: id, from, by, via });
      }

      const PLAYER_WORDS = Object.freeze({ back: 'Back', next: 'Next', reset: 'Back to the start', count: { one: '{n} moment', other: '{n} moments' }, place: 'Moment {at} of {n}' });
      function steps(ctx, m, cards, stages) {
        const dots = ctx.select('.v-sm-dots');
        const pressed = (e) => {
          ctx.state.momentVia = e.detail === 0 ? 'key' : 'click';
        };
        for (const part of ['.v-sm-tools', '.v-sm-steps']) {
          const el = ctx.select(part);
          el.addEventListener('click', pressed, true);
          ctx.cleanup(() => el.removeEventListener('click', pressed, true));
        }
        return ui.player(ctx, {
          controls: ctx.select('.v-sm-tools'),
          caption: ctx.select('.v-sm-caption'),
          list: ctx.select('.v-sm-steps'),
          steps: m.steps.map((s) => ({ ...s, title: s.label })),
          intro: m.o.intro ?? 'Press Play to start, or choose a moment in the list to jump there.',
          words: PLAYER_WORDS,
          field: util.rows(m.source.moments).length ? 'moments.text' : 'stages.text',
          motion: !isOff(m.o, 'motion'),
          onStep(i, wanted) {
            if (!wanted.again) {
              holdMoment(ctx, m.steps[i]?.id ?? null, 'reader', ctx.state.momentVia ?? null);
              ctx.state.momentVia = null;
            }
            const asked = wanted.again ? ctx.state.stepAsked : undefined;
            if (wanted.again) ctx.state.stepAsked = undefined;
            const { animate, again } = asked ?? wanted;
            if (!again && fold(m.source, i).sig !== ctx.state.foldSig) {
              ctx.state.stepAsked = { animate, again: false };
              if (animate && i >= 0 && !stagemap.reducedMotion()) {
                const boxes = new Map();
                cards.each(function (n) {
                  if (n?.id != null) boxes.set(String(n.id), this.getBoundingClientRect());
                });
                ctx.state.cardBoxes = boxes;
              } else {
                delete ctx.state.cardBoxes;
              }
              if (!ctx.state.stepWaiting) {
                ctx.state.stepWaiting = true;
                queueMicrotask(() => {
                  ctx.state.stepWaiting = false;
                  ctx.redraw();
                });
              }
              return;
            }
            const s = m.steps[i];
            const arriving = new Set((m.every || m.links).filter((l) => playsAt(l, i)).map((l) => l.to));
            for (const n of m.nodes) if (n.pill) for (const x of n.inside ?? []) if (playsAt(x, i)) arriving.add(m.real?.pillOf?.get(x.to) ?? n);
            const now = !s ? [] : m.nodes.filter((n) => (arriving.size ? arriving.has(n) : n.stage === s.stage));
            const names = now.map((n) => n.label).join(', ');
            ctx.select('.v-sm-summary').textContent =
              m.summary +
              (s ? ` Showing moment ${i + 1} of ${m.steps.length}: ${s.label}${names ? `; now: ${names}` : ''}.${changesAt(m, i)}` : '');
            if (s && names) {
              ctx.select('.v-sm-caption').append(Object.assign(document.createElement('p'), { className: 'v-sm-nowline', textContent: `Now: ${names}` }));
            }
            cards.each(function (n) {
              if (n.block) {
                for (const r of n.rows) r.el.classList.toggle('v-sm-later', Boolean(s) && r.link !== null && r.link.at !== null && r.link.at > i);
                return;
              }
              this.classList.toggle('v-sm-later', Boolean(s) && n.stage.i > s.reach);
              this.classList.toggle('v-sm-now', now.includes(n));
            });
            for (const l of m.links) {
              const reveal = m.lit(l) || (m.shown ? touches(m, l, m.shown) : Boolean(s) && playsAt(l, i));
              for (const el of ownParts(l)) {
                el.classList.toggle('v-sm-later', Boolean(s) && l.at !== null && l.at > i);
                if (l.kind.quiet) el.classList.toggle('v-sm-quiet', !reveal);
              }
            }
            for (const b of m.bundles ?? []) {
              const reveal =
                b.links.some(m.lit) || (m.shown ? b.links.some((l) => touches(m, l, m.shown)) : Boolean(s) && b.links.some((l) => playsAt(l, i)));
              for (const el of b.parts) {
                el.classList.toggle('v-sm-later', Boolean(s) && b.links.every((l) => l.at !== null && l.at > i));
                if (b.kind.quiet) el.classList.toggle('v-sm-quiet', !reveal);
              }
            }
            for (const a of m.arrivals || []) {
              a.el.classList.toggle('v-sm-later', Boolean(s) && a.at !== null && a.at > i);
            }
            dots?.replaceChildren();
            flowSync(ctx, m);
            if (!again) {
              stages?.paint();
              if (s?.stage) reveal(ctx, s.stage.id);
            }
            m.stepped?.();
            m.paintRows?.(i);
            if (!s) return;
            m.links
              .filter((l) => playsAt(l, i) && l.d)
              .forEach((l, k) => {
                const dot = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
                const tone = linkTone(l);
                dot.setAttribute('class', `v-sm-dot${tone ? ` ${toneClass(tone)}` : ''}`);
                dot.setAttribute('r', 4.5);
                dots.append(dot);
                ui.travel(dot, l.d, { animate, delay: k * 0.12 });
              });
          },
        });
      }

      const LENS_PILLS = 8;
      function toggle(m, group, id, ...parts) {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'v-sm-legbtn';
        Object.assign(b.dataset, { group, id, fk: `${group}:${id}` });
        b.setAttribute('aria-pressed', 'false');
        b.append(...parts);
        b.addEventListener('click', (e) => {
          const f = m.filter;
          const column = text(m.o.focus_column);
          const flip = (list) => (list.includes(id) ? list.filter((x) => x !== id) : [...list, id]);
          const next = group === 'values' ? { ...f, column, values: f.column === column ? flip(f.values) : [id] } : { ...f, [group]: flip(f[group]) };
          m.setFilter(settle(next, m), 'reader', e.detail === 0 ? 'key' : 'click');
        });
        return b;
      }

      function statusChip(st) {
        const chip = document.createElement('span');
        chip.className = `v-sm-chip ${statusLook(st)}`;
        chip.dataset.part = 'chip';
        const svg = d3.create('svg').attr('viewBox', '-5 -5 10 10').attr('aria-hidden', 'true');
        drawGlyph(svg, st, 0, 0);
        chip.append(svg.node(), st.label);
        return chip;
      }

      function measured(root) {
        const seen = new Map();
        return (text, name) => {
          const key = `${name}\n${text}`;
          if (!seen.has(key)) {
            const ns = 'http://www.w3.org/2000/svg';
            const svg = root.ownerDocument.createElementNS(ns, 'svg');
            const one = root.ownerDocument.createElementNS(ns, 'text');
            svg.setAttribute('aria-hidden', 'true');
            svg.setAttribute('data-stagemap-probe', '');
            svg.setAttribute('style', 'position:absolute;visibility:hidden;width:0;height:0;overflow:hidden');
            one.setAttribute('class', name);
            one.textContent = text;
            svg.append(one);
            root.append(svg);
            seen.set(key, one.getComputedTextLength() || text.length * 7);
            svg.remove();
          }
          return seen.get(key);
        };
      }

      function paintRows(m, cards, rowAt, at, named) {
        cards.each(function (n) {
          if (n.block) {
            const heard = [];
            for (const el of this.querySelectorAll('.v-sm-bnote')) {
              const { note, status } = rowAt(el.dataset.card, el.dataset.item, at);
              const word = status ? m.word(status) : '';
              el.textContent = [word, note].filter(Boolean).join(', ');
              if (el.textContent) heard.push(`${m.nodes.find((x) => String(x.id) === el.dataset.card)?.label ?? el.dataset.card}: ${el.textContent}`);
            }
            const was = this.getAttribute('aria-label') ?? '';
            const base = this.sayHeard && was.endsWith(this.sayHeard) ? was.slice(0, -this.sayHeard.length) : was;
            this.sayHeard = heard.length ? ` ${heard.join('. ')}.` : '';
            if (was || this.sayHeard) this.setAttribute('aria-label', base + this.sayHeard);
            return;
          }
          if (!n.plan) return;
          const said = [];
          for (const el of this.querySelectorAll('.v-sm-row')) {
            const id = el.getAttribute('data-row');
            const { note, status, tone } = rowAt(String(n.id), id, at);
            const st = status ? m.statusLookup.get(status) : null;
            const mark = d3.select(el).select('.v-sm-rowmark');
            mark.attr('class', `v-sm-rowmark${st ? ` ${statusLook(st)}` : ''}`).selectAll('*').remove();
            drawGlyph(mark, st);
            const words = el.querySelector('.v-sm-rownote');
            words.setAttribute('class', `v-sm-rownote${tone ? ` ${toneClass(tone)} v-sm-toned` : ''}`);
            const lines = note ? wrapTo(note, Number(words.getAttribute('data-room')), (s) => m.textWidth(s, words.getAttribute('class'))) : [];
            words.replaceChildren(
              ...lines.map((one, k) => {
                const span = document.createElementNS('http://www.w3.org/2000/svg', 'tspan');
                span.setAttribute('x', words.getAttribute('x'));
                span.setAttribute('y', Number(words.getAttribute('y')) + k * m.profile.rows.line);
                span.textContent = one;
                return span;
              }),
            );
            said.push([m.itemById.get(id).label, st ? st.label || m.word(status) : '', note].filter(Boolean).join(', '));
          }
          const base = named.get(this);
          if (base !== undefined) this.setAttribute('aria-label', [base, ...said, n.plan.hidden ? sayWord('moreItems', { n: n.plan.hidden }) : ''].filter(Boolean).join('. '));
        });
      }

      function placeKey(ctx, m) {
        const key = ctx.select('.v-sm-legend');
        const main = ctx.select('.v-sm-main');
        const below = lookOf(m).key === 'below';
        if (below && main.lastElementChild !== key) main.append(key);
        else if (!below && key.parentElement === main) ctx.select('.v-sm-filter').before(key);
        main.classList.toggle('v-sm-keyed', below);
        ctx.root.classList.toggle('v-sm-open', lookOf(m).frame === 'open');
        ctx.root.classList.toggle('v-sm-lift', lookOf(m).states === 'lift');
      }
      function legend(ctx, m) {
        placeKey(ctx, m);
        const list = ctx.select('.v-sm-legend');
        list.replaceChildren();
        if (m.o.legend === false) return;
        const entry = (node) => {
          const li = document.createElement('li');
          li.append(node);
          list.append(li);
        };
        const inUse = m.statuses.filter((st) => m.nodes.some((n) => n.status === st.id));
        const toneKey = () => {
          for (const [tone, word] of Object.entries(m.o.tone_labels ?? {})) {
            const li = document.createElement('li');
            li.className = `v-sm-tonekey ${toneClass(tone)}`;
            li.append(Object.assign(document.createElement('span'), { className: 'v-sm-toneswatch' }), word);
            li.firstChild.dataset.tone = kitTone(tone);
            list.append(li);
          }
        };
        const zoneKey = () => {
          for (const z of m.zones) {
            const li = document.createElement('li');
            li.className = z.tone ? `v-sm-toned ${toneClass(z.tone)}` : '';
            const s = d3.create('svg').attr('viewBox', '0 -6 30 12').attr('aria-hidden', 'true');
            s.append('rect').attr('class', 'v-sm-zone v-sm-swatch').attr('x', 2).attr('y', -5).attr('width', 26).attr('height', 10).attr('rx', rxOf(m, 'swatch'));
            li.append(s.node(), z.label);
            list.append(li);
          }
        };
        if (m.dates) {
          for (const st of inUse) entry(toggle(m, 'statuses', st.id, statusChip(st)));
          if (m.nodes.some((n) => n.milestone)) {
            const li = document.createElement('li');
            const mile = Object.assign(document.createElement('span'), { className: `v-sm-chip ${toneClass('accent')} v-sm-mile`, textContent: 'Milestone' });
            mile.dataset.part = 'chip';
            li.append(mile);
            list.append(li);
          }
          toneKey();
          zoneKey();
          return;
        }
        const used = [...new Set(m.links.map((l) => l.kind))].sort((a, b) => (a.i ?? -1) - (b.i ?? -1));
        const colourNote = (end) => (end === 'from' ? 'colour from its start card' : 'colour from its end card');
        const once = lookOf(m).note === 'once' ? COLOUR_FROM : [];
        const shared = once.map((end) => [end, used.filter((k) => k.colour_from === end)]).filter(([, kinds]) => kinds.length > 1);
        for (const k of used) {
          const li = document.createElement('li');
          if (!k.colour_from && k.tone) li.className = toneClass(k.tone);
          const s = d3.create('svg').attr('viewBox', '0 -6 30 12').attr('aria-hidden', 'true');
          const run = END_MARKS[k.end].run;
          s.append('path').attr('class', `v-sm-link v-sm-${k.line}${k.strong ? ' v-sm-strongline' : ''}`).attr('d', `M1,0H${run}`);
          if (k.line === 'double') for (const y of [-1.7, 1.7]) s.append('path').attr('class', `v-sm-rail${k.strong ? ' v-sm-strongline' : ''}`).attr('d', `M1,${y}H${run}`);
          END_MARKS[k.end].key?.(s);
          const label = k.colour_from && !shared.some(([end]) => end === k.colour_from) ? `${k.label} (${colourNote(k.colour_from)})` : k.label;
          if (k.id && !k.quiet) li.append(toggle(m, 'kinds', k.id, s.node(), label));
          else li.append(s.node(), label);
          list.append(li);
        }
        for (const [end, kinds] of shared) {
          const who = kinds.length === used.length ? 'Every link' : kinds.map((k) => k.label).join(', ');
          list.append(Object.assign(document.createElement('li'), { className: 'v-sm-keynote', textContent: `${who}: ${colourNote(end)}` }));
        }
        if (inUse.length > 1) for (const st of inUse) entry(toggle(m, 'statuses', st.id, statusChip(st)));
        toneKey();
        zoneKey();
      }

      function visitKey(ctx, m, visits) {
        const list = ctx.select('.v-sm-legend');
        if (m.o.legend === false || !visits) return;
        const entry = (samples, words, extra = '') => {
          const li = document.createElement('li');
          li.className = `v-sm-keyvisit${extra}`;
          for (const [kind, text] of samples) {
            const mark = Object.assign(document.createElement('span'), { className: `v-sm-keymark${kind ? ` v-sm-${kind}` : ''}`, textContent: text });
            mark.setAttribute('aria-hidden', 'true');
            li.append(mark);
          }
          li.append(words);
          list.append(li);
        };
        const item = String(m.itemById.get(m.itemPick)?.label ?? m.itemPick);
        entry([[null, '1'], [null, ['2', '6'].join(VISIT_JOIN)]], sayWord('keyVisits', { item }));
        if (m.nodes.some((n) => n.listed && !n.bare && !n.pill && !n.block)) entry([['keycount', '2']], sayWord('keyCount'));
        list.hidden = false;
      }

      function filterBar(ctx, m) {
        const bar = ctx.select('.v-sm-filter');
        bar.replaceChildren();
        const field = text(m.o.focus_column);
        const found = lensValues(m, field);
        if (found.length <= LENS_PILLS && found.length) {
          const lens = Object.assign(document.createElement('div'), { className: 'v-sm-lens' });
          lens.setAttribute('role', 'group');
          lens.setAttribute('aria-label', field);
          lens.append(Object.assign(document.createElement('span'), { className: 'v-sm-lensname', textContent: field }), ...found.map((v) => toggle(m, 'values', v, v)));
          bar.append(lens);
        } else if (found.length) {
          const lens = Object.assign(document.createElement('label'), { className: 'v-sm-lens' });
          const pick = Object.assign(document.createElement('select'), { className: 'v-sm-lensselect' });
          pick.dataset.fk = 'lens';
          pick.append(new Option('All', ''), ...found.map((v) => new Option(v, v)), Object.assign(new Option('Several', ''), { hidden: true, disabled: true }));
          pick.lastChild.dataset.several = '';
          pick.addEventListener('change', () => m.setFilter(settle({ ...m.filter, column: field, values: pick.value ? [pick.value] : [] }, m), 'reader'));
          lens.append(Object.assign(document.createElement('span'), { className: 'v-sm-lensname', textContent: field }), pick);
          bar.append(lens);
        }
        const home = ctx.select('.v-sm-legend').querySelector('.v-sm-legbtn') ? ctx.select('.v-sm-legend') : bar.querySelector('.v-sm-lens') ? bar : null;
        if (!home) return;
        const all = Object.assign(document.createElement('button'), { type: 'button', className: 'sm-btn v-sm-showall v-sm-away', textContent: 'Show all' });
        all.dataset.fk = 'all';
        all.addEventListener('click', (e) => {
          m.setFilter(noFilter(), 'reader', e.detail === 0 ? 'key' : 'click');
          ctx.root.querySelector('.v-sm-legbtn, .v-sm-lensselect')?.focus({ preventScroll: true });
        });
        if (home === bar) bar.append(all);
        else {
          const li = document.createElement('li');
          li.append(all);
          home.append(li);
        }
      }

      function unchanged(m, measure) {
        const held = [m, ...m.nodes, ...m.stages, ...m.lanes, ...m.links, ...m.zones].filter((o) => o && typeof o === 'object').map((o) => [o, { ...o }]);
        try {
          return measure();
        } finally {
          for (const [o, was] of held) {
            for (const k of Object.keys(o)) if (!(k in was)) delete o[k];
            Object.assign(o, was);
          }
        }
      }

      function widthNeed(m, width, P = profileOf(m)) {
        if (m.levels) return 900;
        if (m.dates) return 150 + m.stages.length * 120;
        if (m.relay) return relayNeed(m, Number.POSITIVE_INFINITY, P).need;
        const F = frameOf(m, P, width);
        const base = gridNeed(m, width, P, F);
        let room = null;
        if (F.bounded === 'along' && m.nodes.length && m.links.some((l) => l.label && !l.offLine)) {
          const cached = m.gridRoom;
          if (cached && cached.P === P && cached.orientation === F.orientation && cached.cols.every((c, i) => c === base.cols[i])) {
            room = cached.room;
          } else {
            const at = Number.isFinite(width) ? Math.max(width, base.need) : base.need;
            room = unchanged(m, () => routeGrid(m, at, P, F)).room;
            if (!Number.isFinite(width)) m.gridRoom = { room, cols: base.cols, P, orientation: F.orientation };
          }
        }
        return room ? gridNeed(m, width, P, F, room).need : base.need;
      }

      const sizeOf = (m, P = profileOf(m)) => {
        const stack_below = m.levels || m.dates || (m.relay && !relayRows(m).length) ? null : STACK_BELOW;
        return { needs: widthNeed(m, Number.POSITIVE_INFINITY, P) + (m.dates ? 2 : 0), stack_below };
      };

      function visible(d, host) {
        const nodes = host.apply(d.nodes);
        const gone = new Set(nodes.filter((n) => n.hidden).map((n) => String(n.id)));
        return {
          ...d,
          nodes: nodes.filter((n) => !n.hidden),
          links: util.rows(d.links).filter((l) => !gone.has(String(l.from)) && !gone.has(String(l.to))),
        };
      }

      function scrollHost(ctx, own = false) {
        const doc = ctx.root.ownerDocument;
        const win = doc.defaultView;
        if (!win) return null;
        for (let el = own ? ctx.root : ctx.root.parentElement; el && el !== doc.body && el !== doc.documentElement; el = el.parentElement) {
          const oy = win.getComputedStyle(el).overflowY;
          if ((oy === 'auto' || oy === 'scroll' || oy === 'overlay') && el.scrollHeight > el.clientHeight) return el;
        }
        return null;
      }

      function keepInView(ctx, m, stacked, listed = false, P = profileOf(m)) {
        const portrait = !stacked && isPortrait(m);
        if (m.levels) return;
        const win = ctx.root.ownerDocument.defaultView;
        const scroller = scrollHost(ctx, portrait);
        if (!win || !scroller) return;
        const pic = ctx.select('.v-sm-picture');
        const lanes = portrait ? ctx.select('.v-sm-lanes') : null;
        const target = m.dates ? pic.querySelector('table') : portrait ? ctx.select('.v-sm-frame') : pic;
        if (!target) return;
        const thead = m.dates ? target.querySelector('thead') : null;
        const ths = thead ? [...thead.querySelectorAll('th')] : [];
        const headRow = m.dates ? null : pic.querySelector('.v-sm-headrow');
        const totalH = m.dates ? target.offsetHeight : (m.gridH || 0);
        const headH = m.dates ? (thead?.offsetHeight || P.sizes.head) : P.sizes.head;
        const blocks = listed ? [...pic.querySelectorAll('.v-sm-block')].map((el) => ({ el, head: el.querySelector('.v-sm-bhead') })) : [];
        let alive = true;
        let frame = 0;
        let printing = false;
        const setShift = (el, y, x = 0) => {
          if (!el) return;
          if (y > 0 || x > 0) el.setAttribute('transform', `translate(${x > 0 ? r1(x) : 0},${r1(y)})`);
          else el.removeAttribute('transform');
        };
        const apply = () => {
          frame = 0;
          if (!alive) return;
          const raw = printing ? 0 : scroller.getBoundingClientRect().top + scroller.clientTop - target.getBoundingClientRect().top;
          if (m.dates) {
            const off = Math.max(0, Math.min(Math.max(0, totalH - headH), raw));
            thead?.classList.toggle('v-sm-stuck', off > 0);
            for (const th of ths) {
              if (off > 0) th.style.transform = `translateY(${r1(off)}px)`;
              else th.style.removeProperty('transform');
            }
          } else if (listed) {
            const top = target.getBoundingClientRect().top;
            for (const b of blocks) {
              const box = b.el.getBoundingClientRect();
              const off = Math.max(0, Math.min(Math.max(0, box.height - b.head.offsetHeight - 8), raw - (box.top - top)));
              b.head.classList.toggle('v-sm-stuck', off > 0);
              if (off > 0) b.head.style.transform = `translateY(${r1(off)}px)`;
              else b.head.style.removeProperty('transform');
            }
          } else if (stacked) {
            for (const s of m.stages) {
              const off = Math.max(0, Math.min(Math.max(0, s.h - s.headH), raw - s.y));
              s.headEl?.classList.toggle('v-sm-stuck', off > 0);
              setShift(s.headEl, off);
              setShift(s.foldEl, off);
            }
          } else if (portrait) {
            const off = Math.max(0, Math.min(Math.max(0, totalH - P.sizes.head), raw));
            lanes.classList.toggle('v-sm-stuck', off > 0);
            if (off > 0) lanes.style.transform = `translateY(${r1(off)}px)`;
            else if (lanes.style.transform) lanes.style.removeProperty('transform');
            const left = printing ? 0 : Math.max(0, pic.scrollLeft);
            headRow?.classList.toggle('v-sm-stuck', left > 0);
            setShift(headRow, 0, left);
          } else {
            const off = Math.max(0, Math.min(Math.max(0, totalH - P.sizes.head), raw));
            headRow?.classList.toggle('v-sm-stuck', off > 0);
            setShift(headRow, off);
            for (const lane of m.lanes) {
              const lOff = off > 0 ? Math.max(0, Math.min(Math.max(0, lane.h - lane.nameH), raw + P.sizes.head - lane.y)) : 0;
              setShift(lane.nameEl, lOff);
            }
          }
        };
        const release = () => {
          for (const el of ctx.root.querySelectorAll('.v-sm-stuck')) el.classList.remove('v-sm-stuck');
          for (const el of [ctx.select('.v-sm-lanes'), ...ths, ...blocks.map((b) => b.head)]) el?.style.removeProperty('transform');
          for (const el of [headRow, ...(m.stages ?? []).flatMap((s) => [s.headEl, s.foldEl]), ...(m.lanes ?? []).map((l) => l.nameEl)]) setShift(el, 0);
        };
        const onScroll = () => {
          if (!frame && alive) frame = win.requestAnimationFrame(apply);
        };
        const onBeforePrint = () => {
          printing = true;
          if (frame) {
            win.cancelAnimationFrame(frame);
            frame = 0;
          }
          apply();
        };
        const onAfterPrint = () => {
          printing = false;
          apply();
        };
        const onFocus = (e) => {
          const item = e.target?.closest?.('.sm-item');
          if (!item || printing) return;
          if (scroller.scrollTop > 0) {
            const sTop = scroller.getBoundingClientRect().top + scroller.clientTop;
            const cTop = item.getBoundingClientRect().top;
            const cover = listed
              ? 0
              : stacked
              ? Math.max(0, ...m.stages.map((s) => (s.headEl?.classList.contains('v-sm-stuck') ? s.headH : 0)))
              : headH;
            if (cTop < sTop + cover) {
              scroller.scrollTop = Math.max(0, scroller.scrollTop - (sTop + cover - cTop + 6));
              apply();
            }
          }
          if (portrait && pic.scrollLeft > 0) {
            const cover = Number(pic.querySelector('.v-sm-headbg')?.getAttribute('width')) || 0;
            const pLeft = pic.getBoundingClientRect().left;
            const cLeft = item.getBoundingClientRect().left;
            if (cLeft < pLeft + cover) {
              pic.scrollLeft = Math.max(0, pic.scrollLeft - (pLeft + cover - cLeft + 6));
              apply();
            }
          }
        };
        scroller.addEventListener('scroll', onScroll, { passive: true });
        if (portrait) pic.addEventListener('scroll', onScroll, { passive: true });
        win.addEventListener('beforeprint', onBeforePrint);
        win.addEventListener('afterprint', onAfterPrint);
        ctx.root.addEventListener('focusin', onFocus);
        apply();
        ctx.cleanup(() => {
          alive = false;
          if (frame) {
            win.cancelAnimationFrame(frame);
            frame = 0;
          }
          scroller.removeEventListener('scroll', onScroll);
          if (portrait) pic.removeEventListener('scroll', onScroll);
          release();
          win.removeEventListener('beforeprint', onBeforePrint);
          win.removeEventListener('afterprint', onAfterPrint);
          ctx.root.removeEventListener('focusin', onFocus);
        });
      }

      function isLit(hl, l) {
        if (l.of) return l.of.some((k) => isLit(hl, k));
        if (l.item !== null && hl.items.includes(l.item)) return true;
        if (!hl.ids.includes(l.from.id) || !hl.ids.includes(l.to.id)) return false;
        return hl.links.length ? hl.links.includes(l.lid) : !hl.named;
      }
      const highlighted = (m) => ({ ids: [...m.hl.ids], links: [...m.hl.links], items: [...m.hl.items] });

      function hostCommands(ctx, m, apply = () => {}, P = profileOf(m)) {
        m.apply = apply;
        ctx.handle('focus', (value) => {
          const { problem, ...next } = readFilter(value, m);
          if (problem) {
            console.warn(`stagemap stage-map: ${problem}.`);
            return false;
          }
          setFilter(ctx, m, next, 'host', 'command');
          return true;
        });
        ctx.handle('highlight', (value) => {
          const next = readHighlight(value, m.traceable.cards, m.traceable.links, m.traceable.items);
          if (next.problem) {
            console.warn(`stagemap stage-map: ${next.problem}.`);
            return false;
          }
          ctx.state.highlight = next;
          m.hl = next;
          apply();
          return true;
        });
        ctx.handle('variant', (value) => {
          const id = String(idText(value?.id));
          if (!m.variants.some((v) => v.id === id)) {
            console.warn(`stagemap stage-map: "variant" takes { id } of a variant of this map, not ${show(value)}.`);
            return false;
          }
          if (id === m.variant) return true;
          ctx.state.variant = id;
          ctx.state.variantBy = { by: 'host', via: 'command' };
          ctx.redraw();
          return true;
        });
        ctx.handle('moment', (value) => {
          const rows = momentRows(m.source);
          if (rows.length < 2) {
            console.warn('stagemap stage-map: "moment" has nothing to set: the map has fewer than two moments.');
            return false;
          }
          const asked = value?.id;
          const odd = util.isObject(value) && Object.keys(value).some((key) => key !== 'id');
          const start = !odd && (value === undefined || value === null || (util.isObject(value) && (asked === undefined || asked === null)));
          const i = start || odd ? -1 : rows.findIndex((r) => String(idText(r.id)) === String(idText(asked)));
          if (i < 0 && !start) {
            console.warn(`stagemap stage-map: "moment" takes { id } of a moment of this map, not ${show(value)}.`);
            return false;
          }
          const id = i < 0 ? null : String(idText(rows[i].id));
          if (id !== (ctx.state.moment ?? null) || ctx.state.player?.playing) {
            ctx.state.player = Object.assign(ctx.state.player ?? {}, { i, playing: false });
            holdMoment(ctx, id, 'host', 'command');
            ctx.redraw();
          }
          return true;
        });
        ctx.handle('hosted', (value) => {
          const next = regions(value);
          const unknown = next.filter((r) => !REGIONS.includes(r));
          if (unknown.length) {
            console.warn(`stagemap stage-map: "hosted" takes ${oneOf(REGIONS)}, not ${show(unknown[0])}.`);
            return false;
          }
          ctx.state.hosted = next;
          if (next.length !== m.hosted.size || next.some((r) => !m.hosted.has(r))) ctx.redraw();
          return true;
        });
        ctx.handle('fold', (value) => foldCommand(ctx, 'fold', true, value));
        ctx.handle('unfold', (value) => foldCommand(ctx, 'unfold', false, value));
        ctx.handle('moments', () => ({
          visual: 'list',
          data: { rows: m.steps.map((s) => ({ id: s.id, label: s.label, ...(s.text ? { text: s.text } : {}) })) },
          options: { select: 'none' },
        }));
        ctx.handle('stays', () => {
          const found = computeStays(m.source, m.variant);
          for (const line of stayWarningLines(found.groups)) {
            if (!WARNED_STAYS.has(line)) {
              WARNED_STAYS.add(line);
              console.warn(`stagemap stage-map: ${line}`);
            }
          }
          return { stays: publicStays(found), notes: found.notes };
        });
        const size = sizeOf(m, P);
        ctx.handle('size', () => size);
        if (ctx.state.size?.needs !== size.needs || ctx.state.size?.stack_below !== size.stack_below) {
          ctx.state.size = size;
          ctx.emit('stagemap:size', { needs: size.needs, stack_below: size.stack_below });
        }
      }

      const FOLD_KINDS = ['stage', 'lane'];
      const PILL_CHIP = 16;

      function makeFolds(ctx) {
        const held = { stage: new Map(), lane: new Map() };
        const seen = { stage: new Map(), lane: new Map() };
        let active = true;
        const make = (kind, id, open) =>
          ui.disclosure({
            open,
            name: `${kind} ${id}`,
            on: (c) => {
              if (!active) return;
              if (c.to) ctx.emit('stagemap:open', { kind, id, from: false, by: c.by, via: c.via ?? null });
              else ctx.emit('stagemap:close', { kind, id, reason: c.reason ?? (c.by === 'reader' ? 'button' : 'host'), from: true, by: c.by, via: c.via ?? null });
            },
          });
        const folds = {
          layout(on) {
            active = on;
          },
          get active() {
            return active;
          },
          folded: (kind, id) => held[kind]?.get(String(id))?.value === false,
          has: (kind, id) => FOLD_KINDS.includes(kind) && held[kind].has(String(id)),
          ids: (kind) => [...(held[kind]?.keys() ?? [])],
          set(kind, id, folded, info) {
            const one = FOLD_KINDS.includes(kind) ? held[kind].get(String(id)) : null;
            return one ? one.set(!folded, info) : false;
          },
          listed: () => (active ? { stages: [...held.stage].filter(([, one]) => !one.value).map(([id]) => id), lanes: [...held.lane].filter(([, one]) => !one.value).map(([id]) => id) } : { stages: [], lanes: [] }),
          sync(d) {
            for (const [kind, list] of [['stage', 'stages'], ['lane', 'lanes']]) {
              const rows = util.rows(d[list]).filter((r) => util.isObject(r) && r.id !== undefined && r.id !== null);
              const next = new Map();
              for (const r of rows) {
                const id = String(r.id);
                const want = r.folded === true;
                if (!held[kind].has(id)) {
                  next.set(id, make(kind, id, !want));
                  seen[kind].set(id, want);
                } else {
                  next.set(id, held[kind].get(id));
                  if (seen[kind].get(id) !== want) {
                    seen[kind].set(id, want);
                    held[kind].get(id).set(!want, { by: 'data', via: null, reason: 'host' });
                  }
                }
              }
              for (const id of [...seen[kind].keys()]) if (!next.has(id)) seen[kind].delete(id);
              held[kind] = next;
            }
          },
          reset(info = { by: 'data', via: null, reason: 'host' }) {
            for (const kind of FOLD_KINDS) for (const [id, one] of held[kind]) one.set(!seen[kind].get(id), info);
          },
        };
        return folds;
      }

      function foldBy(ctx, kind, id, folded, via, then) {
        const changed = ctx.state.folds.set(kind, id, folded, { by: 'reader', via, reason: 'button' });
        if (changed !== true) return false;
        ctx.state.foldFocus = then ?? { button: `${kind}:${id}` };
        ctx.redraw();
        return true;
      }

      const FOLD_KEYS = ['kind', 'id'];
      function foldCommand(ctx, command, folded, value) {
        const folds = ctx.state.folds;
        if (!folds.active) {
          console.warn(`stagemap stage-map: "${command}" does nothing in this layout: levels, dates and relay have no folds.`);
          return false;
        }
        if (!util.isObject(value)) {
          console.warn(`stagemap stage-map: "${command}" takes { kind } or { kind, id } with a kind of ${oneOf(FOLD_KINDS)}, not ${show(value)}.`);
          return false;
        }
        const odd = Object.keys(value).find((k) => !FOLD_KEYS.includes(k));
        if (odd !== undefined) {
          console.warn(`stagemap stage-map: "${command}" takes ${oneOf(FOLD_KEYS)}, not ${show(odd)}${hint(odd, FOLD_KEYS)}.`);
          return false;
        }
        const kind = value.kind;
        if (!FOLD_KINDS.includes(kind)) {
          console.warn(`stagemap stage-map: "${command}" takes { kind } or { kind, id } with a kind of ${oneOf(FOLD_KINDS)}, not ${show(value)}.`);
          return false;
        }
        const raw = value.id;
        const id = raw === undefined || raw === null ? undefined : String(raw);
        if (id !== undefined && !folds.has(kind, id)) {
          console.warn(`stagemap stage-map: nothing to ${command} at ${show(id)}: it is not a ${kind} of this map${hint(id, folds.ids(kind))}.`);
          return false;
        }
        let any = false;
        for (const one of id === undefined ? folds.ids(kind) : [id]) {
          if (folds.set(kind, one, folded, { by: 'host', via: 'command', reason: 'host' }) === true) any = true;
        }
        if (any) {
          ctx.redraw();
        }
        return true;
      }

      function pillCounts(m, cards) {
        const by = new Map();
        for (const c of cards) by.set(c.status || '', (by.get(c.status || '') ?? 0) + 1);
        const list = m.statuses.filter((st) => by.has(st.id)).map((st) => ({ st, count: by.get(st.id), word: st.label }));
        if (by.has('')) list.push({ st: null, count: by.get(''), word: sayWord('noStatus') });
        return list;
      }

      const STATUS_TONE = { failed: 'bad', waiting: 'warn', active: 'blue', skipped: 'muted', done: 'good' };
      const TONE_RANK = { bad: 0, warn: 1, orange: 1, muted: 3, grey: 3, good: 4 };
      function statusRank(st) {
        if (!st) return 3;
        const tone = st.toneOverride && st.tone ? st.tone : (st.tone ?? STATUS_TONE[st.id] ?? null);
        return Object.hasOwn(TONE_RANK, tone) ? TONE_RANK[tone] : 2;
      }

      const LIST_FIRST = 12;
      function shortList(list, held = 0) {
        const keep = Math.max(LIST_FIRST, held);
        return { shown: list.slice(0, keep), more: list.length > keep ? sayWord('listMore', { n: list.length - keep }) : '' };
      }

      function proxySummary(m, n, pick = m.pick) {
        const counts = n.counts ?? pillCounts(m, n.cards);
        const inside = n.inside ?? [];
        const cardsWord = sayWord('cards', { n: n.cards.length });
        const says = counts.map((c) => `${c.count} ${c.word}`);
        const title = `${cardsWord}${says.length ? `: ${says.join(', ')}` : ''}`;
        const insideWord = inside.length ? sayWord('inside', { n: inside.length }) : '';
        const isPicked = (c) => Boolean(pick?.has(String(c.id)));
        const held = n.cards.filter(isPicked);
        const holdsItem = !held.length && holdsItemPick(m, n);
        const pickedWord = held.length ? sayWord('pickedInside', { n: held.length }) : holdsItem ? sayWord('holdsItem') : '';
        const ordered = held.length ? [...held, ...n.cards.filter((c) => !isPicked(c))] : n.cards;
        const marked = (c, words) => (isPicked(c) ? sayWord('cardPicked', { card: words }) : words);
        const cardNames = ordered.map((c) => marked(c, c.label)).join(', ');
        const short = shortList(ordered, held.length);
        const cardLines =
          short.shown.map((c) => `- ${marked(c, `${stagemap.markdown.escape(c.label)}${c.status ? ` (${m.word(c.status)})` : ''}`)}`).join('\n') +
          (short.more ? `\n\n${short.more}` : '');
        const groups = n.groups.map((g) => `${sayWord(g.kind)} ${g.label}`).join(` ${sayWord('and')} `);
        const base = sayWord('pillName', { unfold: sayWord('unfold'), groups, title, cardsHead: sayWord('cardsHead'), cards: cardNames });
        const ariaLabel = [base, pickedWord && `${pickedWord}.`, insideWord && `${insideWord}.`].filter(Boolean).join(' ');
        return { cards: n.cards.length, cardsWord, counts, inside, insideCount: inside.length, insideWord, held: held.length, holdsItem, pickedWord, cardLines, title, ariaLabel };
      }

      const cardKey = (id) => `card:${id}`;
      const cardOfKey = (key) => key.slice('card:'.length);
      const itemKey = (id) => `item:${id}`;
      const itemOfKey = (key) => key.slice('item:'.length);
      const isItemKey = (key) => key.startsWith('item:');
      const isCardKey = (key) => key.startsWith('card:');
      const linkKey = (id) => `link:${id}`;
      const linkOfKey = (key) => key.slice('link:'.length);
      const isLinkKey = (key) => key.startsWith('link:');
      const bundleKey = (kind, ids) => `bundle:${kind}:${JSON.stringify([...new Set(ids)].sort())}`;
      const isBundleKey = (key) => key.startsWith('bundle:');
      const bundleOfKey = (key) => {
        const rest = key.slice('bundle:'.length);
        const at = rest.indexOf(':');
        return { kind: rest.slice(0, at), ids: JSON.parse(rest.slice(at + 1)) };
      };
      const linksOfKey = (key) => (key === null ? null : isLinkKey(key) ? [linkOfKey(key)] : isBundleKey(key) ? bundleOfKey(key).ids : null);
      const pairItemsOf = (m, key, linkIds) => {
        const items = isBundleKey(key) && bundleOfKey(key).kind === 'pair' ? new Set((m.real ?? m).links.filter((l) => linkIds.has(l.lid) && l.item !== null).map((l) => l.item)) : null;
        return items?.size ? items : null;
      };
      const linkWith = (key, l) => sayWord(asText(l.label) ? `${key}Labelled` : key, { from: l.from.label, to: l.to.label, label: asText(l.label) });
      const linkPhrase = (l) => linkWith('linkPhrase', l);
      const linkName = (l) => linkWith('pickLink', l);
      const holdsItemPick = (m, n) => Boolean(n.pill && m.itemPick && n.cards.some((c) => c.items?.includes(m.itemPick)));
      const holdsPick = (m, n) => Boolean(n.pill && ((m.pick && n.cards.some((c) => m.pick.has(String(c.id)))) || holdsItemPick(m, n)));

      const VISIT_JOIN = ' · ';
      function drawVisits(m, el, at) {
        const words = at.join(VISIT_JOIN);
        const box = el.querySelector(':scope > .v-sm-card, :scope > .v-sm-target');
        if (!box) {
          const mark = el.appendChild(Object.assign(document.createElement('span'), { className: 'v-sm-visit', textContent: words }));
          mark.setAttribute('aria-hidden', 'true');
          return;
        }
        const [x, y, w] = ['x', 'y', 'width'].map((k) => Number(box.getAttribute(k)));
        const width = Math.max(18, words.length * 6.4 + 10);
        const top = Math.max(1, y - 9);
        const g = d3.select(el).append('g').attr('class', 'v-sm-visit').attr('aria-hidden', 'true');
        g.append('rect').attr('x', x + w - width - 6).attr('y', top).attr('width', width).attr('height', 17).attr('rx', rxOf(m, 'badge'));
        g.append('text').attr('x', x + w - 6 - width / 2).attr('y', top + 12.5).attr('text-anchor', 'middle').text(words);
      }

      const playsAt = (l, i) => l.at === i || (l.of ?? []).some((x) => x.at === i);

      function pairLines(m, links) {
        const groups = new Map();
        for (const l of links) {
          if (l.from === l.to || listing(m, l.from) || listing(m, l.to)) continue;
          const key = JSON.stringify([String(l.from.id), String(l.to.id), l.kind.id ?? null]);
          groups.set(key, [...(groups.get(key) ?? []), l]);
        }
        return [...groups.values()].filter((g) => g.length > 1);
      }
      function pairView(m) {
        m.real = null;
        if (isOff(m.o, 'bundle_links')) return;
        const lines = pairLines(m, m.links);
        if (!lines.length) return;
        const first = new Map(lines.map((g) => [g[0], g]));
        const merged = new Set(lines.flat());
        const links = [];
        for (const l of m.links) {
          const g = first.get(l);
          if (g) links.push({ ...l, of: g, pair: true, label: g.every((x) => x.label === l.label) ? l.label : '', at: d3.min(g, (x) => x.at) ?? null });
          else if (!merged.has(l)) links.push(l);
        }
        links.forEach((l, i) => {
          l.i = i;
        });
        m.real = { nodes: m.nodes, links: m.links, pillOf: new Map() };
        m.links = links;
      }

      function foldView(m, stacked) {
        m.real = null;
        const inFold = (n) => n.stage.folded === true || n.lane.folded === true;
        if (!m.nodes.some(inFold)) return;
        const spanning = (n) => stacked && n.stage.folded === true;
        const groups = new Map();
        for (const n of m.nodes) {
          if (!inFold(n)) continue;
          const key = spanning(n) ? JSON.stringify([n.stage.id]) : JSON.stringify([n.stage.id, n.lane.id]);
          if (!groups.has(key)) groups.set(key, []);
          groups.get(key).push(n);
        }
        const standIn = new Map();
        for (const [key, cards] of groups) {
          const [first] = cards;
          const wide = spanning(first);
          const counts = pillCounts(m, cards);
          const where = wide ? first.stage.label : `${first.lane.label}, ${first.stage.label}`;
          const pill = {
            pill: true,
            wide,
            id: `fold:${JSON.parse(key).join(':')}`,
            label: sayWord('pillLabel', { cards: sayWord('cards', { n: cards.length }), where }),
            title: '',
            cards,
            counts,
            inside: [],
            stage: first.stage,
            lane: first.lane,
            i: Math.min(...cards.map((c) => c.i)),
            zone: null,
            status: null,
            lines: [],
            groups: [
              ...(first.stage.folded === true ? [{ kind: 'stage', id: first.stage.id, label: first.stage.label }] : []),
              ...(!wide && first.lane.folded === true ? [{ kind: 'lane', id: first.lane.id, label: first.lane.label }] : []),
            ],
          };
          for (const c of cards) standIn.set(c, pill);
        }
        const placed = new Set();
        const nodes = [];
        for (const n of m.nodes) {
          const pill = standIn.get(n);
          if (!pill) nodes.push(n);
          else if (!placed.has(pill)) {
            placed.add(pill);
            nodes.push(pill);
          }
        }
        const end = (n) => standIn.get(n) ?? n;
        const merged = new Map();
        const links = [];
        for (const l of m.links) {
          const [a, b] = [end(l.from), end(l.to)];
          if (a === l.from && b === l.to) {
            links.push(l);
            continue;
          }
          const same = (l.from.stage === l.to.stage && l.from.stage.folded === true) || (l.from.lane === l.to.lane && l.from.lane.folded === true);
          if (same || a === b) {
            if (a.pill) for (const orig of l.of ?? [l]) a.inside.push(orig);
            continue;
          }
          const key = JSON.stringify([a.id, b.id, l.kind.id ?? null]);
          const one = merged.get(key);
          if (one) {
            one.of.push(l);
            if (one.label !== l.label) one.label = '';
            if (l.at !== null && (one.at === null || l.at < one.at)) one.at = l.at;
          } else {
            const link = { ...l, from: a, to: b, of: [l] };
            merged.set(key, link);
            links.push(link);
          }
        }
        for (const pill of placed) pill.title = proxySummary(m, pill).title;
        links.forEach((l, i) => {
          l.i = i;
        });
        m.real = { nodes: m.nodes, links: m.links, pillOf: standIn };
        m.nodes = nodes;
        m.links = links;
      }

      function pillRows(m, n, room, rows, P = profileOf(m), grow = false) {
        const p = proxySummary(m, n);
        const px = measureOf(m, P);
        const smallPx = (text) => Math.ceil([...text].reduce((sum, c) => sum + P.letters.em(c), 0) * (P.letters.smallPx ?? 11.5));
        const padHead = P.pad.pillHead ?? 6;
        const padChip = P.pad.pillChip ?? 26;
        const padMore = P.pad.pillMore ?? 10;
        const minMore = P.sizes.pillMoreMin ?? 26;
        const padInside = P.pad.pillInside ?? 4;
        const itemGap = P.pad.pillGap ?? 6;
        const headFit = P.letters.headFit ?? 7.2;
        const head = { head: p.cardsWord, w: px(p.cardsWord) + padHead };
        const chip = (c, full) => ({ c, full, w: Math.ceil((full ? cellsOf(`${c.count} ${c.word}`) : String(c.count).length) * P.letters.flatSmall + padChip) });
        const more = (left) => {
          const word = sayWord('more', { n: d3.sum(left, (c) => c.count) });
          return { more: word, w: Math.max(minMore, Math.ceil(cellsOf(word) * P.letters.flatSmall + padMore)) };
        };
        const flow = (items) => {
          const out = [[]];
          let x = 0;
          for (const item of items) {
            if (x > 0 && x + item.w > room) {
              out.push([]);
              x = 0;
            }
            out[out.length - 1].push({ ...item, x });
            x += item.w + itemGap;
          }
          return out;
        };
        const ranked = p.counts.map((c, i) => ({ c, i, rank: statusRank(c.st) })).sort((a, b) => a.rank - b.rank || a.i - b.i);
        let out = flow([head, ...p.counts.map((c) => chip(c, true))]);
        if (out.length > rows || out.some((row) => row.some((item) => item.full && item.w > room + 26)))
          out = flow([head, ...p.counts.map((c) => chip(c, false))]);
        for (let keep = ranked.length - 1; out.length > rows && keep >= 1; keep--) {
          const kept = ranked.slice(0, keep).sort((a, b) => a.i - b.i).map((x) => x.c);
          const left = ranked.slice(keep).map((x) => x.c);
          out = flow([head, ...kept.map((c) => chip(c, false)), more(left)]);
        }
        if (out.length > rows && ranked.length) {
          const worst = chip(ranked[0].c, false);
          const rest = ranked.slice(1).map((x) => x.c);
          if (rest.length) out = flow([worst, more(rest)]);
          if ((out.length > rows || !rest.length) && worst.w <= room) out = [[{ ...worst, x: 0 }]];
        }
        if (out.length > rows) out = [[{ ...head, head: head.w > room ? fit(head.head, Math.max(1, Math.floor(room / headFit)), 1)[0] : head.head, x: 0 }]];
        if (p.pickedWord) {
          const items = out.flat().map(({ x, ...item }) => item);
          const count = items.filter((item) => item.head);
          const chips = items.filter((item) => !item.head);
          const own = (word) => ({ picked: word, w: smallPx(word) + padInside });
          const only = p.holdsItem ? p.pickedWord : sayWord('pickedOnly', { n: p.held });
          const total = p.holdsItem || p.cards === 1 ? only : sayWord(p.held === p.cards ? 'pickedAll' : 'pickedOf', { n: p.held, m: p.cards });
          const forms = [
            [...count, own(p.pickedWord), ...chips],
            [own(total), ...chips],
            [own(only), ...chips],
          ];
          for (const form of forms) {
            if (form.some((item) => item.picked && item.w > room)) continue;
            const tried = flow(form);
            if (tried.length > (grow ? Math.max(rows, out.length + 1) : rows)) continue;
            out = tried;
            break;
          }
        }
        if (p.insideWord) {
          const item = { inside: p.insideWord, w: smallPx(p.insideWord) + padInside };
          const last = out[out.length - 1];
          const nextX = last.length ? last[last.length - 1].x + last[last.length - 1].w + itemGap : 0;
          if (nextX + item.w <= room) last.push({ ...item, x: nextX });
          else if ((grow || out.length < rows) && item.w <= room) out.push([{ ...item, x: 0 }]);
        }
        return out;
      }

      function drawFoldButton(ctx, parent, kind, row, cx, cy, m) {
        const folded = ctx.state.folds.folded(kind, row.id);
        const g = parent.append('g').attr('class', 'v-sm-foldbtn').attr('data-fold', `${kind}:${row.id}`).attr('role', 'button').attr('tabindex', 0);
        g.attr('aria-expanded', String(!folded)).attr('aria-label', `${folded ? 'Unfold' : 'Fold'} ${kind} ${row.label}`);
        g.append('rect').attr('class', 'v-sm-foldhit').attr('x', cx - 12).attr('y', cy - 12).attr('width', 24).attr('height', 24).attr('rx', rxOf(m, 'foldHit'));
        g.append('path').attr('class', 'v-sm-foldglyph').attr('d', folded ? 'M-1.5,-3.5L2,0L-1.5,3.5' : 'M-3.5,-1.5L0,2L3.5,-1.5').attr('transform', `translate(${r1(cx)},${r1(cy)})`);
        g.on('click', (e) => {
          e.stopPropagation();
          foldBy(ctx, kind, row.id, !folded, e.detail === 0 ? 'key' : 'click');
        });
        g.on('keydown', (e) => {
          if (e.key !== 'Enter' && e.key !== ' ') return;
          e.preventDefault();
          e.stopPropagation();
          foldBy(ctx, kind, row.id, !folded, 'key');
        });
        return g;
      }

      function drawPill(c, m, n, unfold, P = profileOf(m)) {
        const chev = 16;
        const word = unfold ? 46 : 0;
        const room = n.w - 16 - chev - word;
        const pitch = P.sizes.pillPitch;
        const rows = Math.max(1, Math.floor((n.h - 6) / pitch));
        const flow = pillRows(m, n, room, unfold ? 3 : rows, P, unfold);
        const top = n.y + (n.h - flow.length * pitch + (pitch - PILL_CHIP)) / 2;
        c.append('rect').attr('class', 'v-sm-card v-sm-foldbox').attr('x', n.x).attr('y', n.y).attr('width', n.w).attr('height', n.h).attr('rx', rxOf(m, 'foldBox', n.h));
        flow.forEach((row, r) => {
          const y = top + r * pitch;
          for (const item of row) {
            const x = n.x + 10 + item.x;
            if (item.head) c.append('text').attr('class', 'v-sm-name v-sm-foldhead').attr('x', x).attr('y', r1(y + 12)).text(item.head);
            else if (item.more || item.inside || item.picked) c.append('text').attr('class', 'v-sm-who').attr('x', x).attr('y', r1(y + 12)).text(item.more || item.inside || item.picked);
            else {
              const chip = c.append('g').attr('class', statusLook(item.c.st)).attr('data-part', 'chip');
              chip.append('rect').attr('class', 'sm-chip-bg').attr('x', x).attr('y', r1(y)).attr('width', item.w - 4).attr('height', PILL_CHIP).attr('rx', rxOf(m, 'foldChip', PILL_CHIP));
              if (item.c.st) drawGlyph(chip, item.c.st, x + 10, y + PILL_CHIP / 2);
              else chip.append('text').attr('class', 'sm-chip-txt').attr('x', x + 5).attr('y', r1(y + 11.4)).text('–');
              chip.append('text').attr('class', 'sm-chip-txt').attr('x', x + 18).attr('y', r1(y + 11.4)).text(item.full ? `${item.c.count} ${item.c.word}` : String(item.c.count));
            }
          }
        });
        const cy = n.y + n.h / 2;
        if (unfold) c.append('text').attr('class', 'v-sm-who v-sm-foldword').attr('x', n.x + n.w - chev - word + 6).attr('y', r1(cy + 4)).text(sayWord('unfold'));
        c.append('path').attr('class', 'v-sm-foldglyph').attr('d', 'M-1.5,-3.5L2,0L-1.5,3.5').attr('transform', `translate(${r1(n.x + n.w - 12)},${r1(cy)})`);
      }

      const SCROLL_LOCKS = new WeakMap();
      function lockScroll(doc, on) {
        const html = doc.documentElement;
        let lock = SCROLL_LOCKS.get(doc);
        if (on) {
          if (!lock) {
            lock = { n: 0, was: html.style.overflow };
            SCROLL_LOCKS.set(doc, lock);
          }
          if (!lock.n) html.style.overflow = 'hidden';
          lock.n++;
        } else if (lock && --lock.n <= 0) {
          html.style.overflow = lock.was;
          SCROLL_LOCKS.delete(doc);
        }
      }

      function actionsBox(ctx) {
        const found = ctx.select('.v-sm-actions');
        if (found) return found;
        const head = ctx.select('.sm-head');
        if (!head) return null;
        const box = Object.assign(ctx.root.ownerDocument.createElement('div'), { className: 'v-sm-actions' });
        box.setAttribute('data-stagemap-keep', '');
        head.append(box);
        return box;
      }

      const FULL_HELD = ['role', 'aria-modal', 'aria-label', 'tabindex'];
      const TABBABLE = 'a[href], button, input, select, textarea, summary, [tabindex]';

      function makeFull(ctx) {
        const { root } = ctx;
        const doc = root.ownerDocument;
        const full = { was: null, popped: false, locked: false, escape: null, redraw: ctx.redraw, select: ctx.select };
        const button = () => full.select('.v-sm-actions [data-k="full-screen"]');
        const tabbable = () =>
          [...root.querySelectorAll(TABBABLE)].filter(
            (el) => el.tabIndex >= 0 && !el.disabled && !el.closest('[hidden], [inert]') && el.getClientRects().length && doc.defaultView.getComputedStyle(el).visibility !== 'hidden',
          );
        const onTab = (e) => {
          if (e.key !== 'Tab' || e.defaultPrevented || e.ctrlKey || e.altKey || e.metaKey) return;
          const list = tabbable();
          const at = doc.activeElement;
          const into = (el) => {
            e.preventDefault();
            (el ?? root).focus({ preventScroll: true });
          };
          if (!root.contains(at)) into(e.shiftKey ? list.at(-1) : list[0]);
          else if (!list.length) into(null);
          else if (e.shiftKey && (at === list[0] || at === root)) into(list.at(-1));
          else if (!e.shiftKey && at === list.at(-1)) into(list[0]);
        };
        const onFocusIn = (e) => {
          if (root.contains(e.target) || e.target.closest?.('dialog[open], [aria-modal="true"]')) return;
          (button() ?? root).focus({ preventScroll: true });
        };
        const onKey = (e) => {
          if (e.key !== 'Escape' || e.defaultPrevented) return;
          const modal = e.target.closest?.('dialog[open], [aria-modal="true"]');
          if (modal && modal !== root && !root.contains(modal)) return;
          if (full.escape) {
            if (!root.contains(e.target)) full.escape(e);
          } else if (full.disclosure.close({ by: 'reader', via: 'key', reason: 'escape' }) === true) e.preventDefault();
        };
        const opened = ({ by, via }) => {
          full.was = Object.fromEntries(FULL_HELD.map((a) => [a, root.getAttribute(a)]));
          root.setAttribute('role', 'dialog');
          root.setAttribute('aria-modal', 'true');
          if (full.was['aria-label'] === null) root.setAttribute('aria-label', full.select('.v-sm-title')?.textContent.trim() || 'Stage map');
          if (full.was.tabindex === null) root.setAttribute('tabindex', '-1');
          root.classList.add('v-sm-full');
          if (typeof root.showPopover === 'function' && !root.hasAttribute('popover')) {
            root.setAttribute('popover', 'manual');
            try {
              root.showPopover();
              full.popped = true;
            } catch {
              root.removeAttribute('popover');
            }
          }
          lockScroll(doc, true);
          full.locked = true;
          doc.addEventListener('keydown', onTab, true);
          doc.addEventListener('keydown', onKey);
          doc.addEventListener('focusin', onFocusIn);
          button()?.focus({ preventScroll: true });
          ctx.emit('stagemap:open', { kind: 'full_screen', id: null, from: false, by, via });
          full.redraw();
        };
        const undo = () => {
          doc.removeEventListener('keydown', onTab, true);
          doc.removeEventListener('keydown', onKey);
          doc.removeEventListener('focusin', onFocusIn);
          if (full.popped) {
            try {
              root.hidePopover();
            } catch {
            }
            root.removeAttribute('popover');
            full.popped = false;
          }
          root.classList.remove('v-sm-full');
          for (const [a, v] of Object.entries(full.was ?? {})) {
            if (v === null) root.removeAttribute(a);
            else root.setAttribute(a, v);
          }
          full.was = null;
          if (full.locked) lockScroll(doc, false);
          full.locked = false;
        };
        const closed = ({ by, via, reason }) => {
          const inside = root.contains(doc.activeElement) || doc.activeElement === doc.body || !doc.activeElement;
          undo();
          if (inside) (button() ?? tabbable()[0])?.focus({ preventScroll: true });
          ctx.emit('stagemap:close', { kind: 'full_screen', id: null, reason: reason ?? (by === 'host' ? 'host' : 'button'), from: true, by, via });
          full.redraw();
        };
        full.disclosure = ui.disclosure({ name: 'full screen', on: (c) => (c.to ? opened(c) : closed(c)) });
        full.undo = undo;
        ctx.destroyed(() => {
          undo();
          full.disclosure.quiet(false);
        });
        return full;
      }

      function fullScreen(ctx, wanted) {
        if (!ctx.state.full) ctx.state.full = makeFull(ctx);
        const full = ctx.state.full;
        full.select = ctx.select;
        full.redraw = ctx.redraw;
        const box = actionsBox(ctx);
        let button = box ? full.select('.v-sm-actions [data-k="full-screen"]') : null;
        if (wanted && box) {
          if (!button) {
            button = Object.assign(ctx.root.ownerDocument.createElement('button'), { type: 'button', className: 'sm-btn' });
            button.dataset.k = 'full-screen';
            button.addEventListener('click', (e) => {
              const via = e.detail === 0 ? 'key' : 'click';
              if (full.disclosure.value) full.disclosure.close({ by: 'reader', via, reason: 'button' });
              else full.disclosure.open({ by: 'reader', via });
            });
            box.append(button);
          }
          const open = full.disclosure.value;
          button.textContent = open ? 'Exit full screen' : 'Full screen';
          button.setAttribute('aria-pressed', String(open));
          const head = ctx.select('.sm-head');
          if (head) head.hidden = false;
        } else {
          button?.remove();
          if (full.disclosure.value) {
            full.disclosure.close({ by: 'data', via: null, reason: 'host' });
            const pad = getComputedStyle(ctx.root);
            ctx.width = Math.round(ctx.root.clientWidth - (Number.parseFloat(pad.paddingLeft) || 0) - (Number.parseFloat(pad.paddingRight) || 0));
          }
        }
        return {
          open: () => full.disclosure.value,
          close: (by, via) => full.disclosure.close({ by, via, reason: 'escape' }) === true,
          listen(handler) {
            ctx.root.addEventListener('keydown', handler);
            full.escape = handler;
            ctx.cleanup(() => {
              ctx.root.removeEventListener('keydown', handler);
              if (full.escape === handler) full.escape = null;
            });
          },
        };
      }

      const RECORD = ['kind', 'id', 'ids', 'items', 'links', 'stage'];
      const PICK_KINDS = ['card', 'item', 'link', 'bundle', 'stage', 'all'];
      function selectArgs(value) {
        const s = Array.isArray(value) ? { ids: value } : util.isObject(value) ? value : { id: value };
        let list = util.ids(s);
        const texts = (key) => util.ids({ ids: s[key] }).map(String).filter((x) => x.trim() !== '');
        const [items, links] = [texts('items'), texts('links')];
        const stage = s.stage === undefined || s.stage === null || isBlank(s.stage) ? null : String(idText(s.stage));
        const kind = s.kind ?? (list.length ? 'card' : items.length ? 'item' : links.length ? 'link' : stage === null ? 'all' : 'stage');
        const mine = kind === 'item' ? items : kind === 'link' ? links : null;
        if (mine && !mine.length && listOf(s.ids).length === 0 && list.length === 1) {
          mine.push(list[0]);
          list = [];
        }
        const lead = s.id === undefined || s.id === null ? null : String(s.id);
        const clash = (kind === 'stage' && stage !== null && (listOf(s.ids).length > 0 || (lead !== null && lead !== stage))) || (kind === 'stage' && items.length + links.length > 0) || (kind === 'all' && stage !== null);
        if (kind === 'stage' && stage !== null) list = [stage];
        if (kind === 'card' && lead !== null && list.includes(lead)) list.push(...list.splice(list.indexOf(lead), 1));
        const named = [list.length, items.length, links.length].filter(Boolean).length;
        const own = { card: list, stage: list, item: items, link: links }[kind];
        const mixed = clash || (s.kind === undefined || s.kind === null ? named > 1 : kind === 'all' ? named > 0 : own ? own.length === 0 && named > 0 : false);
        const noStage = util.isObject(s) && s.stage === null && kind !== 'stage' && kind !== 'all';
        return { s, list, items, links, kind, mixed, stage: kind === 'stage' || kind === 'all' ? null : stage, noStage };
      }
      const pickRecord = (picked, stage) => ({
        kind: picked?.kind ?? (stage === null ? null : 'stage'),
        id: picked?.id ?? null,
        ids: [...(picked?.ids ?? [])],
        items: [...(picked?.items ?? [])],
        links: [...(picked?.links ?? [])],
        stage,
      });
      const noBundle = () => console.warn('stagemap stage-map: a bundle cannot be picked by select: it is how bundle_links and the folds draw several links; pick one link.');

      function dropBlankMotion(ctx) {
        ctx.state.motionAsked ??= {};
        for (const [key, name] of [['motion_speed', 'speed'], ['motion_type', 'type']]) {
          const value = ctx.data.options?.[key];
          if (isBlank(value) && ctx.state.motionAsked[name]) stagemap.motion({ [name]: null }, ctx.root);
          ctx.state.motionAsked[name] = value !== undefined && value !== null && !isBlank(value);
        }
      }
      function lookSets(root, name) {
        return ['data-stagemap-look', 'data-stagemap-root-look'].some((attr) => {
          const id = root.getAttribute(attr);
          if (id === null) return false;
          const value = () => getComputedStyle(root).getPropertyValue(name).trim().toLowerCase();
          const given = value();
          root.removeAttribute(attr);
          const without = value();
          root.setAttribute(attr, id);
          return given !== without;
        });
      }
      function lookNames(root, name) {
        const mounted = root.getAttribute('data-stagemap-look');
        const sheets = [
          mounted === null ? null : root.ownerDocument.querySelector(`style[data-stagemap-look-css="${mounted}"]`),
          root.hasAttribute('data-stagemap-root-look') ? root.querySelector(':scope > style[data-stagemap-root-look-css]') : null,
        ];
        return sheets.some((s) => s?.textContent.includes(`${name}:`));
      }
      function optionNews(ctx, options, name) {
        if (!options) return null;
        if (!Object.hasOwn(options, name)) {
          ctx.state.seen?.delete(name);
          return null;
        }
        ctx.state.seen ??= new Map();
        const now = JSON.stringify(options[name] ?? null);
        const was = ctx.state.seen.get(name);
        ctx.state.seen.set(name, now);
        return was === undefined ? 'first' : was === now ? null : 'changed';
      }

      function rootLook(ctx, source) {
        const { root } = ctx;
        const paged = lookSets(root, '--stagemap-page');
        root.classList.toggle('v-sm-paged', paged);
        root.classList.toggle('v-sm-still', isOff(source.options ?? {}, 'motion'));
        if (paged && !root.classList.contains('v-sm-full')) {
          const px = (el, side) => (el ? Number.parseFloat(getComputedStyle(el)[side]) || 0 : 0);
          const body = root.querySelector(':scope > .v-sm-body');
          ctx.width = Math.round(root.clientWidth - px(root, 'paddingLeft') - px(root, 'paddingRight') - px(body, 'marginLeft') - px(body, 'marginRight'));
        }
        const watch = new MutationObserver(() => {
          const now = lookSets(root, '--stagemap-page');
          watch.takeRecords();
          if (now !== root.classList.contains('v-sm-paged')) ctx.redraw();
        });
        watch.observe(root, { attributes: true, attributeFilter: ['data-stagemap-root-look', 'data-stagemap-look', 'data-stagemap-mode', 'data-stagemap-theme'], childList: true });
        ctx.cleanup(() => {
          watch.disconnect();
          root.classList.remove('v-sm-paged', 'v-sm-still', 'v-sm-corner', 'v-sm-open', 'v-sm-lift');
        });
      }
      function draw(ctx) {
        dropBlankMotion(ctx);
        const source = normalise(ctx.data);
        if (util.isObject(source)) {
          source[SCALE] = fontScaleOf(ctx.root);
          source[BOX] = ctx.width;
        }
        rootLook(ctx, source);
        const fs = fullScreen(ctx, source.options?.full_screen === true);
        ctx.state.folds ??= makeFolds(ctx);
        const { folds } = ctx.state;
        folds.layout(!['levels', 'dates', 'relay'].includes(source.options?.layout));
        folds.sync(source);
        const news = Object.fromEntries(['hosted', 'highlight', 'variant', 'focus', 'moment', 'selected', 'stage', 'folded'].map((name) => [name, optionNews(ctx, source.options, name)]));
        for (const name of ['hosted', 'highlight', 'variant']) if (news[name]) delete ctx.state[name];
        if (news.folded) {
          if (source.options.folded === null) folds.reset({ by: 'data', via: null, reason: 'host' });
          for (const [kind, list] of [['stage', 'stages'], ['lane', 'lanes']]) {
            const given = source.options.folded?.[list];
            if (given === undefined || given === null) continue;
            const want = listOf(given).map((x) => String(idText(x)));
            for (const id of folds.ids(kind)) folds.set(kind, id, want.includes(id), { by: 'data', via: null, reason: 'host' });
          }
        }
        const moments = momentRows(source).map((r) => String(idText(r.id)));
        const known = moments.length;
        ctx.state.player ??= { i: -1, playing: false };
        const asked = news.moment ? source.options.moment : undefined;
        if (asked === null || (known > 1 && moments.includes(String(asked)))) {
          ctx.state.player.playing = false;
          holdMoment(ctx, asked === null ? null : String(asked), 'data');
        } else if ((ctx.state.moment ?? null) !== null && (known < 2 || !moments.includes(ctx.state.moment))) {
          ctx.state.player.playing = false;
          holdMoment(ctx, null, 'data');
        }
        ctx.state.player.i = known > 1 && ctx.state.moment ? moments.indexOf(ctx.state.moment) : -1;
        ctx.state.pickNow ??= {};
        const { pickNow } = ctx.state;
        ctx.state.cardPick ??= ui.selection({ multiple: true, choosable: (key) => pickNow.can(key), on: (change) => pickNow.report(change) });
        ctx.state.stagePick ??= ui.selection({ choosable: (id) => pickNow.stages.has(id), on: (change) => pickNow.reportStage(change) });
        const { cardPick, stagePick } = ctx.state;
        const hosted = new Set(ctx.state.hosted ?? regions(source.options?.hosted));
        const titleBlock = (m) => {
          const title = ctx.select('.v-sm-title');
          title.parentElement.hidden = hosted.has('title') || !(text(m.o.title) || text(m.o.subtitle));
          title.hidden = !text(m.o.title);
          title.textContent = text(m.o.title);
          stagemap.markdown(ctx.select('.v-sm-sub'), text(m.o.subtitle) || null, { inline: true, field: 'options.subtitle' });
        };
        const showHead = () => {
          const head = ctx.select('.sm-head');
          head.hidden = [...head.children].every((el) => el.hidden || !el.childElementCount);
        };
        if (hosted.has('moments')) ctx.state.player.playing = false;
        const at = ctx.state.player.i;
        const folded = fold(source, at);
        ctx.state.foldSig = folded.sig;
        const host = ui.hostItems(ctx, () => folded.nodes);
        const seen = visible({ ...source, nodes: folded.nodes }, host);
        const trace = traceable(source);
        const wanted = ctx.state.highlight ?? readHighlight(source.options?.highlight, trace.cards, trace.links, trace.items);
        const kept = wanted.ids.filter((x) => trace.cards.includes(x));
        const hl = {
          ids: kept,
          links: wanted.links.filter((id) => trace.links.some((l) => l.id === id && kept.includes(l.from) && kept.includes(l.to))),
          items: wanted.items.filter((x) => trace.items.includes(x)),
          named: wanted.links.length > 0,
        };
        const tracing = (m) => {
          m.traceable = trace;
          m.hl = hl;
          m.lit = (l) => isLit(m.hl, l);
          m.setFilter = (next, by, via) => setFilter(ctx, m, next, by, via);
          m.apply = () => {};
        };
        const filtering = (m) => {
          m.filter = filterOf(ctx, m);
          m.keep = keepers(m, m.filter);
        };
        const variantOf = (target) => [ctx.state.variant, target.o.variant, target.variants[0]?.id].find((id) => target.variants.some((v) => v.id === id)) || null;
        const startSelected = () => {
          const how = { by: 'data', via: null };
          let stage = news.stage ? source.options.stage : undefined;
          if (news.selected) {
            const asked = source.options.selected;
            const { list, items, links, kind, stage: beside, noStage } = selectArgs(util.isObject(asked) ? asked : listOf(asked).filter((x) => x !== null).map(idText));
            const wanted = kind === 'card' ? list.map(cardKey) : kind === 'item' ? items.slice(-1).map(itemKey) : kind === 'link' ? links.slice(-1).map(linkKey) : [];
            cardPick.set(wanted.filter((key) => pickNow.ok.has(key)), how);
            if (stage === undefined) stage = kind === 'stage' ? (list[0] ?? null) : kind === 'all' && util.isObject(asked) ? null : (beside ?? (noStage ? null : undefined));
          }
          if (stage === null) stagePick.clear(how);
          else if (stage !== undefined && pickNow.stages.has(String(stage))) stagePick.set(String(stage), how);
        };
        const startFocus = (m) => {
          const first = !ctx.state.focusStarted;
          ctx.state.focusStarted = true;
          if (!news.focus) return;
          const asked = source.options.focus ?? {};
          const among = (list, ids) => listOf(list).filter((x) => ids.includes(String(idText(x))));
          const read = readFilter({ ...asked, kinds: among(asked.kinds, [...m.kinds.keys()]), statuses: among(asked.statuses, m.statuses.map((st) => st.id)) }, m);
          if (!read.problem) setFilter(ctx, m, read, 'data', null, !first);
        };
        const tellVariant = (m, switched) => {
          if (ctx.state.variantShown !== undefined && ctx.state.variantShown !== m.variant)
            ctx.emit('stagemap:variant', { variant: m.variant, from: ctx.state.variantShown, by: switched?.by ?? 'data', via: switched?.via ?? null });
          ctx.state.variantShown = m.variant;
        };
        const recheckPicks = (hostMade) => {
          const switched = ctx.state.variantBy;
          delete ctx.state.variantBy;
          const why = switched ? { by: 'data', via: 'variant' } : { by: hostMade ? 'host' : 'data', via: hostMade ? 'command' : null };
          cardPick.recheck(why);
          stagePick.recheck(why);
          return switched;
        };
        const end = (l, other) =>
          `${other(l).label}${l.kind.id ? ` (${l.kind.label}${l.label ? `: ${l.label}` : ''})` : l.label ? ` (${l.label})` : ''}${l.of?.length > 1 ? `, ${l.of.length} links` : ''}`;
        const ends = (m, list, other) =>
          m.relay
            ? d3
                .groups(list, (l) => end(l, other))
                .map(([words, same]) => {
                  const its = [...new Set(same.map((l) => l.item).filter((x) => x !== null))].map((id) => m.itemById.get(id)?.label ?? id);
                  return same.length > 1 ? `${words} ×${same.length}${its.length ? `, for ${its.join(', ')}` : ''}` : words;
                })
                .join('; ')
            : list.map((l) => end(l, other)).join('; ');
        const blockFacts = (b, m, visits = '') => {
          const steps = b.steps.map((s) => (s.link && linkWords(s.link) ? `(${linkWords(s.link)}) ` : '') + s.card.label);
          const status = m.itemById.get(b.id)?.status;
          return { title: b.label, meta: [b.group, sayWord('cards', { n: b.cards.length }), status && m.statusLookup.get(status) ? m.word(status) : null].filter(Boolean).join(', '), text: [b.text, visits].filter(Boolean).join('\n\n') || b.text, kpis: [['Route', steps.join(' → ')]] };
        };
        const factsOf = (n, m) => {
          if (n.block) return blockFacts(n, m);
          const all = m.every || (m.relay ? (m.real ?? m).links : m.links);
          const ins = all.filter((l) => l.to === n);
          const outs = all.filter((l) => l.from === n);
          if (n.pill) {
            const p = proxySummary(m, n);
            const inside = shortList(p.inside);
            const insideList = [...inside.shown.map((l) => `${l.from.label} → ${end(l, (x) => x.to)}`), ...(inside.more ? [inside.more] : [])].join('; ');
            return {
              title: p.title,
              meta: sayWord(p.pickedWord ? 'pillMetaPicked' : 'pillMeta', { where: n.wide ? n.stage.label : `${n.stage.label}, ${n.lane.label}`, picked: p.pickedWord }),
              text: sayWord('pillCards', { names: p.cardLines }),
              kpis: [
                ...(ins.length ? [['From', ends(m, ins, (l) => l.from)]] : []),
                ...(outs.length ? [['To', ends(m, outs, (l) => l.to)]] : []),
                ...(p.insideCount ? [[sayWord('insideKpi'), sayWord('insideDetail', { summary: p.insideWord, list: insideList })]] : []),
              ],
            };
          }
          const st = n.status ? m.statusLookup.get(n.status) : null;
          const isBuiltInNoOverride = Boolean(st && !st.toneOverride && STATUSES.includes(st.id));
          return {
            title: n.label,
            meta: [n.stage.flag ? `${n.stage.label} (${n.stage.flag})` : n.stage.label, n.lane.label, n.status && m.word(n.status), toneWord(m, n), n.subtitle, n.milestone && 'milestone']
              .filter(Boolean)
              .join(', '),
            text: [n.zone && `In the zone "${stagemap.markdown.escape(n.zone.label)}".`, n.text].filter(Boolean).join('\n\n'),
            kpis: [
              ...(m.relay && n.items.length ? [[n.items.length === 1 ? 'Item' : 'Items', n.items.map((id) => m.itemById.get(id).label).join(', ')]] : []),
              ...(ins.length ? [['From', ends(m, ins, (l) => l.from)]] : []),
              ...(outs.length ? [['To', ends(m, outs, (l) => l.to)]] : []),
            ],
            status: isBuiltInNoOverride ? kitStatus(n.status) : undefined,
            tone: isBuiltInNoOverride ? undefined : kitTone(st?.tone || cardTone(n)),
          };
        };
        const heldOf = (keys) => keys.filter((k) => !pickNow.drawn.has(k)).sort().join();
        const readPicks = (said) => {
          const given = model(source);
          given.source = source;
          given.variant = variantOf(given);
          inVariant(given, given.variant);
          const asked = new Map(host.apply(source.nodes).map((n) => [String(n.id), n]));
          const shownNow = new Set(seen.nodes.map((n) => String(n.id)));
          const byKey = new Map(given.nodes.map((n) => [cardKey(n.id), n]));
          const okCard = (id) => {
            const n = asked.get(String(id));
            return Boolean(n) && !n.disabled && (!n.hidden || shownNow.has(String(id)));
          };
          const blocks = new Map(relayBlocks({ ...given, links: given.links.filter((l) => !l.from?.hidden && !l.to?.hidden) }).map((b) => [b.id, b]));
          const records = new Map();
          const near = (n) => ({ ...given, links: given.links.filter((l) => (l.from === n || !l.from?.hidden) && (l.to === n || !l.to?.hidden)) });
          const linkAt = new Map(given.links.filter((l) => l.from && l.to).map((l) => [l.lid, l]));
          const itemOfLink = (l) => (l.item !== null && given.itemById.has(l.item) ? [l.item] : []);
          const endsOf = (l) => [...new Set([l.from, l.to].map((n) => String(n.id)))];
          const membersOf = (ids) => ids.map((id) => linkAt.get(id)).filter(Boolean).sort((a, b) => a.i - b.i);
          const linkFacts = (l) => {
            const [item] = itemOfLink(l);
            return {
              title: asText(l.label) || sayWord('linkPhrase', { from: l.from.label, to: l.to.label }),
              ...(typeof l.text === 'string' && l.text.trim() ? { text: l.text } : {}),
              kpis: [
                ...(l.kind.id ? [['Kind', l.kind.label]] : []),
                ['From', l.from.label],
                ['To', l.to.label],
                ...(asText(l.label) ? [['Label', asText(l.label)]] : []),
                ...(item === undefined ? [] : [['Item', given.itemById.get(item).label]]),
              ],
            };
          };
          const bundleFacts = (members) => {
            const short = shortList(members);
            const names = short.shown.map((l) => `- ${stagemap.markdown.escape(linkPhrase(l))}`).join('\n') + (short.more ? `\n\n${short.more}` : '');
            return { title: sayWord('links', { n: members.length }), text: sayWord('bundleMembers', { names }) };
          };
          const recordOf = (key) => {
            if (isItemKey(key)) {
              const item = blocks.get(itemOfKey(key));
              return item ? blockFacts(item, given, stayText(itemOfKey(key))) : null;
            }
            if (isLinkKey(key)) return linkAt.has(linkOfKey(key)) ? linkFacts(linkAt.get(linkOfKey(key))) : null;
            if (isBundleKey(key)) {
              const { ids } = bundleOfKey(key);
              const members = membersOf(ids);
              return members.length === ids.length ? bundleFacts(members) : null;
            }
            return byKey.has(key) ? factsOf(byKey.get(key), near(byKey.get(key))) : null;
          };
          const record = (key) => {
            if (!records.has(key)) records.set(key, recordOf(key));
            return records.get(key);
          };
          const cardsAt = new Map();
          const itemsAt = new Map();
          const tabled = Array.isArray(source.stays) && source.stays.length > 0;
          const linkStays = computeStays(tabled ? { ...source, stays: null } : source, given.variant).stays;
          const timed = tabled ? computeStays(source, given.variant).stays : linkStays;
          const linkedItems = new Set(given.links.map((l) => l.item));
          const visits = given.relay && listsItems(given) && tabled ? [...linkStays, ...timed.filter((v) => !linkedItems.has(v.item))] : linkStays;
          for (const v of visits) {
            const n = byKey.get(cardKey(v.card));
            if (!n || n.hidden) continue;
            if (!cardsAt.has(v.item)) cardsAt.set(v.item, []);
            if (!cardsAt.get(v.item).includes(v.card)) cardsAt.get(v.item).push(v.card);
            if (!itemsAt.has(v.card)) itemsAt.set(v.card, new Set());
            itemsAt.get(v.card).add(v.item);
          }
          const cardsOfItem = (id) => {
            const seen = cardsAt.get(id) ?? [];
            return [...seen, ...(blocks.get(id)?.cards ?? []).map((n) => String(n.id)).filter((c) => !seen.includes(c))];
          };
          const staysOfItem = new Map();
          for (const v of timed) {
            if (!staysOfItem.has(v.item)) staysOfItem.set(v.item, []);
            staysOfItem.get(v.item).push(v);
          }
          const stayPhrase = (v, label) => {
            const [card, start, end, note] = [label, v.start, v.end, v.note].map((x) => (x === null ? '' : stagemap.markdown.escape(x)));
            const when = v.start !== null && v.end !== null ? 'staySpan' : v.start !== null ? 'stayFrom' : v.end !== null ? 'stayUntil' : 'stayCard';
            return sayWord(v.note !== null ? `${when}Note` : when, { card, start, end, note });
          };
          const stayList = (id) =>
            [...(staysOfItem.get(id) ?? [])]
              .sort((a, b) => a.seq - b.seq)
              .map((v) => [byKey.get(cardKey(v.card)), v])
              .filter(([n]) => n && !n.hidden);
          const stayNumbers = (id) => {
            const at = new Map();
            stayList(id).forEach(([, v], i) => {
              at.set(v.card, [...(at.get(v.card) ?? []), i + 1]);
            });
            return at;
          };
          const stayText = (id) => {
            const lines = stayList(id).map(([n, v]) => stayPhrase(v, n.label));
            if (!lines.length) return '';
            const short = shortList(lines);
            return sayWord('staysHead', { lines: short.shown.map((l) => `- ${l}`).join('\n') + (short.more ? `\n\n${short.more}` : '') });
          };
          const rowAt = (card, item, at) => {
            const begun = timed.filter((v) => v.card === card && v.item === item && (at < 0 || v.step <= at)).sort((a, b) => a.seq - b.seq);
            const last = (key) => begun.findLast((v) => v[key] !== null)?.[key] ?? null;
            return {
              note: begun.map((v) => v.note).filter((x) => x !== null).join(' · '),
              status: last('status') ?? given.itemById.get(item)?.status ?? null,
              tone: last('tone'),
            };
          };
          const hereNow = (id, step) => {
            const here = new Set();
            for (const v of timed) if (v.card === id && v.step <= step && (v.until_step === null || step < v.until_step)) here.add(v.item);
            const names = given.items.filter((it) => here.has(it.id)).map((it) => it.label);
            return names.length ? sayWord('hereNow', { items: names.join(', ') }) : '';
          };
          const itemsOf = (ids) => given.items.filter((it) => ids.some((id) => itemsAt.get(id)?.has(it.id))).map((it) => it.id);
          const pickOf = (keys) => {
            if (!keys.length) return null;
            const lead = keys.at(-1);
            if (isItemKey(lead)) {
              const id = itemOfKey(lead);
              return { kind: 'item', id: null, ids: cardsOfItem(id), items: [id], details: record(lead) };
            }
            if (isLinkKey(lead)) {
              const l = linkAt.get(linkOfKey(lead));
              return l ? { kind: 'link', id: null, ids: endsOf(l), items: itemOfLink(l), links: [l.lid], details: record(lead) } : null;
            }
            if (isBundleKey(lead)) {
              const { ids: named } = bundleOfKey(lead);
              const members = membersOf(named);
              if (members.length !== named.length) return null;
              const cards = [...new Set([...members.map((l) => String(l.from.id)), ...members.map((l) => String(l.to.id))])];
              const items = given.items.filter((it) => members.some((l) => l.item === it.id)).map((it) => it.id);
              return { kind: 'bundle', id: null, ids: cards, items, links: members.map((l) => l.lid), details: record(lead) };
            }
            const ids = keys.map(cardOfKey);
            return { kind: 'card', id: cardOfKey(lead), ids, items: itemsOf(ids), details: record(lead) };
          };
          const listFor = (key) => {
            const entry = (k, label, name) => ({ key: k, label, name, picked: cardPick.values.includes(k) });
            const cardList = (ids) => ids.filter((id) => pickNow.ok.has(cardKey(id))).map((id) => entry(cardKey(id), byKey.get(cardKey(id)).label, sayWord('pickCard', { name: byKey.get(cardKey(id)).label })));
            const itemList = (ids) => ids.filter((id) => pickNow.ok.has(itemKey(id))).map((id) => entry(itemKey(id), given.itemById.get(id).label, sayWord('pickItem', { name: given.itemById.get(id).label })));
            const linkList = (links) => links.filter((l) => pickNow.ok.has(linkKey(l.lid))).map((l) => entry(linkKey(l.lid), linkPhrase(l), linkName(l)));
            let groups = [];
            if (isItemKey(key)) groups = [['pickCardsOf', cardList(cardsOfItem(itemOfKey(key)))]];
            else if (isLinkKey(key)) {
              const l = linkAt.get(linkOfKey(key));
              groups = l ? [['pickCardsOfLink', cardList(endsOf(l))], ['pickItemOfLink', itemList(itemOfLink(l))]] : [];
            } else if (isBundleKey(key)) {
              const members = membersOf(bundleOfKey(key).ids);
              groups = [['pickLinksOfBundle', linkList(members)], ['pickItemsOfBundle', itemList(given.items.filter((it) => members.some((l) => l.item === it.id)).map((it) => it.id))]];
            } else {
              const id = cardOfKey(key);
              groups = [['pickItemsOf', itemList(itemsOf([id]))], ['pickLinksOf', linkList(given.links.filter((l) => l.from && l.to && (String(l.from.id) === id || String(l.to.id) === id)))]];
            }
            return groups.map(([words, list]) => ({ words, list: [...list.filter((x) => x.picked), ...list.filter((x) => !x.picked)] })).filter((g) => g.list.length);
          };
          const bundleOk = (key) => {
            if (!isBundleKey(key)) return false;
            const { kind, ids } = bundleOfKey(key);
            if (ids.length < 2 || membersOf(ids).length !== ids.length) return false;
            if (kind === 'fold') return wholeBundles().has(key);
            if (kind === 'pair') return given.relay && !isOff(given.o, 'bundle_links') && pairLines(given, realLinks()).some((g) => bundleKey('pair', g.map((l) => l.lid)) === key);
            return kind === 'trunk' && isOn(given.o, 'bundle_links') && (wholeBundles().has(key) || trunkOfFolds(key, ids));
          };
          const trunkOfFolds = (key, ids) => {
            const real = realLinks();
            const cell = (n) => `${n.stage.id}/${n.lane.id}`;
            const now = (n) => folds.folded('stage', n.stage.id) || folds.folded('lane', n.lane.id);
            ctx.state.trunkShut ??= new Map();
            if (foldTrunk(real, CELL_GROUPS, ids, now)) {
              ctx.state.trunkShut.set(key, new Set(real.filter((l) => now(l.to)).map((l) => cell(l.to))));
              return true;
            }
            const was = ctx.state.trunkShut.get(key);
            return Boolean(was) && foldTrunk(real, CELL_GROUPS, ids, (n) => was.has(cell(n)));
          };
          const realLinks = () => given.links.filter((l) => l.from && l.to && shownNow.has(String(l.from.id)) && shownNow.has(String(l.to.id)));
          const CELL_GROUPS = [(n) => `c${n.id}`, (n) => `x${n.stage.id}/${n.lane.id}`, (n) => `s${n.stage.id}`];
          let wholes = null;
          const wholeBundles = () => {
            if (wholes) return wholes;
            wholes = new Set();
            const real = realLinks();
            for (const g of bundleGroups({ o: given.o, links: real })) wholes.add(bundleKey('trunk', g.links.map((l) => l.lid)));
            for (const [ga, gb] of CELL_GROUPS.flatMap((a) => CELL_GROUPS.map((b) => [a, b]))) {
              const lines = new Map();
              for (const l of real) {
                const [a, b] = [ga(l.from), gb(l.to)];
                if (a === b) continue;
                const at = JSON.stringify([a, b, l.kind.id ?? null]);
                lines.set(at, [...(lines.get(at) ?? []), l.lid]);
              }
              for (const ids of lines.values()) if (ids.length > 1) wholes.add(bundleKey('fold', ids));
            }
            return wholes;
          };
          const seenEnd = (n) => {
            const asking = asked.get(String(n.id));
            return Boolean(asking) && (!asking.hidden || shownNow.has(String(n.id)));
          };
          const stageOf = (id) => {
            const stage = id === null ? null : given.stages.find((x) => String(x.id) === id);
            return !stage ? null : { id, ids: [id], details: stageDetails(stage) };
          };
          pickNow.ok = new Set([
            ...[...byKey.keys()].filter((key) => okCard(cardOfKey(key))),
            ...[...blocks.values()].filter((b) => b.cards.some((n) => okCard(n.id))).map((b) => itemKey(b.id)),
            ...[...linkAt.values()].filter((l) => seenEnd(l.from) && seenEnd(l.to)).map((l) => linkKey(l.lid)),
          ]);
          pickNow.can = (key) => pickNow.ok.has(key) || bundleOk(key);
          pickNow.stages = new Set(given.panel ? given.stages.map((x) => String(x.id)) : []);
          pickNow.drawing = true;
          pickNow.drawn = new Set();
          pickNow.held = null;
          pickNow.report = ({ values, added = [], by, via = null }) => {
            const type = (key) => key.slice(0, key.indexOf(':'));
            let now = values;
            if (values.length) {
              const want = type(added.at(-1) ?? values.at(-1));
              now = values.filter((key) => type(key) === want);
              if (want === 'item' || want === 'link' || want === 'bundle') now = now.slice(-1);
              if (now.length !== values.length) cardPick.quiet(now);
            }
            said.set('card', pickOf(now), by, via);
            sayPicked(by === 'reader' && now.length ? record(now.at(-1))?.title : null);
            if (!pickNow.drawing && heldOf(now) !== pickNow.held) queueMicrotask(() => ctx.redraw());
          };
          pickNow.reportStage = ({ to, by, via = null }) => said.set('stage', stageOf(to), by, via);
          const sayPicked = (name) => {
            const line = ctx.select('.v-sm-picksay');
            if (line) line.textContent = name ? sayWord('saidPicked', { name }) : '';
          };
          const undrawn = new Map();
          return {
            pickOf,
            stageOf,
            listFor,
            stayText,
            stayNumbers,
            hereNow,
            rowAt,
            undrawn(key) {
              if (!undrawn.has(key)) {
                const where = isItemKey(key) ? { id: itemOfKey(key), field: 'items.text' } : isLinkKey(key) ? { id: linkOfKey(key), field: 'links.text' } : isBundleKey(key) ? { id: null, field: 'links.text' } : { id: cardOfKey(key), field: 'cards.text' };
                undrawn.set(key, record(key) && { ...record(key), ...where });
              }
              return undrawn.get(key);
            },
          };
        };
        if (!seen.nodes.length) {
          flowPause(ctx, false);
          ctx.handle('show', (value) => host.show(value));
          ctx.handle('hide', (value) => host.hide(value));
          ctx.handle('disable', (value) => host.disable(value));
          ctx.handle('enable', (value) => host.enable(value));
          const said = selections(ctx);
          const by = ctx.state.hostBy ? 'host' : 'data';
          const via = ctx.state.hostBy ? 'command' : null;
          said.hold();
          const picks = readPicks(said);
          startSelected();
          const switched = recheckPicks(Boolean(ctx.state.hostBy));
          const bare = model(seen, source);
          bare.empty = true;
          bare.source = source;
          bare.variant = variantOf(bare);
          tellVariant(bare, switched);
          said.sync('card', picks.pickOf(cardPick.values), by, via);
          said.sync('stage', picks.stageOf(stagePick.value), 'data');
          said.flush();
          pickNow.drawing = false;
          const letGo = (info) => {
            said.hold();
            cardPick.clear(info);
            stagePick.clear(info);
            said.flush();
          };
          ctx.outside((e) => {
            if ((!cardPick.values.length && stagePick.value === null) || (source.options?.outside_click === 'keep' && !ctx.root.contains(e.target)) || onHostControl(ctx.root, e) || e.target.closest?.('.sm-detail')) return;
            letGo({ by: 'reader', via: e.detail === 0 ? 'key' : 'click' });
          });
          ctx.handle('state', () => {
            const picked = picks.pickOf(cardPick.values);
            return { ...pickRecord(picked, stagePick.value), routing: source.options?.routing === 'fast' && !source.options.layout?.match(/levels|dates|relay/) ? 'fast' : 'fine', moment: ctx.state.moment ?? null, variant: bare.variant ?? null, full_screen: fs.open(), flow: 'off', highlight: highlighted(bare), focus: filtered(bare), folded: folds.listed(), ...host.state() };
          });
          ctx.handle('select', (value) => {
            const { list, items, links, kind, mixed, stage } = selectArgs(value);
            const how = { by: 'host', via: 'command' };
            const no = (why = '') => {
              console.warn(`stagemap stage-map: nothing to select at ${show(value)}${why}.`);
              return false;
            };
            if (mixed) return no(': its ids do not match its kind, or name more than one kind');
            if (stage !== null && !pickNow.stages.has(stage)) return no();
            if (kind === 'bundle') {
              noBundle();
              return false;
            }
            if (kind === 'all' && !list.length) {
              letGo(how);
              return true;
            }
            if (kind === 'stage') {
              if (!list.length) stagePick.clear(how);
              else if (list.length === 1 && pickNow.stages.has(list[0])) stagePick.set(list[0], how);
              else if (list.length !== 1 || bare.panel || !bare.stages.some((x) => x.id === list[0])) return no();
              return true;
            }
            const keys = kind === 'card' ? list.map(cardKey) : kind === 'item' ? items.map(itemKey) : kind === 'link' ? links.map(linkKey) : null;
            if (!keys || (kind !== 'card' && keys.length > 1) || !keys.every((key) => pickNow.ok.has(key))) return no();
            said.hold();
            if (keys.length) cardPick.set(keys, how);
            else cardPick.clear(how);
            if (stage !== null) stagePick.set(stage, how);
            said.flush();
            return true;
          });
          fs.listen((e) => {
            if (e.key !== 'Escape' || e.defaultPrevented || e.isComposing || e.keyCode === 229) return;
            if (cardPick.values.length) cardPick.clear({ by: 'reader', via: 'key' });
            else if (stagePick.value !== null) stagePick.clear({ by: 'reader', via: 'key' });
            else if (!fs.close('reader', 'key')) return;
            e.preventDefault();
            e.stopPropagation();
          });
          bare.hosted = hosted;
          bare.profile = profileOf(bare);
          tracing(bare);
          filtering(bare);
          hostCommands(ctx, bare, () => {}, bare.profile);
          filtering(bare);
          startFocus(bare);
          const none = Object.assign(document.createElement('p'), { className: 'sm-sub', textContent: 'No card to show.' });
          const keep = known > 1 && !hosted.has('moments');
          for (const part of ['picture', 'lanes', 'variants', 'zones', 'tiles', 'legend', 'filter', ...(keep ? [] : ['tools', 'steps', 'caption']), 'notes']) ctx.select(`.v-sm-${part}`)?.replaceChildren();
          for (const part of ['kicker', 'ptitle', 'ptext', 'fname', 'fnote']) ctx.select(`.v-sm-${part}`)?.replaceChildren();
          ctx.select('.v-sm-code code')?.replaceChildren();
          ctx.select('.v-sm-panel').hidden = true;
          titleBlock(bare);
          ctx.select('.sm-detail').hidden = hosted.has('details');
          ctx.select('.v-sm-zones').hidden = hosted.has('zones');
          if (!keep) for (const sel of ['.v-sm-tools', '.v-sm-caption', '.v-sm-steps']) ctx.select(sel).hidden = hosted.has('moments');
          ctx.select('.v-sm-filter').hidden = true;
          ctx.select('.v-sm-filtersay').textContent = '';
          ctx.state.panelHad = null;
          ctx.select('.v-sm-picture').append(none);
          ctx.select('.v-sm-summary').textContent = 'No card to show.';
          if (keep) {
            bare.summary = 'No card to show.';
            for (const sel of ['.v-sm-tools', '.v-sm-caption', '.v-sm-steps']) ctx.select(sel).hidden = false;
            steps(ctx, bare, { each() {} }, null);
          }
          showHead();
          ui.detailGone(ctx, () => {});
          return;
        }
        const m = model(seen, source);
        m.source = source;
        m.stacked = !m.levels && !m.dates && !m.relay && ctx.width < STACK_BELOW;
        if (m.relay || lookOf(m).head === 'left' || lookOf(m).text === 'lines') m.textWidth = measured(ctx.root);
        m.nameWidth = measured(ctx.root);
        if (lookOf(m).marks === 'circles') for (const [id, st] of m.statusLookup) if (CIRCLE_MARKS[id] && st.glyph === GLYPH[id]) st.glyph = CIRCLE_MARKS[id];
        const P = profileOf(m);
        m.profile = P;
        const { radii, strokes } = readPartTokens(ctx.root);
        m.radii = radii;
        m.cardRadius = radii.card ?? (lookNames(ctx.root, '--stagemap-radius-m') ? radii.look : null);
        const setLen = (name, val) => {
          if (val === null || val === undefined) ctx.root.style.removeProperty(name);
          else ctx.root.style.setProperty(name, `${val}px`);
        };
        setLen('--v-sm-chip-radius', radii.chip ?? m.cardRadius);
        setLen('--v-sm-badge-radius', radii.badge ?? m.cardRadius);
        setLen('--v-sm-stage-radius', radii.stage ?? m.cardRadius);
        setLen('--v-sm-card-radius', m.cardRadius);
        ctx.root.classList.toggle('v-sm-corner', m.cardRadius !== null);
        for (const [part, px] of Object.entries(strokes)) setLen(`--v-sm-${part}-stroke`, px);
        ctx.cleanup(() => {
          for (const v of ['--v-sm-chip-radius', '--v-sm-badge-radius', '--v-sm-stage-radius', '--v-sm-card-radius']) ctx.root.style.removeProperty(v);
          for (const part of Object.keys(strokes)) ctx.root.style.removeProperty(`--v-sm-${part}-stroke`);
        });
        for (const s of m.stages) s.folded = folds.folded('stage', s.id);
        for (const l of m.lanes) l.folded = folds.folded('lane', l.id);
        if (m.relay) for (const g of [...m.stages, ...m.lanes]) g.folded = false;
        tracing(m);
        const q = ctx.select;
        const said = selections(ctx);
        said.hold();
        const hostMade = Boolean(ctx.state.hostBy);
        const picks = readPicks(said);
        startSelected();
        const switched = recheckPicks(hostMade);
        m.hosted = hosted;
        m.player = m.steps.length > 1;
        titleBlock(m);
        q('.sm-detail').hidden = m.hosted.has('details');
        for (const sel of ['.v-sm-tools', '.v-sm-caption', '.v-sm-steps']) q(sel).hidden = m.hosted.has('moments');
        q('.v-sm-zones').hidden = m.hosted.has('zones');
        m.variant = variantOf(m);
        tellVariant(m, switched);
        m.allCards = cardCount(m);
        inVariant(m, m.variant);
        if (m.levels) {
          m.every = m.links;
          m.links = m.links.filter((l) => m.target && l.to === m.target && l.from !== m.target);
          m.zones = [];
        }
        if (m.dates) {
          m.every = m.links;
          m.links = [];
        }
        m.zones = m.zones.filter((z) => m.nodes.some((n) => n.zone === z));
        filtering(m);
        const focused = ctx.root.ownerDocument.activeElement?.closest?.('[data-fk]');
        const refocus = focused && ctx.root.contains(focused) ? focused.dataset.fk : null;
        const onFold = focused ? null : ctx.root.ownerDocument.activeElement?.closest?.('[data-fold]');
        const heldFold = onFold && ctx.root.contains(onFold) ? onFold.dataset.fold : null;
        const onMark = ctx.root.ownerDocument.activeElement?.closest?.('.v-sm-linkpick');
        const heldMark = onMark && ctx.root.contains(onMark) ? onMark.dataset.mark : null;
        variantSwitch(ctx, m);
        legend(ctx, m);
        filterBar(ctx, m);
        syncFilter(ctx, m, false);
        if (refocus) ctx.root.querySelector(`[data-fk="${CSS.escape(refocus)}"]`)?.focus({ preventScroll: true });
        const beside = m.panel && !m.hosted.has('stage') && ctx.width - PANEL_W - 12 >= widthNeed(m, ctx.width - PANEL_W - 12, P);
        q('.v-sm-body').classList.toggle('v-sm-beside', beside);
        q('.v-sm-panel').hidden = !m.panel || m.hosted.has('stage');
        const room = beside ? ctx.width - PANEL_W - 12 : ctx.width;
        const stacked = !m.levels && !m.dates && !m.relay && !beside && room < STACK_BELOW;
        m.stacked = stacked;
        const asList = m.relay && !beside && room < STACK_BELOW && relayRows(m).length > 0;
        if (asList) for (const key of ctx.root.querySelectorAll('.v-sm-legend .v-sm-swatch')) key.closest('li').remove();
        ctx.select('.v-sm-legend').hidden = !ctx.select('.v-sm-legend').firstElementChild;
        q('.v-sm-body').classList.toggle('v-sm-stacked', stacked);
        q('.v-sm-body').classList.toggle('v-sm-listed', asList);
        if (asList) q('.v-sm-panel').hidden = true;
        if (asList) ctx.root.classList.remove('v-sm-open');
        const carried = ctx.state.detail;
        const other = asList ? 'card:' : 'item:';
        if (carried?.ids && [carried.ids.focused, carried.ids.showing].some((key) => typeof key === 'string' && key.startsWith(other))) {
          const blocks = new Map(relayBlocks(m).map((b) => [b.id, b]));
          const across = (key) => {
            if (typeof key !== 'string' || !key.startsWith(other)) return key;
            if (!asList) {
              const lead = blocks.has(itemOfKey(key)) ? leadCard(blocks.get(itemOfKey(key))) : undefined;
              return lead ? cardKey(lead.id) : null;
            }
            const items = m.nodes.find((n) => cardKey(n.id) === key)?.items ?? [];
            const picked = cardPick.value !== null && isItemKey(cardPick.value) ? itemOfKey(cardPick.value) : null;
            const item = items.includes(picked) && blocks.has(picked) ? picked : items.find((id) => blocks.has(id));
            return item === undefined ? null : itemKey(item);
          };
          carried.ids.focused = across(carried.ids.focused);
          carried.ids.showing = null;
          carried.focused = -1;
          carried.showing = -1;
        }
        const pickLead = cardPick.value;
        m.itemPick = !asList && pickLead !== null && isItemKey(pickLead) ? itemOfKey(pickLead) : null;
        m.linkPick = !asList && linksOfKey(pickLead) ? new Set(linksOfKey(pickLead)) : null;
        if (asList) q('.v-sm-body').classList.remove('v-sm-reading');
        const drawing = m.levels ? drawLevels : m.dates ? drawDates : asList ? drawList : m.relay ? drawRelay : stacked ? drawStack : drawGrid;
        if (!m.levels && !m.dates && !m.relay) {
          foldView(m, stacked);
          if (m.real) filtering(m);
        }
        if (drawing === drawRelay) {
          pairView(m);
          if (m.real) filtering(m);
        }
        m.pairItems = m.linkPick ? pairItemsOf(m, pickLead, m.linkPick) : null;
        pickNow.drawn = new Set(asList ? relayBlocks(m).map((b) => itemKey(b.id)) : m.nodes.filter((n) => !n.pill).map((n) => cardKey(n.id)));
        pickNow.held = heldOf(cardPick.values);
        m.pick = new Set(cardPick.values.filter((k) => isCardKey(k) && !pickNow.drawn.has(k)).map(cardOfKey));
        m.flow = isOn(m.o, 'flow') && !isOff(m.o, 'motion') && (drawing === drawGrid || drawing === drawRelay) && m.links.length > 0 && !stagemap.reducedMotion();
        m.links.forEach((l, i) => {
          l.flow = m.flow ? { k: i, el: null } : null;
        });
        ctx.root.classList.toggle('v-sm-flowfew', m.flow && m.links.length > FLOW_ALL);
        if (m.relay) {
          m.rowAt = picks.rowAt;
          m.canItem = (id) => pickNow.ok.has(itemKey(id));
        }
        const { names, svg, cards, heads } = drawing(ctx, m, Math.max(MIN_ROOM, room), P);
        const routed = drawing === drawGrid && m.routing === 'fast' ? 'fast' : 'fine';
        m.drawNote = routed === 'fast' && m.o.routing !== 'fast' ? sayWord('routedFast', { n: m.links.length }) : null;
        q('.v-sm-frame').classList.toggle('v-sm-ltr', !m.dates && !asList);
        q('.v-sm-frame').classList.toggle('v-sm-portrait', isPortrait(m) && drawing === drawGrid);
        q('.v-sm-picture').classList.toggle('v-sm-table', m.dates);
        if (m.hosted.has('title')) svg.attr('aria-label', name(m, true));
        q('.v-sm-lanes').replaceChildren(names.node());
        q('.v-sm-picture').replaceChildren(svg.node());
        for (const el of svg.node().querySelectorAll('.v-sm-linkpick')) el.setAttribute('aria-pressed', String(cardPick.values.includes(el.dataset.mark)));
        if (heldMark !== null) {
          const again = [...svg.node().querySelectorAll('.v-sm-linkpick')].find((el) => el.dataset.mark === heldMark);
          const ids = (linksOfKey(heldMark) ?? []).map(String);
          const first = again ? null : (m.real ?? m).links.find((l) => ids.includes(String(l.lid)));
          const near = first && (svg.node().querySelector(asList ? `[data-item="${CSS.escape(String(first.item))}"]` : `[data-card="${CSS.escape(String(first.from.id))}"]`) ?? (asList ? svg.node().querySelector('.v-sm-block') : null));
          if (again) again.focus({ preventScroll: true });
          else if (near) queueMicrotask(() => ctx.root.contains(ctx.root.ownerDocument.activeElement) || near.isConnected === false || near.focus({ preventScroll: true }));
        }
        const oldBoxes = ctx.state.cardBoxes;
        delete ctx.state.cardBoxes;
        if (oldBoxes && !asList && !stagemap.reducedMotion()) {
          const duration = motionDuration(ctx.root);
          const easing = getComputedStyle(ctx.root).getPropertyValue('--stagemap-motion-ease').trim() || 'cubic-bezier(0.2, 0, 0, 1)';
          if (duration > 0) {
            cards.each(function (n) {
              if (!n || n.id == null) return;
              const id = String(n.id);
              const old = oldBoxes.get(id);
              if (old) {
                const now = this.getBoundingClientRect();
                const dx = old.left - now.left;
                const dy = old.top - now.top;
                if (Math.abs(dx) > 0.5 || Math.abs(dy) > 0.5) {
                  this.animate([{ transform: `translate(${dx}px, ${dy}px)` }, { transform: 'none' }], { duration, easing });
                }
              } else {
                this.animate([{ opacity: 0 }, {}], { duration, easing });
              }
            });
          }
        }

        const zones = q('.v-sm-zones');
        zones.replaceChildren(
          ...m.zones
            .filter((z) => z.text)
            .map((z) => {
              const div = document.createElement('div');
              const head = div.appendChild(document.createElement('b'));
              stagemap.markdown(head, z.text, { inline: true, field: 'zones.text', id: z.id });
              return div;
            }),
        );

        const tiles = q('.v-sm-tiles');
        tiles.replaceChildren();
        if (m.o.summary) {
          const tile = (big, small) => {
            const div = document.createElement('div');
            div.append(Object.assign(document.createElement('b'), { textContent: big }), Object.assign(document.createElement('span'), { textContent: small }));
            tiles.append(div);
          };
          tile(String(cardCount(m)), cardCount(m) === 1 ? 'card' : 'cards');
          tile(`${m.stages[0].label} → ${m.stages.at(-1).label}`, sayWord('stages', { n: m.stages.length }));
          if (m.relay) tile(String(relayRows(m).length), relayRows(m).length === 1 ? 'item' : 'items');
          else tile(m.lanes.map((l) => l.label).join(' / '), sayWord('lanes', { n: m.lanes.length }));
        }

        const real = m.real ?? m;
        const count = (stId) => real.nodes.filter((n) => n.status === stId).length;
        const statuses = m.statuses
          .filter((st) => count(st.id))
          .map((st) => `${count(st.id)} ${st.label}`)
          .join(', ');
        const listed = (list) => list.map((x) => x.label).join(', ');
        const variantNote = m.variant ? ` Variant: ${m.variants.find((v) => v.id === m.variant).label}.` : '';
        if (m.levels) {
          const t = m.target;
          const arrived = t ? [...new Set(m.links.map((l) => l.from))] : [];
          m.summary =
            `A stage map drawn as ${m.lanes.length} levels (${listed(m.lanes)}) holding ${cardCount(m)} cards` +
            (t ? `, flowing into ${t.label}; ${arrived.length} reach it: ${listed(arrived) || 'none'}.` : '.') +
            variantNote +
            (statuses ? ` ${statuses}.` : '');
        } else if (m.dates) {
          const dated = m.stages.map((s) => (s.date ? `${s.label} (${fmtDay(s.date)})` : s.label));
          m.summary =
            `A stage map drawn as a table of ${m.lanes.length} lanes (${listed(m.lanes)}) by ${m.stages.length} ` +
            `stages (${dated.join(', ')}), with ${m.nodes.length} cards as chips` +
            `${m.nodes.some((n) => n.milestone) ? `; milestones: ${listed(m.nodes.filter((n) => n.milestone))}` : ''}.` +
            variantNote +
            (statuses ? ` ${statuses}.` : '');
        } else if (m.relay) {
          const rows = relayRows(m);
          m.summary =
            `A relay map of ${sayWord('items', { n: rows.length })} (${listed(rows)}) through ${m.stages.length} stages (${listed(m.stages)}), ` +
            `with ${real.nodes.length} cards and ${real.links.length} links; each item has its own row.` +
            variantNote +
            (statuses ? ` ${statuses}.` : '');
        } else {
          m.summary =
            `A stage map of ${real.nodes.length} cards in ${m.stages.length} stages (${listed(m.stages)}) and ` +
            `${m.lanes.length} lanes (${listed(m.lanes)}), with ${real.links.length} links.` +
            variantNote +
            (statuses ? ` ${statuses}.` : '');
        }
        if (m.real) {
          const shut = [...m.stages.filter((s) => s.folded).map((s) => `stage ${s.label}`), ...m.lanes.filter((l) => l.folded).map((l) => `lane ${l.label}`)];
          if (shut.length) m.summary += ` Folded: ${shut.join(', ')}; each shows as pills with its counts, and a button unfolds it.`;
        }
        const undrawn = m.every ? m.every.length - m.links.length : 0;
        if (undrawn) m.summary += sayWord('linksUndrawn', { n: undrawn });
        const flagged = m.stages.filter((s) => s.flag);
        if (flagged.length) m.summary += ` Flagged: ${flagged.map((s) => `${s.label}, ${s.flag}`).join('; ')}.`;
        q('.v-sm-summary').textContent = m.summary;

        let shown = null;
        let restCard = null;
        const resting = () => {
          const s = m.player ? m.steps[ctx.state.player?.i ?? -1] : null;
          return s ? { id: s.stage ? s.stage.id : null, entry: stepEntry(s) } : null;
        };
        let glimpse = null;
        const refresh = () => {
          if (!glimpse) return paint(false);
          const kept = [m.itemPick, m.linkPick, m.pairItems];
          [m.itemPick, m.linkPick, m.pairItems] = [glimpse.item, glimpse.links, glimpse.pair];
          try {
            paint(true);
          } finally {
            [m.itemPick, m.linkPick, m.pairItems] = kept;
          }
        };
        let rowsOf = null;
        let rowsLit = [];
        const lightRows = (id) => {
          rowsOf ??= d3.group(svg.node().querySelectorAll('.v-sm-row'), (el) => el.dataset.row);
          const now = id === null ? [] : (rowsOf.get(String(id)) ?? []);
          for (const el of rowsLit) if (!now.includes(el)) el.classList.remove('v-sm-rowon');
          for (const el of now) el.classList.add('v-sm-rowon');
          rowsLit = now;
        };
        const paint = (looking) => {
          const on = shown ?? restCard;
          const stage = m.panel && !asList ? (stagePick.value ?? resting()?.id ?? null) : null;
          const own = Boolean(looking || (!on && (m.itemPick || m.linkPick)));
          const active = Boolean(on) || own;
          const picked = !m.relay && m.o.light_chain === true ? cardPick.values.filter(isCardKey).map(cardOfKey) : [];
          const onPicked = Boolean(on) && (on.pill ? holdsPick(m, on) : picked.includes(String(on.id)));
          m.chain = onPicked && picked.length ? { card: on, links: chainOf(m.real?.links ?? m.every ?? m.links, picked) } : null;
          const ofPair = (l) => (l.of ?? [l]).some((x) => m.pairItems.has(x.item));
          const reached = (l) => (own ? (m.itemPick ? inChain(m, l) : m.pairItems ? ofPair(l) : inLinkPick(m, l)) : touches(m, l, on));
          const step = m.player ? (ctx.state.player?.i ?? -1) : -1;
          const traced = m.hl.ids.length > 0 || m.hl.items.length > 0;
          const dim = traced || m.keep.active;
          const keeps = (l) => (!traced || m.lit(l)) && m.keep.link(l);
          m.shown = on;
          ctx.root.classList.toggle('v-sm-traced', dim);
          for (const l of m.links) {
            const lit = m.lit(l);
            const touch = reached(l);
            const reveal = lit || (active ? touch : step >= 0 && playsAt(l, step));
            for (const el of ownParts(l)) {
              el.classList.toggle('v-sm-faded', dim ? !keeps(l) : active && !touch);
              if (l.kind.quiet) el.classList.toggle('v-sm-quiet', !reveal);
            }
          }
          for (const b of m.bundles ?? []) {
            const lit = b.links.some(m.lit);
            const touch = b.links.some(reached);
            const reveal = lit || (active ? touch : step >= 0 && b.links.some((l) => playsAt(l, step)));
            for (const el of b.parts) {
              el.classList.toggle('v-sm-faded', dim ? !b.links.some(keeps) : active && !touch);
              if (b.kind.quiet) el.classList.toggle('v-sm-quiet', !reveal);
            }
          }
          const all = m.every || m.links;
          const near = new Set(all.filter(reached).flatMap((l) => [l.from, l.to]));
          const real = m.real ?? m;
          const held = new Set([...m.hl.ids, ...(real.every || real.links).filter((l) => l.item !== null && m.hl.items.includes(l.item)).flatMap((l) => [l.from.id, l.to.id])]);
          cards.each(function (n) {
            if (n.block) {
              const clear = (!traced || m.hl.items.includes(n.id) || n.cards.some((c) => held.has(c.id))) && (!m.keep.active || n.cards.some(m.keep.card));
              this.classList.toggle('v-sm-dim', dim && !clear && n !== shown);
              for (const r of n.rows) r.el.classList.toggle('v-sm-faded', dim && r.link !== null && !keeps(r.link));
              return;
            }
            const clear = (!traced || (n.pill ? n.cards.some((c) => held.has(c.id)) : held.has(n.id))) && m.keep.card(n);
            const holds = holdsPick(m, n);
            const beside = near.has(n) || n.stage.id === stage;
            this.classList.toggle('v-sm-near', holds || (dim ? clear : active && beside));
            this.classList.toggle('v-sm-dim', !holds && n !== on && ((dim && !clear) || ((Boolean(restCard) || own) && !beside)));
          });
          if (m.relay) lightRows(m.itemPick);
          flowSync(ctx, m);
        };
        const looksAt = { pointer: null, mark: null, button: null };
        let seenKey = null;
        const seeing = (key) => {
          if (!m.relay || asList || !key) return null;
          if (isItemKey(key)) return { item: itemOfKey(key), links: null, pair: null };
          const ids = linksOfKey(key);
          return ids ? { item: null, links: new Set(ids), pair: pairItemsOf(m, key, new Set(ids)) } : null;
        };
        const lookFrom = (source, key) => {
          looksAt[source] = key;
          const next = looksAt.pointer ?? looksAt.mark ?? looksAt.button;
          if (next === seenKey) return;
          seenKey = next;
          glimpse = seeing(next);
          refresh();
        };
        ctx.outside(said.hold);
        let headClick = null;
        const noteHead = (e) => {
          headClick = e.target.closest?.('.v-sm-stagebtn') ? e : null;
        };
        ctx.root.addEventListener('click', noteHead, true);
        ctx.cleanup(() => ctx.root.removeEventListener('click', noteHead, true));
        let hostClick = null;
        ctx.outside((e) => {
          hostClick = onHostControl(ctx.root, e) ? e : null;
        });
        const hearing = (click) => click !== null && click.eventPhase !== Event.NONE;
        const keeping = Object.create(cardPick, { clear: { value: (info) => (hearing(headClick) || (info?.by === 'reader' && hearing(hostClick)) ? false : cardPick.clear(info)) } });
        let looked = null;
        cards
          .on('mouseenter.look focus.look', (_, n) => {
            looked = n;
          })
          .on('mouseleave.look blur.look', () => {
            looked = null;
          });
        const restPick = (n) => {
          restCard = null;
          const lead = cardPick.value;
          if (lead === null || !isCardKey(lead) || pickNow.drawn.has(lead)) return false;
          const drawn = cardPick.values.some((k) => pickNow.drawn.has(k));
          const over = Boolean(n) && !n.pill && looked !== n && cardPick.values.includes(cardKey(n.id));
          if (n ? !over : drawn) return false;
          restCard = m.real?.nodes.find((x) => cardKey(x.id) === lead) ?? null;
          if (!restCard) return false;
          const panel = ctx.select('.sm-detail');
          if (over) {
            const count = panel.querySelector('.sm-d-picked');
            const f = picks.undrawn(lead);
            ui.record(panel, f, '', { field: f.field, id: f.id });
            if (count) panel.append(count);
            for (const el of cards.nodes()) el.classList.remove('sm-on', 'sm-off');
          }
          ctx.root.classList.add('sm-dim');
          const { stage, lane } = restCard;
          const where = sayWord(stage.folded && lane.folded ? 'foldedBoth' : stage.folded ? 'foldedStage' : 'foldedLane', { stage: stage.label, lane: lane.label });
          panel.querySelector('.sm-d-head')?.append(Object.assign(document.createElement('span'), { className: 'sm-d-meta v-sm-foldline', textContent: where }));
          if (over) panel.style.minHeight = `${Math.max(Number.parseFloat(panel.style.minHeight) || 0, Math.min(Math.ceil(panel.getBoundingClientRect().height), 240))}px`;
          return over;
        };
        const holds = (n) => !n || cardPick.values.includes(n.block ? itemKey(n.id) : n.pill ? n.id : cardKey(n.id)) || keyboardOn(n);
        const keyboardOn = (n) => {
          const at = ctx.root.ownerDocument.activeElement;
          try {
            return Boolean(at) && cards.nodes().includes(at) && d3.select(at).datum() === n && at.matches(':focus-visible');
          } catch {
            return false;
          }
        };
        const stepNow = () => (m.player ? (ctx.state.player?.i ?? -1) : Number.POSITIVE_INFINITY);
        const hereLine = (n) => {
          const panel = ctx.select('.sm-detail');
          for (const old of panel.querySelectorAll('.v-sm-herenow')) old.remove();
          const words = n && holds(n) && !n.pill && !n.block && !m.hosted.has('details') ? picks.hereNow(String(n.id), stepNow()) : '';
          if (!words) return false;
          const line = Object.assign(ctx.root.ownerDocument.createElement('p'), { className: 'v-sm-herenow', textContent: words });
          const first = panel.querySelector('.v-sm-picks, .sm-d-picked');
          if (first) first.before(line);
          else panel.append(line);
          return true;
        };
        const staysBox = (n) => {
          const panel = ctx.select('.sm-detail');
          for (const old of panel.querySelectorAll('.v-sm-visits')) old.remove();
          const words = n?.block && holds(n) && !m.hosted.has('details') ? picks.stayText(n.id) : '';
          if (!words) return false;
          const box = Object.assign(ctx.root.ownerDocument.createElement('div'), { className: 'sm-d-text v-sm-visits' });
          stagemap.markdown(box, words, { field: 'items.text', id: n.id });
          const first = panel.querySelector('.v-sm-picks, .sm-d-picked');
          if (first) first.before(box);
          else panel.append(box);
          return true;
        };
        m.stepped = () => hereLine(shown);
        ctx.state.pressPick = (key, e) => {
          ctx.state.panelFocus = true;
          cardPick.set([key], { by: 'reader', via: e.detail === 0 ? 'key' : 'click' });
          if (ctx.state.panelFocus && heldOf(cardPick.values) === pickNow.held) settlePanelFocus();
        };
        const shortened = ({ words, list }) => ({ words, short: shortList(list, list.filter((one) => one.picked).length) });
        const sigOf = ({ words, short }) => JSON.stringify([sayWord(words), short.shown.map((one) => [one.key, one.label, one.name]), short.more]);
        const make = ({ words, short }) => {
          const doc = ctx.root.ownerDocument;
          const box = doc.createElement('div');
          box.className = 'v-sm-picks';
          box.dataset.sig = sigOf({ words, short });
          box.setAttribute('role', 'group');
          box.setAttribute('aria-label', sayWord(words));
          box.append(Object.assign(doc.createElement('span'), { className: 'v-sm-pickhead', textContent: sayWord(words) }));
          box.firstChild.setAttribute('aria-hidden', 'true');
          for (const one of short.shown) {
            const b = Object.assign(doc.createElement('button'), { type: 'button', className: 'sm-btn v-sm-pickbtn', textContent: one.label });
            b.dataset.pick = one.key;
            b.setAttribute('aria-label', one.name);
            b.addEventListener('click', (e) => ctx.state.pressPick(b.dataset.pick, e));
            box.append(b);
          }
          if (short.more) box.append(Object.assign(doc.createElement('span'), { className: 'v-sm-pickmore', textContent: short.more }));
          return box;
        };
        const panelList = (n) => {
          const panel = ctx.select('.sm-detail');
          const doc = ctx.root.ownerDocument;
          const old = [...panel.children].filter((el) => el.classList.contains('v-sm-picks'));
          if (old.length) for (const el of [...panel.children]) if (!old.includes(el) && !el.classList.contains('sm-d-picked') && old[0].compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING) old[0].before(el);
          const here = [hereLine(n), staysBox(n)].some(Boolean);
          const key = n ? (n.pill ? null : n.block ? itemKey(n.id) : cardKey(n.id)) : cardPick.value;
          const groups = key === null || !holds(n) || m.hosted.has('details') ? [] : picks.listFor(key);
          const count = panel.querySelector('.sm-d-picked');
          const lists = groups.map(shortened);
          if (old.length !== lists.length || !lists.every((one, i) => old[i].dataset.sig === sigOf(one))) {
            for (const el of old) el.remove();
            for (const one of lists) {
              if (count) count.before(make(one));
              else panel.append(make(one));
            }
          }
          if (count) panel.append(count);
          if (key !== null && isBundleKey(key) && groups.length) panel.querySelector('.sm-d-text')?.remove();
          if (groups.length || here) panel.style.minHeight = `${Math.max(Number.parseFloat(panel.style.minHeight) || 0, Math.min(Math.ceil(panel.getBoundingClientRect().height), 240))}px`;
          if (!ctx.state.panelFocus && ctx.state.pickFocus && !panel.contains(doc.activeElement)) {
            const again = [...panel.querySelectorAll('.v-sm-pickbtn')].find((b) => b.dataset.pick === ctx.state.pickFocus);
            if (again) again.focus({ preventScroll: true });
            else settlePanelFocus();
          }
          if (looksAt.button !== null && !panel.contains(doc.activeElement)) lookFrom('button', null);
        };
        const settlePanelFocus = () => {
          ctx.state.panelFocus = false;
          ctx.state.pickFocus = null;
          const panel = ctx.select('.sm-detail');
          if (panel.contains(ctx.root.ownerDocument.activeElement)) return;
          const head = panel.querySelector('.sm-d-title');
          if (!head) return;
          head.setAttribute('tabindex', '-1');
          head.focus({ preventScroll: true });
        };
        const panelEl = ctx.select('.sm-detail');
        panelEl.replaceChildren = (...nodes) => {
          const at = ctx.root.ownerDocument.activeElement;
          if (panelEl.contains(at) && at.classList.contains('sm-d-title')) {
            ctx.state.panelHad = { pick: null, title: true, keys: keyed(at), card: ctx.state.detailBack };
            panelEl.focus({ preventScroll: true });
            queueMicrotask(() => queueMicrotask(() => putBack()));
          }
          if (nodes.length) Element.prototype.replaceChildren.apply(panelEl, nodes);
          else for (const el of [...panelEl.childNodes]) if (!el.classList?.contains('v-sm-picks')) el.remove();
        };
        ctx.cleanup(() => delete panelEl.replaceChildren);
        const keyed = (el) => {
          try {
            return el.matches(':focus-visible');
          } catch {
            return true;
          }
        };
        panelEl.setAttribute('role', 'region');
        const titled = text(source.options?.title);
        panelEl.setAttribute('aria-label', titled ? sayWord('panelNameOf', { title: titled }) : sayWord('panelName'));
        panelEl.tabIndex = -1;
        let drawn = true;
        ctx.cleanup(() => {
          drawn = false;
          const at = ctx.root.ownerDocument.activeElement;
          if (panelEl.contains(at) && !(at === panelEl && ctx.state.panelHad)) ctx.state.panelHad = { pick: at.dataset?.pick ?? null, title: at.classList.contains('sm-d-title'), keys: keyed(at), card: ctx.state.detailBack };
        });
        const tabbable = (box) => [...box.querySelectorAll('a[href], button, input, select, textarea, [tabindex]')].filter((el) => el.tabIndex >= 0 && !el.disabled && el.getClientRects().length);
        const between = (card) =>
          tabbable(ctx.root).filter(
            (el) => card.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING && el.compareDocumentPosition(panelEl) & Node.DOCUMENT_POSITION_FOLLOWING && !panelEl.contains(el) && !cards.nodes().includes(el),
          );
        const keyOf = (el) => {
          const n = d3.select(el).datum();
          return n.block ? itemKey(n.id) : n.pill ? n.id : cardKey(n.id);
        };
        const markOf = (key) => cards.nodes().find((el) => keyOf(el) === key);
        const onTab = (e) => {
          if (e.key !== 'Tab' || e.altKey || e.ctrlKey || e.metaKey || e.defaultPrevented) return;
          const at = e.target;
          const onCard = cards.nodes().find((el) => el === at);
          const card = onCard ?? markOf(ctx.state.tabbedFrom);
          if (!card) return;
          const [inside, mid] = [tabbable(panelEl), between(card)];
          if (!inside.length || !mid.length) return;
          const after = tabbable(ctx.root).filter((el) => panelEl.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING && !panelEl.contains(el));
          let to = null;
          if (onCard) to = e.shiftKey ? null : inside[0];
          else if (!e.shiftKey && at === inside.at(-1)) to = mid[0];
          else if (!e.shiftKey && at === mid.at(-1)) {
            if (!after.length) inside.at(-1).focus({ preventScroll: true });
            else to = after[0];
          } else if (e.shiftKey && (at === inside[0] || (panelEl.contains(at) && !inside.includes(at)))) to = card;
          else if (e.shiftKey && at === mid[0]) to = inside.at(-1);
          else if (e.shiftKey && at === after[0]) to = mid.at(-1);
          if (!to) return;
          e.preventDefault();
          ctx.state.pickFocus = null;
          if (onCard) ctx.state.tabbedFrom = keyOf(card);
          to.focus();
        };
        let backwards = false;
        const noteKey = (e) => {
          backwards = e.key === 'Tab' && e.shiftKey;
        };
        const onBack = (e) => {
          const card = backwards && !ctx.root.contains(e.relatedTarget) ? markOf(ctx.state.tabbedFrom) : null;
          if (card && e.target === tabbable(panelEl).at(-1)) between(card).at(-1)?.focus();
        };
        const byPointer = () => {
          ctx.state.tabbedFrom = null;
        };
        const page = ctx.root.ownerDocument;
        ctx.root.addEventListener('keydown', onTab);
        panelEl.addEventListener('focusin', onBack);
        page.addEventListener('keydown', noteKey, true);
        page.addEventListener('pointerdown', byPointer, true);
        ctx.cleanup(() => {
          ctx.root.removeEventListener('keydown', onTab);
          panelEl.removeEventListener('focusin', onBack);
          page.removeEventListener('keydown', noteKey, true);
          page.removeEventListener('pointerdown', byPointer, true);
        });
        const putBack = () => {
          const had = ctx.state.panelHad;
          if (!had || !drawn) return;
          ctx.state.panelHad = null;
          const doc = ctx.root.ownerDocument;
          const at = doc.activeElement;
          if (panelEl.contains(at) && !(at === panelEl && had.title)) return;
          if (at !== doc.body && at !== panelEl && !(had.keys && cards.nodes().includes(at))) return;
          const button = () => (had.pick === null ? null : ([...panelEl.querySelectorAll('.v-sm-pickbtn')].find((b) => b.dataset.pick === had.pick) ?? null));
          const head = had.title && panelEl.querySelector('.sm-d-title');
          if (button()) button().focus({ preventScroll: true });
          else if (head) {
            head.setAttribute('tabindex', '-1');
            head.focus({ preventScroll: true });
          } else if (!had.keys) panelEl.focus({ preventScroll: true });
          else if (at === doc.body || at === panelEl) {
            const card = markOf(had.card) ?? cards.nodes().find((el) => el.tabIndex === 0);
            if (!card) return;
            for (const el of cards.nodes()) el.tabIndex = el === card ? 0 : -1;
            card.focus({ preventScroll: true });
            button()?.focus({ preventScroll: true });
          }
        };
        queueMicrotask(() => queueMicrotask(putBack));
        const onFocusIn = (e) => {
          if (e.target.dataset?.pick) ctx.state.pickFocus = e.target.dataset.pick;
        };
        const onFocusOut = (e) => {
          const el = e.target;
          queueMicrotask(() => {
            if (el.isConnected && el.dataset?.pick) ctx.state.pickFocus = null;
          });
        };
        panelEl.addEventListener('focusin', onFocusIn);
        panelEl.addEventListener('focusout', onFocusOut);
        ctx.cleanup(() => {
          panelEl.removeEventListener('focusin', onFocusIn);
          panelEl.removeEventListener('focusout', onFocusOut);
        });
        const wasOn = !ctx.state.foldFocus && !heldFold ? ctx.state.detail?.ids?.focused : null;
        const goneTo = wasOn ? m.real?.pillOf.get(m.real.nodes.find((n) => cardKey(n.id) === wasOn)) : null;
        if (goneTo) ctx.state.detail.ids.focused = goneTo.id;
        if (ctx.state.restedOver && ctx.state.detail?.ids) ctx.state.detail.ids.showing = null;
        const details = ui.detail(
          ctx,
          cards,
          (n) => (n.pill ? factsOf(n, m) : { ...factsOf(n, m), id: n.id }),
          asList ? 'Tap an item for its route, or use Tab and the arrow keys.' : `Hover or tap a card for its stage, ${m.relay ? 'items' : 'lane'} and status, or use Tab and the arrow keys.`,
          {
            onShow: (n) => {
              shown = n;
              for (const el of ctx.root.querySelectorAll('.v-sm-foldpill[aria-pressed]')) el.removeAttribute('aria-pressed');
              ctx.state.restedOver = restPick(n);
              if (ctx.state.restedOver) shown = null;
              refresh();
              panelList(ctx.state.restedOver ? null : n);
            },
            key: (n) => (n.block ? itemKey(n.id) : n.pill ? n.id : cardKey(n.id)),
            selection: keeping,
            undrawn: picks.undrawn,
            field: (n) => (n.block ? 'items.text' : 'cards.text'),
            many: true,
            disabled: (n) => (n.disabled ? n.reason : null),
            outside: m.o.outside_click !== 'keep',
          },
        );
        let heldAt = 0;
        const holdLists = () => {
          const width = panelEl.getBoundingClientRect().width;
          if (!width || width === heldAt || stacked || asList || m.hosted.has('details')) return;
          heldAt = width;
          const probe = panelEl.cloneNode(false);
          probe.removeAttribute('role');
          probe.removeAttribute('aria-label');
          probe.setAttribute('aria-hidden', 'true');
          probe.style.cssText = `position:absolute;visibility:hidden;width:${width}px`;
          panelEl.after(probe);
          let tallest = Number.parseFloat(panelEl.style.minHeight) || 0;
          cards.each((n) => {
            if (n.pill || n.block || tallest > 240) return;
            const groups = picks.listFor(cardKey(n.id));
            const here = picks.hereNow(String(n.id), stepNow());
            if (!groups.length && !here) return;
            ui.record(probe, factsOf(n, m), '', {});
            if (here) probe.append(Object.assign(ctx.root.ownerDocument.createElement('p'), { className: 'v-sm-herenow', textContent: here }));
            probe.append(...groups.map(shortened).map(make));
            tallest = Math.max(tallest, probe.getBoundingClientRect().height);
          });
          probe.remove();
          if (Math.ceil(tallest) <= 240) panelEl.style.minHeight = `${Math.ceil(tallest)}px`;
        };
        holdLists();
        let holding = true;
        const heightWatch = new ResizeObserver(() => requestAnimationFrame(() => holding && holdLists()));
        heightWatch.observe(panelEl);
        const { fonts } = ctx.root.ownerDocument;
        if (fonts && fonts.status !== 'loaded') {
          fonts.ready.then(() => {
            if (!holding) return;
            heldAt = 0;
            holdLists();
          });
        }
        ctx.cleanup(() => {
          holding = false;
          heightWatch.disconnect();
        });
        if (ctx.state.panelFocus) settlePanelFocus();
        const heldCards = new Set(cardPick.values.filter(isCardKey).map(cardOfKey));
        const saying = (el, word) => el.setAttribute('aria-label', `${el.getAttribute('aria-label')}. ${sayWord(word)}`);
        const stayAt = m.itemPick ? picks.stayNumbers(m.itemPick) : null;
        let visits = 0;
        cards.each(function (n) {
          if (n.block && n.cards.some((c) => heldCards.has(String(c.id)))) {
            this.classList.add('v-sm-holds');
            saying(this, 'holdsCard');
          } else if (m.itemPick && !n.pill && !n.block) {
            if (n.items.includes(m.itemPick)) saying(this, 'inItem');
            const at = stayAt.get(String(n.id));
            if (!at) return;
            drawVisits(m, this, at);
            visits += 1;
            this.setAttribute('aria-label', `${this.getAttribute('aria-label')}. ${sayWord('stayNos', { n: at.length, at: at.join(', ') })}`);
          }
        });
        visitKey(ctx, m, visits);
        const named = new Map();
        cards.each(function (n) {
          if (n.plan && !n.block) named.set(this, this.getAttribute('aria-label'));
        });
        m.paintRows = (at) => paintRows(m, cards, picks.rowAt, at, named);
        m.paintRows(m.player ? (ctx.state.player?.i ?? -1) : -1);
        ui.hover(ctx, cards, (n) => (n.pill || n.block ? null : { kind: 'card', id: n.id }));
        ui.hover(ctx, heads, (st) => ({ kind: 'stage', id: st.id }));
        const unfoldPill = (n, via) => {
          let changed = false;
          for (const g of n.groups) changed = folds.set(g.kind, g.id, false, { by: 'reader', via, reason: 'button' }) === true || changed;
          if (!changed) return;
          const mine = [...cardPick.values].reverse().filter(isCardKey).map(cardOfKey).find((id) => n.cards.some((c) => String(c.id) === id));
          ctx.state.foldFocus = { card: mine ?? n.cards[0].id };
          ctx.redraw();
        };
        const pillAt = (e) => {
          const el = e.target.closest?.('.v-sm-foldpill');
          return el && svg.node().contains(el) ? d3.select(el).datum() : null;
        };
        svg.node().addEventListener(
          'click',
          (e) => {
            const n = pillAt(e);
            if (!n) return;
            e.stopPropagation();
            unfoldPill(n, e.detail === 0 ? 'key' : 'click');
          },
          true,
        );
        svg.node().addEventListener(
          'keydown',
          (e) => {
            const n = e.key === 'Enter' || e.key === ' ' ? pillAt(e) : null;
            if (!n) return;
            e.preventDefault();
            e.stopPropagation();
            unfoldPill(n, 'key');
          },
          true,
        );
        const markAt = (e) => {
          const el = e.target.closest?.('.v-sm-linkpick, .v-sm-rowhit');
          return el && svg.node().contains(el) ? el : null;
        };
        const pressMark = (el, via) => {
          const key = el.dataset.mark;
          if (cardPick.values.length === 1 && cardPick.values[0] === key) cardPick.clear({ by: 'reader', via });
          else cardPick.set([key], { by: 'reader', via });
        };
        svg.node().addEventListener(
          'click',
          (e) => {
            const el = markAt(e);
            if (!el) return;
            e.stopPropagation();
            pressMark(el, e.detail === 0 ? 'key' : 'click');
          },
          true,
        );
        svg.node().addEventListener(
          'keydown',
          (e) => {
            const el = e.key === 'Enter' || e.key === ' ' ? markAt(e) : null;
            if (!el) return;
            e.preventDefault();
            e.stopPropagation();
            pressMark(el, 'key');
          },
          true,
        );
        svg.node().addEventListener('pointerover', (e) => {
          if (e.pointerType === 'touch') return;
          lookFrom('pointer', e.target.closest?.('.v-sm-rowhit, .v-sm-linkpick')?.dataset.mark ?? null);
        });
        svg.node().addEventListener('pointerleave', () => lookFrom('pointer', null));
        svg.node().addEventListener('focusin', (e) => {
          const el = e.target.closest?.('.v-sm-linkpick');
          if (el && keyed(el)) lookFrom('mark', el.dataset.mark);
        });
        svg.node().addEventListener('focusout', () => lookFrom('mark', null));
        const lookAtButton = (e) => {
          const el = e.target.closest?.('.v-sm-pickbtn');
          if (el && keyed(el)) lookFrom('button', el.dataset.pick);
        };
        const lookAwayFromButton = () => lookFrom('button', null);
        panelEl.addEventListener('focusin', lookAtButton);
        panelEl.addEventListener('focusout', lookAwayFromButton);
        ctx.cleanup(() => {
          panelEl.removeEventListener('focusin', lookAtButton);
          panelEl.removeEventListener('focusout', lookAwayFromButton);
        });
        for (const el of cards.nodes()) {
          const n = d3.select(el).datum();
          if (!n.pill) continue;
          el.removeAttribute('aria-pressed');
          el.setAttribute('aria-expanded', 'false');
          el.setAttribute('aria-label', proxySummary(m, n).ariaLabel);
        }
        const letGoAll = (by, via) => {
          headClick = null;
          said.hold();
          stages?.show(null, by, via);
          details.pin(null);
          said.flush();
        };
        const quietly = (id, by = 'reader', via = null) => (id ? stagePick.set(id, { by, via }) : stagePick.clear({ by, via }));
        const stages = !m.panel ? null : asList ? { show: quietly, choose: quietly, paint() {} } : stageButtons(ctx, m, heads, refresh, resting, said, (via) => letGoAll('reader', via), stagePick);
        ctx.outside(said.flush);
        const onEscape = (e) => {
          if (e.key !== 'Escape' || e.defaultPrevented || e.isComposing || e.keyCode === 229) return;
          if (details.showing() || details.pinned()) details.clear('key');
          else if (stages && !asList && stagePick.value !== null) stages.show(null, 'reader', 'key');
          else if (!fs.close('reader', 'key')) return;
          e.preventDefault();
          e.stopPropagation();
        };
        fs.listen(onEscape);
        refresh();
        flowPause(ctx, m.flow);
        if (m.player) steps(ctx, m, cards, stages);
        else for (const sel of ['.v-sm-tools', '.v-sm-caption', '.v-sm-steps']) q(sel).replaceChildren();
        ui.scrollBox(ctx, q('.v-sm-picture'));
        if (q('.v-sm-frame').classList.contains('v-sm-portrait')) tieScroll(ctx, q('.v-sm-lanes'), q('.v-sm-picture'));
        showHead();
        keepInView(ctx, m, stacked, asList, P);
        const back = ctx.state.foldFocus ?? (heldFold ? { button: heldFold } : null);
        ctx.state.foldFocus = undefined;
        if (back) ctx.root.querySelector(back.card === undefined ? `[data-fold="${CSS.escape(back.button)}"]` : `[data-card="${CSS.escape(back.card)}"]`)?.focus({ preventScroll: true });
        said.sync('card', picks.pickOf(cardPick.values), hostMade ? 'host' : 'data', hostMade ? 'command' : null);
        said.sync('stage', picks.stageOf(stagePick.value), 'data');
        const before = ctx.state.regions ?? m.hosted;
        ctx.state.regions = m.hosted;
        const moved = (region) => before.has(region) !== m.hosted.has(region);
        if (moved('stage') && said.now.stage) said.set('stage', said.now.stage, 'data');
        if (moved('details') && said.now.card) said.set('card', said.now.card, 'data');
        said.flush();
        pickNow.drawing = false;
        const pick = (value) => {
          const { list, items, links, kind, mixed, stage } = selectArgs(value);
          if (mixed) {
            console.warn(`stagemap stage-map: nothing to select at ${show(value)}: its ids do not match its kind, or name more than one kind.`);
            return false;
          }
          if (stage !== null && !pickNow.stages.has(stage)) {
            console.warn(`stagemap stage-map: nothing to select at ${show(value)}.`);
            return false;
          }
          const withStage = () => {
            if (stage !== null) stages?.choose(stage, 'host', 'command');
            return true;
          };
          const refused = kind === 'card' && list.some((id) => !pickNow.ok.has(cardKey(id)));
          if (refused) {
            console.warn(`stagemap stage-map: nothing to select at ${show(value)}.`);
            return false;
          }
          if (kind === 'card' && list.length) {
            const shut = (m.real?.nodes ?? []).filter((n) => list.includes(n.id) && (folds.folded('stage', n.stage.id) || folds.folded('lane', n.lane.id)));
            for (const n of shut) for (const [k, row] of [['stage', n.stage], ['lane', n.lane]]) folds.set(k, row.id, false, { by: 'host', via: 'command', reason: 'host' });
            if (shut.length) {
              ctx.redraw();
              return ctx.state.pick(value);
            }
          }
          said.hold();
          try {
            const id = list.length === 1 ? list[0] : null;
            const want = kind === 'card' ? list.map(cardKey) : list;
            if (kind === 'all' && !list.length) letGoAll('host', 'command');
            else if (kind === 'card' && (want.length || !list.length) && details.pin(want)) return withStage();
            else if (kind === 'item' && items.length <= 1 && details.pin(items.map(itemKey))) return withStage();
            else if (kind === 'link' && links.length <= 1 && details.pin(links.map(linkKey))) return withStage();
            else if (kind === 'bundle') {
              noBundle();
              return false;
            }
            else if (kind === 'stage' && !list.length) stages?.show(null, 'host', 'command');
            else if (kind === 'stage' && (stages ? pickNow.stages.has(String(id)) : m.stages.some((x) => x.id === String(id)))) {
              if (stages) stages.choose(String(id), 'host', 'command');
              else reveal(ctx, String(id));
            } else {
              console.warn(`stagemap stage-map: nothing to select at ${show(value)}.`);
              return false;
            }
            return true;
          } finally {
            said.flush();
          }
        };
        ctx.state.pick = pick;
        ctx.handle('select', pick);
        ctx.handle('show', (value) => host.show(value));
        ctx.handle('hide', (value) => host.hide(value));
        ctx.handle('disable', (value) => host.disable(value));
        ctx.handle('enable', (value) => host.enable(value));
        ctx.handle('state', () => {
          const picked = picks.pickOf(cardPick.values);
          return { ...pickRecord(picked, stagePick.value), routing: routed, moment: ctx.state.moment ?? null, variant: m.variant ?? null, full_screen: fs.open(), flow: flowState(ctx, m), highlight: highlighted(m), focus: filtered(m), folded: folds.listed(), ...host.state() };
        });
        hostCommands(ctx, m, refresh, P);
        startFocus(m);
        writeNotes(ctx, m);
      }

      const visual = {
        validate,
        draw,
        roles: ['into', 'fg', 'card-line', 'card-fill', 'band', 'selected', 'hover', 'active', 'disabled'],
        skeleton: { class: 'viz sm v-sm', html: SKELETON },
        commands: ['select', 'highlight', 'focus', 'moment', 'variant', 'hosted', 'size', 'moments', 'stays', 'show', 'hide', 'disable', 'enable', 'state', 'fold', 'unfold'],
      };
      visual._placeLabels = placeLabels;
      visual._stays = staysOf;
      stagemap.define('stage-map', visual);
      const root = document.currentScript?.closest('[data-stagemap-visual]');
      if (root) stagemap.mount(root, visual);
    })();
