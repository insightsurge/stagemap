#' Draw cards placed in stages and lanes
#'
#' A stage map shows cards, each one a thing such as a step, a place or a person, placed in stages and lanes, with a
#' status on each card. The stages are
#' columns and the lanes rows; `orientation = "portrait"` draws the stages as rows and the lanes as columns.
#' `stage_map()` draws the cards, stages and lanes, with a legend, the details of the card under the pointer, a side
#' panel for the selected stage and the notes of the zones. It shows no title unless given one, and no player unless
#' it has moments. Add the rest with the pipe: links with [add_links()], zones with [add_zones()], moments to play
#' through with [add_moments()] (which brings the player) and variants with [add_variants()]. Light some cards from
#' the first draw with [sm_highlight()]; in a Shiny app, [sm_output()] shows the map.
#'
#' Each list in the picture is one data frame, one row per record, and ids join the lists the way a key joins two data
#' frames: a card's `stage` and `lane` name a stage id and a lane id. R checks each join, and an id given twice in a
#' table, when both tables are there, in whichever order they come, and stops with an error of class
#' `stagemap_error_data` that names the ids. A card's `zone` or `variants`, a link's `moment` and a map's `variant` name
#' tables that a later call may add: until it does they are not checked in R, and a table that is never added leaves
#' the engine to show the problem inside the widget.
#'
#' Column names are the engine's field names; `column_names` lets a table keep its own. A column the engine has no field
#' for is not sent to it (but for the one `focus_column` names, see "Columns"): it stays in the data the widget keeps in
#' R, so a table that carries more columns than the map needs can be passed as it is, without a word. Two kinds of
#' column that is not sent do get a message, of class `stagemap_message_unsent_column`, once for each table of a call: a
#' column whose name is nearly one of the table's columns the table lacks (another case, a `_`, `-`, `.` or space, a
#' plural "s", or, in a name of five letters or more, two letters swapped or one of a pair doubled or dropped, or, in a
#' name of seven or more with the same first letter, any one letter missing or extra), such as `Status` for `status`;
#' and any column of the `changes` of [add_moments()], since that table only changes cards. A name with no field inside
#' an option, such as an entry of `statuses` that is not a built-in status, is dropped with a warning that names it. An
#' `NA` in an optional column counts as left out, and so does a blank cell (`""` or only spaces) in every optional
#' column but free text: the columns of text and Markdown, and the lists of words or ids. Ids are written as text, so
#' `7` and `"7"` are the same id; an id is text that is not blank, or a whole number of any size, and an empty or blank
#' id in a required column is an error of class `stagemap_error_data` that names it.
#'
#' @section Columns:
#' Required columns are marked with an asterisk.
#'
#' * `cards`: `id*`, `label*`, `stage*`, `lane*`, `sub` (a second line, such as a person), `status` (the id of a
#'   status: one of the five built-in ones, `"done"`, `"active"`, `"waiting"`, `"failed"` and `"skipped"`, or an id
#'   you add with `statuses`), `tone`, `text` (shown in the card's details), `zone` (a zone id, see [add_zones()]),
#'   `milestone` (`TRUE` to draw the card as a milestone; left out, it is `r sm_default("cards", "milestone")`),
#'   `variants` (variant ids separated by commas, such as `"full, short"`; left out, the card is in every variant; see
#'   [add_variants()]), `appearance` (how the card is drawn, over its status's `appearance`: words from `"plain"`,
#'   `"tint"` (a wash in the status's colour), `"dashed"` (a dashed edge), `"strikethrough"` (the name struck) and
#'   `"fill"` (a wash in the card's own tone), separated by spaces; `"plain"` stands alone), `list_items` (relay maps
#'   only, which `stage_map()` does not draw yet: whether the card lists its items, `TRUE`, `FALSE` or `"aligned"`).
#' * `stages`: `id*`, `label*`, `overline`, `subtitle` (a second line under the stage's name in its head; not drawn in
#'   the levels layout, which has no stage heads), `text`, `date` (a `Date`, or text like `"2026-03-02"`), `flag` (a
#'   word shown on the stage's head, such as `"Stuck"`), `tone` (the flag's colour), `snippet_title`, `snippet` (a text
#'   such as a file's, shown in the side panel under `snippet_title`), `snippet_lines` (the lines of `snippet` to mark,
#'   such as `"3, 5-7"`), `width` (the width in
#'   pixels of the stage's card columns; left out, the engine chooses; not read in portrait), `folded` (`TRUE` starts
#'   the stage folded to counts of its cards; left out, it is `r sm_default("stages", "folded")`), `shade` (`TRUE`
#'   draws a soft background down the stage's column; left out, it is `r sm_default("stages", "shade")`).
#' * `lanes`: `id*`, `label*`, `tone`, `text`, `height` (the height in pixels of the lane; left out, the engine
#'   chooses; not read in portrait), `folded` (`TRUE` starts the lane folded to one thin row; left out, it is
#'   `r sm_default("lanes", "folded")`).
#'
#' The column that the `focus_column` argument of [stage_map()] names is sent too, from `cards` and, when they have it
#' and the name is not reserved in `links` (see below), from the links of [add_links()]. It holds text or numbers; `NA`
#' is no value.
#'
#' A `cards` row can also have `hidden` (`TRUE` leaves the card out of the picture), `disabled` (`TRUE` dims it and
#' stops it being picked) and `reason` (why the card is in its state; the map shows it on a disabled card); left out,
#' `hidden` and `disabled` are `r sm_default("cards", "hidden")` and `r sm_default("cards", "disabled")`.
#'
#' The `text` columns of `cards`, `stages`, `lanes`, `moments` and `zones` are read as Markdown, so `*word*`, backticks
#' and `[words](https://example.org)` draw as formatting. A zone's `text` is one line.
#'
#' Some column names are reserved, each only in certain tables, those of the `add_*()` functions among them:
#' `r reserved_names_help()$taken`. In any other table such a name is free. A column with a reserved name stays in R and
#' is not sent to the engine, and the call that gives the table says so once for each such column, in a message of class
#' `stagemap_message_reserved_column` that says what the name is set aside for. `focus_column` sends the column it names
#' from `cards` whatever its name; a links column of that name is sent only when the name is not reserved in `links`.
#' Names are also reserved for tables that no function takes yet: `r reserved_names_help()$later`.
#'
#' A `tone` is one of `"accent"`, `"good"`, `"warn"`, `"bad"`, `"muted"`, `"orange"`, `"blue"`, `"violet"`, `"pink"`,
#' `"gold"` or `"grey"`.
#'
#' @section Statuses:
#' A card's `status` is the id of a status. Five are built in: `"done"`, `"active"`, `"waiting"`, `"failed"` and
#' `"skipped"`. The `statuses` argument takes two forms:
#'
#' * A named character vector, such as `c(done = "Pass", failed = "Not passed")`, gives your word for a built-in status
#'   (the short form). The names are built-in ids; any other name is dropped with a warning.
#' * A data frame has one row per status, with the columns `id*`, `label`, `tone`, `appearance` (how its cards are
#'   drawn, in the words of a card's `appearance`) and `icon` (the name of an icon:
#'   one of the engine's own, `r paste0("\x60", sm_icon_names(), "\x60", collapse = ", ")`, or one the page adds with
#'   the engine's `stagemap.addIcon()`. R cannot see those, so any other name is a warning of class
#'   `stagemap_warning_unknown_icon` that suggests the nearest of the engine's; a value that cannot be a name at all,
#'   which is lower-case words joined with `-`, is an error of class `stagemap_error_data`). A row whose `id` is a
#'   built-in id restyles that status (its label, colour and icon), and does not add a sixth. A row with any other id
#'   adds a status of your own, such as `"blocked"`; given no `tone`, it is `"muted"`.
#'
#' `cards$status` (and the `status` of [add_moments()]'s `changes`) may then use any id from `statuses`; any other id is
#' an error of class `stagemap_error_data` that names it, lists the ids allowed and says to add it to `statuses`. An id
#' given twice in a `statuses` data frame is an error too. A `tone` is checked against the tones listed under
#' "Columns", and the error names the value and lists the ones allowed. Give `statuses` in one form per call.
#'
#' @section Folding and merged links:
#' A folded stage or lane draws pills that count its cards by status. A pill too narrow for every status drops the less
#' severe ones first, so the worst stays: a tone of `"bad"` is the most severe, then `"warn"` or `"orange"`, then
#' `"accent"`, `"blue"`, `"violet"`, `"pink"` or `"gold"`, then `"muted"` or `"grey"` (and cards with no status), then
#' `"good"`. A "+n" counts the cards left out. Links with both ends inside a fold are not drawn: the pill's name for
#' screen readers and its details say "N links inside", and the pill shows those words too where it has room.
#'
#' A fold draws the links of one kind that then run from the same end to the same end as one line. It keeps a label the
#' links share, and has none where their labels differ or only some have one. In the grid layout, landscape or
#' portrait, a line without a label that stands for several links shows their number, written after a multiplication
#' sign, where there is room. Where there is none, a forward line has the dot that forward lines without a label have,
#' and a line running back shows neither. The trunk that `bundle_links = "trunk"` draws is counted in the same way.
#' The view that stacks stage by stage in a narrow box shows no counts.
#'
#' Folding keeps what is selected. The pill that holds a selected card is ringed, says "1 picked inside" (shorter, or
#' the ring alone, where a status chip would be lost) and lists that card first, marked "(picked)". While the lead card
#' is out of view, the details panel stays on it, with a line that says where it is folded. In the grid layout, a moment
#' of [add_moments()] that hides, moves or restyles a selected card keeps it selected too, but moving the player lets go
#' of a selected stage. Whatever lets go of a selected card on view, such as Escape or [sm_hide()], also lets go of one
#' that a fold or a moment has taken from view.
#'
#' @section Scrolling and moving:
#' Stage headings and lane names stay in view while the reader scrolls the map, but only when the map sits in a box
#' that scrolls itself; a page that scrolls as a whole does not keep them in view. In the layout that stacks stage by
#' stage (a box under 500 pixels wide), only the stage headings stay in view. Choosing a stage, or reaching a moment
#' that names one, scrolls the map sideways to it.
#'
#' With `orientation = "portrait"`, in a box of 500 pixels or more, neither the stage names down the left nor the lane
#' names across the top stay in view when a box scrolls down. The lane names move sideways with their columns; the stage
#' names move sideways with the picture, out of view. Choosing a stage, or reaching a moment that names one, does not
#' scroll the map to it.
#'
#' When a moment of [add_moments()] moves a card to another stage, the card glides there, and a card that appears fades
#' in. The glide follows the reader's reduced-motion setting. `motion = "off"` turns it off.
#'
#' @param cards A data frame with one row per card. Columns are listed under "Columns". It has no default.
#' @param stages A data frame with one row per stage (a column of the picture; a row in portrait). See "Columns". `NULL`
#'   takes the stages from the `stage` column of `cards`: a factor gives all its levels in their order, used or not, and
#'   any other column gives its values in order of first appearance; each stage's label is its id. Left out, a mistyped
#'   stage in `cards` is not caught, because it makes a stage of its own. Use a factor for the order; give the table for
#'   a label that differs from the id, or to check the spelling.
#' @param lanes A data frame with one row per lane (a row of the picture; a column in portrait). See "Columns". `NULL`
#'   takes the lanes from the `lane` column of `cards`, in the same way as `stages`; give the table for another order,
#'   for a label that differs from the id, or to check the spelling. Links read best when they run along a lane, so
#'   choose lanes that follow the links (a topic, a place, a person who hands things on), not lanes that most links
#'   have to cross; show who owns a card with its `sub` column instead.
#' @param ... Must stay empty. It makes every argument after it a named argument, and a typo in an option's name an
#'   error that names it.
#' @param column_names Your own column names, so a table can keep them: a list named by table (`"cards"`, `"stages"`,
#'   `"lanes"` or `"statuses"`), each item a character vector whose names are the map's columns (see "Columns") and
#'   whose values are yours, such as `list(cards = c(id = "task_id"))`. The columns are renamed before the tables are
#'   checked, and the widget keeps them under the map's names, so [sm_tables()] and [sm_code()] give them so. A table
#'   that was not given, a name that is not a column of that table, a column the table lacks and a name the table
#'   already holds are errors of class `stagemap_error_data` that name both. Each `add_*()` function has a
#'   `column_names` of its own, for the tables it takes. An error about a missing column offers the `column_names` that
#'   renames a column likely meant. `NULL`, the default, renames nothing.
#' @param title The map's title, as one string, drawn above it. `NULL` draws no title.
#' @param subtitle One line drawn under the title, as one string; Markdown such as `*words*` or `[a link](url)` is
#'   drawn inline. `NULL` draws none.
#' @param alt The map's name for screen readers, as one string, for a map whose picture says more than its title.
#'   `NULL` names it by its title, else "Stage map".
#' @param layout `"grid"` (the default), `"levels"` or `"dates"`. The grid places cards by stage and lane (see
#'   `orientation`); `"levels"` draws each lane as a band flowing into `into`; `"dates"` draws a table of lanes by
#'   stages with one stage per day and no links. Each layout checks what it needs, whichever function asks for it:
#'   `"levels"` needs `into`, and `"dates"` needs `stages` with a `date` column of `Date` values or text such as
#'   `"2026-03-02"`, a real day in each row, each day once and in date order. [level_map()] and [date_map()] are the
#'   short ways to these two, and [board_map()] makes a grid with a column for each status (a row in portrait).
#'   `r lifecycle::badge("experimental")` The `"levels"` and `"dates"` layouts, and `into` and `variant` that go with
#'   them, may change. The list of layouts may grow. The relay layout is not available yet: `"relay"` stops with an
#'   error of class `stagemap_error_not_yet_available`.
#' @param orientation Which way the stages run. `"landscape"`, the default, draws the stages as columns from left to
#'   right and the lanes as rows. `"portrait"` draws the stages as rows from top to bottom and the lanes as columns,
#'   with the text upright. Only the `"grid"` layout draws portrait so far: `"portrait"` with the `"levels"` or
#'   `"dates"` layout stops with an error of class `stagemap_error_not_yet_available`. A box under 500 pixels wide
#'   keeps the stacked drawing, stage by stage. A portrait map reads no stage `width` and no lane `height`, and says so
#'   in a note above the picture. One wider than its box scrolls sideways inside it. What stays in view and what the map
#'   scrolls to differ in portrait (see "Scrolling and moving"). The list of values may grow.
#' @param into `r lifecycle::badge("experimental")` The id of the card the levels layout flows into, as text or a
#'   whole number. It must be a card of the map. `NULL` for none.
#' @param variant `r lifecycle::badge("experimental")` The id of the variant to start on, from [add_variants()], as
#'   text or a whole number. It must be a variant of the map once [add_variants()] has added them. `NULL` lets the
#'   engine choose.
#' @param statuses Your words and looks for the statuses, in one of two forms (see "Statuses"): a named character
#'   vector giving your word for a built-in status, such as `c(done = "Pass")`, or a data frame with the columns `id*`,
#'   `label`, `tone`, `appearance` and `icon`, one row per status. A data frame row with a built-in id restyles that
#'   status, and any other id adds a status. `NULL`, a named character vector of length zero or a data frame with no
#'   rows uses the engine's default words; a status you leave out keeps its default. A label that is blank is an error.
#'   A missing label (`NA`, or no `label` column) leaves the built-in word, or shows the id for a status of your own.
#' @param motion `"on"`, the default, allows travelling dots between moments and the card gliding to its new stage;
#'   `"off"` moves between moments without them. `"once"`, motion on the first draw only, is not available yet: it stops
#'   with an error of class `stagemap_error_not_yet_available`. The reader's own reduced-motion setting is always
#'   respected.
#' @param legend `FALSE` hides the legend; `TRUE`, the default, shows it.
#' @param cell_columns How many columns of cards a cell holds when a stage has several cards in one lane: a whole
#'   number from 1 to 6, or `"auto"` to let the map's width decide (up to 6). The default is `1`. Six is the most
#'   because six cards side by side are wider than a screen and would scroll. It is one number for the whole map, and a
#'   stage with several columns is wider than the others. Only the `"grid"` layout uses it, and a box under 500
#'   pixels wide, which stacks stage by stage, ignores it. In portrait it is a lane that widens: when the lanes do not
#'   fit the box, `"auto"` takes columns away, a lane at a time, until they do or every lane has one, and a number falls
#'   back to one column in every lane.
#' @param bundle_links `"none"`, the default, draws every link on its own. `"trunk"` draws the forward links of one card
#'   as a single trunk that splits next to the cards they reach, when three or more of them have the same kind and no
#'   label, and shows how many there are where the gap leaves room; other links are drawn as usual. Only the `"grid"`
#'   layout uses it, and a box under 500 pixels wide ignores it. `"pair"`, all links between the same two cards as one
#'   line with a count, is not available yet: it stops with an error of class `stagemap_error_not_yet_available`.
#' @param flow `r lifecycle::badge("experimental")` `"off"`, the default, draws no dots. `"on"` runs a short dot along
#'   the links, in each link's colour, to show a process that is going on, and adds a button that pauses it. On a map
#'   with more than 40 links, only the links of the card the reader points at or picks, and of the moment being played,
#'   have a dot. There are no dots in the `"levels"` and `"dates"` layouts, in a box under 500 pixels wide, with
#'   `motion = "off"`, or when the reader asks for reduced motion. `"once"` (dots run once when the map draws or a
#'   moment changes) and `"picked"` (dots only on the links of the selected card) are not available yet: they stop with
#'   an error of class `stagemap_error_not_yet_available`.
#' @param focus_column `r lifecycle::badge("experimental")` The name of a column of `cards` to pick cards by, such as
#'   `"owner"`, as one string. The map lists the column's values after the legend (as buttons for up to eight values, as
#'   a list for more); picking one keeps the cards that hold it clear and fades the rest. A link stays clear when its
#'   own row of [add_links()] holds the value or, when it has none, when both its cards do. Where the name is reserved
#'   in `links`, such as `"value"` (see "Columns"), the links' column is not sent, so every link follows its cards. The
#'   column holds text or numbers. A name that is not a column of `cards`, a column of another type (in `cards`, or in
#'   links where it is sent), and a name the engine uses for its own drawing
#'   (`r paste0("\x60", stage_map_focus_reserved, "\x60", collapse = ", ")`; rename such a column) are errors of class
#'   `stagemap_error_data`. `NULL`, the default, offers no such list. In Shiny, [sm_focus()] picks values from the
#'   server.
#' @param density `r lifecycle::badge("experimental")` How much room the grid takes, one of the values the engine
#'   lists: `"auto"` (the default), `"compact"` (shorter, narrower cards with the label on one line), `"comfortable"`
#'   (taller, wider cards and more room for links) or `"fit"` (each stage as wide as its longest card label needs; a
#'   stage's own `width` wins; in portrait it is each lane's column that takes the width its longest card label needs,
#'   when they all fit the box, the lanes share one card width when they do not, and a stage's `width` is not read).
#'   A box under 500 pixels wide changes only the cards' height and the gaps, and the
#'   `"levels"` and `"dates"` layouts ignore it. The list of values may grow.
#' @param full_screen `r lifecycle::badge("experimental")` `TRUE` shows a "Full screen" button that puts the map over
#'   the whole window; the button or Escape closes it. `FALSE`, the default, shows none.
#' @param outside_click What a click outside the map does to what the reader has selected (a card or a stage).
#'   `"drop"`, the default, lets go of it on any click outside the map, as the engine does. `"keep"` keeps it, so a
#'   click on a Shiny button, a filter or a tab beside the map leaves it alone and a bookmark button can save it. With
#'   either value the reader still lets go with Escape, a second click on what is selected, or a click on empty space in
#'   the map. Folding and unfolding keep a selected card, and so does the player in the grid layout; the player lets go
#'   of a selected stage. One of the values the engine lists.
#' @param player The player: its buttons, caption and moment list. `NULL` shows it once the map has moments from
#'   [add_moments()] and hides it before. `TRUE` always shows it (without moments, the engine plays one moment per
#'   stage), and `FALSE` never does.
#' @param panels `TRUE`, the default, shows what the map holds below and beside the picture: the details of the card
#'   under the pointer or selected, the side panel of the selected stage and the notes of the zones. `FALSE` hides all
#'   three, for a page that shows them itself or none at all.
#' @param theme The map's colours and font, from [map_theme()]. The default takes the option `stagemap.theme`, so a
#'   theme set once with `options(stagemap.theme = map_theme(...))` reaches every map; with no option set, and with
#'   `NULL`, the map follows the colours and font of the page.
#' @param class CSS class names for the widget's outer box, as a character vector or text separated by white space.
#'   `NULL`, the default, adds none. Useful for reaching one map from page CSS without wrapping it in a `div`; to set
#'   the engine's variables, name the drawing inside the box, as in
#'   `.move-map [data-stagemap-visual] { --stagemap-stage-map-card-radius: 0px; }` for square corners. What
#'   [map_theme()] sets, through `theme` or the option `stagemap.theme`, wins over such a rule for the same variables,
#'   such as `--stagemap-font-body` when the theme names a `font`. Repeated names are dropped. A value that is empty or
#'   only white space is an error of class `stagemap_error_arg`.
#' @param width,height A CSS size as text (such as `"100%"` or `"480px"`), a number of pixels, or `NULL`. The default
#'   width is `"100%"`, and the default height follows the picture's content.
#' @param element_id A fixed HTML id for the widget, or `NULL` to let the widget system choose one. Give one when the
#'   map is drawn inside [shiny::renderUI()], so its inputs have a known name.
#'
#' @returns An HTML widget (class `stagemap_widget`). Print it to view it, use it in R Markdown or Quarto, or pipe it
#'   into an `add_*()` function. A problem in the data, an id that does not join, an id given twice and a layout
#'   without what it needs (see `layout`) are errors of class `stagemap_error_data`: a problem in the data lists up to
#'   ten problems with their paths.
#' @family stage map
#' @examples
#' # A house move: boxes packed in the old house and opened in the new one
#' map <- stage_map(
#'   cards = data.frame(
#'     id = c("pack", "unpack"),
#'     label = c("Pack the books", "Unpack the books"),
#'     stage = c("old", "new"),
#'     lane = c("books", "books"),
#'     status = c("done", "active")
#'   ),
#'   stages = data.frame(id = c("old", "new"), label = c("Old house", "New house")),
#'   lanes = data.frame(id = "books", label = "Books"),
#'   title = "Moving house",
#'   class = "move-map"
#' ) |>
#'   add_links(data.frame(from = "pack", to = "unpack"))
#' class(map)
#' sm_code(map)
#' @examplesIf interactive()
#' map
#' @export
stage_map <- function(
  cards,
  stages = NULL,
  lanes = NULL,
  ...,
  column_names = NULL,
  title = NULL,
  subtitle = NULL,
  alt = NULL,
  layout = "grid",
  orientation = "landscape",
  into = NULL,
  variant = NULL,
  statuses = NULL,
  motion = "on",
  legend = TRUE,
  cell_columns = 1,
  bundle_links = "none",
  flow = "off",
  focus_column = NULL,
  density = "auto",
  full_screen = FALSE,
  outside_click = "drop",
  player = NULL,
  panels = TRUE,
  theme = getOption("stagemap.theme"),
  class = NULL,
  width = NULL,
  height = NULL,
  element_id = NULL
) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  checkmate::assert_data_frame(lanes, null.ok = TRUE)
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  assert_text(title, "title", null_ok = TRUE)
  assert_text(subtitle, "subtitle", null_ok = TRUE)
  assert_text(alt, "alt", null_ok = TRUE)
  checkmate::assert_choice(layout, stage_map_choices$layout)
  checkmate::assert_choice(orientation, stage_map_choices$orientation)
  assert_id_values(into, "into", len = 1L, null_ok = TRUE)
  assert_id_values(variant, "variant", len = 1L, null_ok = TRUE)
  checkmate::assert(
    checkmate::check_character(statuses, any.missing = FALSE, names = "unique", null.ok = TRUE),
    checkmate::check_data_frame(statuses),
    .var.name = "statuses (a named character vector or a data frame)"
  )
  checkmate::assert_choice(motion, stage_map_choices$motion)
  checkmate::assert_flag(legend)
  checkmate::assert(
    checkmate::check_int(cell_columns, lower = 1L, upper = 6L),
    checkmate::check_choice(cell_columns, "auto"),
    .var.name = "cell_columns (a whole number from 1 to 6, or \"auto\")"
  )
  checkmate::assert_choice(bundle_links, stage_map_choices$bundle_links)
  checkmate::assert_choice(flow, stage_map_choices$flow)
  assert_text(focus_column, "focus_column", null_ok = TRUE)
  checkmate::assert_choice(density, sm_spec()$fields$options$fields$density$values)
  checkmate::assert_flag(full_screen)
  assert_outside_click(outside_click)
  checkmate::assert_flag(player, null.ok = TRUE)
  checkmate::assert_flag(panels)
  checkmate::assert_class(theme, "stagemap_theme", null.ok = TRUE)
  checkmate::assert_character(class, any.missing = FALSE, null.ok = TRUE)
  assert_widget_args(width, height, element_id)
  check_dots(...)
  call <- rlang::current_env()
  stage_map_check_available(
    list(layout = layout, orientation = orientation, motion = motion, bundle_links = bundle_links, flow = flow),
    call
  )
  own <- list(cards = cards, stages = stages, lanes = lanes, statuses = if (is.data.frame(statuses)) statuses)
  renamed <- apply_column_names(own, column_names, call)
  cards <- renamed$cards
  stages <- renamed$stages
  lanes <- renamed$lanes
  statuses <- renamed$statuses %||% statuses
  stage_map_check_focus_column(cards, focus_column, call)
  stage_map_check_layout(layout, stages, into, call)
  statuses <- normalise_statuses(statuses)
  class <- normalise_class(class, call)
  # A table left out is taken from the cards' own columns.
  stages <- stages %||% ids_from_cards(cards, "stage")
  lanes <- lanes %||% ids_from_cards(cards, "lane")

  # The engine's regions the page may host itself: with `panels = FALSE` the three panels go to a host that is not
  # there, so they do not show; the player stays out of sight until add_moments() brings it, unless it is asked for.
  # The player choice is kept with the widget, so add_moments() can follow it.
  hosted <- c(if (!panels) stage_map_panel_regions, if (!isTRUE(player)) "moments")
  # The two forms of `statuses`: words for the built-in statuses go to the engine's options, rows go to its data.
  rows <- if (is.data.frame(statuses) && nrow(statuses) > 0L) statuses
  options <- list(
    layout = layout,
    orientation = orientation,
    title = title,
    subtitle = subtitle,
    alt = alt,
    motion = motion,
    into = into,
    variant = variant,
    statuses = if (is.character(statuses)) statuses,
    legend = legend,
    cell_columns = if (is.numeric(cell_columns)) as.integer(cell_columns) else cell_columns,
    bundle_links = bundle_links,
    flow = flow,
    focus_column = focus_column,
    density = density,
    full_screen = full_screen,
    outside_click = outside_click,
    hosted = if (length(hosted) > 0L) hosted
  )
  data <- list(
    options = drop_nulls(options),
    stages = stages,
    lanes = lanes,
    cards = cards,
    statuses = rows
  )
  widget <- sm_widget(
    drop_nulls(data),
    width,
    height,
    element_id,
    call = call,
    keep = list(player = player, theme = theme, class = class)
  )
  # After the converter, so a missing column or a bad tone is reported first, with the rest of the data's problems.
  stage_map_check_statuses(drop_nulls(data), call)
  stage_map_check_data(drop_nulls(data), call)
  stage_map_warn_icons(rows, call)
  given <- list(cards = cards, stages = stages, lanes = lanes, statuses = rows)
  inform_reserved_columns(given, focus_column)
  inform_unsent_columns(given, focus_column)
  widget
}

# Refuses what a layout cannot be drawn without: the levels layout needs `into`, and the dates layout needs `stages`
# with a day in each row (see date_map_check_stages()). `stages` has the map's own column names. `call` is stage_map().
stage_map_check_layout <- function(layout, stages, into, call) {
  checkmate::assert_choice(layout, stage_map_choices$layout)
  checkmate::assert_data_frame(stages, null.ok = TRUE)
  checkmate::assert_environment(call)
  if (identical(layout, "levels") && is.null(into)) {
    sm_abort(
      c("{.arg into} is needed.", "i" = "Name the card the levels flow into, such as {.code into = \"finish\"}."),
      class = "stagemap_error_data",
      call = call
    )
  }
  if (identical(layout, "dates")) {
    if (is.null(stages)) {
      sm_abort(
        c("{.arg stages} is needed.", "i" = "Give one row for each day, with a {.field date} column."),
        class = "stagemap_error_data",
        call = call
      )
    }
    date_map_check_stages(stages, call)
  }
  invisible(NULL)
}

# Refuses a value the map cannot draw yet. `given` is a list of arguments of stage_map() by name, each already one of
# its choices.
stage_map_check_available <- function(given, call) {
  checkmate::assert_list(given, types = "character", names = "unique")
  checkmate::assert_environment(call)
  for (name in names(given)) {
    value <- given[[name]]
    if (value %in% stage_map_later[[name]]) {
      feature <- if (identical(value, "relay")) {
        "The relay layout"
      } else {
        cli::format_inline("{.code {name} = \"{value}\"}")
      }
      abort_not_yet_available(feature, call)
    }
  }
  # Both are known values here; the layout alone says whether the map can be drawn in portrait.
  if (identical(given$orientation, "portrait") && !identical(given$layout, "grid")) {
    abort_not_yet_available(
      cli::format_inline("{.code orientation = \"portrait\"} on the {.val {given$layout}} layout"),
      call,
      hint = "Only grid maps draw portrait so far."
    )
  }
  invisible(NULL)
}

# `tables` with the columns that `column_names` names given the map's own names. `tables` is a list, named by table, of
# the tables the call was given (NULL for one left out); `column_names` is the argument of the map functions, or NULL.
# A table that is not there, a name the table's rows do not have in the engine's contract or that is reserved in it,
# a column that is missing and a name that two columns would hold are one error of class `stagemap_error_data`.
apply_column_names <- function(tables, column_names, call = rlang::caller_env()) {
  checkmate::assert_list(tables, names = "unique")
  checkmate::assert_list(column_names, types = "character", names = "unique", null.ok = TRUE)
  checkmate::assert_environment(call)
  problems <- NULL
  for (table in names(column_names)) {
    wanted <- column_names[[table]]
    checkmate::assert_character(
      wanted,
      min.chars = 1L,
      any.missing = FALSE,
      names = "unique",
      .var.name = paste0("column_names$", table)
    )
    if (!is.data.frame(tables[[table]])) {
      problems <- c(
        problems,
        paste(
          cli::format_inline("There is no table {.val {table}} to rename in."),
          cli::format_inline("The tables given: {.val {names(Filter(is.data.frame, tables))}}."),
          cli::format_inline("Each function renames only the tables it takes.")
        )
      )
      next
    }
    problems <- c(problems, column_names_problems(tables[[table]], table, wanted))
    if (length(problems) == 0L) {
      columns <- names(tables[[table]])
      columns[match(wanted, columns)] <- names(wanted)
      names(tables[[table]]) <- columns
    }
  }
  if (length(problems) > 0L) {
    sm_abort(
      c("{.arg column_names} does not fit the tables.", bullets(cli_escape(problems), "x")),
      class = "stagemap_error_data",
      call = call
    )
  }
  tables
}

# What is wrong with the renaming `wanted` (`c(<the map's name> = "<your column>")`) of the data frame `data`, the
# table `table`, as formatted lines that each name both; NULL when nothing is. Caller: apply_column_names().
column_names_problems <- function(data, table, wanted) {
  checkmate::assert_data_frame(data)
  checkmate::assert_string(table, min.chars = 1L)
  checkmate::assert_character(wanted, any.missing = FALSE, names = "unique")
  columns <- names(data)
  known <- used_columns(table)
  at <- match(wanted, columns)
  kept <- columns[setdiff(seq_along(columns), at)]
  line <- function(rows, words) {
    vapply(
      which(rows),
      function(i) {
        values <- list2env(list(table = table, map = names(wanted)[[i]], yours = wanted[[i]]), parent = baseenv())
        cli::format_inline(words, .envir = values)
      },
      ""
    )
  }
  c(
    line(
      !names(wanted) %in% known,
      "{table}: the map has no column {.field {map}}, given for your column {.field {yours}}."
    ),
    line(is.na(at), "{table}: there is no column {.field {yours}} to use as {.field {map}}."),
    line(
      !is.na(at) & names(wanted) %in% kept,
      "{table}: there is a column {.field {map}} already, so {.field {yours}} cannot take that name."
    ),
    line(!is.na(at) & duplicated(wanted), "{table}: the column {.field {yours}} cannot also be {.field {map}}.")
  )
}

# `statuses` as the code reads it: NULL for none (a named character vector of length zero counts as none, as does a
# data frame with no rows), or the vector or data frame as given. `statuses` was checked as a named character vector, a
# data frame or NULL; a blank label is refused later, by stage_map_check_statuses(), once the converter has accepted
# the data frame's columns.
normalise_statuses <- function(statuses) {
  checkmate::assert(
    checkmate::check_character(statuses, any.missing = FALSE, names = "unique", null.ok = TRUE),
    checkmate::check_data_frame(statuses)
  )
  if (is.character(statuses) && length(statuses) == 0L) NULL else statuses
}

# `class` as a character vector of single CSS class names (splitting on white space and dropping repeats), or NULL for
# none. A value that holds no name is refused here, and only here. `call` is the function the user called.
normalise_class <- function(class, call = rlang::caller_env()) {
  checkmate::assert_character(class, any.missing = FALSE, null.ok = TRUE)
  checkmate::assert_environment(call)
  if (length(class) == 0L) {
    return(NULL)
  }
  # Split on any space the engine trims, the no-break space included (see is_blank_text()).
  found <- lapply(strsplit(mark_utf8(class), "(*UCP)[\\s\\p{Z}\ufeff]+", perl = TRUE), function(parts) {
    parts[nzchar(parts)]
  })
  blank <- which(lengths(found) == 0L)
  if (length(blank) > 0L) {
    sm_abort(
      c(
        "{.arg class} must hold class names.",
        "x" = "Empty or only white space at position{cli::qty(length(blank))}{?s} {blank}."
      ),
      class = "stagemap_error_arg",
      call = call
    )
  }
  unique(unlist(found, use.names = FALSE))
}

# The ids a table left out is taken from: the values of the column `column` of the cards, as a data frame with the
# columns `id` and `label` (the label is the id). A factor gives all its levels in their order, used or not; any other
# column gives its values in order of first appearance. `NA` is left out: the converter reports it as a missing value in
# the cards. A cards table with no such column gives a table with no rows, so the converter reports
# the missing column once, on the cards.
ids_from_cards <- function(cards, column) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_string(column, min.chars = 1L)
  found <- cards[[column]]
  ids <- if (is.null(found) || is.list(found)) {
    character()
  } else if (is.factor(found)) {
    levels(found)[!is.na(levels(found))]
  } else {
    unique(as_text(found[!is.na(found)]))
  }
  data.frame(id = ids, label = ids)
}

# The regions of the engine that `panels = FALSE` hands over to the host: the details of a card, the stage's side panel
# and the zone notes. Named in the contract's `hosted` option, which a test checks.
stage_map_panel_regions <- c("details", "stage", "zones")

# `x` without its NULL items.
drop_nulls <- function(x) {
  checkmate::assert_list(x)
  x[!vapply(x, is.null, logical(1))]
}

# The contract's default for the field `name` of `block` (`"options"`, or the name of a data list such as `"cards"`),
# written as it reads in a help page. Used by the roxygen text only, so a help page cannot state a default the engine
# does not have.
sm_default <- function(block, name) {
  checkmate::assert_string(block, min.chars = 1L)
  checkmate::assert_string(name, min.chars = 1L)
  value <- sm_spec()$fields[[block]]$fields[[name]]$default
  if (is.null(value)) {
    sm_abort(
      "The engine's contract gives {.field {block}${name}} no default.",
      class = "stagemap_error_spec",
      call = NULL
    )
  }
  if (is.character(value)) paste0("`\"", value, "\"`") else paste0("`", format(value), "`")
}

# The map `x` with its player shown, unless stage_map() was given player = FALSE.
stage_map_show_player <- function(x, call) {
  checkmate::assert_class(x, "stagemap_widget")
  checkmate::assert_environment(call)
  if (isFALSE(x$stagemap$keep$player)) {
    return(x)
  }
  data <- sm_widget_data(x)
  hosted <- setdiff(data$options$hosted, "moments")
  data$options$hosted <- if (length(hosted) > 0L) hosted
  sm_rebuild(x, data, call = call)
}

# The status ids a map knows: the five the engine builds in (the keys of the `statuses` option) and the ids of the
# `statuses` data frame, when the map has one. `data` is the map's R data.
stage_map_status_ids <- function(data) {
  built_in <- names(sm_spec()$fields$options$fields$statuses$fields)
  unique(c(built_in, if (is.data.frame(data$statuses)) as_text(data$statuses$id)))
}

# The error lines for the status ids in `found` (a column named `field`, such as "cards$status") that the map does not
# know, with the ids allowed and the fix; NULL when all are known. The text is ready to use in a cli message. Callers:
# stage_map_check_statuses() and stage_map_check_changes().
stage_map_status_problems <- function(found, field, data) {
  found <- column_ids(found, split = FALSE)
  known <- stage_map_status_ids(data)
  bad <- found[!found %in% known]
  if (length(bad) == 0L) {
    return(NULL)
  }
  lines <- c(
    "x" = cli::format_inline("{.field {field}} has statuses that are not known: {.val {bad}}."),
    "i" = cli::format_inline(
      "Known statuses: {.val {known}}. To use another one, add it to {.arg statuses} of {.fn stage_map}, ",
      "as a data frame with an {.field id} column."
    )
  )
  stats::setNames(cli_escape(lines), names(lines))
}

# Refuses a status label that is blank or only spaces (the legend would show an empty word), in either form of
# `statuses`: the words in the options, or the `label` column of the data frame (read as text, so a factor counts).
# `data` is the map's R data, already accepted by the converter, so the `id` column of the data frame exists. This is a
# rule of this package: the engine draws a blank label. Caller: stage_map_check_statuses().
stage_map_check_blank_labels <- function(data, call) {
  checkmate::assert_list(data, names = "named")
  checkmate::assert_environment(call)
  words <- data$options$statuses
  labels <- if (is.character(words)) {
    stats::setNames(words, names(words))
  } else if (is.data.frame(data$statuses) && !is.null(data$statuses[["label"]])) {
    stats::setNames(as_text(data$statuses[["label"]]), as_text(data$statuses$id))
  }
  blank <- names(labels)[is_blank_text(labels)]
  if (length(blank) > 0L) {
    sm_abort(
      c(
        "A status label cannot be blank.",
        "x" = cli_escape(cli::format_inline("{.arg statuses} has a blank label for {.val {blank}}.")),
        "i" = "Give the status a word, or leave it out of {.arg statuses}."
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# The names a `focus_column` cannot have: the engine writes each of them on its own copy of a card or a link (where it
# draws it, and what it joins), over a column of that name, so the focus would read the engine's value, keep nothing
# clear, or stop the drawing. Found in inst/kit/stage-map.js by drawing every property name it uses as a focus column,
# in each layout, with folds and moments; `lid`, `listed`, `loose`, `plan` and `say` came with a later copy, found in
# the script (what it writes on a card or a link copy) and not drawn. Look again when the engine is copied.
stage_map_focus_reserved <- c(
  "aboveY",
  "aIn",
  "aOut",
  "at",
  "belowY",
  "col",
  "d",
  "from",
  "h",
  "i",
  "lid",
  "lines",
  "listed",
  "loose",
  "next",
  "pill",
  "plan",
  "right",
  "row",
  "say",
  "slotN",
  "to",
  "w",
  "x",
  "xIn",
  "xOut",
  "y",
  "yIn",
  "yOut"
)

# Refuses a `focus_column` that cannot work: a name the engine keeps for itself, a name that is not a column of `cards`,
# and a column that holds neither text nor numbers. Callers: stage_map(), before the converter, so the error names
# `focus_column`.
stage_map_check_focus_column <- function(cards, focus_column, call) {
  checkmate::assert_data_frame(cards)
  checkmate::assert_string(focus_column, min.chars = 1L, null.ok = TRUE)
  checkmate::assert_environment(call)
  if (is.null(focus_column)) {
    return(invisible(NULL))
  }
  columns <- names(cards)
  problem <- if (focus_column %in% stage_map_focus_reserved) {
    c(
      "x" = cli::format_inline("The engine uses the name {.val {focus_column}} for its own drawing."),
      "i" = "Rename the column and give its new name as {.arg focus_column}."
    )
  } else if (!focus_column %in% columns) {
    c(
      "x" = cli::format_inline("There is no column {.val {focus_column}}."),
      "i" = cli::format_inline("The columns are {.val {columns}}.")
    )
  }
  if (!is.null(problem)) {
    sm_abort(
      c(
        "{.arg focus_column} must name a column of {.arg cards}.",
        stats::setNames(cli_escape(problem), names(problem))
      ),
      class = "stagemap_error_data",
      call = call
    )
  }
  stage_map_check_focus_type(cards[[focus_column]], focus_column, "cards", call)
}

# Refuses a focus column of the table `table` that holds neither text, a factor nor numbers (one that is only NA counts
# as empty), whatever the engine would take for a field of that name. `column` is NULL for a table without the column.
# Callers: stage_map_check_focus_column() and add_links().
stage_map_check_focus_type <- function(column, focus_column, table, call) {
  checkmate::assert_string(focus_column, min.chars = 1L)
  checkmate::assert_choice(table, c("cards", "links"))
  checkmate::assert_environment(call)
  good <- is.null(column) ||
    is.character(column) ||
    is.factor(column) ||
    is.numeric(column) ||
    (is.logical(column) && all(is.na(column)))
  if (!good) {
    found <- cli::format_inline("{.field {paste0(table, '$', focus_column)}} is {.cls {class(column)}}.")
    sm_abort(
      c("{.arg focus_column} must name a column of text or numbers.", "x" = cli_escape(found)),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}

# The names the engine takes for an icon, its own and those a page adds with stagemap.addIcon(): lower-case words
# joined with "-".
stage_map_icon_name <- "^[a-z0-9]+(-[a-z0-9]+)*$"

# The names in the `icon` column of the `statuses` data frame, without the spaces around them, each once; an NA or blank
# icon is no icon.
stage_map_icons_of <- function(statuses) {
  checkmate::assert_data_frame(statuses, null.ok = TRUE)
  if (!is.data.frame(statuses) || is.null(statuses[["icon"]])) {
    return(character())
  }
  found <- trimws(as_text(statuses[["icon"]]))
  unique(found[!is.na(found) & nzchar(found)])
}

# The error lines for values in the `icon` column of the `statuses` data frame that cannot be the name of an icon at all
# (see stage_map_icon_name); NULL when there are none. Caller: stage_map_check_statuses().
stage_map_icon_problems <- function(statuses) {
  checkmate::assert_data_frame(statuses, null.ok = TRUE)
  wrong <- stage_map_icons_of(statuses)
  wrong <- wrong[!grepl(stage_map_icon_name, wrong)]
  if (length(wrong) == 0L) {
    return(NULL)
  }
  lines <- vapply(
    wrong,
    function(name) {
      cli::format_inline(
        "{.field statuses$icon}: {.val {name}} cannot be the name of an icon. ",
        "Did you mean {.val {nearest_name(name, sm_icon_names())}}?"
      )
    },
    character(1)
  )
  c(
    stats::setNames(cli_escape(unname(lines)), rep("x", length(lines))),
    "i" = "An icon name is lower-case words joined with {.val -}."
  )
}

# Warns of each name in the `icon` column of the `statuses` data frame that is not one of the engine's own icons: the
# map draws it only on a page that adds it, which R cannot see. `call` is stage_map().
stage_map_warn_icons <- function(statuses, call) {
  checkmate::assert_data_frame(statuses, null.ok = TRUE)
  checkmate::assert_environment(call)
  unknown <- setdiff(stage_map_icons_of(statuses), sm_icon_names())
  if (length(unknown) == 0L) {
    return(invisible(NULL))
  }
  lines <- vapply(
    unknown,
    function(name) {
      cli::format_inline(
        "{.field statuses$icon}: {.val {name}} is not an icon of the engine. ",
        "Did you mean {.val {nearest_name(name, sm_icon_names())}}?"
      )
    },
    character(1)
  )
  sm_warn(
    c(
      cli_escape(unname(lines)),
      "i" = "A page that adds the icon itself, with {.code stagemap.addIcon()}, draws it; any other page draws none."
    ),
    class = "stagemap_warning_unknown_icon",
    call = call
  )
}

# Refuses what the engine refuses in the browser about statuses, with the values and the fix: a card whose `status` is
# not a status of the map, and a `statuses` data frame that gives an id twice. `data` is the map's R data, already
# accepted by the converter, so its columns exist. Caller: stage_map().
stage_map_check_statuses <- function(data, call) {
  stage_map_check_blank_labels(data, call)
  twice <- if (is.data.frame(data$statuses)) {
    ids <- as_text(data$statuses$id)
    unique(ids[!is.na(ids) & duplicated(ids)])
  }
  problems <- c(
    stage_map_status_problems(data$cards[["status"]], "cards$status", data),
    stage_map_icon_problems(data$statuses),
    if (length(twice) > 0L) {
      c(
        "x" = cli_escape(cli::format_inline("{.field statuses$id} has ids given more than once: {.val {twice}}.")),
        "i" = "Give each status one row."
      )
    }
  )
  if (length(problems) > 0L) {
    sm_abort(
      c("The statuses do not match the cards.", problems),
      class = "stagemap_error_data",
      call = call
    )
  }
  invisible(NULL)
}
