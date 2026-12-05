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
