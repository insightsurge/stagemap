/* The recipes app page: see the contract at the top of ../app.R.
 *
 * What it does:
 *   - a click on button.rc-key (Enter and Space are native for a button) sends the key to Shiny as rc_key;
 *   - hover or focus on td[data-id] lights every td with the same id (class rc-lit) and sends rc_hover, once per
 *     frame with the settled value;
 *   - an action of the data entry sends what its boxes still hold before itself;
 *   - Copy starts the clipboard write inside the click, with the text as a promise; the promise resolves with the
 *     text of #rc-copy-text once the server has answered the click's own rc_copy_ping (see the contract).
 * The server draws #rc-code, #rc-inspector and #rc-data again after each change, so everything here is delegated
 * from the document or re-applied after a draw.
 */
(() => {
  const LIT = 'rc-lit';
  // How long Copy waits for the server's answer at most.
  const ANSWER_LIMIT_MS = 5000;
  const STATUS_MS = 2500;

  const byId = (id) => document.getElementById(id);

  const shinyReady = () => typeof window.Shiny === 'object' && window.Shiny !== null;

  // Registers `handler` for the server's message `type` once Shiny is there; panels.js uses it too.
  const hear = (type, handler) => {
    // Shiny takes only a function of one argument.
    const listen = () => window.Shiny.addCustomMessageHandler(type, (message) => handler(message));
    if (shinyReady() && typeof window.Shiny.addCustomMessageHandler === 'function') {
      listen();
    } else if (typeof window.jQuery === 'function') {
      window.jQuery(document).one('shiny:connected', listen);
    }
  };
  window.rcHear = hear;

  const send = (name, value, options) => {
    if (shinyReady() && typeof window.Shiny.setInputValue === 'function') {
      window.Shiny.setInputValue(name, value, options);
    }
  };

  // An input in the Inspector that is still waiting to send (a text box being typed in) is sent now, before the
  // action that follows it; an immediate setInputValue() for the action would otherwise cancel its debounce. It is
  // called when focus leaves the Inspector and when a pointer presses Copy or a key, so it sees the control that had
  // focus; a value that is the one the browser last reported fires no change event of its own, and Shiny's debounce
  // may still hold an older one.
  const flushPending = (el) => {
    if (!el?.closest?.('#rc-inspector, #rc-entry') || !el.id) {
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
      // Shiny names the input of a number box with its type: `<id>:shiny.number`.
      send(`${el.id}:shiny.number`, Number.isFinite(value) ? value : null);
      return true;
    }
    return false;
  };

  /* Clickable code ---------------------------------------------------------------------------------------------- */

  const keyButtons = (code) => Array.from(code.querySelectorAll('button.rc-key'));

  // Where focus goes after the server redraws what was clicked: a draw replaces the buttons, so the page names the
  // button it wants (`find` returns it from the new draw) and puts focus there once. The server writes its outputs one
  // after another (the Inspector, the Data view, the code), so while the clicked button is still on the page and has
  // focus, the redraw has not reached it: wait. Focus has moved only when it is on something else, and the wait ends
  // when the button is placed, when focus has moved, or after FOCUS_WAIT_MS (a server that never redraws).
  const FOCUS_WAIT_MS = 3000;
  let focusWanted = null;
  let focusTimer = 0;

  const wantFocus = (find, from) => {
    window.clearTimeout(focusTimer);
    focusWanted = { find, from };
    focusTimer = window.setTimeout(() => {
      focusWanted = null;
    }, FOCUS_WAIT_MS);
  };

  const stopWanting = () => {
    window.clearTimeout(focusTimer);
    focusWanted = null;
  };

  const applyFocus = () => {
    if (focusWanted === null) {
      return;
    }
    const { find, from } = focusWanted;
    const focused = document.activeElement;
    if (focused && focused !== document.body && document.contains(focused) && focused !== from) {
      stopWanting(); // focus has moved: the reader chose another place
      return;
    }
    const target = find();
    if (!target || target === from) {
      return; // not drawn yet: the old button is still there, or the new one has not come
    }
    stopWanting();
    target.focus({ preventScroll: true });
    // Keep it in view inside the scrolling code box or table, clear of what is pinned at its foot.
    target.scrollIntoView({ block: 'nearest', inline: 'nearest' });
  };

  const inPage = (selector, test) => () => Array.from(document.querySelectorAll(selector)).find(test) ?? null;

  // The actions of the code panel and the Data view: the button's class, the input it sends, the attribute that holds
  // the value, and the button that should have focus once the server has drawn the result.
  const ACTIONS = [
    {
      selector: 'button.rc-key',
      input: 'rc_key',
      attribute: 'key',
      // A key that runs over several lines has a button on each: the one used keeps focus, by its place among them.
      focus: (button) => {
        const same = (other) => other.dataset.key === button.dataset.key;
        const index = keyButtons(byId('rc-code') ?? document)
          .filter(same)
          .indexOf(button);
        return () => {
          const buttons = keyButtons(byId('rc-code') ?? document).filter(same);
          return buttons[Math.min(Math.max(index, 0), buttons.length - 1)] ?? null;
        };
      },
    },
    {
      // An added argument is written into the chain, so its key takes focus; the `kept as written` chip stays, and is
      // drawn again, so the chip itself takes focus. When neither is there (a table the code does not show), the
      // call's name does.
      selector: 'button.rc-add',
      input: 'rc_add',
      attribute: 'add',
      focus: (button) => {
        const token = button.dataset.add;
        const call = token.split(':')[0];
        const named = inPage(
          'button.rc-key, button.rc-add',
          (other) => (other.dataset.key ?? other.dataset.add) === token,
        );
        const callName = inPage('button.rc-key.rc-fn', (other) => other.dataset.key === call);
        return () => named() ?? (button.isConnected ? null : callName());
      },
    },
    {
      // A call taken out comes back as a chip: focus it.
      selector: 'button.rc-drop',
      input: 'rc_drop',
      attribute: 'drop',
      focus: (button) => inPage('button.rc-addcall', (other) => other.dataset.addcall === button.dataset.drop),
    },
    {
      // A call put back is written into the chain: focus its name.
      selector: 'button.rc-addcall',
      input: 'rc_addcall',
      attribute: 'addcall',
      focus: (button) => inPage('button.rc-key.rc-fn', (other) => other.textContent.trim() === button.dataset.addcall),
    },
    {
      // The Inspector's own "Take out <fn>()" is a Shiny button that sends its own click; the page only places focus on
      // the call's `+ <fn>()` button once the code is drawn again.
      selector: '#rc-inspector button[data-drop]',
      input: null,
      attribute: 'drop',
      focus: (button) => inPage('button.rc-addcall', (other) => other.dataset.addcall === button.dataset.drop),
    },
    {
      // The same for a table taken out: focus goes to its `+ <name>` chip.
      selector: '#rc-inspector button[data-droptable]',
      input: null,
      attribute: 'droptable',
      focus: (button) =>
        inPage('button.rc-add', (other) => other.dataset.add?.endsWith(`:${button.dataset.droptable}`) ?? false),
    },
    {
      // A result of a check or a trace lights its card; the button stays where it is.
      selector: 'button.rc-result',
      input: 'rc_light',
      attribute: 'light',
      focus: (button) => () => (button.isConnected ? button : null),
    },
    {
      selector: 'button.rc-tab[data-table]',
      input: 'rc_tab',
      attribute: 'table',
      focus: (button) => inPage('button.rc-tab', (other) => other.dataset.table === button.dataset.table),
    },
  ];
  const ACTION_BUTTONS = ACTIONS.map((action) => action.selector).join(', ');

  const onActionClick = (event) => {
    if (!(event.target instanceof Element)) {
      return;
    }
    for (const action of ACTIONS) {
      const button = event.target.closest(action.selector);
      const value = button?.dataset[action.attribute];
      if (value) {
        wantFocus(action.focus(button), button);
        if (action.input) {
          flushPending(document.activeElement);
          send(action.input, value, { priority: 'event' });
        }
        return;
      }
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

  // The code is drawn again after each change, and the scrolling box is its <pre> (the hint and the add-call row are
  // pinned under it), so the pre's place is kept and put on the new one.
  const watchCode = (code) => {
    watchKeys(code);
    let top = 0;
    let left = 0;
    code.addEventListener(
      'scroll',
      (event) => {
        if (event.target instanceof Element && event.target.matches('pre.rc-code')) {
          top = event.target.scrollTop;
          left = event.target.scrollLeft;
        }
      },
      true,
    );
    // Another recipe's code starts at its beginning.
    let recipe = byId('recipe')?.value;
    new MutationObserver(() => {
      const pre = code.querySelector('pre.rc-code');
      const chosen = byId('recipe')?.value;
      if (chosen !== recipe) {
        recipe = chosen;
        top = 0;
        left = 0;
      }
      if (pre) {
        pre.scrollTop = top;
        pre.scrollLeft = left;
      }
      applyFocus();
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

  // The lit cells and rc_hover follow the settled state once per frame: moving from one cell to the next fires a
  // pointerout and a pointerover, and only the cell the pointer ends on is sent.
  const applyLit = (data) => {
    const cell = activeCell();
    const id = cell ? cell.dataset.id : null;
    for (const td of idCells(data)) {
      td.classList.toggle(LIT, id !== null && td.dataset.id === id);
    }
    if (id !== sentId) {
      sentId = id;
      send('rc_hover', id, { priority: 'event' });
    }
  };

  let litFrame = 0;
  const refreshLit = (data) => {
    if (litFrame) {
      return;
    }
    litFrame = window.requestAnimationFrame(() => {
      litFrame = 0;
      applyLit(data);
    });
  };

  // The id cell the arrow keys, Home and End lead to from `cell`: the next or previous one in reading order, or, up and
  // down, the nearest one to the same column in the next row that has any.
  const nextCell = (cell, key) => {
    const table = cell.closest('table');
    const cells = Array.from(table.querySelectorAll('td[data-id]'));
    const at = cells.indexOf(cell);
    if (key === 'ArrowRight') {
      return cells[at + 1] ?? null;
    }
    if (key === 'ArrowLeft') {
      return cells[at - 1] ?? null;
    }
    if (key === 'Home') {
      return cells[0] ?? null;
    }
    if (key === 'End') {
      return cells[cells.length - 1] ?? null;
    }
    if (key !== 'ArrowDown' && key !== 'ArrowUp') {
      return null;
    }
    const step = key === 'ArrowDown' ? 1 : -1;
    const rows = Array.from(table.rows);
    for (let r = rows.indexOf(cell.parentElement) + step; r >= 0 && r < rows.length; r += step) {
      const inRow = Array.from(rows[r].querySelectorAll('td[data-id]'));
      if (inRow.length > 0) {
        return inRow.reduce((best, td) =>
          Math.abs(td.cellIndex - cell.cellIndex) < Math.abs(best.cellIndex - cell.cellIndex) ? td : best,
        );
      }
    }
    return null;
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
    // Escape lets go of the lit card; focus stays in the panel, on the table's frame.
    data.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && focusCell) {
        focusCell.closest('.rc-table-wrap')?.focus({ preventScroll: true });
      }
    });

    // One tab stop for each table: its id cells are focusable by the arrow keys, and only one of them (the one last
    // focused, or the first) is in the tab order. A table with no id cell keeps its own scroll box as the tab stop.
    const rove = (table, current) => {
      const cells = Array.from(table.querySelectorAll('td[data-id]'));
      for (const td of cells) {
        td.setAttribute('tabindex', td === (current ?? cells[0]) ? '0' : '-1');
      }
      if (cells.length > 0) {
        table.closest('.rc-table-wrap')?.setAttribute('tabindex', '-1');
      }
    };
    data.addEventListener('focusin', (event) => {
      const cell = cellOf(event.target);
      if (cell) {
        rove(cell.closest('table'), cell);
      }
    });
    data.addEventListener('keydown', (event) => {
      const cell = cellOf(event.target);
      if (!cell || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) {
        return;
      }
      const target = nextCell(cell, event.key);
      if (target) {
        event.preventDefault();
        target.focus({ preventScroll: true });
        target.scrollIntoView({ block: 'nearest', inline: 'nearest' });
      }
    });

    // After each draw: the cells are new, so make them focusable and light the same id again.
    const afterDraw = () => {
      for (const table of data.querySelectorAll('table.rc-table')) {
        rove(table, table.contains(focusCell) ? focusCell : null);
      }
      if (hoverCell && !hoverCell.isConnected) {
        hoverCell = data.querySelector('td[data-id]:hover');
      }
      if (focusCell && !focusCell.isConnected) {
        focusCell = null;
      }
      // The server clears the lit card when it draws a table again, so what is lit now is sent anew.
      sentId = null;
      applyLit(data);
    };
    new MutationObserver(() => {
      afterDraw();
      applyFocus();
    }).observe(data, { childList: true, subtree: true });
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

  // Copy asks the server a question of its own: rc_copy_ping with a number, sent after any input still waiting. The
  // server answers with the custom message rc_copy_ready carrying that number, sent once the flush that holds the
  // copy text for everything before the ping has been written. The page stamps #rc-copy-text with it
  // (data-answered), so the text is read only after its own answer, never after a busy or idle signal that may belong
  // to something else.
  const waiters = new Map();
  let pings = 0;

  class LateError extends Error {}
  class EmptyError extends Error {}

  const hearReady = (pre) => {
    hear('rc_copy_ready', (message) => {
      const answered = Number(message?.n);
      pre.dataset.answered = String(answered);
      pre.dataset.earlier = String(message?.earlier === true);
      pre.dataset.waiting = String(message?.waiting === true);
      for (const [n, done] of waiters) {
        if (n <= answered) {
          done();
        }
      }
    });
  };

  // The text of #rc-copy-text once the answer to ping n has come; rejects with LateError after ANSWER_LIMIT_MS.
  const textAfterAnswer = (pre, n) =>
    new Promise((resolve, reject) => {
      const read = () => {
        const value = pre.textContent;
        if (value.trim() === '') {
          reject(new EmptyError());
        } else {
          resolve(value);
        }
      };
      if (!shinyReady()) {
        read();
        return;
      }
      const timer = window.setTimeout(() => {
        waiters.delete(n);
        reject(new LateError());
      }, ANSWER_LIMIT_MS);
      waiters.set(n, () => {
        window.clearTimeout(timer);
        waiters.delete(n);
        read();
      });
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

  // Starts the ClipboardItem write, with the text as a promise, so the click's permission is kept while the server
  // answers (Safari and Firefox need that). Null when the browser has no ClipboardItem.
  const startWrite = (text) => {
    const Item = window.ClipboardItem;
    if (typeof Item !== 'function' || typeof navigator.clipboard?.write !== 'function') {
      return null;
    }
    const blob = text.then((value) => new Blob([value], { type: 'text/plain' }));
    blob.catch(() => {}); // its failure is read from `text` below
    try {
      return navigator.clipboard.write([new Item({ 'text/plain': blob })]);
    } catch (error) {
      return Promise.reject(error);
    }
  };

  // When every way of copying fails, the copy text is shown (it is hidden otherwise) and selected, for the reader to
  // copy by hand: the code panel is not the text to copy (it holds chips and buttons).
  const showForHand = (pre) => {
    pre.hidden = false;
    pre.classList.add('rc-manual');
    pre.setAttribute('tabindex', '-1');
    const range = document.createRange();
    range.selectNodeContents(pre);
    const selection = window.getSelection();
    selection.removeAllRanges();
    selection.addRange(range);
    pre.focus({ preventScroll: true });
    pre.scrollIntoView({ block: 'nearest' });
  };

  const hideForHand = (pre) => {
    if (pre.classList.contains('rc-manual')) {
      pre.classList.remove('rc-manual');
      pre.removeAttribute('tabindex');
      pre.hidden = true;
    }
  };

  // How the copy went: 'item', 'text', 'selection', 'manual', 'late' or 'empty'.
  const finishCopy = async (pre, write, text) => {
    if (write) {
      try {
        await write;
        return 'item';
      } catch (_error) {
        // Refused, or the text never came: the steps below tell which.
      }
    }
    let value;
    try {
      value = await text;
    } catch (error) {
      if (error instanceof LateError) {
        return 'late';
      }
      if (error instanceof EmptyError) {
        return 'empty';
      }
      throw error;
    }
    try {
      if (typeof navigator.clipboard?.writeText === 'function') {
        await navigator.clipboard.writeText(value);
        return 'text';
      }
    } catch (_error) {
      // Refused: try the copy command.
    }
    return copyBySelection(pre) ? 'selection' : 'manual';
  };

  const MESSAGES = {
    item: 'Copied',
    text: 'Copied',
    selection: 'Copied',
    manual: 'Copy failed. The text to copy is shown below and selected: press Ctrl+C or Cmd+C.',
    late: 'The page is still waiting for the server. Try again.',
    empty: 'Nothing to copy yet: add a card first.',
    earlier: 'Copied the last data that built, not your latest edit.',
    waiting: 'Nothing to copy yet: your cards have a mistake, see Checks.',
  };

  const watchCopy = (button, pre) => {
    const status = makeStatus(button);
    let clearTimer = 0;
    // A message about a failure stays until the next Copy click; "Copied" goes after STATUS_MS.
    const say = (message, keep) => {
      window.clearTimeout(clearTimer);
      status.textContent = message;
      if (!keep) {
        clearTimer = window.setTimeout(() => {
          status.textContent = '';
        }, STATUS_MS);
      }
    };
    hearReady(pre);
    button.addEventListener('click', () => {
      if (button.getAttribute('aria-busy') === 'true') {
        return;
      }
      button.setAttribute('aria-busy', 'true');
      button.setAttribute('aria-disabled', 'true');
      window.clearTimeout(clearTimer);
      status.textContent = '';
      hideForHand(pre);
      // A click with no pointerdown or focusout first (a script, assistive technology) still sends a waiting input.
      flushPending(document.activeElement);
      pings += 1;
      const text = textAfterAnswer(pre, pings);
      text.catch(() => {}); // read by finishCopy()
      send('rc_copy_ping', pings, { priority: 'event' });
      const write = startWrite(text); // inside the click, before anything is awaited
      finishCopy(pre, write, text)
        .then((how) => {
          if (how === 'manual') {
            showForHand(pre);
          }
          // While the data has a mistake, what was copied is the version before it.
          const earlier = pre.dataset.earlier === 'true';
          if (earlier && (how === 'item' || how === 'text' || how === 'selection')) {
            say(MESSAGES.earlier, true);
            return;
          }
          if (earlier && how === 'manual') {
            say(`${MESSAGES.manual} It is the last data that built, not your latest edit.`, true);
            return;
          }
          if (how === 'empty' && pre.dataset.waiting === 'true') {
            say(MESSAGES.waiting, true);
            return;
          }
          say(MESSAGES[how], how === 'manual' || how === 'late' || how === 'empty');
        })
        .catch((error) => {
          showForHand(pre);
          say(MESSAGES.manual, true);
          console.error(error);
        })
        .finally(() => {
          button.removeAttribute('aria-busy');
          button.removeAttribute('aria-disabled');
        });
    });
  };

  /* Check and the lit results ----------------------------------------------------------------------------------- */

  // Which result is lit shows on its button; Check and Clear highlight take that away with the light.
  const press = (pressed) => {
    for (const button of document.querySelectorAll('button.rc-result')) {
      button.setAttribute('aria-pressed', String(button === pressed));
    }
  };

  // Check and Trace are busy until the Checks tab shows their own answer: Check's click number as the stamp, any new
  // draw for a trace. They give up with the wait of Copy.
  const busy = (button, answered) => {
    const checksTab = byId('rc-checks');
    if (!button || !checksTab) {
      return;
    }
    button.setAttribute('aria-busy', 'true');
    button.setAttribute('aria-disabled', 'true');
    const done = () => {
      observer.disconnect();
      window.clearTimeout(timer);
      button.removeAttribute('aria-busy');
      button.removeAttribute('aria-disabled');
    };
    const observer = new MutationObserver(() => {
      if (answered(checksTab)) {
        done();
      }
    });
    observer.observe(checksTab, { childList: true, subtree: true });
    const timer = window.setTimeout(done, ANSWER_LIMIT_MS);
  };

  let checks = 0;
  let clears = 0;
  const onRunClick = (event) => {
    if (!(event.target instanceof Element)) {
      return;
    }
    const trace = event.target.closest('#rc-inspector button[id^="rc_up_"], #rc-inspector button[id^="rc_down_"]');
    if (trace) {
      press(null); // the trace lights its whole path, not one result of the last
      // The server's stamp for this click: the drawing and the direction of the button, and its click count, which
      // Shiny's button binding has raised by now.
      const [, direction, drawing] = trace.id.split('_');
      const stamp = `trace-${drawing}-${direction}stream-${window.jQuery(trace).data('val')}`;
      busy(trace, (tab) => tab.querySelector(`.rc-results[data-answered="${stamp}"]`) !== null);
      return;
    }
    const result = event.target.closest('button.rc-result');
    if (result) {
      press(result);
      return;
    }
    const check = event.target.closest('#rc-check');
    if (check) {
      if (check.getAttribute('aria-busy') === 'true') {
        return;
      }
      flushPending(document.activeElement);
      checks += 1;
      press(null);
      const number = checks;
      busy(check, (tab) => tab.querySelector(`.rc-results[data-answered="${number}"]`) !== null);
      send('rc_check', checks, { priority: 'event' });
    } else if (event.target.closest('#rc-clear')) {
      press(null);
      clears += 1;
      send('rc_clear', clears, { priority: 'event' });
    }
  };

  /* Start ------------------------------------------------------------------------------------------------------- */

  const label = (el, text) => {
    if (el && !el.hasAttribute('aria-label') && !el.hasAttribute('aria-labelledby')) {
      el.setAttribute('role', 'region');
      el.setAttribute('aria-label', text);
    }
  };

  /* The data entry ---------------------------------------------------------------------------------------------- */

  // The table the reader chose last, counted, so that the server's own choice never undoes a later one.
  let tableRevision = 0;
  let filesChosen = 0;

  const applyTable = (message) => {
    const select = byId('rc_table');
    if (!select || Number(message?.revision) < tableRevision || select.value === message?.value) {
      return;
    }
    // jQuery's change tells Shiny; it is not the reader's choice, so it is not counted below.
    window.jQuery(select).val(message.value).trigger('change.selectInputBinding');
    swapPaste();
  };

  const watchEntry = (entry) => {
    // Native events only: the reader's own choice.
    entry.addEventListener(
      'change',
      (event) => {
        if (event.target?.id === 'rc_table') {
          tableRevision += 1;
          send('rc_table_revision', tableRevision, { priority: 'event' });
          swapPaste();
        }
      },
      true,
    );
    // jQuery hears a file chosen in the box and one dropped on it.
    window.jQuery?.(entry).on('change', '#rc_file', (event) => {
      const size = event.target.files?.[0]?.size;
      if (size !== undefined) {
        filesChosen += 1;
        send('rc_file_chosen', { n: filesChosen, size }, { priority: 'event' });
      }
    });
    // Enter in a box of the one-row form adds the row, and focus goes to the first box of the form drawn after it.
    // Escape on the question before data is dropped answers it with keeping the data.
    entry.addEventListener('keydown', (event) => {
      if (event.key === 'Enter' && !event.isComposing && event.target.matches?.('#rc_row_form input')) {
        event.preventDefault();
        flushPending(event.target);
        const firstBox = () => entry.querySelector('#rc_row_form :is(input, select)');
        const before = firstBox();
        byId('rc_add_row').click();
        wantFocus(() => (firstBox() === before ? null : firstBox()), event.target);
      } else if (event.key === 'Escape' && byId('rc_no')) {
        event.preventDefault();
        byId('rc_no').click();
      }
    });
    keepPastes();
    warnBeforeLeaving();
    // Focus: to the safe answer when a question appears, back to its button when answered, and to the list of rows
    // after one is removed (the table's list when it has none left).
    entry.addEventListener('click', (event) => {
      const button = event.target instanceof Element ? event.target.closest('button') : null;
      if (!button) {
        return;
      }
      if (button.id === 'rc_empty' || button.id === 'rc_reset') {
        wantFocus(() => byId('rc_no'), button);
      } else if (button.id === 'rc_yes' || button.id === 'rc_no') {
        const asked = button.closest('[data-asked]')?.dataset.asked;
        stopWanting();
        byId(`rc_${asked}`)?.focus();
      } else if (button.id === 'rc_remove_row') {
        // Not every browser focuses a button it clicks: without that, focus would sit on the control about to go.
        button.focus({ preventScroll: true });
        const choose = () => entry.querySelector('#rc_remove_ui :is(select, input)');
        const before = choose();
        wantFocus(() => {
          const now = choose();
          if (now === before) {
            return null;
          }
          return now ?? (button.isConnected ? null : byId('rc_table'));
        }, button);
      }
    });
    let shown = null;
    new MutationObserver(() => {
      applyFocus();
      // Why a press did nothing is brought into view beside it.
      const refused = entry.querySelector('.rc-refused');
      if (refused && refused !== shown) {
        refused.scrollIntoView({ block: 'nearest' });
      }
      shown = refused;
    }).observe(entry, { childList: true, subtree: true });
    hear('rc_table', applyTable);
    hear('rc_file_clear', clearFile);
  };

  // Empties the file box, so a file is never added twice or to a table it was not chosen for.
  const clearFile = () => {
    const input = byId('rc_file');
    if (!input?.value) {
      return;
    }
    input.value = '';
    const group = input.closest('.form-group');
    const name = group?.querySelector('input[type="text"]');
    if (name) {
      name.value = '';
    }
    const progress = byId('rc_file_progress');
    if (progress) {
      progress.style.visibility = 'hidden';
    }
  };

  // The text of the paste box belongs to its recipe and table: the page keeps each one's, and swaps them as either
  // changes. The box holds the text of `pasteKey`; the others wait in `pastes`.
  const pastes = new Map();
  let pasteKey = '';

  const keyNow = () => `${byId('recipe')?.value} ${byId('rc_table')?.value}`;

  const putPaste = (text) => {
    window.jQuery(byId('rc_paste')).val(text).trigger('change.textInputBinding');
    send('rc_paste', text);
  };

  // Whether text waits for another table of the recipe shown: Reset asks before it drops that too.
  const sendKept = () => {
    const recipe = `${byId('recipe')?.value} `;
    send(
      'rc_paste_kept',
      Array.from(pastes).some(([key, text]) => key.startsWith(recipe) && text.trim() !== ''),
    );
  };

  const swapPaste = () => {
    const box = byId('rc_paste');
    const next = keyNow();
    if (!box || next === pasteKey) {
      return;
    }
    pastes.set(pasteKey, box.value);
    pasteKey = next;
    const text = pastes.get(next) ?? '';
    pastes.delete(next);
    putPaste(text);
    sendKept();
  };

  // Reset drops what waits for every table of the recipe, and what the box holds.
  const clearPastes = (recipe) => {
    for (const key of Array.from(pastes.keys())) {
      if (key.startsWith(`${recipe} `)) {
        pastes.delete(key);
      }
    }
    putPaste('');
    sendKept();
  };

  const keepPastes = () => {
    pasteKey = keyNow();
    window.jQuery?.(document).on('change', '#recipe', swapPaste);
    hear('rc_paste_clear', clearPastes);
  };

  // Typed data lives only as long as the page: leaving or reloading it asks first while there is any.
  const warnBeforeLeaving = () => {
    let held = false;
    hear('rc_unsaved', (message) => {
      held = message === true;
    });
    const typed = (text) => typeof text === 'string' && text.trim() !== '';
    window.addEventListener('beforeunload', (event) => {
      const boxes = Array.from(document.querySelectorAll('#rc_paste, #rc_row_form input, #rc_row_form select'));
      if (held || boxes.some((box) => typed(box.value)) || Array.from(pastes.values()).some(typed)) {
        event.preventDefault();
        event.returnValue = '';
      }
    });
  };

  // On a narrow page the map is pinned over what scrolls under it, and a browser takes a control behind it as in view:
  // one that gets focus there is scrolled clear (its scroll margin says by how much).
  const clearOfMap = (event) => {
    const map = byId('rc-mapblock');
    const el = event.target;
    if (!map || !(el instanceof Element) || map.contains(el) || window.getComputedStyle(map).position !== 'sticky') {
      return;
    }
    if (
      el.closest('#rc-side, #rc-rail, #rc-bottom') &&
      el.getBoundingClientRect().top < map.getBoundingClientRect().bottom
    ) {
      el.scrollIntoView({ block: 'nearest' });
    }
  };

  // A card picked with Enter keeps focus, as one picked with the mouse does. T on a card goes to the trace buttons of
  // the card the Inspector shows (they may still be on their way), opening the panel if it is closed. Escape on one of
  // them, or in the Checks tab after a trace, goes back to that card.
  const watchTraceKeys = (inspector) => {
    let traced = null;
    const backTo = (id) => {
      const card = byId('rc-map')?.querySelector(`[data-card="${CSS.escape(id)}"]`);
      card?.focus({ preventScroll: true });
      card?.scrollIntoView({ block: 'nearest', inline: 'nearest' });
    };
    document.addEventListener(
      'click',
      (event) => {
        const button = event.target instanceof Element ? event.target.closest('button') : null;
        if (button?.matches('#rc-inspector button[data-of]')) {
          traced = button.dataset.of;
        } else if (button?.id === 'rc-check') {
          traced = null;
        }
      },
      true,
    );
    document.addEventListener(
      'keydown',
      (event) => {
        if (!(event.target instanceof Element) || event.altKey || event.ctrlKey || event.metaKey) {
          return;
        }
        const card = event.target.closest('#rc-map [data-card]');
        if (card && (event.key === 't' || event.key === 'T')) {
          event.preventDefault();
          const trace = () => inspector.querySelector(`button[data-of="${CSS.escape(card.dataset.card)}"]`);
          if (trace()) {
            window.rcOpenInspector();
          }
          wantFocus(trace, card);
          applyFocus();
          return;
        }
        if (event.key !== 'Escape') {
          return;
        }
        const button = event.target.closest('#rc-inspector button[data-of]');
        if (button) {
          backTo(button.dataset.of);
        } else if (traced && event.target.closest('#rc-checks')) {
          backTo(traced);
        }
      },
      true,
    );
  };

  const start = () => {
    document.addEventListener('focusin', clearOfMap);
    document.addEventListener('click', onActionClick);
    document.addEventListener('click', onRunClick);
    // Before focus moves to a key, a chip, a tab or Copy, send what the focused Inspector control still holds.
    document.addEventListener(
      'pointerdown',
      (event) => {
        const actions = `${ACTION_BUTTONS}, #rc-copy, #rc-check, #rc-entry button`;
        if (event.target instanceof Element && event.target.closest(actions)) {
          flushPending(document.activeElement);
        }
      },
      true,
    );

    const code = byId('rc-code');
    if (code) {
      label(code, 'Recipe code');
      watchCode(code);
    }
    const inspector = byId('rc-inspector');
    label(inspector, 'Inspector');
    if (inspector) {
      new MutationObserver(applyFocus).observe(inspector, { childList: true, subtree: true });
      watchTraceKeys(inspector);
    }
    // Focus leaving a control (Tab to Copy or to a key) sends what that control holds.
    inspector?.addEventListener('focusout', (event) => flushPending(event.target));
    const entry = byId('rc-entry');
    if (entry) {
      watchEntry(entry);
    }
    entry?.addEventListener('focusout', (event) => flushPending(event.target));
    // A press with no pointer or focus change first (a script, assistive technology) still sends what a box holds.
    entry?.addEventListener(
      'click',
      (event) => {
        if (event.target instanceof Element && event.target.closest('button')) {
          for (const box of entry.querySelectorAll('textarea, input[type="text"][id]')) {
            flushPending(box);
          }
        }
      },
      true,
    );
    const data = byId('rc-data');
    if (data) {
      // No label here: each table's own wrapper is the region (and the scroll box) the server draws.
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
