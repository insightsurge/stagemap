---
paths:
  - "R/*shiny*.R"
  - "R/core-widget.R"
  - "inst/examples/**"
  - "inst/htmlwidgets/**"
  - "tests/testthat/apps/**"
---

# Shiny apps (the widget in Shiny, and any app the package ships)

Labels as in `r-code.md` (CRAN / house). Reasons: `docs/standards.md`, section 3, "Shiny apps". The test for these rules
("do X, then Y at once") is in `browser-tests.md`.

The page changes at once and the server answers a moment later, so a click can act on an earlier state. Debounced
inputs, Copy of code the server generates, controls the server sets back and frames that load later all open that gap.

## Five rules
1. **house:** the server holds the truth: what the app copies, builds or shows as a result (code, a map, a check)
   comes from server state, never from values read in the page. A control may show a choice the server hasn't had
   yet. In the page, Copy copies the text of the code output (`output$map_code`, drawn from the server's `map()`) once
   the server has answered the click, not on the click.
2. **house:** an action collects waiting inputs first: Copy, Download, Build and Check, and a choice that redraws
   inputs (another map or theme), send any input still waiting before their own event (`Shiny.setInputValue(id,
   el.value)`: an immediate call cancels the input's pending debounce). The server applies them first (a higher
   observer `priority`) and answers the action only after that.
3. **house:** never echo the control the user just used: when two controls show the same choice, the server updates
   only the other one. Only the user's own changes count as choices, and only they are sent: not a value the server
   set, not the value a control reports when it is bound or drawn again, and not an input nested inside a linked
   control. Example: a change of `input$stage` calls `updateSelectInput(session, "stage_list", selected = input$stage)`
   and leaves `stage` alone.
4. **house:** a late answer can't undo a newer choice: the page numbers its choices, an update the server sends to a
   control carries the revision of the choice it answers, and the page ignores one older than its latest choice
   (`if (msg.revision < latest) return;`) but still applies new options it carries (a select's list for another map).
   A control that has sent no revision yet counts as revision 0. Inputs drawn again carry the number of their drawing,
   so the server drops an edit from an older one.
5. **house:** busy means "until my own result is drawn": a busy button stays busy until its output shows the mark of
   its own click and any frame in it has loaded, or the output shows an error (a silent validation error is no
   answer); not until Shiny goes idle or `shiny:value`, which come before the value is drawn. The click number is kept
   with the result it built, never read again from the input.

## Busy and stamped
- **house:** the page shows when it is waiting for the server: the widget or control is busy (`aria-busy="true"`) from
  the user's action until the server's answer arrives, and what was drawn carries a stamp (a `data-*` attribute naming
  the request), so tests and code wait for "not busy and stamped with X". The widget's stamp
  (`data-stagemap-stamp`) travels with its data and is set after the draw; an app sends its own from
  `session$onFlushed(..., once = TRUE)`, so it never reaches the page before what it stands for. A slow button numbers
  each click and its output is stamped with that number.
- **house:** a busy button gets `aria-disabled="true"` and CSS, not `disabled`, which moves keyboard focus to the page.
- **house:** style the children of Shiny's HTML outputs, not the output itself: it is `display: contents`, so its own
  CSS does nothing although `getComputedStyle()` reports it.
- **house:** after showing a panel that was hidden, call `Shiny.bindAll(panel)`: Shiny may miss the change and leave its
  outputs suspended.
- **house:** when an editor or panel opens, start its controls from the values the live widget already uses, not from
  values the server pushes in: a slow answer would overwrite what the visitor typed meanwhile.
