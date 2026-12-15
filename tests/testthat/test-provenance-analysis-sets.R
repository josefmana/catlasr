test_that("the shared data set passes validation", {
  shared <- skip_without_shared_data()
  expect_no_error(
    suppressWarnings(validate_fba_rawdata(shared, silence = TRUE))
  )
})

test_that("malformed analysis-set fields abort validation", {
  shared <- skip_without_shared_data()
  check <- function(x) suppressWarnings(validate_fba_rawdata(x, silence = TRUE))

  x <- shared
  x$provenance$analysis_set <- NULL
  expect_error(check(x), "analysis_set")

  x <- shared
  x$provenance$primary_set <- "no-such-set"
  expect_error(check(x), "primary_set")

  x <- shared
  x$provenance$deferred_exclusions[[1]]$set <- NULL
  expect_error(check(x), "incomplete")

  x <- shared
  x$provenance$deferred_exclusions[[1]]$n <- -1
  expect_error(check(x), "malformed")
})

test_that("deferred rules must name participants of the bundle", {
  shared <- skip_without_shared_data()
  check <- function(x) suppressWarnings(validate_fba_rawdata(x, silence = TRUE))
  deferred <- provenance(shared)$deferred_exclusions

  x <- shared
  x$provenance$deferred_exclusions[[1]]$ids <- c(deferred[[1]]$ids, "absent")
  expect_error(check(x), "not present")

  x <- shared
  x$provenance$deferred_exclusions[[1]]$n <- deferred[[1]]$n + 1L
  expect_error(check(x), "miscounts")

  skip_if(length(deferred) < 2L)
  x <- shared
  repeated <- deferred[[1]]$ids[[1]]
  x$provenance$deferred_exclusions[[2]]$ids <- c(deferred[[2]]$ids, repeated)
  x$provenance$deferred_exclusions[[2]]$n <- deferred[[2]]$n + 1L
  expect_error(check(x), "one deferred rule only")
})
