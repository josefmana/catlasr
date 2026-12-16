# Every data set the package ships is shared through its analysis sets: it
# names the analysis set it holds and the registered primary set of its study,
# records the remaining sets as deferred exclusions in the format made by
# `share_analysis_sets()`, and lets every set it offers be selected and shared
# again unchanged. The data sets are listed from the namespace, so a new one
# is checked as soon as it ships.
shipped_data <- function() {
  ls(getNamespaceInfo("catlasr", "lazydata"))
}

test_that("every shipped data set names its analysis set and primary set", {
  items <- shipped_data()
  skip_if(length(items) == 0L, "The package ships no data set yet.")

  for (item in items) {
    x <- getExportedValue("catlasr", item)
    prov <- provenance(x)

    expect_s3_class(x, "catlas_rawdata")
    expect_true(.is_label(prov$analysis_set), label = item)
    expect_true(.is_label(prov$primary_set), label = item)
    expect_true(prov$primary_set %in% offered_sets(x), label = item)
  }
})

test_that("deferred records have the format of `share_analysis_sets()`", {
  items <- shipped_data()
  skip_if(length(items) == 0L, "The package ships no data set yet.")
  fields <- c("rule", "description", "ids", "n", "applied_at", "set")

  for (item in items) {
    x <- getExportedValue("catlasr", item)
    deferred <- provenance(x)$deferred_exclusions
    for (e in deferred) {
      expect_identical(names(e), fields, label = item)
    }
  }
})

test_that("every shipped data set passes validation", {
  items <- shipped_data()
  skip_if(length(items) == 0L, "The package ships no data set yet.")

  for (item in items) {
    x <- getExportedValue("catlasr", item)
    expect_no_error(suppressWarnings(
      if (inherits(x, "catlas_fba_rawdata")) {
        validate_fba_rawdata(x, silence = TRUE)
      } else {
        validate_catlas_rawdata(x)
      }
    ))
  }
})

test_that("every shipped data set survives selecting and sharing again", {
  items <- shipped_data()
  skip_if(length(items) == 0L, "The package ships no data set yet.")

  for (item in items) {
    x <- getExportedValue("catlasr", item)
    prov <- provenance(x)
    sets <- offered_sets(x)

    bundles <- lapply(sets, \(s) suppressMessages(select_analysis_set(x, s)))
    names(bundles) <- sets
    rebuilt <- suppressMessages(do.call(
      share_analysis_sets,
      c(
        list(bundles[[1L]]),
        bundles[-1L],
        list(analysis_set = sets[[1L]], primary_set = prov$primary_set)
      )
    ))

    expect_identical(provenance(rebuilt), prov, label = item)
    expect_identical(extract_meta(rebuilt), extract_meta(x), label = item)
    expect_identical(extract_stimuli(rebuilt), extract_stimuli(x), label = item)
    expect_identical(extract_trials(rebuilt), extract_trials(x), label = item)
  }
})
