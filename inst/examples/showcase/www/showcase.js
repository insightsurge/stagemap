/*
 * The page's script: it starts the studio's theme switch and its Copy button. The studio's own files are loaded from
 * the resource path "sms-studio" (see app.R). Copy takes the text of the code sheet as the server drew it, and the
 * studio's copy.js does the rest: the clipboard, the fallbacks and the busy state of the button.
 */
import { copyCode } from './sms-studio/js/copy.js';
import { createTheme } from './sms-studio/js/theme.js';

const root = document.body;
const theme = createTheme(root, { signal: new AbortController().signal });

const labels = {
  copied: 'Copied.',
  copy_manual: 'The code is selected: copy it by hand.',
  copy_late: 'The code was not ready: try again.',
};

/* The message goes to the status line under the title, and goes again after a few seconds. */
let clearing = 0;
function toast(text) {
  const box = document.querySelector('.showcase-status');
  if (!box) return;
  box.textContent = text;
  window.clearTimeout(clearing);
  clearing = window.setTimeout(() => {
    box.textContent = '';
  }, 4000);
}

root.addEventListener('click', (event) => {
  if (event.target.closest('[data-sms-theme]')) {
    theme.toggle();
    return;
  }
  const button = event.target.closest('[data-showcase-copy]');
  const sheet = button?.closest('.showcase-code-card')?.querySelector('.sms-code');
  if (!sheet) return;
  /* The studio's Copy asks a store for the code; here the code is the sheet's own lines. */
  const store = {
    whenInStep: () =>
      Promise.resolve({
        code: { text: [...sheet.querySelectorAll('.sms-l')].map((line) => line.textContent).join('\n') },
      }),
  };
  copyCode(button, { root, store, labels, toast });
});
