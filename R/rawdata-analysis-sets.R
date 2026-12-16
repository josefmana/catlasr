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


#' Validate what a change of analysis set touches
#'
#' Sharing a bundle changes only its provenance and selecting an analysis set
#' removes participants through [record_exclusion()], keeping the components
#' aligned. Both are therefore checked by the provenance validator and by the
#' check of the participants named by deferred rules, not by every validator of
#' the bundle, whose warnings were already shown previously, when it was built.
#'
#' @param x A `catlas_rawdata` object.
#' @param call Environment for error reporting.
#'
#' @returns `x` invisibly on success, otherwise an informative error.
#'
#' @noRd
.validate_analysis_set_change <- function(x, call = rlang::caller_env()) {
  validate_catlas_provenance(provenance(x), call = call)
  .validate_deferred_ids(x, call = call)
  invisible(x)
}


#' Describe the analysis sets a shared bundle offers
#'
#' @param x A `catlas_rawdata` object with deferred exclusions.
#'
#' @returns A named character vector of `cli` bullets, one per analysis set,
#'   with its participant count and the rule leading to it.
#'
#' @noRd
.sets_on_offer <- function(x) {
  prov <- provenance(x)
  deferred_exclusions <- prov[["deferred_exclusions"]]
  primary_set <- prov[["primary_set"]]
  n <- nrow(x$meta)

  tag <- function(s) if (identical(s, primary_set)) " (primary)" else ""

  lines <- cli::format_inline(
    "{.val {prov$analysis_set}}{tag(prov$analysis_set)}: as shared,",
    " {n} participant{?s}."
  )
  for (e in deferred_exclusions) {
    n <- n - e$n
    lines <- c(lines, cli::format_inline(
      "{.val {e$set}}{tag(e$set)}: after {.val {e$rule}},",
      " {n} participant{?s}."
    ))
  }

  c(
    "i" = "Analysis sets on offer:",
    rlang::set_names(lines, rep("*", length(lines)))
  )
}


#' Prepare a raw-data bundle for sharing, with its component analysis sets
#'
#' Records in the provenance of `x` the analysis set `x` contains, the
#' registered primary analysis set of its study and, as deferred exclusions, the
#' exclusion rules leading from `x` to each more restricted analysis set given
#' in `...`. Users of the shared bundle then choose an analysis set with
#' [select_analysis_set()], which applies the deferred rules exactly as they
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
#'   study: `analysis_set` or one of the names in `...`. When `...` is empty,
#'   i.e., when `x` is only labelled, it may name a set not included in `x`,
#'   e.g. for a private Learned bundle of a study whose primary set is the
#'   Naive set.
#'
#' @returns `x` with `analysis_set`, `primary_set` and, if `...` is not
#'   empty, `deferred_exclusions` recorded in its provenance, which is then
#'   validated.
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
#' @seealso [select_analysis_set()], [provenance()], [record_exclusion()]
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
  if (length(sets) > 0L && !primary_set %in% on_offer) {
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
  x <- .validate_analysis_set_change(x)

  bullets <- vapply(deferred, \(e) {
    cli::format_inline(
      "{.val {e$set}}: rule {.val {e$rule}} excludes {e$n} participant{?s}."
    )
  }, character(1L))

  action <- if (length(bullets) > 0L) "is shared as" else "is labelled as"
  cli::cli_inform(c(
    "v" = paste(
      "{.val {prov$study}} {action} the {.val {analysis_set}} set",
      "({nrow(x$meta)} participant{?s}), with {.val {primary_set}} as the",
      "primary analysis set."
    ),
    if (length(bullets) > 0L) {
      c(
        "i" = "Deferred exclusion rules, in the order applied:",
        rlang::set_names(bullets, rep("*", length(bullets)))
      )
    }
  ))

  x
}


#' Select an analysis set out of a shared raw-data bundle
#'
#' A shared bundle comprises its least restricted analysis set, e.g. the Full
#' sample, and records the exclusion rules leading to the other, more
#' restricted, analysis sets as deferred exclusions (see
#' [share_analysis_sets()]). This function applies the deferred rules, in their
#' order, up to the one leading to the selected `set`, drops the rules beyond it
#' and records `set` as the analysis set of the result.
#'
#' @param x A `catlas_rawdata` object with deferred exclusions, e.g. a data
#'   set shipped with the package.
#' @param set Character(1). The analysis set to select. There is no default.
#'   Called without `set`, the function lists the analysis sets that are on
#'   offer.
#'
#' @returns `x` reduced to the selected `set`, with its provenance validated.
#'   The rules applied are appended to `provenance(x)$exclusions` exactly as
#'   they were recorded at import. `analysis_set` names `set` and all deferred
#'   exclusions are dropped.
#'
#' @details
#' Selecting the analysis set the bundle currently holds (i.e., its
#' `analysis_set`) drops its deferred rules without applying any of them. A
#' bundle without deferred exclusions is returned unchanged if the selected
#' `set` is the analysis set it is labelled with; any other `set` aborts, as the
#' participants of a less restricted set cannot be restored in such a situation.
#'
#' @seealso [share_analysis_sets()], [provenance()]
#'
#' @examplesIf exists("fba_allergy_online_02")
#' naive <- select_analysis_set(fba_allergy_online_02, "naive")
#' provenance(naive)
#'
#' @export
select_analysis_set <- function(x, set) {
  if (!is_catlas_rawdata(x)) {
    cli::cli_abort("`x` must be a {.cls catlas_rawdata} object.")
  }

  prov <- provenance(x)
  current_set <- prov[["analysis_set"]]
  deferred_exclusions <- prov[["deferred_exclusions"]]
  on_offer <- c(
    current_set,
    vapply(deferred_exclusions, \(e) e$set, character(1L))
  )

  if (missing(set)) {
    cli::cli_abort(c(
      "Choose an analysis set with `set`.",
      .sets_on_offer(x)
    ))
  }
  if (!.is_label(set)) {
    cli::cli_abort("`set` must be a single non-empty string.")
  }

  if (length(deferred_exclusions) == 0L) {
    if (identical(current_set, set)) {
      cli::cli_inform(c(
        "i" = "The bundle already holds the {.val {set}} set; nothing applied."
      ))
      return(x)
    }
    cli::cli_abort(c(
            "The bundle offers no analysis set to select.",
      "x" = if (is.null(current_set)) {
        "It holds an unlabelled analysis set and no deferred exclusions."
      } else {
        "It holds the {.val {current_set}} set and no deferred exclusions."
      },
      "i" = "Participants excluded from a bundle cannot be restored."
    ))
  }

  if (!set %in% on_offer) {
    cli::cli_abort(c(
      "The bundle does not offer the {.val {set}} set.",
      .sets_on_offer(x)
    ))
  }

  k <- match(set, on_offer) - 1L
  x$provenance$deferred_exclusions <- NULL
  for (e in deferred_exclusions[seq_len(k)]) {
    x <- record_exclusion(
      x,
      rule = e$rule,
      description = e$description,
      ids = e$ids
    )
    last <- length(x$provenance$exclusions)
    x$provenance$exclusions[[last]]$applied_at <- e$applied_at
  }
  x$provenance$analysis_set <- set
  x <- .validate_analysis_set_change(x)

  applied <- vapply(deferred_exclusions[seq_len(k)], \(e) {
    cli::format_inline(
      "Applied {.val {e$rule}}: {e$n} participant{?s} excluded."
    )
  }, character(1L))

  beyond <- deferred_exclusions[seq_along(deferred_exclusions) > k]
  dropped <- vapply(beyond, \(e) e$rule, character(1L))
  primary <- prov[["primary_set"]]

  cli::cli_inform(c(
    "v" = paste(
      "Selected the {.val {set}} set of {.val {prov$study}}:",
      "{nrow(x$meta)} participant{?s}."
    ),
    rlang::set_names(applied, rep("*", length(applied))),
    if (length(dropped) > 0L) {
      c("i" = "Deferred rules not applied, now dropped: {.val {dropped}}.")
    },
    if (!is.null(primary) && !identical(primary, set)) {
      c("!" = "The registered primary analysis set is {.val {primary}}.")
    }
  ))

  x
}


#' Refuse a data bundle containing deferred exclusions and flag a secondary set
#'
#' Called at the start of every function that takes a raw-data bundle. A bundle
#' that still contains deferred exclusion rules, e.g. a shared data set, is
#' refused until an analysis set is chosen via [select_analysis_set()]. With
#' `secondary = TRUE`, a bundle with an `analysis_set` other than the registered
#' `primary_set` of its study results into a warning. Warnings happen once per
#' session for each study and data set.
#'
#' @param x A `catlas_rawdata` object.
#' @param secondary Logical(1). Warn about an analysis set that is not the
#'   primary one?
#' @param call Environment for error reporting.
#'
#' @returns `x` invisibly, unless it holds deferred exclusions.
#'
#' @noRd
.check_analysis_set <- function(
    x,
    secondary = TRUE,
    call = rlang::caller_env()
) {
  prov <- provenance(x)

  if (length(prov[["deferred_exclusions"]]) > 0L) {
    cli::cli_abort(c(
            "The data bundle still contains deferred exclusion rules.",
      "i" = "Choose an analysis set with {.fn select_analysis_set} first.",
      .sets_on_offer(x)
    ), call = call)
  }

  set <- prov[["analysis_set"]]
  primary_set <- prov[["primary_set"]]
  identical_sets <- identical(set, primary_set)
  if (secondary && !is.null(set) && !is.null(primary_set) && !identical_sets) {
    cli::cli_warn(
      c(
        "The {.val {set}} set is not the primary analysis set.",
        "i" = paste(
          "The registered primary analysis set of {.val {prov$study}} is",
          "{.val {primary_set}}; results from the {.val {set}} set are",
          "secondary."
        )
      ),
      .frequency = "once",
      .frequency_id = paste("catlasr_secondary_set", prov$study, set),
      call = call
    )
  }

  invisible(x)
}
