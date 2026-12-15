# The shared data sets exist locally before their single commit, so tests on
# them run locally and are skipped where the data are absent, e.g. in CI.
# Tests never compute a blocking index on these data before the registered
# analysis has run, and expected counts come from the provenance records.
skip_without_shared_data <- function(name = "fba_allergy_online_02") {
  if (!exists(name)) {
    testthat::skip(paste0("Shared data set `", name, "` is not available."))
  }
  get(name)
}

# The analysis sets a shared bundle offers, in order
offered_sets <- function(x) {
  prov <- provenance(x)
  c(
    prov$analysis_set,
    vapply(prov$deferred_exclusions, \(e) e$set, character(1L))
  )
}

# A deferred record as `record_exclusion()` made it, before `set` was added
as_applied <- function(e) e[setdiff(names(e), "set")]
