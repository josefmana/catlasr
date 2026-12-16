test_that("select_analysis_set() lists the sets on offer without `set`", {
  shared <- skip_without_shared_data()

  err <- expect_error(select_analysis_set(shared))
  for (set in offered_sets(shared)) {
    expect_match(conditionMessage(err), set, fixed = TRUE)
  }
})

test_that("each set applies the deferred rules in their order", {
  shared <- skip_without_shared_data()
  prov <- provenance(shared)
  deferred <- prov$deferred_exclusions
  shared_ids <- extract_meta(shared)$id

  for (k in seq_along(deferred)) {
    set <- deferred[[k]]$set
    x <- suppressMessages(select_analysis_set(shared, set))
    removed <- unlist(lapply(deferred[seq_len(k)], \(e) e$ids))

    expect_identical(
      provenance(x)$exclusions,
      c(prov$exclusions, lapply(deferred[seq_len(k)], as_applied))
    )
    expect_setequal(extract_meta(x)$id, setdiff(shared_ids, removed))
    expect_false(any(extract_stimuli(x)$id %in% removed))
    expect_false(any(extract_trials(x)$id %in% removed))
    expect_identical(provenance(x)$analysis_set, set)
    expect_null(provenance(x)$deferred_exclusions)
    expect_identical(provenance(x)$primary_set, prov$primary_set)
  }
})

test_that("selecting the shared set drops the deferred rules only", {
  shared <- skip_without_shared_data()
  prov <- provenance(shared)

  x <- suppressMessages(select_analysis_set(shared, prov$analysis_set))

  expect_identical(extract_meta(x), extract_meta(shared))
  expect_identical(extract_trials(x), extract_trials(shared))
  expect_identical(provenance(x)$exclusions, prov$exclusions)
  expect_null(provenance(x)$deferred_exclusions)
})

test_that("sharing the selected sets again restores the shared bundle", {
  shared <- skip_without_shared_data()
  prov <- provenance(shared)
  sets <- offered_sets(shared)
  primary <- if (is.null(prov$primary_set)) {
    sets[[length(sets)]]
  } else {
    prov$primary_set
  }

  bundles <- lapply(sets, \(s) suppressMessages(select_analysis_set(shared, s)))
  names(bundles) <- sets
  rebuilt <- suppressMessages(do.call(
    share_analysis_sets,
    c(
      list(bundles[[1]]),
      bundles[-1],
      list(analysis_set = sets[[1]], primary_set = primary)
    )
  ))

  expect_identical(
    provenance(rebuilt)$deferred_exclusions,
    prov$deferred_exclusions
  )
  expect_identical(provenance(rebuilt)$exclusions, prov$exclusions)
  expect_identical(extract_meta(rebuilt), extract_meta(shared))
  expect_identical(extract_stimuli(rebuilt), extract_stimuli(shared))
  expect_identical(extract_trials(rebuilt), extract_trials(shared))
})

test_that("share_analysis_sets() labels a bundle with any primary set", {
  shared <- skip_without_shared_data()
  sets <- offered_sets(shared)
  x <- suppressMessages(select_analysis_set(shared, sets[[2L]]))
  x$provenance$analysis_set <- NULL
  x$provenance$primary_set <- NULL

  labelled <- suppressMessages(share_analysis_sets(
    x,
    analysis_set = sets[[2L]],
    primary_set = sets[[length(sets)]]
  ))

  expect_identical(provenance(labelled)$analysis_set, sets[[2L]])
  expect_identical(provenance(labelled)$primary_set, sets[[length(sets)]])
  expect_null(provenance(labelled)$deferred_exclusions)
  expect_identical(extract_meta(labelled), extract_meta(x))
  expect_message(
    share_analysis_sets(x, analysis_set = sets[[2L]], primary_set = "any"),
    "labelled"
  )
})

test_that("select_analysis_set() refuses what it cannot select", {
  shared <- skip_without_shared_data()
  sets <- offered_sets(shared)
  last <- sets[[length(sets)]]
  x <- suppressMessages(select_analysis_set(shared, last))

  expect_error(select_analysis_set(shared, "no-such-set"), "no-such-set")
  expect_error(select_analysis_set(shared, NA_character_), "single")
  expect_error(select_analysis_set(list(), last), "catlas_rawdata")
  expect_error(select_analysis_set(x, sets[[1L]]), "cannot be restored")
  expect_message(y <- select_analysis_set(x, last), "already holds")
  expect_identical(y, x)
})

test_that("select_analysis_set() says what it did", {
  shared <- skip_without_shared_data()
  sets <- offered_sets(shared)
  last <- sets[[length(sets)]]

  expect_message(select_analysis_set(shared, last), "Selected")
  expect_message(select_analysis_set(shared, sets[[1]]), "not applied")
})
