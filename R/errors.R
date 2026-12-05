# Errors that more than one file raises. Callers: stage_map() and map_theme().

# Stops for something the package names but cannot do yet, with an error of class `stagemap_error_not_yet_available`.
# `feature` says what was asked for, as text with any cli markup already formatted. `call` is the function the user
# called.
abort_not_yet_available <- function(feature, call = rlang::caller_env()) {
  checkmate::assert_string(feature, min.chars = 1L)
  checkmate::assert_environment(call)
  sm_abort("{feature} is not available yet.", class = "stagemap_error_not_yet_available", call = call)
}
