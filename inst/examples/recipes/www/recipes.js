/* The recipes app page: see the contract at the top of ../app.R.
 *
 * What it does:
 *   - a click on button.rc-key (Enter and Space are native for a button) sends the key to Shiny as rc_key;
 *   - hover or focus on td[data-id] lights every td with the same id (class rc-lit) and sends rc_hover;
 *   - Copy puts the text of #rc-copy-text on the clipboard, after Shiny has answered what is still waiting.
 * The server draws #rc-code, #rc-inspector and #rc-data again after each change, so everything here is delegated
 * from the document or re-applied after a draw.
 */
(() => {
  const LIT = 'rc-lit';
  // How long Copy waits to see Shiny take up an input that was just sent (an unchanged value is dropped, and nothing
  // follows), and how long it waits for the answer at most.
  const SEND_GRACE_MS = 400;
  const IDLE_LIMIT_MS = 5000;
  const STATUS_MS = 2500;

  const byId = (id) => document.getElementById(id);

  const shinyReady = () => typeof window.Shiny === 'object' && window.Shiny !== null;

  const send = (name, value, options) => {
    if (shinyReady() && typeof window.Shiny.setInputValue === 'function') {
      window.Shiny.setInputValue(name, value, options);
    }
  };

  // An input in the Inspector that is still waiting to send (a text box being typed in) is sent now, before the
  // action that follows it; an immediate setInputValue() for the action would otherwise cancel its debounce.
  const flushPending = () => {
    const inspector = byId('rc-inspector');
    const el = document.activeElement;
    if (!inspector || !el || !inspector.contains(el) || !el.id || el.id.endsWith('-selectized')) {
      return false;
    }
    const textual =
      el.tagName === 'TEXTAREA' || (el.tagName === 'INPUT' && (el.type === 'text' || el.type === 'search'));
    if (textual) {
      send(el.id, el.value);
      return true;
    }
    if (el.tagName === 'INPUT' && el.type === 'number') {
      // What Shiny's number input sends: a number, or NULL when the box is empty or not a number.
      const value = el.value.trim() === '' ? Number.NaN : Number(el.value);
      send(el.id, Number.isFinite(value) ? value : null);
      return true;
    }
    return false;
  };

  /* Clickable code ---------------------------------------------------------------------------------------------- */

  // The key last clicked: a draw replaces the buttons, so focus is put back on the same key afterwards.
  let clickedKey = null;

  const keyButtons = (code) => Array.from(code.querySelectorAll('button.rc-key'));

  const onKeyClick = (event) => {
    const button = event.target instanceof Element ? event.target.closest('button.rc-key') : null;
    if (!button?.dataset.key) {
      return;
    }
    clickedKey = button.dataset.key;
    flushPending();
    send('rc_key', button.dataset.key, { priority: 'event' });
  };

  const restoreFocus = (code) => {
    if (clickedKey === null) {
      return;
    }
    const focused = document.activeElement;
    const lost = !focused || focused === document.body || !document.contains(focused);
    const key = clickedKey;
    clickedKey = null;
    if (!lost) {
      return;
    }
    const again = keyButtons(code).find((button) => button.dataset.key === key);
    if (again) {
      again.focus({ preventScroll: true });
    }
  };

  // A key that runs over several lines is one button on each line, all with the same data-key. Hover or focus on one
  // marks them all (class rc-key-on); the server sets aria-pressed on all of them for the selected key.
  const KEY_ON = 'rc-key-on';
  let hoverKey = null;
  let focusKey = null;

  const keyOf = (target) => (target instanceof Element ? target.closest('button.rc-key')?.dataset.key : undefined);

  const markKeys = (code) => {
    const key = hoverKey ?? focusKey;
    for (const button of keyButtons(code)) {
      button.classList.toggle(KEY_ON, key != null && button.dataset.key === key);
    }
  };

  const watchKeys = (code) => {
    const buttonOf = (target) => (target instanceof Element ? target.closest('button.rc-key') : null);
    code.addEventListener('pointerover', (event) => {
      hoverKey = keyOf(event.target) ?? null;
      markKeys(code);
    });
    code.addEventListener('pointerout', (event) => {
      const from = buttonOf(event.target);
      if (from && !from.contains(event.relatedTarget)) {
        hoverKey = keyOf(event.relatedTarget) ?? null;
        markKeys(code);
      }
    });
    code.addEventListener('focusin', (event) => {
      focusKey = keyOf(event.target) ?? null;
      markKeys(code);
    });
    code.addEventListener('focusout', (event) => {
      focusKey = keyOf(event.relatedTarget) ?? null;
      markKeys(code);
    });
    // A draw replaces the buttons: mark again whatever the pointer or focus is on now.
    new MutationObserver(() => {
      const hovered = code.querySelector('button.rc-key:hover');
      hoverKey = hovered ? hovered.dataset.key : null;
      const focused = document.activeElement;
      focusKey = code.contains(focused) ? (keyOf(focused) ?? null) : null;
      markKeys(code);
    }).observe(code, { childList: true, subtree: true });
  };

  const watchCode = (code) => {
    watchKeys(code);
    let top = 0;
    let left = 0;
    code.addEventListener('scroll', () => {
      top = code.scrollTop;
      left = code.scrollLeft;
    });
    new MutationObserver(() => {
      code.scrollTop = top;
      code.scrollLeft = left;
      restoreFocus(code);
    }).observe(code, { childList: true, subtree: true });
  };

  /* Data highlight ---------------------------------------------------------------------------------------------- */

  let hoverCell = null;
  let focusCell = null;
  let sentId = null;

  const idCells = (data) => Array.from(data.querySelectorAll('td[data-id]'));

  // The cell that decides what is lit: the pointer wins over focus, so a click that follows a hover keeps the cell
  // lit (focus holds it) until focus moves away or Escape is pressed.
  const activeCell = () => {
    if (hoverCell?.isConnected) {
      return hoverCell;
    }
    if (focusCell?.isConnected) {
      return focusCell;
    }
    return null;
  };

  const refreshLit = (data) => {
    const cell = activeCell();
    const id = cell ? cell.dataset.id : null;
    for (const td of idCells(data)) {
      td.classList.toggle(LIT, id !== null && td.dataset.id === id);
    }
    if (id !== sentId) {
      sentId = id;
      send('rc_hover', id);
    }
  };

  const cellOf = (target) => (target instanceof Element ? target.closest('td[data-id]') : null);

  const watchData = (data) => {
    data.addEventListener('pointerover', (event) => {
      const cell = cellOf(event.target);
      if (cell && cell !== hoverCell) {
        hoverCell = cell;
        refreshLit(data);
      }
    });
    data.addEventListener('pointerout', (event) => {
      const cell = cellOf(event.target);
      if (!cell || cell !== hoverCell || cell.contains(event.relatedTarget)) {
        return;
      }
      hoverCell = null;
      refreshLit(data);
    });
    data.addEventListener('focusin', (event) => {
      const cell = cellOf(event.target);
      if (cell) {
        focusCell = cell;
        refreshLit(data);
      }
    });
    data.addEventListener('focusout', (event) => {
      const cell = cellOf(event.target);
      if (cell && cell === focusCell && !cell.contains(event.relatedTarget)) {
        focusCell = null;
        refreshLit(data);
      }
    });
    data.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && focusCell) {
        focusCell.blur();
      }
    });

    // After each draw: the cells are new, so make them focusable and light the same id again.
    const afterDraw = () => {
      for (const td of idCells(data)) {
        if (!td.hasAttribute('tabindex')) {
          td.setAttribute('tabindex', '0');
        }
      }
      if (hoverCell && !hoverCell.isConnected) {
        hoverCell = data.querySelector('td[data-id]:hover');
      }
      if (focusCell && !focusCell.isConnected) {
        focusCell = null;
      }
      refreshLit(data);
    };
    new MutationObserver(afterDraw).observe(data, { childList: true, subtree: true });
    afterDraw();
  };

  /* Copy -------------------------------------------------------------------------------------------------------- */

  const makeStatus = (button) => {
    let actions = button.closest('.rc-actions');
    if (!actions) {
      actions = document.createElement('div');
      actions.className = 'rc-actions';
      button.parentNode.insertBefore(actions, button);
      actions.appendChild(button);
    }
    let status = actions.querySelector('.rc-status');
    if (!status) {
      status = document.createElement('span');
      status.className = 'rc-status';
      status.setAttribute('role', 'status');
      status.setAttribute('aria-live', 'polite');
      actions.insertBefore(status, button);
    }
    return status;
  };

  // When Shiny last said something, so that Copy can tell whether the answer to its own send has come already.
  const seen = { sent: 0, value: 0, busy: 0, idle: 0 };

  const trackShiny = () => {
    const jq = window.jQuery;
    if (typeof jq !== 'function') {
      return;
    }
    jq(document)
      .on('shiny:value', (event) => {
        if (event.name === 'rc-copy-text' || event.target?.id === 'rc-copy-text') {
          seen.value = performance.now();
        }
      })
      .on('shiny:busy', () => {
        seen.busy = performance.now();
      })
      .on('shiny:idle', () => {
        seen.idle = performance.now();
      });
  };

  const isBusy = () => document.documentElement.classList.contains('shiny-busy');

  // Resolves once the server has answered. With an input just sent: when the copy text arrives (the next
  // shiny:value of #rc-copy-text), or Shiny goes idle after taking the input up; if Shiny never took it up (the value
  // had not changed) after SEND_GRACE_MS. With nothing sent: when Shiny is idle. Never later than IDLE_LIMIT_MS.
  const settle = (sent) =>
    new Promise((resolve) => {
      const jq = window.jQuery;
      if (!shinyReady() || typeof jq !== 'function') {
        resolve();
        return;
      }
      const answered = () =>
        sent ? seen.value >= seen.sent || (seen.busy >= seen.sent && seen.idle >= seen.busy && !isBusy()) : !isBusy();
      if (answered()) {
        window.setTimeout(resolve, 0);
        return;
      }
      const timers = [];
      const finish = () => {
        jq(document).off('shiny:value shiny:busy shiny:idle', check);
        for (const timer of timers) {
          window.clearTimeout(timer);
        }
        // The value event comes before Shiny writes the text into the page: let that happen first.
        window.setTimeout(resolve, 0);
      };
      function check() {
        if (answered()) {
          finish();
        }
      }
      jq(document).on('shiny:value shiny:busy shiny:idle', check);
      timers.push(window.setTimeout(finish, IDLE_LIMIT_MS));
      if (sent) {
        timers.push(
          window.setTimeout(() => {
            if (seen.busy < seen.sent) {
              finish();
            }
          }, SEND_GRACE_MS),
        );
      }
    });

  // Select the text of a hidden element, copy the selection and put the page back as it was.
  const copyBySelection = (pre) => {
    const wasHidden = pre.hidden;
    pre.hidden = false;
    pre.classList.add('rc-selectable');
    const selection = window.getSelection();
    const saved = selection.rangeCount > 0 ? selection.getRangeAt(0) : null;
    const range = document.createRange();
    range.selectNodeContents(pre);
    selection.removeAllRanges();
    selection.addRange(range);
    let ok = false;
    try {
      ok = document.execCommand('copy');
    } catch (_error) {
      ok = false;
    }
    selection.removeAllRanges();
    if (saved) {
      selection.addRange(saved);
    }
    pre.classList.remove('rc-selectable');
    pre.hidden = wasHidden;
    return ok;
  };

  const copyText = async (pre) => {
    const text = pre.textContent;
    if (navigator.clipboard && typeof navigator.clipboard.writeText === 'function') {
      try {
        await navigator.clipboard.writeText(text);
        return true;
      } catch (_error) {
        // Fall through to the selection method (a page without permission, or not served securely).
      }
    }
    return copyBySelection(pre);
  };

  const watchCopy = (button, pre) => {
    const status = makeStatus(button);
    let clearTimer = 0;
    let working = false;
    let sentBeforeClick = false;
    const say = (message) => {
      window.clearTimeout(clearTimer);
      status.textContent = message;
      clearTimer = window.setTimeout(() => {
        status.textContent = '';
      }, STATUS_MS);
    };
    // A pointer press on Copy sends what the focused Inspector control holds before focus moves (see start()).
    button.addEventListener('pointerdown', () => {
      if (flushPending()) {
        seen.sent = performance.now();
        sentBeforeClick = true;
      }
    });
    button.addEventListener('click', async () => {
      if (working) {
        return;
      }
      working = true;
      button.setAttribute('aria-busy', 'true');
      button.setAttribute('aria-disabled', 'true');
      try {
        // Leave the focused Inspector control (which makes Shiny send its change), then wait for the server's
        // answer, so that the text copied is the text of what is on the screen.
        let sent = sentBeforeClick;
        sentBeforeClick = false;
        const active = document.activeElement;
        if (!sent && flushPending()) {
          seen.sent = performance.now();
          sent = true;
        }
        if (active && active !== button && byId('rc-inspector')?.contains(active)) {
          active.blur();
        }
        await settle(sent);
        if (pre.textContent.trim() === '') {
          say('Nothing to copy yet.');
        } else {
          say((await copyText(pre)) ? 'Copied' : 'Copy failed. Select the code and copy it by hand.');
        }
      } finally {
        button.removeAttribute('aria-busy');
        button.removeAttribute('aria-disabled');
        working = false;
      }
    });
  };

  /* Start ------------------------------------------------------------------------------------------------------- */

  const label = (el, text) => {
    if (el && !el.hasAttribute('aria-label') && !el.hasAttribute('aria-labelledby')) {
      el.setAttribute('role', 'region');
      el.setAttribute('aria-label', text);
    }
  };

  const start = () => {
    trackShiny();
    document.addEventListener('click', onKeyClick);
    // Before focus moves to a key, send what the focused Inspector control still holds.
    document.addEventListener(
      'pointerdown',
      (event) => {
        if (event.target instanceof Element && event.target.closest('button.rc-key')) {
          flushPending();
        }
      },
      true,
    );

    const code = byId('rc-code');
    if (code) {
      label(code, 'Recipe code');
      watchCode(code);
    }
    label(byId('rc-inspector'), 'Inspector');
    const data = byId('rc-data');
    if (data) {
      label(data, 'Data');
      watchData(data);
    }
    const button = byId('rc-copy');
    const pre = byId('rc-copy-text');
    if (button && pre) {
      watchCopy(button, pre);
    }
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
