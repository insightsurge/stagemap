/*
 * The htmlwidgets binding for the stage map. It only calls the stage-map engine's public API: `mount` on the first
 * render, `view.update` on later ones, `view.destroy` when the element leaves the page, `view.send` for commands from R,
 * and the engine's events, which it passes to Shiny. For an element with the id <id> it writes these inputs, which R
 * shapes (R/shiny.R): <id>_selected (the selected card ids, from the map's state), <id>_hovered (the card under the
 * pointer), <id>_pick (the reader's last pick) and <id>_state (the map's state, asked again after a selection, a focus,
 * a fold, full screen, a variant, a moment or a pause of the dots), and a private <id>_stagemap_revision
 * (how many choices the reader has made, which the stale-select rule reads). `x` is { v: 1, engine: { global, prefix, visual }, data, look, class, stamp }: the names of the engine's global, of its
 * events (`<prefix>:select`) and of the visual come from R, which reads them from the engine's contract; `stamp` is for
 * Shiny only. htmlwidgets loads this file before the widget's dependencies, so the engine is touched only inside the
 * functions.
 */
(() => {
  const QUEUE_LIMIT = 10000; /* commands kept for a map that is not drawn yet; more is a loop, and the oldest go */
  /* The engine's events the binding listens to. The last five only say that the state changed: a focus, a fold, an
     unfold or full screen (open and close), a switch of variant and a move of the player. */
  const EVENTS = ['select', 'hover', 'focus', 'open', 'close', 'variant', 'moment'];
  const STATE_EVENTS = new Set(['focus', 'open', 'close', 'variant', 'moment']);

  const warned = new Set(); /* console warnings already written, so a repeated mistake is told once */
  const warnOnce = (key, words) => {
    if (warned.has(key)) return;
    warned.add(key);
    console.warn(`stagemap: ${words}`);
  };

  /* Commands from R. While one runs, the events it makes are not the reader's. A command the engine holds (answer null)
     runs later, so its cause is kept until then; 1000 is a cap. */
  let cmdSeq = 0;
  let running = 0;
  const causes = new Set();
  const recordCause = (cause) => {
    causes.add(cause);
    if (causes.size > 1000) causes.delete(causes.values().next().value);
  };

  const handles = new Map(); /* element id -> the widget that takes commands for it */
  const queues = new Map(); /* element id -> commands for a widget that is not drawn yet */
  const watched = new Set(); /* widgets whose element may leave the page */
  /* The reader's choices so far, per element: kept here, so a widget made again with the same id (renderUI) goes on
     from the number R has seen. */
  const choices = new Map();
  let observer = null;

  /* One observer for all widgets (Shiny has no hook for a removed output) destroys a view whose element has left the
     page once the mutations settle. */
  function checkRemoved() {
    for (const widget of [...watched]) {
      if (!widget.el.isConnected) {
        watched.delete(widget);
        widget.destroy();
      }
    }
    if (watched.size === 0) observer = void observer?.disconnect(); /* stop watching, forget the observer */
  }

  function watch(widget) {
    watched.add(widget);
    if (!observer) {
      observer = new MutationObserver(checkRemoved);
      observer.observe(document.body, { childList: true, subtree: true });
    }
  }

  /* A map in a Shiny ui draws before Shiny has started, when setInputValue does not exist yet: what it says waits.
     Shiny sends everything set in one turn as one message, and an input with priority 'event' sends at once with what
     is waiting: so an event input (a pick) is set after the plain inputs it must arrive with. */
  const early = [];
  function sendInput(name, value, event = false) {
    if (!window.HTMLWidgets?.shinyMode) return;
    if (window.Shiny?.setInputValue) window.Shiny.setInputValue(name, value, event ? { priority: 'event' } : {});
    else if (early.push([name, value, event]) === 1)
      window.jQuery?.(document).one('shiny:connected', () => {
        for (const input of early.splice(0)) sendInput(...input);
      });
  }

  /* What R reads of a pick: the engine's event without its details (which R does not pass), under the engine's names;
     R names `from` and `still` `previous` and `kept`. */
  const pickOf = (detail) => ({
    kind: detail.kind,
    id: detail.id,
    ids: detail.ids,
    stage: detail.stage,
    links: detail.links,
    items: detail.items,
    from: detail.from,
    label: detail.label,
    still: detail.still
      ? {
          kind: detail.still.kind,
          id: detail.still.id,
          ids: detail.still.ids,
          items: detail.still.items,
          links: detail.still.links,
          stage: detail.still.stage,
        }
      : null,
    by: detail.by,
  });

  /* Commands from R, a batch (the commands of one flush, in order) or one: run each on its widget, or keep it until the
     widget is drawn. Over the limit, the oldest go, with one warning. */
  function deliver(payload) {
    for (const message of Array.isArray(payload) ? payload : [payload]) {
      const widget = handles.get(message.id);
      if (widget?.drawn()) {
        widget.run(message);
        continue;
      }
      const waiting = [...(queues.get(message.id) ?? []), message];
      if (waiting.length > QUEUE_LIMIT)
        warnOnce(
          `${message.id}/queue`,
          `"${message.id}" is not drawn and holds ${QUEUE_LIMIT} commands: the oldest are dropped.`,
        );
      queues.set(message.id, waiting.slice(-QUEUE_LIMIT));
    }
  }

  let registered = false;
  function register() {
    if (registered) return;
    if (!window.Shiny?.addCustomMessageHandler) {
      window.jQuery?.(document).one('shiny:connected', register); /* Shiny has not started: try again when it has */
      return;
    }
    registered = true;
    window.Shiny.addCustomMessageHandler('stagemap:command', deliver);
    window.jQuery?.(document).on('shiny:disconnected', () => queues.clear());
  }
  register();

  window.HTMLWidgets.widget({
    name: 'stage_map',
    type: 'output',
    factory: (el) => {
      register();
      let root = null;
      let view = null;
      let visual = null;
      let shownColumn = null; /* the `focus_column` option of the data drawn last */
      let engine = null; /* the engine's names, as R sent them with the data */
      let listening = []; /* the event types heard on the element */
      let watching = false;
      let pushTimer = 0;
      let lastState = null; /* the state last sent, as text, so only a change is sent */
      let pendingPick = null; /* the reader's last pick, sent with the next push of the state */
      /* The player moves and the dots pause without an event of the engine, and only the attributes say so: the
         current moment (aria-current) and the pause button (aria-pressed). A change of either asks for the state again. */
      let attributeWatch = null;
      /* A map drawn in a hidden element cannot answer `state` until it is shown: a change of its size asks again. */
      let sizeWatch = null;
      /* Whether the last answer to `state` was null (not drawn yet): each such ask makes the engine hold one more
         command, so it is not asked again until something has drawn (new data, or an event from the engine). */
      let notReady = false;
      let addedClasses = [];
      /* Whether the click going on now started outside the map: a let-go it causes (outside_click "drop") is not a
         choice that makes a command from R stale, since the click may be on the app's own button whose observer sends
         that command. Set in the capture phase, before the engine hears the click, and cleared after it. */
      let clickOutside = false;
      const onDocumentClick = (event) => {
        clickOutside = !el.contains(event.target);
        setTimeout(() => {
          clickOutside = false;
        }, 0);
      };

      function applyClasses(next) {
        const wanted = [...new Set(Array.isArray(next) ? next : typeof next === 'string' ? [next] : [])];
        const keep = new Set(wanted);
        for (const name of addedClasses) {
          if (!keep.has(name)) el.classList.remove(name);
        }
        const added = [];
        for (const name of wanted) {
          if (addedClasses.includes(name) || !el.classList.contains(name)) {
            el.classList.add(name);
            added.push(name);
          }
        }
        addedClasses = added;
      }

      /* R only reads the state: the binding asks the map for it and sets the inputs when the answer changed. The
         selection and the revision are set before a waiting pick, so that they reach R in the pick's message. */
      function pushState() {
        pushTimer = 0;
        if (view && !notReady) {
          const answer = view.send('state');
          if (answer === null) notReady = true;
          else if (typeof answer === 'object') {
            sendInput(`${el.id}_selected:stagemap.ids`, answer.ids ?? []);
            const text = JSON.stringify(answer);
            if (lastState !== text) {
              lastState = text;
              sendInput(`${el.id}_state:stagemap.state`, answer);
            }
          }
        }
        if (choices.has(el.id)) sendInput(`${el.id}_stagemap_revision`, choices.get(el.id));
        if (pendingPick) {
          sendInput(`${el.id}_pick:stagemap.pick`, pendingPick, true);
          pendingPick = null;
        }
      }
      /* The map may answer now (it was shown, or resized): ask for the state again if it had not answered. */
      function ready() {
        if (!notReady) return;
        notReady = false;
        scheduleState();
      }
      /* One push after the engine has reacted, however many events came in this turn. */
      const scheduleState = () => {
        if (!pushTimer) pushTimer = setTimeout(pushState, 0);
      };

      const widget = {
        el,
        drawn: () => view !== null,
        /* A select older than the reader's latest choice is dropped, so a late answer cannot undo a newer click. */
        run: (message) => {
          if (message.command === 'select' && (message.revision ?? 0) < (choices.get(el.id) ?? 0)) return;
          const cause = `stagemap:${++cmdSeq}`;
          recordCause(cause);
          let answer;
          running += 1;
          try {
            answer = view.send(message.command, message.data, { cause });
          } finally {
            running -= 1;
          }
          if (answer !== null) causes.delete(cause);
          if (answer === false)
            warnOnce(
              `${el.id}/${message.command}`,
              `"${el.id}" did not take "${message.command}" (it may not take it, or is not drawn yet).`,
            );
          scheduleState();
        },
        destroy: () => {
          unmount();
          clearTimeout(pushTimer);
          pushTimer = 0;
          sizeWatch?.disconnect();
          sizeWatch = null;
          /* A map drawn again under the same id has taken over: what waits for it stays. */
          if (handles.get(el.id) === widget) {
            handles.delete(el.id);
            queues.delete(el.id);
          }
          for (const type of listening) el.removeEventListener(type, onEvent);
          el.ownerDocument.removeEventListener('click', onDocumentClick, true);
          listening = [];
          attributeWatch?.disconnect();
          attributeWatch = null;
          window.jQuery?.(el).off('shiny:recalculating', markBusy);
          window.jQuery?.(el).off('shiny:error shiny:value', clearBusyUnlessValue);
          watching = false;
        },
      };

      /* The values picked in the `focus_column` column mean nothing once new data names another column or none: the
         engine would go on focusing on a column it is no longer sent, and every card would stay faded. Kinds and
         statuses stay. A map that is hidden does not answer `state`: the last state sent stands in. */
      function letGoValues(oldColumn) {
        const state = view.send('state') ?? JSON.parse(lastState ?? 'null');
        const focus = state?.focus;
        if (!focus?.values?.length || focus.column !== oldColumn) return;
        widget.run({ id: el.id, command: 'focus', data: { kinds: focus.kinds, statuses: focus.statuses } });
      }

      function unmount() {
        view?.destroy();
        root?.remove();
        [view, root, visual] = [null, null, null];
        lastState = null;
        pendingPick = null;
      }

      function onEvent(event) {
        const name = event.type.slice(engine.prefix.length + 1);
        const detail = event.detail ?? {};
        if (name === 'hover') {
          /* Only a card: a stage under the pointer, or a pointer that left, is no card. */
          sendInput(`${el.id}_hovered:stagemap.ids`, detail.kind === 'card' && detail.id != null ? [detail.id] : []);
          return;
        }
        notReady = false; /* something drew, so ask again */
        scheduleState(); /* the selection reaches R from the state, whoever changed it */
        if (STATE_EVENTS.has(name)) return; /* not a pick */
        /* A pick is the reader's or new data's. A choice by a command (by: 'host') is not, and while a command runs
           the engine does not answer `state`, which is why the push waits for the turn after the event. */
        if (running > 0 || (detail.cause && causes.has(detail.cause)) || detail.by === 'host') return;
        /* A choice by the reader is numbered, for the stale-select rule; a let-go by a click outside the map is not. */
        const letGo = !detail.ids?.length && !detail.stage && !detail.links?.length && !detail.items?.length;
        if (detail.by === 'reader' && !(clickOutside && letGo)) choices.set(el.id, (choices.get(el.id) ?? 0) + 1);
        pendingPick = pickOf(detail);
      }

      const markBusy = () => el.setAttribute('aria-busy', 'true');
      const markIdle = () => el.removeAttribute('aria-busy');
      /* Busy ends with the result: the drawn value (renderValue), an error, or a value of nothing (NULL in R). */
      function clearBusyUnlessValue(event) {
        if (event.type === 'shiny:error' || event.value === null || event.value?.x === null) markIdle();
      }

      function start(names) {
        if (watching) return;
        watching = true;
        engine = names;
        handles.set(el.id, widget);
        listening = EVENTS.map((name) => `${engine.prefix}:${name}`);
        for (const type of listening) el.addEventListener(type, onEvent);
        el.ownerDocument.addEventListener('click', onDocumentClick, true);
        sizeWatch = new ResizeObserver(ready);
        sizeWatch.observe(el);
        attributeWatch = new MutationObserver(scheduleState);
        attributeWatch.observe(el, {
          subtree: true,
          attributes: true,
          attributeFilter: ['aria-current', 'aria-pressed'],
        });
        window.jQuery?.(el).on('shiny:recalculating', markBusy);
        window.jQuery?.(el).on('shiny:error shiny:value', clearBusyUnlessValue);
        watch(widget);
      }

      function draw(x) {
        const kit = window[x.engine.global];
        if (!kit) throw new Error(`the engine "${x.engine.global}" is not loaded`);
        /* The engine takes a page's look (colours, mode) inside the mount options, as `look`. */
        const options = x.look ? { look: x.look } : undefined;
        const column = x.data.options?.focus_column ?? null;
        if (view && visual === x.engine.visual) {
          const oldColumn = shownColumn;
          shownColumn = column;
          view.update(x.data, options);
          if (oldColumn !== null && oldColumn !== column) letGoValues(oldColumn);
          return;
        }
        shownColumn = column;
        unmount();
        root = document.createElement('div');
        el.replaceChildren(root);
        view = kit.mount(root, x.engine.visual, x.data, options);
        visual = x.engine.visual;
      }

      return {
        renderValue: (x) => {
          start(x.engine);
          applyClasses(x.class);
          notReady = false;
          try {
            draw(x);
          } catch (error) {
            unmount();
            el.textContent = `stagemap: ${error.message}`;
            console.error(error);
          }
          if (x.stamp !== undefined && x.stamp !== null) el.setAttribute('data-stagemap-stamp', x.stamp);
          sendInput(`${el.id}_hovered:stagemap.ids`, []);
          markIdle();
          const waiting = queues.get(el.id) ?? [];
          queues.delete(el.id);
          if (view) for (const message of waiting) widget.run(message);
          scheduleState();
        },
        resize: () => {
          view?.resize();
          ready();
        },
      };
    },
  });
})();
