# stage_map() statuses / names the tone it does not know and the ones it knows

    Code
      stage_map(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l",
        status = "blocked"), stages = data.frame(id = "s", label = "S"), lanes = data.frame(
        id = "l", label = "L"), statuses = data.frame(id = "blocked", label = "Blocked",
        tone = "purple"))
    Condition
      Error in `stage_map()`:
      ! The data cannot be turned into what the stage-map engine reads.
      x `statuses$tone[1]` must be one of "accent", "good", "warn", "bad", "muted", "orange", "blue", "violet", "pink", "gold", "grey", not "purple".

# stage_map() statuses / names the status a card uses that the map does not know, and the fix

    Code
      stage_map(cards = data.frame(id = "a", label = "A", stage = "s", lane = "l",
        status = "blocked"), stages = data.frame(id = "s", label = "S"), lanes = data.frame(
        id = "l", label = "L"))
    Condition
      Error in `stage_map()`:
      ! The statuses do not match the cards.
      x cards$status has statuses that are not known: "blocked".
      i Known statuses: "done", "active", "waiting", "failed", and "skipped". To use another one, add it to `statuses` of `stage_map()`, as a data frame with an id column.

# stage_map() arguments / names a mistyped argument and lists the valid ones

    Code
      stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"),
      data.frame(id = "s", label = "S"), data.frame(id = "l", label = "L"), dismis = "any")
    Condition
      Error in `stage_map()`:
      ! Arguments after `...` must be named, and these are not arguments of this function: `dismis`.
      i Valid arguments: `cards`, `stages`, `lanes`, `column_names`, `title`, `subtitle`, `alt`, `layout`, `orientation`, `into`, `variant`, `statuses`, `motion`, `legend`, `cell_columns`, `bundle_links`, `flow`, `focus_column`, `density`, `full_screen`, `outside_click`, `player`, `panels`, `theme`, `class`, `width`, `height`, and `element_id`.

# add_moments() changes / names the moment and the card the data lacks, and the fix

    Code
      add_moments(map, data.frame(id = c("one", "two"), label = c("One", "Two")),
      changes = data.frame(moment = c("one", "three"), card = c("a", "ghost"),
      status = "done"))
    Condition
      Error in `add_moments()`:
      ! `changes` does not match the moments and cards.
      x changes$moment has ids that moments$id lacks: "three".
      i Use an id from moments$id, or add that moment to `moments`.
      x changes$card has ids that are not cards of the map: "ghost".
      i Use an id from the map's cards$id.

# stage_map(class = ) / says where a class holds no name

    Code
      stage_map(data.frame(id = "a", label = "A", stage = "s", lane = "l"), class = c(
        "a", " ", "\f"))
    Condition
      Error in `stage_map()`:
      ! `class` must hold class names.
      x Empty or only white space at positions 2 and 3.

