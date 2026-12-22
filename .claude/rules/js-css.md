---
paths:
  - "inst/htmlwidgets/**/*.{js,css}"
  - "inst/examples/**/*.{js,css}"
---

# The UI engine: JS and CSS

Labels as in `r-code.md` (CRAN / house). Reasons and sources: `docs/standards.md`. The page and the server in step:
`shiny.md`. The engine in `inst/kit/` is a generated copy, never edited here ([bundled files](bundled-files.md)).

- **CRAN:** source for everything: plain, readable, unminified JS and CSS: the engine in `inst/kit/` and the widget
  binding in `inst/htmlwidgets/stage_map.js`; no build step, no bundler, no `node_modules`, no minified files without
  their source. Everything ships in the package: no CDN, no requests to other sites. **house:** no bundled fonts: text
  uses the host page's font (the Shiny app's bslib theme, the Quarto or pkgdown site), read from the page, like the
  colours.
- **house:** deterministic drawing: seeded RNG, no `Math.random()`, no clock-driven drawing; drawn in code in the
  theme's colours; no AI-generated images.
- **house:** maps are an htmlwidget around stagemap's own engine (#7). The engine has its own API (`mount`,
  `update`, `resize`, `send`, `destroy`) and never depends on htmlwidgets; the widget binding calls only that API. The
  markup is htmlwidgets' own container, sized by the widget's `width` and `height`. stagemap's code never uses
  `htmlwidgets::JS()` or `onRender()`, so htmlwidgets' runtime `eval()` runs only if a user adds them.
- **house:** one global namespace (`window.stagemap`), guard against loading twice, state kept per element, several
  maps per page, no listeners left behind.
- **house:** the engine carries its own version (`window.stagemap.version`, the one in `inst/kit/kit.json`).
- **house:** configuration through `data-*` attributes or a `<script type="application/json">` block. No `eval`
  (except htmlwidgets' runtime, above), `new Function`, inline `<script>`, inline `style=` for layout or `javascript:`
  URLs (stagemap adds no inline script of its own; Shiny itself still uses some).
- **house:** a map's public CSS hooks are the engine's `--stagemap-*` variables. In a Shiny app a map follows the
  page's light or dark switch; elsewhere it is light unless `map_theme(mode =)` or `data-stagemap-mode` on the page says
  otherwise (help page of `map_theme()`). An example app's own CSS follows `[data-bs-theme]`, then Quarto's
  `quarto-dark` body class; with no signal, light.
- **house:** every map, layout and part of a map draws in the theme's colour roles and font, so `map_theme()` reaches
  it in light and dark (the R rule and its tests: `r-code.md`, "Behaviour").
- **house (WCAG 2.2):** meaning never rests on colour alone (a link kind also has its dash or mark, a status also has
  its text or icon); nodes people can act on are keyboard-focusable with a name; `prefers-reduced-motion` is honoured
  in CSS and JS and R can switch animation off; no automatic animation longer than 5 s unless it can be paused;
  graphics colours keep 3:1 contrast in light and dark.
- **house:** ES2015+ for evergreen browsers (Chrome, Edge, Firefox, Safari); Biome formats and lints
  (`biome.json`); the gate's `biome` step and CI run it.
- **house:** record engine changes users notice in `NEWS.md`.
