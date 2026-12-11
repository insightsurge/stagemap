# the data error / lists problems with their paths

    Code
      sm_widget(data)
    Condition
      Error:
      ! The data cannot be turned into what the stage-map engine reads.
      x `stages` needs a column `label`.
      x `cards$id[2]` is required but has NA.
      x `cards$tone[2]` must be one of "accent", "good", "warn", "bad", "muted", "orange", "blue", "violet", "pink", "gold", "grey", not "bogus".

# the data error / counts the problems beyond the first ten

    Code
      sm_widget(data)
    Condition
      Error:
      ! The data cannot be turned into what the stage-map engine reads.
      x `stages$id[1]` is required but has NA.
      x `stages$label[1]` is required but has NA.
      x `lanes$id[1]` is required but has NA.
      x `lanes$label[1]` is required but has NA.
      x `cards$id[1]` is required but has NA.
      x `cards$label[1]` is required but has NA.
      x `cards$stage[1]` is required but has NA.
      x `cards$lane[1]` is required but has NA.
      x `cards$tone[1]` must be one of "accent", "good", "warn", "bad", "muted", "orange", "blue", "violet", "pink", "gold", "grey", not "bogus".
      x `cards$milestone` must be TRUE or FALSE, not character.
      i ... and 1 more.

# the warning about names the engine lacks / names the dropped name and the valid ones

    Code
      invisible(sm_widget(data))
    Condition
      Warning:
      Some names have no field in the stage-map engine, so they were left out.
      i Dropped `bogus` from `options$status_labels`. Valid names: done, active, waiting, failed, skipped.

# the warning about names the engine lacks / names a misspelt option and says nothing of an extra column beside it

    Code
      invisible(sm_widget(data))
    Condition
      Warning:
      Some names have no field in the stage-map engine, so they were left out.
      i Dropped `bogus` from `options$status_labels`. Valid names: done, active, waiting, failed, skipped.

