# The stage map in Shiny: the output, the render function, the proxy and the verbs. The plumbing they stand on (the
# proxy object, the queue of commands, the readers of what the page reports) is in shiny.R.

# The ids of a verb as text, without repeats, in the order given. `NULL` and a vector of length zero are `character(0)`:
# the empty choice. Ids are text that is not blank or whole numbers, never `NA`, and are compared as text (7 and "7" are
# one id).
sm_ids <- function(ids, arg = "ids", unique = TRUE) {
  checkmate::assert_string(arg, min.chars = 1L)
  checkmate::assert_flag(unique)
  if (is.null(ids)) {
    return(character())
  }
  # The type first, so an empty value of another type (`list()`, `logical(0)`) is refused too. A factor is its labels,
  # as it is in the cards' table.
  assert_id_values(ids, arg)
  text <- as_text(ids)
  if (unique) base::unique(text) else text
}

# What `map` is, for a verb: "proxy" (made by sm_proxy()) or "widget" (made by stage_map()), or a classed error.
# A widget is refused unless the verb takes one (`widget_ok`), and anything else is refused. `call` is the verb.
sm_map_kind <- function(map, widget_ok, call) {
  checkmate::assert_flag(widget_ok)
  checkmate::assert_environment(call)
  if (inherits(map, "stagemap_proxy")) {
    return("proxy")
  }
  if (inherits(map, "stagemap_widget")) {
    if (widget_ok) {
      return("widget")
    }
    sm_abort(
      c(
        "{.arg map} must be a map drawn in Shiny: this function changes a map that is already on the page.",
        "i" = "Make a proxy with {.fn sm_proxy} and give that as {.arg map}."
      ),
      class = "stagemap_error_widget",
      call = call
    )
  }
  sm_abort(
    c(
      if (widget_ok) {
        "{.arg map} must be a proxy made by {.fn sm_proxy} or a widget made by {.fn stage_map}."
      } else {
        "{.arg map} must be a proxy made by {.fn sm_proxy}."
      },
      "x" = "It is {.cls {class(map)}}."
    ),
    class = "stagemap_error_widget",
    call = call
  )
}

# The words of a verb as text, without repeats: `NULL` and a vector of length zero are `character(0)`. A word is text
# that is not blank, or a finite number, never `NA`; a number is written as the cards' column writes it.
sm_words <- function(words, arg = "values") {
  checkmate::assert_string(arg, min.chars = 1L)
  if (is.null(words)) {
    return(character())
  }
  if (is.factor(words)) {
    words <- as.character(words)
  }
  # The type first, so an empty value of another type (`list()`, `logical(0)`) is refused too; checkmate takes a
  # logical with no values as numbers, so it is refused here.
  if (is.logical(words)) {
    checkmate::makeAssertion(words, "Must be text or numbers, not 'logical'", paste(arg, "(text or numbers)"), NULL)
  }
  checkmate::assert(
    checkmate::check_character(words, any.missing = FALSE),
    checkmate::check_numeric(words, any.missing = FALSE, finite = TRUE),
    .var.name = paste(arg, "(text or numbers)")
  )
  text <- as_text(words)
  if (any(is_blank_text(text))) {
    checkmate::makeAssertion(text, "Must not hold a blank (empty or only spaces)", paste(arg, "(not blank)"), NULL)
  }
  unique(text)
}

# Sends `command` ("fold" or "unfold") for the stages and then the lanes: for each kind, one command for TRUE, else one
# for each id; with TRUE for neither and no id, nothing is sent. `call` is the verb. Returns the proxy, invisibly.
sm_send_folds <- function(proxy, command, stages, lanes, call) {
  checkmate::assert_class(proxy, "stagemap_proxy")
  checkmate::assert_choice(command, c("fold", "unfold"))
  checkmate::assert_environment(call)
  stages <- sm_fold_ids(stages, "stages")
  lanes <- sm_fold_ids(lanes, "lanes")
  sm_send_fold_kind(proxy, command, "stage", stages, call)
  sm_send_fold_kind(proxy, command, "lane", lanes, call)
}

# What the `stages` or `lanes` of sm_fold() ask for: TRUE for every one, else ids as text (see sm_ids()).
sm_fold_ids <- function(ids, arg) {
  checkmate::assert_string(arg, min.chars = 1L)
  if (isTRUE(ids)) {
    return(TRUE)
  }
  if (is.logical(ids) && length(ids) > 0L) {
    checkmate::makeAssertion(ids, "Must be ids, or TRUE for every one", arg, NULL)
  }
  sm_ids(ids, arg)
}

# Sends `command` for the stages or lanes (`kind`) in `ids`: one command with no id for TRUE, which the engine takes
# as every one of that kind, else one for each id.
sm_send_fold_kind <- function(proxy, command, kind, ids, call) {
  checkmate::assert_class(proxy, "stagemap_proxy")
  checkmate::assert_choice(command, c("fold", "unfold"))
  checkmate::assert_choice(kind, c("stage", "lane"))
  checkmate::assert(checkmate::check_true(ids), checkmate::check_character(ids, any.missing = FALSE))
  checkmate::assert_environment(call)
  if (isTRUE(ids)) {
    sm_send(proxy, command, data = list(kind = kind), call = call)
  } else {
    sm_send_each(proxy, command, ids, list(kind = kind), call = call)
  }
}

# Sends `command` once for each of `ids` (the engine takes one id for show, hide, enable and disable, and at most one
# for fold and unfold).
# `extra` is a list of what else each command carries, one item per id or one for all. Returns the proxy, invisibly.
sm_send_each <- function(proxy, command, ids, extra = list(), call = rlang::caller_env()) {
  checkmate::assert_class(proxy, "stagemap_proxy")
  checkmate::assert_string(command, min.chars = 1L)
  checkmate::assert_character(ids, any.missing = FALSE)
  checkmate::assert_list(extra, names = "unique")
  checkmate::assert_environment(call)
  for (i in seq_along(ids)) {
    each <- lapply(extra, function(item) if (length(item) == 1L) item else item[[i]])
    sm_send(proxy, command, data = c(list(id = ids[[i]]), each), call = call)
  }
  invisible(proxy)
}

#' Show a stage map in a Shiny app
#'
#' `sm_output()` puts a map in the user interface and `sm_render()` draws a [stage_map()] in it from the
#' server. `sm_proxy()` makes the proxy that the verbs ([sm_select()], [sm_highlight()], [sm_show()], [sm_hide()],
#' [sm_enable()], [sm_disable()], [sm_focus()], [sm_fold()], [sm_unfold()], [sm_moment()] and [sm_variant()]) send
#' their commands through, so the map changes without being drawn again.
#'
#' The map is drawn again whenever the expression of `sm_render()` gives a new map, in place. A selected card stays
#' selected while it is still in the new map, folded away or not, and is let go when the card is gone: `input$map_pick`
#' then reports it with `by = "data"`. What a verb set stays too: a card hidden, shown, disabled or enabled keeps that
#' over what the new map says, for as long as the card is in it, and is forgotten once the card is gone (a card that
#' comes back has the new map's own state). Lit cards from [sm_highlight()] stay lit, but only the cards and links that
#' the new map has are lit; the ones left out are lit again if they come back. A focus stays too, without the kinds and
#' statuses the new map lacks (and, when the new map names another `focus_column` or none, without the values focused on
#' in the old one), and a fold stays until the new map gives that stage or lane another `folded` value. A map in a tab
#' that is not shown yet is drawn when the tab is shown, and one inside [shiny::renderUI()], [shiny::insertUI()], a
#' module or a modal works as it does anywhere else. In a module, give the output `ns("map")` and the proxy `"map"` (the
#' plain or the namespaced id both work); the inputs below keep the module's own names, so the server reads
#' `input$map_selected`.
#'
#' @section Inputs:
#' For an output with the id `map`, the server reads these inputs. A set of ids is a character vector, and no ids is
#' `character(0)`: `req(input$map_selected)` waits until something is selected. A single value that is not there is
#' `NULL`. Until the map has been drawn in the browser, every input is `NULL`; `input$map_pick` stays `NULL` until the
#' reader picks or lets go of something, or new data changes the pick.
#'
#' The pick record, which `input$map_pick` and `input$map_state` both start with, is a list of `kind` (what is selected:
#' `"card"`, `"stage"`, `"link"` (one link, from its label or a card's details), `"bundle"` (the links a trunk or a fold
#' stands for) or `"item"` (an item a link carries, or one that only `stays` rows place; a press on its row on a relay
#' card picks it, and pointing at the row only lights its chain, with no pick); in a pick also `"all"`, when a
#' card and a stage are let go together; more values may be added later), `id` (the lead card of a card pick, the one
#' whose details show, else `NULL`), `ids` (the cards selected: for a card pick the lead last, for a link its two cards,
#' for a bundle or an item their cards), `items` (the ids of the items behind the pick), `links` (the ids of the
#' selected links: a link's `id` in [add_links()], else its row number, or `"row:<n>"` while another link has that
#' number as its `id`; `"after:<from>:<to>"` for an arrow of the cards' `after` column, see [stage_map()]) and
#' `stage` (the selected stage's id). `id` and `ids` hold card ids only and `stage` a stage id only, so a stage pick
#' has no `id` and no `ids`.
#'
#' * `input$map_selected`: the `ids` of the pick record: the cards selected, as above. It changes when they change,
#'   whether the reader, a verb or new data changed them, and it is `character(0)` while no card is selected. When the
#'   reader picks, `input$map_pick` changes in the same message, so an observer of the pick reads the new cards. A
#'   selected card that is folded away stays selected, and so does one that a moment hides in the grid layout.
#' * `input$map_hovered` `r lifecycle::badge("experimental")`: the id of the card under the pointer, or `character(0)`
#'   when there is none. A stage under the pointer is not reported.
#' * `input$map_pick`: the reader's last pick: the pick record, then `previous` (the id that was picked before),
#'   `label`, `kept`, `by` (`"reader"`, or `"data"` when new data changed the pick) and `cleared` (`TRUE` when the pick
#'   leaves nothing selected, card, link, item or stage). A let-go keeps the `kind` it let go of (letting go of a card
#'   is a pick of kind `"card"` with no cards), so `cleared` is the test for "nothing is selected now", as in
#'   `observeEvent(input$map_pick, if (isTRUE(input$map_pick$cleared)) shown(NULL))`. `kept` is `NULL`, or, when the
#'   reader lets go of one kind while another stays selected (a card stays selected when the stage is let go), the pick
#'   record of what stays. The pick changes when the reader picks or lets go, and when new data changes it, never for a
#'   verb sent through a proxy. A pick that [sm_select()] set on the widget before the first draw is reported once,
#'   with `by = "data"`. Folding or unfolding a stage or lane changes no pick, and neither does the player in the grid
#'   layout for a selected card (see [add_moments()]); it lets go of a selected stage, as a pick of kind `"stage"` with
#'   no stage.
#'   Fields may be added later and none will be removed.
#' * `input$map_state`: what the map holds now: the pick record, then `moment` (the id of the moment the player shows;
#'   `NULL` at the start or without a player), `variant` (the id of the variant shown), `highlight` (a list of `ids`,
#'   `links` and `items`, the lit cards, link ids and item ids), `hidden` and `disabled` (card ids), and, experimental
#'   (`r lifecycle::badge("experimental")`), `focus` (a list of `kinds`, `statuses`, `values` and `column`, the column
#'   the values are read in, as the legend, the `focus_column` list or [sm_focus()] left it; `character(0)` or `NULL`
#'   for what is not focused on), `folded` (a list of `stages` and `lanes`, the ids folded now), `full_screen` (`TRUE`
#'   while the map is over the whole window) and `paused` (`TRUE` while the reader has the dots of `flow` paused). It
#'   changes when any of them changes, whether the reader or a verb changed it. Fields may be added later and, but for
#'   the experimental ones, none will be removed.
#'   `sm_highlight(proxy, state$highlight$ids, links = state$highlight$links)` puts back the lit cards and links,
#'   and `sm_focus(proxy, kinds = state$focus$kinds, statuses = state$focus$statuses, values = state$focus$values,
#'   column = state$focus$column)` puts back the focus.
#'
#' Bookmarking in Shiny does not save the map's selection, focus or folds, or what a verb changed. To restore them,
#' save the pick record of `input$map_state` yourself and give it to [sm_select()] when the app is restored: a card,
#' an item, a link or a stage comes back as it was selected. [sm_select()] opens the
#' stage and lane of a card inside a fold, so put folds back after the selection. It does not open them while a moment
#' hides the card, and it takes a card that the data hides (`hidden` in `cards`) only while a moment shows it: a
#' selection saved there can be restored only at that moment.
#'
#' @param output_id The output's id, as one string. In a module, give `ns("map")` to `sm_output()`; the proxy
#'   takes the plain `"map"` or the namespaced id.
#' @param width,height The output's CSS size as text (such as `"100%"` or `"480px"`) or a number of pixels; `NULL` is
#'   not allowed. The default height, `"auto"`, follows the picture's content; any other height makes the output a box
#'   that scrolls inside, so a map taller than the box does not spill over what follows.
#' @param expr An expression that gives a [stage_map()] widget, or `NULL` to show nothing. A promise of one works too.
#' @param env The environment in which to evaluate `expr`.
#' @param quoted Whether `expr` is already a quoted expression.
#' @param session The Shiny session. The default is the current one, so a proxy is made inside the server function.
#' @param ... Must stay empty. It makes every argument after it a named argument.
#' @param defer_until_flush `TRUE`, the default, sends a command after the outputs of the current flush, so a command
#'   sent in the same observer as a new map reaches the page after the map. `FALSE` sends it at once.
#'
#' @returns `sm_output()` returns the HTML of the output. `sm_render()` returns a render function for an
#'   output; anything but a [stage_map()] widget (or `NULL`) is an error of class `stagemap_error_widget`.
#'   `sm_proxy()` returns a proxy (class `stagemap_proxy`) to give as `map` to the verbs.
#' @family shiny
#' @examplesIf requireNamespace("shiny", quietly = TRUE)
#' # The output goes in the user interface; it is a piece of HTML.
#' class(sm_output("map", "100%", "480px"))
#' @examplesIf interactive()
#' library(shiny)
#' # A hill walk from the car park to the summit
#' cards <- data.frame(
#'   id = c("car_park", "ridge", "summit"),
#'   label = c("Car park", "Ridge", "Summit"),
#'   stage = c("start", "climb", "top"),
#'   lane = "path"
#' )
#' ui <- fluidPage(
#'   sm_output("map", height = "420px"),
#'   verbatimTextOutput("selected"),
#'   actionButton("summit", "Select the summit")
#' )
#' server <- function(input, output, session) {
#'   output$map <- sm_render(
#'     stage_map(cards, title = "A hill walk") |>
#'       add_links(data.frame(from = c("car_park", "ridge"), to = c("ridge", "summit")))
#'   )
#'   output$selected <- renderPrint(input$map_selected)
#'   observeEvent(input$summit, {
#'     sm_proxy("map") |> sm_select("summit")
#'   })
#' }
#' shinyApp(ui, server)
#' @export
sm_output <- function(output_id, width = "100%", height = "auto") {
  checkmate::assert_string(output_id, min.chars = 1L)
  assert_widget_args(width, height, NULL, sizes_given = TRUE)
  rlang::check_installed("shiny")
  out <- htmlwidgets::shinyWidgetOutput(output_id, "stage_map", width, height, package = "stagemap")
  # A fixed height is a box: a map taller than it scrolls inside it and does not spill over what follows.
  if (!identical(height, "auto")) {
    out[[1]] <- htmltools::tagAppendAttributes(out[[1]], style = "overflow: auto;")
  }
  # The engine's files go with the output into the page. Left to the first map, jQuery runs their scripts as inline
  # script, which a Content-Security-Policy such as `script-src 'self'` refuses.
  htmltools::attachDependencies(out, sm_dependencies(), append = TRUE)
}

#' @rdname sm_output
#' @export
sm_render <- function(expr, env = parent.frame(), quoted = FALSE) {
  checkmate::assert_environment(env)
  checkmate::assert_flag(quoted)
  rlang::check_installed("shiny")
  if (!quoted) {
    expr <- substitute(expr)
  }
  checked <- as.call(list(sm_checked_widget, expr))
  htmlwidgets::shinyRenderWidget(checked, sm_output, env, quoted = TRUE)
}

#' @rdname sm_output
#' @export
sm_proxy <- function(
  output_id,
  session = shiny::getDefaultReactiveDomain(),
  ...,
  defer_until_flush = TRUE
) {
  rlang::check_installed("shiny")
  checkmate::assert_string(output_id, min.chars = 1L)
  checkmate::assert_flag(defer_until_flush)
  check_dots(...)
  new_sm_proxy(output_id, session, defer_until_flush)
}

#' Select, light, show, hide and disable the cards of a stage map
#'
#' Verbs that select, light, show, hide and disable cards; [sm_focus()], [sm_fold()] and [sm_unfold()] focus and fold
#' a map. Each takes the map first and returns it, so calls pipe. Given a proxy from [sm_proxy()], a verb changes a map
#' already on the page and returns the proxy invisibly; it changes what the reader sees and what
#' `input$<id>_selected` and `input$<id>_state` report (see [sm_output()]), and never `input$<id>_pick`, which is the
#' reader's. Given a [stage_map()] widget, it sets how the map looks at its first draw and returns the widget; a pick
#' set so is reported once, by `"data"`.
#'
#' * `sm_select()` selects the cards in `ids`, the last as the lead, or a `stage` or a `link`, and lets go of what was
#'   selected before. A `stage` beside cards selects both, as a reader's click on a stage keeps a card. It opens
#'   the stage and lane of a card inside a fold first; in the grid layout, a card that a moment hides is selected and
#'   stays hidden until a moment shows it, and its fold stays shut. A card that the data hides (`hidden` in `cards`) is
#'   taken only while a moment shows it, and is let go of when the moment is left.
#' * `sm_highlight()` keeps the cards in `ids` and the links between them clear and fades the rest.
#' * `sm_show()` and `sm_hide()` show a card again and hide it.
#'   On a widget, `sm_show()` of a card that then stands between a zone's cards is an error of class
#'   `stagemap_error_data` (see [add_zones()]).
#' * `sm_enable()` and `sm_disable()` take a card out of use and put it back. A disabled card is greyed
#'   out, the reader cannot select it, and the map shows the `reason`.
#'
#' A selected card that `sm_hide()` or `sm_disable()` takes is let go of, folded away or not.
#'
#' On a widget, each verb checks its ids against the map, so the verb goes after the `add_*()` call that adds what it
#' names. `sm_select()` and `sm_highlight()` replace what an earlier call set; `sm_show()`, `sm_hide()`, `sm_enable()`
#' and `sm_disable()` set the cards' own `hidden`, `disabled` and `reason` columns, as [sm_tables()] then shows, and a
#' card hidden or disabled so is let go of. The first draw opens no fold for a selected card: a card inside a fold
#' stays there, and the pill that stands for the fold shows it, so unfold it with [sm_unfold()] to show it open.
#'
#' Ids are text that is not blank, or whole numbers, and are compared as text, so `7` and `"7"` are one id. `ids` has no
#' default, so a forgotten argument is an error and never a silent clear (`sm_select()` may leave it out when it has a
#' `stage` or a `link`). `NULL` and a vector of length zero mean no ids: `sm_select()` and `sm_highlight()` let go,
#' and the other four do nothing. A card the map does not have is not an error for a proxy, which does not know the
#' map: the page writes a warning to the browser's console and
#' changes nothing. `sm_show()`, `sm_hide()`, `sm_enable()` and `sm_disable()` send one
#' command for each id.
#'
#' `r lifecycle::badge("experimental")` `sm_show()`, `sm_hide()`, `sm_enable()` and
#' `sm_disable()` may change.
#'
#' @param map A proxy made by [sm_proxy()], for a map on the page, or a [stage_map()] widget, for its first draw.
#' @param ids The ids of the cards, as text that is not blank or whole numbers, with none missing; `NULL` or a vector of
#'   length zero for none. It has no default. `sm_select()` also takes a pick record, as `input$<id>_pick` and
#'   `input$<id>_state` give it (see [sm_output()]): a named list of `kind`, `id`, `ids`, `items`, `links` and `stage`,
#'   its other fields passed over. It picks again what the record names: an item, a link or a stage as itself, a bundle
#'   as its cards, and a record of kind `"all"` lets go. A named list without a known `kind` is an error that names
#'   `ids`: give `NULL` to let go.
#' @param ... Must stay empty. It makes every argument after it a named argument.
#' @param stage The id of a stage to select, as one string or whole number, alone or beside the cards of `ids`; `NULL`,
#'   the default, for none. Not with a pick record in `ids`, which names its own stage.
#' @param link The id of a link to select, given like `stage`: a link's `id` in [add_links()], else its row number
#'   there, or `"after:<from>:<to>"` for an arrow of the cards' `after` column. A link is
#'   selected with its two cards, so `ids` must be left out or empty; a `stage` may go beside it.
#'   `NULL`, the default, for none.
#' @param links The ids of links, given like `ids`: a link's `id` in [add_links()], else its row number there, or
#'   `"after:<from>:<to>"` for an arrow of the cards' `after` column (see [stage_map()]). It
#'   lights exactly those links instead of every link between two lit cards. Both ends of each must be in `ids`, so
#'   `links` with no `ids` is an error; `NULL`, the default, or a vector of length zero lights every link between two
#'   lit cards. The `links` of `input$<id>_state$highlight` can be given back as they are.
#' @param reason Why the card is disabled, shown to the reader: one string for all the ids, or one for each id. It has
#'   no default and cannot be blank.
#'
#' @returns The `map`: a proxy invisibly, a widget as it is, changed. An id that a widget does not have is an error of
#'   class `stagemap_error_id`; a link that does not join `ids`, `ids` with a `link`, `sm_select()` with neither `ids`
#'   nor `stage` nor `link`, a pick record with `stage` or `link` and a link pick of more than one link are errors of
#'   class `stagemap_error_data`; and a `map` that is neither a proxy nor a widget an error of class
#'   `stagemap_error_widget`.
#' @family shiny
#' @examples
#' # A river from its spring to the sea
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("spring", "mill", "harbour"),
#'     label = c("Spring", "Mill", "Harbour"),
#'     stage = c("hills", "valley", "coast"),
#'     lane = "river"
#'   )
#' ) |>
#'   add_links(data.frame(from = c("spring", "mill"), to = c("mill", "harbour")))
#' # Light two cards from the first draw; the link between them stays clear and the rest fades.
#' lit <- sm_highlight(map, c("spring", "mill"))
#' class(lit)
#' @examplesIf interactive()
#' library(shiny)
#' cards <- data.frame(
#'   id = c("spring", "mill", "harbour"),
#'   label = c("Spring", "Mill", "Harbour"),
#'   stage = c("hills", "valley", "coast"),
#'   lane = "river"
#' )
#' ui <- fluidPage(
#'   sm_output("map", height = "420px"),
#'   actionButton("hide", "Hide the mill"),
#'   actionButton("show", "Show the mill"),
#'   actionButton("block", "Close the harbour")
#' )
#' server <- function(input, output, session) {
#'   output$map <- sm_render(
#'     stage_map(cards) |>
#'       add_links(data.frame(from = c("spring", "mill"), to = c("mill", "harbour")))
#'   )
#'   proxy <- sm_proxy("map")
#'   observeEvent(input$hide, sm_hide(proxy, "mill"))
#'   observeEvent(input$show, sm_show(proxy, "mill"))
#'   observeEvent(input$block, sm_disable(proxy, "harbour", reason = "Closed for repairs"))
#'   # Light the cards that are selected, and let go when nothing is.
#'   observeEvent(input$map_selected, ignoreNULL = FALSE, {
#'     sm_highlight(proxy, input$map_selected)
#'   })
#' }
#' shinyApp(ui, server)
#' @name sm_select
#' @export
sm_select <- function(map, ids, ..., stage = NULL, link = NULL) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  check_dots(...)
  assert_id_values(stage, "stage", len = 1L, null_ok = TRUE, call = call)
  assert_id_values(link, "link", len = 1L, null_ok = TRUE, call = call)
  sm_need(
    missing(ids) && is.null(stage) && is.null(link),
    "ids",
    "Give the cards to select, or {.code NULL} to let go.",
    call
  )
  ids <- if (!missing(ids)) ids
  record <- is.list(ids) && !is.data.frame(ids) && !is.null(names(ids))
  if (record && (!is.null(stage) || !is.null(link))) {
    sm_abort(
      "A pick record in {.arg ids} says what it picks: give {.arg stage} and {.arg link} only with card ids.",
      class = "stagemap_error_data",
      call = call
    )
  }
  data <- if (record) sm_select_record(ids, call) else sm_select_data(sm_ids(ids), stage, link, call)
  if (identical(kind, "widget")) {
    return(widget_select(map, data, call))
  }
  sm_send(map, "select", data = data, call = call)
  invisible(map)
}

# Stops with `stagemap_error_data` when `missing` is TRUE: the argument `arg` was not given, and `hint` says what to
# give (cli markup). `call` is the verb.
sm_need <- function(missing, arg, hint, call) {
  checkmate::assert_flag(missing)
  checkmate::assert_string(arg, min.chars = 1L)
  checkmate::assert_string(hint, min.chars = 1L)
  checkmate::assert_environment(call)
  if (missing) {
    sm_abort(c("{.arg {arg}} is needed.", "i" = hint), class = "stagemap_error_data", call = call)
  }
  invisible(NULL)
}

# The engine's select record for cards `ids` (the last the lead), a stage `stage` and a link `link`: a card pick with
# the stage beside it, a stage pick, or a link pick. A link is picked alone, so cards with it are refused. NULL lets go.
sm_select_data <- function(ids, stage, link, call) {
  checkmate::assert_character(ids, any.missing = FALSE)
  checkmate::assert_environment(call)
  stage <- if (!is.null(stage)) as_text(stage)
  link <- if (!is.null(link)) as_text(link)
  if (!is.null(link) && length(ids) > 0L) {
    sm_abort(
      c("Give {.arg ids} or {.arg link}, not both.", "i" = "A link is picked alone, with its two cards."),
      class = "stagemap_error_data",
      call = call
    )
  }
  if (!is.null(link)) {
    return(drop_nulls(list(kind = "link", links = I(link), stage = stage)))
  }
  if (length(ids) > 0L) {
    return(drop_nulls(list(kind = "card", ids = I(ids), stage = stage)))
  }
  if (!is.null(stage)) list(kind = "stage", stage = stage)
}

# The engine's select record for a saved pick: `record` is the pick record `{kind, id, ids, items, links, stage}` as
# `input$<id>_pick` and `input$<id>_state` give it (other fields are passed over), sent so that an item, link or stage
# pick comes back as itself. A bundle comes back as its cards, since the engine picks one link at a time. NULL for a
# record that picks nothing (kind "all", `cleared`, or nothing named), which lets go; a record without a known kind is
# refused, and so is a link pick with more than one link. `call` is sm_select().
sm_select_record <- function(record, call) {
  checkmate::assert_list(record, names = "named")
  checkmate::assert_environment(call)
  kind <- record$kind
  # A record names what it picks: without a known kind it is no pick record, and is refused rather than read as nothing.
  checkmate::assert_choice(
    kind,
    c("card", "stage", "link", "bundle", "item", "all"),
    .var.name = "ids$kind"
  )
  id <- record[["id"]]
  stage <- record$stage
  assert_id_values(id, "ids$id", len = 1L, null_ok = TRUE, call = call)
  assert_id_values(stage, "ids$stage", len = 1L, null_ok = TRUE, call = call)
  # A set of ids may come as a list, as a page sends an array.
  flat <- function(x) if (is.list(x)) unlist(x) else x
  cards <- sm_ids(flat(record$ids), "ids$ids")
  items <- sm_ids(flat(record$items), "ids$items")
  links <- sm_ids(flat(record$links), "ids$links")
  # A let-go keeps its kind, so a record of nothing picked lets go: `cleared`, kind "all", or nothing named.
  if (
    isTRUE(record$cleared) ||
      identical(kind, "all") ||
      (is.null(id) && is.null(stage) && length(cards) + length(items) + length(links) == 0L)
  ) {
    return(NULL)
  }
  if (identical(kind, "link") && length(links) > 1L) {
    sm_abort(
      c("A link pick names one link.", "x" = "{.arg ids$links} has {length(links)}: {.val {links}}."),
      class = "stagemap_error_data",
      call = call
    )
  }
  if (identical(kind, "bundle")) {
    return(if (length(cards) > 0L) list(kind = "card", ids = I(cards)))
  }
  drop_nulls(list(
    kind = kind,
    id = if (!is.null(id)) as_text(id),
    ids = if (length(cards) > 0L) I(cards),
    items = if (length(items) > 0L) I(items),
    links = if (length(links) > 0L) I(links),
    stage = if (!is.null(stage)) as_text(stage)
  ))
}

#' @rdname sm_select
#' @export
sm_highlight <- function(map, ids, ..., links = NULL) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  check_dots(...)
  ids <- sm_ids(ids)
  links <- sm_highlight_links(links, ids, call)
  if (identical(kind, "widget")) {
    return(sm_highlight_widget(map, ids, links, call))
  }
  data <- if (length(ids) > 0L) drop_nulls(list(ids = I(ids), links = links))
  sm_send(map, "highlight", data = data, call = call)
  invisible(map)
}

#' @rdname sm_select
#' @export
sm_show <- function(map, ids) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  if (identical(kind, "widget")) {
    return(widget_cards(map, sm_ids(ids), "hidden", FALSE, NULL, call))
  }
  sm_send_each(map, "show", sm_ids(ids), call = call)
}

#' @rdname sm_select
#' @export
sm_hide <- function(map, ids) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  if (identical(kind, "widget")) {
    return(widget_cards(map, sm_ids(ids), "hidden", TRUE, NULL, call))
  }
  sm_send_each(map, "hide", sm_ids(ids), call = call)
}

#' @rdname sm_select
#' @export
sm_enable <- function(map, ids) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  if (identical(kind, "widget")) {
    return(widget_cards(map, sm_ids(ids), "disabled", FALSE, NULL, call))
  }
  sm_send_each(map, "enable", sm_ids(ids), call = call)
}

#' @rdname sm_select
#' @export
sm_disable <- function(map, ids, reason, ...) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  check_dots(...)
  ids <- sm_ids(ids, unique = FALSE)
  # One reason for all the ids, or one for each (counted before a repeated id is dropped); blank means only spaces.
  checkmate::assert_character(reason, any.missing = FALSE, min.len = 1L, len = if (length(reason) > 1L) length(ids))
  if (any(is_blank_text(reason))) {
    checkmate::makeAssertion(reason, "Must not hold a blank (empty or only spaces)", "reason (not blank)", NULL)
  }
  once <- !duplicated(ids)
  reason <- if (length(reason) > 1L) reason[once] else reason
  if (identical(kind, "widget")) {
    return(widget_cards(map, ids[once], "disabled", TRUE, reason, call))
  }
  sm_send_each(map, "disable", ids[once], list(reason = reason), call = call)
}

#' Focus a stage map on some of its marks
#'
#' `r lifecycle::badge("experimental")` Keeps the marks of a map clear by link kind, by status or
#' by the values of a column, and fades the rest; nothing moves. It is the focus the reader changes with the legend and
#' the `focus_column` list of [stage_map()], so a call replaces what the reader chose there.
#'
#' Each call sets the whole focus: an argument that is left out, `NULL` or of length zero keeps every mark clear, and
#' `sm_focus(proxy)` lets go of everything. A mark stays clear when it passes every argument given. `kinds`
#' keeps the links of those kinds and the cards they join; `statuses` keeps the cards with those statuses and the links
#' between two of them; `values` keeps the cards and links that hold one of those words in the column `column`. While
#' cards are lit with [sm_highlight()], a mark is clear only when both keep it.
#'
#' Given a [stage_map()] widget, `sm_focus()` sets the focus of the first draw, and a kind or status the map has not got
#' is an error of class `stagemap_error_id`. The proxy does not know the map. For a kind or status the map does not
#' have, or `values` on a map with no `focus_column` and no `column`, the page writes a warning to the browser's console
#' and changes nothing. A value that no card holds is not an error: no card stays clear. `input$<id>_state$focus`
#' reports the focus (see [sm_output()]).
#'
#' @param map A proxy made by [sm_proxy()], for a map on the page, or a [stage_map()] widget, for its first draw.
#' @param ... Must stay empty. It makes every argument after it a named argument.
#' @param kinds Link kind ids, as text that is not blank or whole numbers, with none missing; `NULL`, the default, or a
#'   vector of length zero for all.
#' @param statuses Status ids, given like `kinds`.
#' @param values The words to keep clear, as text that is not blank or finite numbers, with none missing; `NULL`, the
#'   default, or a vector of length zero for all.
#' @param column The name of the column to read `values` in, as one string: the column `focus_column` of [stage_map()]
#'   names, or another column the map sends to the page (one the engine has a field for, such as `subtitle`).
#'   `NULL`, the default, or a vector of length zero means the map's `focus_column`. Without `values` it does nothing.
#' @returns The `map`: a proxy invisibly, a widget as it is, changed. A `map` that is neither is an error of class
#'   `stagemap_error_widget`.
#' @family shiny
#' @examplesIf interactive()
#' library(shiny)
#' # A school play: who makes what
#' cards <- data.frame(
#'   id = c("script", "costumes", "scenery"),
#'   label = c("Learn the lines", "Sew the costumes", "Paint the scenery"),
#'   stage = c("autumn", "winter", "winter"),
#'   lane = "play",
#'   maker = c("Ann", "Bo", "Ann")
#' )
#' ui <- fluidPage(
#'   selectInput("maker", "Who", c("Everyone" = "", "Ann", "Bo")),
#'   sm_output("map", height = "420px")
#' )
#' server <- function(input, output, session) {
#'   output$map <- sm_render(stage_map(cards, focus_column = "maker"))
#'   observeEvent(input$maker, {
#'     sm_proxy("map") |> sm_focus(values = if (nzchar(input$maker)) input$maker)
#'   })
#' }
#' shinyApp(ui, server)
#' @export
sm_focus <- function(map, ..., kinds = NULL, statuses = NULL, values = NULL, column = NULL) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  check_dots(...)
  # A vector of length zero is the map's own focus_column; one name is checked as text that is not blank.
  if (length(column) > 0L || !is.character(column)) {
    assert_text(column, "column", null_ok = TRUE)
  }
  kinds <- sm_ids(kinds, "kinds")
  statuses <- sm_ids(statuses, "statuses")
  values <- sm_words(values)
  data <- drop_nulls(list(
    kinds = if (length(kinds) > 0L) I(kinds),
    statuses = if (length(statuses) > 0L) I(statuses),
    column = if (length(values) > 0L && length(column) > 0L) unname(column),
    values = if (length(values) > 0L) I(values)
  ))
  data <- if (length(data) > 0L) data
  if (identical(kind, "widget")) {
    return(widget_focus(map, data, call))
  }
  sm_send(map, "focus", data = data, call = call)
  invisible(map)
}

#' Fold and unfold the stages and lanes of a stage map
#'
#' `r lifecycle::badge("experimental")` `sm_fold()` folds stages and lanes of a map: their
#' cards are drawn as counts by status, and the links that reached them attach to those. `sm_unfold()` draws the
#' cards again. The reader can do the same with the buttons on the stage headings and lane names, and
#' `input$<id>_state$folded` reports what is folded (see [sm_output()]). A selected card inside a fold stays selected,
#' and the pill that stands for the fold shows it.
#'
#' `stages = TRUE` folds or unfolds every stage and `lanes = TRUE` every lane, without naming them. Each id sends one
#' command, and `TRUE` one command for all of that kind. The `"dates"` layout has no folds: on a proxy,
#' there and for an id the map does not have, the page writes a warning to the browser's console and changes nothing.
#'
#' Given a [stage_map()] widget, `sm_fold()` and `sm_unfold()` set what is folded at the first draw: they start from
#' the `folded` column of `stages` and `lanes`, or from an earlier call, add or take away, and check the ids against
#' the map, so an id it has not got is an error of class `stagemap_error_id`. A dates map is returned as it
#' is, with a warning of class `stagemap_warning_not_drawn`. `sm_unfold()` that draws a card again between a zone's
#' cards is an error of class `stagemap_error_data` (see [add_zones()]).
#'
#' @inheritParams sm_focus
#' @param stages,lanes The ids of the stages and lanes, as text that is not blank or whole numbers, with none missing,
#'   or `TRUE` for every stage or lane; `NULL`, the default, or a vector of length zero for none. With nothing to fold
#'   or unfold, nothing is sent, so `input$<id>_state$folded` can be given back as it is.
#' @returns The `map`: a proxy invisibly, a widget as it is, changed. A `map` that is neither is an error of class
#'   `stagemap_error_widget`.
#' @family shiny
#' @examplesIf interactive()
#' library(shiny)
#' # A football club's season, match by match
#' cards <- data.frame(
#'   id = c("home", "away", "cup"),
#'   label = c("Home match", "Away match", "Cup final"),
#'   stage = c("autumn", "winter", "spring"),
#'   lane = "first_team"
#' )
#' ui <- fluidPage(
#'   actionButton("fold", "Fold autumn"),
#'   actionButton("unfold", "Unfold autumn"),
#'   actionButton("fold_all", "Fold all stages"),
#'   actionButton("unfold_all", "Unfold everything"),
#'   sm_output("map", height = "420px")
#' )
#' server <- function(input, output, session) {
#'   output$map <- sm_render(stage_map(cards))
#'   proxy <- sm_proxy("map")
#'   observeEvent(input$fold, sm_fold(proxy, stages = "autumn"))
#'   observeEvent(input$unfold, sm_unfold(proxy, stages = "autumn"))
#'   observeEvent(input$fold_all, sm_fold(proxy, stages = TRUE))
#'   observeEvent(input$unfold_all, sm_unfold(proxy, stages = TRUE, lanes = TRUE))
#' }
#' shinyApp(ui, server)
#' @export
sm_fold <- function(map, ..., stages = NULL, lanes = NULL) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  check_dots(...)
  if (identical(kind, "widget")) {
    return(widget_fold(map, TRUE, sm_fold_ids(stages, "stages"), sm_fold_ids(lanes, "lanes"), call))
  }
  sm_send_folds(map, "fold", stages, lanes, call)
}

#' @rdname sm_fold
#' @export
sm_unfold <- function(map, ..., stages = NULL, lanes = NULL) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  check_dots(...)
  if (identical(kind, "widget")) {
    return(widget_fold(map, FALSE, sm_fold_ids(stages, "stages"), sm_fold_ids(lanes, "lanes"), call))
  }
  sm_send_folds(map, "unfold", stages, lanes, call)
}

#' Show a moment or a variant of a stage map
#'
#' `sm_moment()` shows one moment of the map's player, as the reader's Next and Back buttons do, and stops a play.
#' `sm_variant()` shows one variant, as the reader's variant buttons do. Given a proxy from [sm_proxy()], each changes
#' a map already on the page, and `input$<id>_state` reports the moment and the variant (see [sm_output()]). Given a
#' [stage_map()] widget, each sets what the first draw shows.
#'
#' A moment is an id of the map's moments from [add_moments()], or a stage's id when the map has none, since the player
#' then plays one moment per stage; `NULL` is the start. A map with fewer than two moments has nothing to play: the
#' moment is kept but not shown, and the page writes a warning to the browser's console. A variant is an id of the
#' map's variants from [add_variants()]: a selected card that the variant still holds stays selected, and one it leaves
#' out is let go of. Without `sm_variant()`, the map starts on its first variant.
#'
#' On a widget the ids are checked against the map, so each goes after the `add_*()` call that adds what it names: an
#' id the map has not got is an error of class `stagemap_error_id`. A proxy does not know the map: for an id it has not
#' got, the page writes a warning to the browser's console and changes nothing.
#'
#' @param map A proxy made by [sm_proxy()], for a map on the page, or a [stage_map()] widget, for its first draw.
#' @param id The id of the moment or variant, as one string or whole number. `sm_moment()` takes `NULL` for the start;
#'   `sm_variant()` needs an id.
#' @returns The `map`: a proxy invisibly, a widget as it is, changed. A `map` that is neither is an error of class
#'   `stagemap_error_widget`, and on a widget an id the map has not got is an error of class `stagemap_error_id`.
#' @family shiny
#' @examples
#' # A ferry that runs a short route in winter and calls at the island in summer
#' map <- stage_map(
#'   data.frame(
#'     id = c("quay", "island", "harbour"),
#'     label = c("Town quay", "Island", "Harbour"),
#'     stage = c("leave", "call", "arrive"),
#'     lane = "ferry",
#'     variants = c(NA, "summer", NA)
#'   )
#' ) |>
#'   add_links(data.frame(
#'     from = c("quay", "island", "quay"),
#'     to = c("island", "harbour", "harbour")
#'   )) |>
#'   add_variants(data.frame(id = c("winter", "summer"), label = c("Winter", "Summer"))) |>
#'   sm_variant("summer") |>
#'   sm_moment("call")
#' class(map)
#' @examplesIf interactive()
#' library(shiny)
#' ui <- fluidPage(
#'   actionButton("winter", "Winter timetable"),
#'   actionButton("start", "Back to the start"),
#'   sm_output("map", height = "420px")
#' )
#' server <- function(input, output, session) {
#'   output$map <- sm_render(map)
#'   proxy <- sm_proxy("map")
#'   observeEvent(input$winter, sm_variant(proxy, "winter"))
#'   observeEvent(input$start, sm_moment(proxy, NULL))
#' }
#' shinyApp(ui, server)
#' @export
sm_moment <- function(map, id) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  sm_need(missing(id), "id", "Give the moment's id, or {.code NULL} for the start.", call)
  assert_id_values(id, "id", len = 1L, null_ok = TRUE, call = call)
  id <- if (!is.null(id)) as_text(id)
  if (identical(kind, "widget")) {
    return(widget_moment(map, id, call))
  }
  sm_send(map, "moment", data = if (!is.null(id)) list(id = id), call = call)
  invisible(map)
}

#' @rdname sm_moment
#' @export
sm_variant <- function(map, id) {
  call <- rlang::current_env()
  kind <- sm_map_kind(map, widget_ok = TRUE, call = call)
  sm_need(missing(id), "id", "Give the variant's id.", call)
  assert_id_values(id, "id", len = 1L, call = call)
  id <- as_text(id)
  if (identical(kind, "widget")) {
    return(widget_variant(map, id, call))
  }
  sm_send(map, "variant", data = list(id = id), call = call)
  invisible(map)
}

# The `links` of sm_highlight() as the engine reads them: NULL for none (also a vector of length zero), else the link
# ids as text. A link needs lit cards to join, so links with no ids are refused.
sm_highlight_links <- function(links, ids, call) {
  checkmate::assert_character(ids, any.missing = FALSE)
  checkmate::assert_environment(call)
  links <- sm_ids(links, "links")
  if (length(links) == 0L) {
    return(NULL)
  }
  if (length(ids) == 0L) {
    sm_abort(
      c(
        "{.arg links} needs {.arg ids}.",
        "i" = "A link is lit only between cards that are lit: give both ends in {.arg ids}."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  I(links)
}

# The ids of the links of a map's R data `data`, as the engine names them (its linkIdsOf()): a link's own `id`, kept by
# the first link that has it; else its row number, or `row:<n>` (and `row:row:<n>`, ...) while another link's own id
# is that name. A blank or missing `id` counts as none. `character(0)` for a map without links.
map_link_ids <- function(data) {
  checkmate::assert_list(data, names = "named")
  links <- data$links
  if (!is.data.frame(links) || nrow(links) == 0L) {
    return(character())
  }
  own <- if (is.null(links[["id"]])) rep(NA_character_, nrow(links)) else text_or_na(links[["id"]])
  own[duplicated(own) & !is.na(own)] <- NA_character_
  taken <- own[!is.na(own)]
  vapply(
    seq_along(own),
    function(i) {
      if (!is.na(own[[i]])) {
        return(own[[i]])
      }
      name <- as.character(i)
      while (name %in% taken) {
        name <- paste0("row:", name)
      }
      name
    },
    character(1)
  )
}

# The map `map` (a stage_map() widget) drawn again with `ids` and `links` lit, in place of what an earlier call lit:
# none lets go. The ids must be cards of the map.
sm_highlight_widget <- function(map, ids, links, call) {
  checkmate::assert_class(map, "stagemap_widget")
  checkmate::assert_character(ids, any.missing = FALSE)
  checkmate::assert_character(links, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_environment(call)
  data <- map_read_data(map)
  widget_check_ids(data, "cards", ids, "card", "ids", call)
  widget_check_ids(data, "links", as.character(links), "link", "links", call)
  known <- map_link_ids(data)
  ends <- data$links[match(as.character(links), known), , drop = FALSE]
  outside <- setdiff(c(as_text(ends$from), as_text(ends$to)), ids)
  if (length(outside) > 0L) {
    sm_abort(
      c(
        "{.arg links} joins cards that are not in {.arg ids}: {.val {outside}}.",
        "i" = "A link is lit only between cards that are lit: add them to {.arg ids}, or leave the link out."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  widget_set_option(map, "highlight", if (length(ids) > 0L) drop_nulls(list(ids = I(ids), links = links)), call)
}
