#' The exclusion records leading through a chain of nested bundles
#'
#' @param x A `catlas_rawdata` object that is the least restricted bundle.
#' @param sets Named list of `catlas_rawdata` objects, from the least to the
#'   most restricted.
#' @param first Character(1). The analysis set of `x`, for messages.
#' @param call Environment for error reporting.
#'
#' @returns A list of exclusion records, one per bundle in `sets`, each with
#'   `set` added.
#'
#' @noRd
.nested_exclusions <- function(x, sets, first, call = rlang::caller_env()) {
  other <- c(
    "exclusions",
    "analysis_set",
    "primary_set",
    "deferred_exclusions"
  )
  core <- function(p) unclass(p)[setdiff(names(p), other)]

  deferred <- list()
  previous <- x
  previous_set <- first

  for (set in names(sets)) {
    b <- sets[[set]]

    if (!identical(class(b), class(x))) {
      cli::cli_abort(c(
              "Bundle {.val {set}} must be of the same class as `x`.",
        "x" = "Received {.cls {class(b)}}, expected {.cls {class(x)}}."
      ), call = call)
    }

    if (!identical(core(provenance(b)), core(provenance(x)))) {
      cli::cli_abort(c(
              "Bundle {.val {set}} does not come from the same import as `x`.",
        "i" = paste(
          "Their provenance records must be identical apart from the",
          "exclusion and analysis-set fields."
        )
      ), call = call)
    }

    before <- provenance(previous)$exclusions
    after <- provenance(b)$exclusions
    k <- length(before)
    if (length(after) != k + 1L || !identical(after[seq_len(k)], before)) {
      cli::cli_abort(c(
        paste(
          "Bundle {.val {set}} must repeat the exclusion rules of",
          "{.val {previous_set}} and add exactly one."
        ),
        "x" = paste(
          "{.val {previous_set}} has {k} rule{?s}, {.val {set}} has",
          "{length(after)}."
        )
      ), call = call)
    }

    rule <- after[[k + 1L]]

    previous_ids <- as.character(previous$meta$id)
    current_ids <- as.character(b$meta$id)
    named_ids <- intersect(rule$ids, previous_ids)

    current_in_previous <- current_ids %in% previous_ids
    to_be_dropped <- setdiff(previous_ids, current_ids)
    if (!all(current_in_previous) || !setequal(to_be_dropped, named_ids)) {
      cli::cli_abort(c(
        paste(
          "Rule {.val {rule$rule}} must account for exactly the participants",
          "missing from {.val {set}}."
        ),
        "i" = "Derive each bundle from the last with {.fn record_exclusion}."
      ), call = call)
    }

    deferred[[length(deferred) + 1L]] <- c(rule, list(set = set))
    previous <- b
    previous_set <- set
  }

  deferred
}


#' Validate a raw-data bundle with the validator of its class
#'
#' @param x A `catlas_rawdata` object.
#' @param call Environment for error reporting.
#'
#' @returns `x` invisibly on success, otherwise an informative error.
#'
#' @noRd
.validate_rawdata_by_class <- function(x, call = rlang::caller_env()) {
  if (inherits(x, "catlas_fba_rawdata")) {
    validate_catlas_fba_rawdata(x, call = call)
  } else {
    validate_catlas_rawdata(x, call = call)
  }
}


#' Prepare a raw-data bundle for sharing, with its component analysis sets
#'
#' Records in the provenance of `x` the analysis set `x` contains, the
#' registered primary analysis set of its study and, as deferred exclusions, the
#' exclusion rules leading from `x` to each more restricted analysis set given
#' in `...`. Users of the shared bundle then choose an analysis set with
#' `select_analysis_set()`, which applies the deferred rules exactly as they
#' were applied at import.
#'
#' @param x A `catlas_rawdata` object: the bundle to share, e.g. the Full
#'   sample.
#' @param ... Named `catlas_rawdata` objects: the analysis sets `x` offers,
#'   from the least to the most restricted. Each object must be named by the
#'   analysis set it contains, e.g. `learned = fba_learned, naive = fba_naive`.
#'   Leave empty to only label `x` with its analysis set and the primary set.
#' @param analysis_set Character(1). The analysis set `x` represents in its
#'   current form, e.g. `"full"`.
#' @param primary_set Character(1). The registered primary analysis set of the
#'   study: `analysis_set` or one of the names in `...`.
#'
#' @returns `x`, validated, with `analysis_set`, `primary_set` and, if `...`
#'   is not empty, `deferred_exclusions` recorded in its provenance.
#'
#' @details
#' ## Nested bundles
#'
#' The data bundles must be nested. In other words, each bundle comes from the
#' same import as `x` (identical provenance apart from the exclusion and
#' analysis-set fields), repeats the exclusion rules of the bundle before it and
#' adds exactly one rule, which accounts for exactly the participants missing
#' from it. The function aborts otherwise.
#'
#' ## Deferred exclusion records
#'
#' Each added rule is copied verbatim from the provenance of its bundle,
#' including the time it was applied. The rule gains a `set` component, which is
#' the analysis set it leads to. Selecting an analysis set from the shared
#' bundle therefore leads to the same exclusion records as the bundle it was
#' built from.
#'
#' @seealso [provenance()], [record_exclusion()]
#'
#' @export
share_analysis_sets <- function(x, ..., analysis_set, primary_set) {
  if (!is_catlas_rawdata(x)) {
    cli::cli_abort("`x` must be a {.cls catlas_rawdata} object.")
  }

  if (missing(analysis_set) || !.is_label(analysis_set)) {
    cli::cli_abort(c(
            "`analysis_set` must be a single non-empty string.",
      "i" = "Name the analysis set that can be found in `x`, e.g. {.val full}."
    ))
  }
  if (missing(primary_set) || !.is_label(primary_set)) {
    cli::cli_abort(c(
            "`primary_set` must be a single non-empty string.",
      "i" = "Name the registered primary analysis set of the study."
    ))
  }

  sets <- list(...)
  set_labels <- names(sets)
  if (length(sets) > 0L && (is.null(set_labels) || !all(nzchar(set_labels)))) {
    cli::cli_abort(c(
            "Every bundle in `...` must be named by its analysis set.",
      "i" = "E.g. {.code learned = fba_learned, naive = fba_naive}."
    ))
  }

  on_offer <- c(analysis_set, set_labels)
  if (anyDuplicated(on_offer) > 0L) {
    cli::cli_abort(c(
            "Analysis set names must be unique.",
      "x" = "Received: {.val {on_offer}}."
    ))
  }
  if (!primary_set %in% on_offer) {
    cli::cli_abort(c(
            "`primary_set` must be among the analysis sets on offer.",
      "x" = "Primary set {.val {primary_set}}.",
      "x" = "Sets on offer: {.val {on_offer}}."
    ))
  }

  prov <- provenance(x)
  if (!is.null(prov[["deferred_exclusions"]])) {
    cli::cli_abort(c(
            "`x` already offers deferred analysis sets.",
      "i" = "Share the bundle the deferred rules come from instead."
    ))
  }
  if (!is.null(prov[["analysis_set"]]) &&
      !identical(prov[["analysis_set"]], analysis_set)) {
    cli::cli_abort(c(
            "`x` is already labelled as another analysis set.",
      "x" = "Labelled {.val {prov$analysis_set}}, not {.val {analysis_set}}."
    ))
  }

  deferred <- .nested_exclusions(x, sets, first = analysis_set)

  prov$analysis_set <- analysis_set
  prov$primary_set <- primary_set
  prov$deferred_exclusions <- if (length(deferred) > 0L) deferred

  x$provenance <- prov
  x <- .validate_rawdata_by_class(x)

  bullets <- vapply(deferred, \(e) {
    cli::format_inline(
      "{.val {e$set}}: rule {.val {e$rule}} excludes {e$n} participant{?s}."
    )
  }, character(1L))

  cli::cli_inform(c(
    "v" = paste(
      "{.val {prov$study}} is shared as the {.val {analysis_set}} set",
      "({nrow(x$meta)} participant{?s}), with {.val {primary_set}} as the",
      "primary analysis set."
    ),
    if (length(bullets) > 0L) {
      c(
        "i" = "Deferred exclusion rules, in the order applied:",
        rlang::set_names(bullets, rep("*", length(bullets)))
      )
    } else {
      c("i" = "No analysis set deferred.")
    }
  ))

  x
}
