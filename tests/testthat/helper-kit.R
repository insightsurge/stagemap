# What the package relies on in the bundled stage-map engine (inst/kit/), in one place: test-kit.R checks each name
# against the engine's own contract (inst/kit/stage-map.json). A later change that uses another command, event or
# file of the engine adds it here, so a new copy of the engine that drops it fails a test, not a user's page.
kit_relied_on <- list(
  # The calls the page makes to the engine, by the names the contract gives them.
  commands = c(
    "select",
    "highlight",
    "size",
    "moments",
    "show",
    "hide",
    "disable",
    "enable",
    "state",
    "focus",
    "fold",
    "unfold",
    "moment",
    "variant"
  ),
  # What the engine announces, with the package's prefix.
  events = c(
    "stagemap:select",
    "stagemap:size",
    "stagemap:hover",
    "stagemap:link",
    "stagemap:focus",
    "stagemap:open",
    "stagemap:close",
    "stagemap:variant",
    "stagemap:moment"
  ),
  # The options the package sends or checks, by their names in the contract's `options`.
  options = c(
    "layout",
    "orientation",
    "title",
    "subtitle",
    "alt",
    "intro",
    "motion",
    "into",
    "variant",
    "status_labels",
    "legend",
    "cell_columns",
    "card_order",
    "item_rows",
    "item_rows_max",
    "item_bands",
    "tone_labels",
    "tone_labels_at",
    "bundle_links",
    "highlight",
    "outside_click",
    "hosted",
    "flow",
    "focus_column",
    "density",
    "routing",
    "full_screen",
    "selected",
    "focus",
    "folded",
    "moment"
  ),
  # The fields of an event the page hands to R, as the contract names them: the ten of `input$<id>_pick`, the three
  # that the browser tests check are empty on a lone map (`via`, `at` and `seq`), and the two of a hover that
  # `input$<id>_hovered` reads.
  event_fields = list(
    select = c("kind", "id", "ids", "stage", "links", "items", "from", "label", "still", "by", "via", "at", "seq"),
    hover = c("kind", "id")
  ),
  # The other fields of the state R reads, with the focus's own.
  state_other = c(
    "`kind`",
    "`id`",
    "`items`",
    "`links`",
    "`moment`",
    "`variant`",
    "flow",
    "\"paused\"",
    "focus",
    "folded",
    "full_screen",
    "kinds",
    "statuses",
    "column",
    "values",
    "stages",
    "lanes"
  ),
  # The fields of the state that hold ids, and the others R reads (`selected`, `stage`, `moment`, `highlight`,
  # `hidden`, `disabled`): the contract says "lists of ids" in the words of the `state` command.
  state_id_lists = c("ids", "hidden", "disabled", "highlight"),
  # How the build is named: the global, the prefix of its attributes, tokens and events, the CSS class prefix and the
  # attribute on the element a map is drawn in.
  names = list(
    global = "stagemap",
    prefix = "stagemap",
    css = "sm",
    root_attribute = "data-stagemap-visual"
  ),
  # The files a page loads, in the order it loads them.
  page_files = c("d3.min.js", "stage-map.css", "stage-map.js")
)

# The path of a file in the bundled engine; "" when the file is not there.
kit_path <- function(...) {
  system.file("kit", ..., package = "stagemap")
}

# The engine's contract (inst/kit/stage-map.json), as a list.
kit_contract <- function() {
  jsonlite::read_json(kit_path("stage-map.json"))
}

# The record of the copy (inst/kit/kit.json), as a list.
kit_record <- function() {
  jsonlite::read_json(kit_path("kit.json"))
}
