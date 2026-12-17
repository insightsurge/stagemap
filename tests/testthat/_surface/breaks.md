# Breaks of the surface

Each entry records a deliberate change to what a developer's code can depend on that is not an addition.
`Rscript tools/surface-accept.R --break "<reason>"` writes it: never by hand. Each break also needs a NEWS entry.

An entry is a heading with the date and the reason, then one line for each thing that changed:

    ## 2026-01-31: the reason

    - what changed

## 2026-12-06: Column names are reserved table by table, not in every table, and links$order is no longer reserved

- The column `cards$parent` was reserved and is now free (removed or renamed).
- The column `cards$gate` was reserved and is now free (removed or renamed).
- The column `cards$item` was reserved and is now free (removed or renamed).
- The column `cards$group` was reserved and is now free (removed or renamed).
- The column `cards$order` was reserved and is now free (removed or renamed).
- The column `cards$state` was reserved and is now free (removed or renamed).
- The column `cards$effect` was reserved and is now free (removed or renamed).
- The column `cards$need` was reserved and is now free (removed or renamed).
- The column `stages$item` was reserved and is now free (removed or renamed).
- The column `stages$group` was reserved and is now free (removed or renamed).
- The column `stages$order` was reserved and is now free (removed or renamed).
- The column `stages$actor` was reserved and is now free (removed or renamed).
- The column `stages$planned_stage` was reserved and is now free (removed or renamed).
- The column `stages$state` was reserved and is now free (removed or renamed).
- The column `stages$effect` was reserved and is now free (removed or renamed).
- The column `stages$need` was reserved and is now free (removed or renamed).
- The column `lanes$item` was reserved and is now free (removed or renamed).
- The column `lanes$group` was reserved and is now free (removed or renamed).
- The column `lanes$order` was reserved and is now free (removed or renamed).
- The column `lanes$actor` was reserved and is now free (removed or renamed).
- The column `lanes$planned_stage` was reserved and is now free (removed or renamed).
- The column `lanes$state` was reserved and is now free (removed or renamed).
- The column `lanes$effect` was reserved and is now free (removed or renamed).
- The column `lanes$need` was reserved and is now free (removed or renamed).
- The column `statuses$parent` was reserved and is now free (removed or renamed).
- The column `statuses$gate` was reserved and is now free (removed or renamed).
- The column `statuses$item` was reserved and is now free (removed or renamed).
- The column `statuses$group` was reserved and is now free (removed or renamed).
- The column `statuses$order` was reserved and is now free (removed or renamed).
- The column `statuses$actor` was reserved and is now free (removed or renamed).
- The column `statuses$planned_stage` was reserved and is now free (removed or renamed).
- The column `statuses$state` was reserved and is now free (removed or renamed).
- The column `statuses$effect` was reserved and is now free (removed or renamed).
- The column `statuses$need` was reserved and is now free (removed or renamed).
- The column `links$parent` was reserved and is now free (removed or renamed).
- The column `links$gate` was reserved and is now free (removed or renamed).
- The column `links$order` was reserved and is now free (removed or renamed).
- The column `links$actor` was reserved and is now free (removed or renamed).
- The column `links$planned_stage` was reserved and is now free (removed or renamed).
- The column `links$state` was reserved and is now free (removed or renamed).
- The column `links$effect` was reserved and is now free (removed or renamed).
- The column `links$need` was reserved and is now free (removed or renamed).
- The column `kinds$parent` was reserved and is now free (removed or renamed).
- The column `kinds$gate` was reserved and is now free (removed or renamed).
- The column `kinds$item` was reserved and is now free (removed or renamed).
- The column `kinds$group` was reserved and is now free (removed or renamed).
- The column `kinds$order` was reserved and is now free (removed or renamed).
- The column `kinds$actor` was reserved and is now free (removed or renamed).
- The column `kinds$planned_stage` was reserved and is now free (removed or renamed).
- The column `kinds$state` was reserved and is now free (removed or renamed).
- The column `kinds$need` was reserved and is now free (removed or renamed).
- The column `zones$parent` was reserved and is now free (removed or renamed).
- The column `zones$gate` was reserved and is now free (removed or renamed).
- The column `zones$item` was reserved and is now free (removed or renamed).
- The column `zones$group` was reserved and is now free (removed or renamed).
- The column `zones$order` was reserved and is now free (removed or renamed).
- The column `zones$actor` was reserved and is now free (removed or renamed).
- The column `zones$planned_stage` was reserved and is now free (removed or renamed).
- The column `zones$state` was reserved and is now free (removed or renamed).
- The column `zones$effect` was reserved and is now free (removed or renamed).
- The column `zones$need` was reserved and is now free (removed or renamed).
- The column `steps$parent` was reserved and is now free (removed or renamed).
- The column `steps$gate` was reserved and is now free (removed or renamed).
- The column `steps$item` was reserved and is now free (removed or renamed).
- The column `steps$group` was reserved and is now free (removed or renamed).
- The column `steps$order` was reserved and is now free (removed or renamed).
- The column `steps$actor` was reserved and is now free (removed or renamed).
- The column `steps$planned_stage` was reserved and is now free (removed or renamed).
- The column `steps$state` was reserved and is now free (removed or renamed).
- The column `steps$effect` was reserved and is now free (removed or renamed).
- The column `steps$need` was reserved and is now free (removed or renamed).
- The column `changes$parent` was reserved and is now free (removed or renamed).
- The column `changes$gate` was reserved and is now free (removed or renamed).
- The column `changes$item` was reserved and is now free (removed or renamed).
- The column `changes$group` was reserved and is now free (removed or renamed).
- The column `changes$order` was reserved and is now free (removed or renamed).
- The column `changes$actor` was reserved and is now free (removed or renamed).
- The column `changes$planned_stage` was reserved and is now free (removed or renamed).
- The column `changes$state` was reserved and is now free (removed or renamed).
- The column `changes$effect` was reserved and is now free (removed or renamed).
- The column `changes$need` was reserved and is now free (removed or renamed).
- The column `variants$parent` was reserved and is now free (removed or renamed).
- The column `variants$gate` was reserved and is now free (removed or renamed).
- The column `variants$item` was reserved and is now free (removed or renamed).
- The column `variants$group` was reserved and is now free (removed or renamed).
- The column `variants$order` was reserved and is now free (removed or renamed).
- The column `variants$actor` was reserved and is now free (removed or renamed).
- The column `variants$planned_stage` was reserved and is now free (removed or renamed).
- The column `variants$state` was reserved and is now free (removed or renamed).
- The column `variants$effect` was reserved and is now free (removed or renamed).
- The column `variants$need` was reserved and is now free (removed or renamed).

## 2026-12-10: names follow the drawing engine's: moments, into, outside_click, focus_column, sm_focus(), fg, heading_font, the pick's previous and kept, the state's focus and moment id, link ids in highlights

- The function `add_steps()` is gone (removed or renamed).
- `level_map()`: the argument `target` is gone (removed or renamed).
- `level_map()`: the new argument `into` has no default, so old calls would fail.
- `map_theme()`: the argument `text` is gone (removed or renamed).
- `map_theme()`: the argument `display_font` is gone (removed or renamed).
- The function `sm_filter()` is gone (removed or renamed).
- `stage_map()`: the argument `target` is gone (removed or renamed).
- `stage_map()`: the argument `lens` is gone (removed or renamed).
- `stage_map()`: the argument `dismiss` is gone (removed or renamed).
- The values of `stage_map(dismiss)` are gone (removed or renamed).
- The values of `map_theme(roles)` lost `target` (removed or renamed).
- The values of `statuses (built in)` lost `running` (removed or renamed).
- The values of `cards$tone` lost `teal` (removed or renamed).
- The values of `stages$tone` lost `teal` (removed or renamed).
- The values of `lanes$tone` lost `teal` (removed or renamed).
- The values of `statuses$tone` lost `teal` (removed or renamed).
- The values of `kinds$tone` lost `teal` (removed or renamed).
- The values of `zones$tone` lost `teal` (removed or renamed).
- The column `cards$list_items` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `cards$appearance` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stages$kicker` was in use and is now free (removed or renamed).
- The column `stages$file` was in use and is now free (removed or renamed).
- The column `stages$code` was in use and is now free (removed or renamed).
- The column `stages$code_lines` was in use and is now free (removed or renamed).
- The column `stages$overline` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stages$subtitle` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stages$shade` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stages$snippet_title` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stages$snippet` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stages$snippet_lines` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `statuses$appearance` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `links$step` was in use and is now free (removed or renamed).
- The column `links$moment` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `kinds$strong` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `zones$note` was in use and is now free (removed or renamed).
- The table `steps` is gone (removed or renamed).
- The column `changes$step` was in use and is now free (removed or renamed).
- The column `changes$moment` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The table `visits` is gone (removed or renamed).
- `input$<id>_pick`: the field `from` is gone (removed or renamed).
- `input$<id>_pick`: the field `still` is gone (removed or renamed).
- `input$<id>_pick`: the field `still$kind` is gone (removed or renamed).
- `input$<id>_pick`: the field `still$id` is gone (removed or renamed).
- `input$<id>_pick`: the field `still$ids` is gone (removed or renamed).
- `input$<id>_pick`: the field `still$stage` is gone (removed or renamed).
- `input$<id>_state`: the field `step` is gone (removed or renamed).
- `input$<id>_state`: the type of `highlighted$links` changed from data frame to ids.
- `input$<id>_state`: the empty value of `highlighted$links` changed from a data frame with no rows: from, to, kind to character(0).
- `input$<id>_state`: the field `filter` is gone (removed or renamed).
- `input$<id>_state`: the field `filter$kinds` is gone (removed or renamed).
- `input$<id>_state`: the field `filter$statuses` is gone (removed or renamed).
- `input$<id>_state`: the field `filter$values` is gone (removed or renamed).
- `input$<id>_state`: the field `filter$by` is gone (removed or renamed).
- A pick of kind `card` no longer fills `from`, `still`.
- A pick of kind `stage` no longer fills `from`, `still`.
- A pick of kind `all` no longer fills `from`.

## 2026-12-10: outside_click defaults to the engine's drop; the state has no lead

- `stage_map()`: the default of `outside_click` changed from "keep" to "drop".
- `input$<id>_state`: the field `lead` is gone (removed or renamed).

## 2026-12-10: the engine's final names: the state's pick record and highlight, the effect note

- The values of `kinds$effect` lost `ask` (removed or renamed).
- `input$<id>_state`: the field `highlighted` is gone (removed or renamed).
- `input$<id>_state`: the field `highlighted$ids` is gone (removed or renamed).
- `input$<id>_state`: the field `highlighted$links` is gone (removed or renamed).
- `input$<id>_state`: the field `highlighted$items` is gone (removed or renamed).

## 2026-12-10: one pick record in pick and state, single values NULL when empty, cleared and a full kept

- `input$<id>_pick`: the type of `stage` changed from ids to text.
- `input$<id>_pick`: the empty value of `stage` changed from character(0) to NULL.
- `input$<id>_pick`: the type of `kept$stage` changed from ids to text.
- `input$<id>_pick`: the empty value of `kept$stage` changed from character(0) to NULL.
- `input$<id>_state`: the field `selected` is gone (removed or renamed).
- `input$<id>_state`: the type of `stage` changed from ids to text.
- `input$<id>_state`: the empty value of `stage` changed from character(0) to NULL.
- `input$<id>_state`: the type of `moment` changed from ids to text.
- `input$<id>_state`: the empty value of `moment` changed from character(0) to NULL.
- `input$<id>_state`: the type of `variant` changed from ids to text.
- `input$<id>_state`: the empty value of `variant` changed from character(0) to NULL.
- `input$<id>_state`: the type of `focus$column` changed from ids to text.
- `input$<id>_state`: the empty value of `focus$column` changed from character(0) to NULL.

## 2026-12-10: sm_unlinked() replaces sm_orphans() and sm_missing()

- The function `sm_missing()` is gone (removed or renamed).
- The function `sm_orphans()` is gone (removed or renamed).

## 2026-12-10: sm_unlinked() takes stages; sm_check() writes its checks out and takes done; sm_compare() takes dots

- `sm_check()`: the default of `checks` changed from check_names to c("unlinked", "dead_end", "loop", "done_before_input").
- `sm_unlinked()`: the argument `stage` is gone (removed or renamed).

## 2026-12-10: stage_map() takes no variant: sm_variant() names the variant to start on

- `stage_map()`: the argument `variant` is gone (removed or renamed).

## 2026-12-10: the switches of a map leave stage_map() for map_options(), given as options

- `stage_map()`: the argument `orientation` is gone (removed or renamed).
- `stage_map()`: the argument `motion` is gone (removed or renamed).
- `stage_map()`: the argument `legend` is gone (removed or renamed).
- `stage_map()`: the argument `cell_columns` is gone (removed or renamed).
- `stage_map()`: the argument `bundle_links` is gone (removed or renamed).
- `stage_map()`: the argument `flow` is gone (removed or renamed).
- `stage_map()`: the argument `density` is gone (removed or renamed).
- `stage_map()`: the argument `full_screen` is gone (removed or renamed).
- `stage_map()`: the argument `outside_click` is gone (removed or renamed).
- `stage_map()`: the argument `player` is gone (removed or renamed).
- `stage_map()`: the argument `panels` is gone (removed or renamed).
- The values of `stage_map(orientation)` are gone (removed or renamed).
- The values of `stage_map(motion)` are gone (removed or renamed).
- The values of `stage_map(bundle_links)` are gone (removed or renamed).
- The values of `stage_map(flow)` are gone (removed or renamed).
- The values of `stage_map(density)` are gone (removed or renamed).
- The values of `stage_map(outside_click)` are gone (removed or renamed).

## 2026-12-11: the engine names a card's second line subtitle (it was sub), and its option for your status words status_labels

- The column `cards$sub` was in use and is now free (removed or renamed).
- The column `cards$subtitle` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.

## 2026-12-12: The cards column list_items is now item_rows; the old name is not kept.

- The values of `cards$list_items` are gone (removed or renamed).
- The column `cards$list_items` was in use and is now free (removed or renamed).
- The column `cards$item_rows` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.

## 2026-12-12: relay_map() and add_items(): stays becomes a table of add_items(), with its stay note named note, and the cards column actor is no longer reserved (#265)

- The column `cards$actor` was reserved and is now free (removed or renamed).
- The column `stays$state` was reserved and is now free (removed or renamed).
- The column `stays$moment` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stays$until_moment` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stays$note` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stays$status` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
- The column `stays$tone` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.

## 2026-12-15: board_map(), level_map(), the levels layout and into leave the first release

- The function `board_map()` is gone (removed or renamed).
- The function `level_map()` is gone (removed or renamed).
- `stage_map()`: the argument `into` is gone (removed or renamed).
- The values of `stage_map(layout)` lost `levels` (removed or renamed).

## 2026-12-15: map_theme(preset =) leaves the first release

- `map_theme()`: the argument `preset` is gone (removed or renamed).

## 2026-12-17: cards$after comes into use: it draws an arrow from the card it names (#296). The name was not reserved first, by the package creator's decision, as this is before 0.1.0.

- The column `cards$after` was free and is now in use: a developer's own column of that name would be read. A name is reserved first, and comes into use later.
