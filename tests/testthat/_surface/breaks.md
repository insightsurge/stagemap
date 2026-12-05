# Breaks of the surface

Each entry records a deliberate change to what a developer's code can depend on that is not an addition.
`Rscript tools/surface-accept.R --break "<reason>"` writes it: never by hand. Each break also needs a NEWS entry.

An entry is a heading with the date and the reason, then one line for each thing that changed:

    ## 2026-01-31: the reason

    - what changed
