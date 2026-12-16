test_that("bundle-taking functions refuse deferred exclusion rules", {
  shared <- skip_without_shared_data()

  expect_error(score_learning(shared, silence = TRUE), "select_analysis_set")
  expect_error(score_blocking(shared, silence = TRUE), "select_analysis_set")
  expect_error(trace_progress(shared, silence = TRUE), "select_analysis_set")
  expect_error(
    record_exclusion(shared, "rule", "A rule.", character()),
    "select_analysis_set"
  )
})

test_that("a secondary analysis set warns once per session", {
  shared <- skip_without_shared_data()
  primary <- provenance(shared)$primary_set
  skip_if(is.null(primary), "The shared data set names no primary set.")

  secondary <- setdiff(offered_sets(shared), primary)[[1L]]
  x <- suppressMessages(select_analysis_set(shared, secondary))
  # A label of its own, so that no earlier call has used up the warning
  x$provenance$analysis_set <- paste0("secondary-", sample.int(1e6, 1L))

  expect_warning(.check_analysis_set(x), "not the primary analysis set")
  expect_no_warning(.check_analysis_set(x))

  rlang::local_options(rlib_warning_verbosity = "verbose")
  expect_warning(
    score_learning(x, silence = TRUE),
    "not the primary analysis set"
  )
  expect_no_warning(trace_progress(x, silence = TRUE))
})

test_that("the primary set and unlabelled bundles do not warn", {
  shared <- skip_without_shared_data()
  primary <- provenance(shared)$primary_set
  skip_if(is.null(primary), "The shared data set names no primary set.")
  rlang::local_options(rlib_warning_verbosity = "verbose")

  x <- suppressMessages(select_analysis_set(shared, primary))
  expect_no_warning(.check_analysis_set(x))

  first <- offered_sets(shared)[[1L]]
  unlabelled <- suppressMessages(select_analysis_set(shared, first))
  unlabelled$provenance$analysis_set <- NULL
  unlabelled$provenance$primary_set <- NULL
  expect_no_warning(.check_analysis_set(unlabelled))
})
