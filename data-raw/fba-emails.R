library(catlasr)
library(dplyr)

# The study (and its folder within the private folder) to export
study <- "fba-allergy-online-02"

# `key` is the name of the ID column of the exported file. If `valid_only` is
# `TRUE`, only the entries marked valid are kept: from `fba-allergy-online-02`
# on, the e-mail screen records every attempt and marks the one that passed
# a validity check (`valid_email`).
studies <- list(
  `fba-allergy-online-01` = list(
    batch_ids = c(
      30206L, # precedes the debriefing variable naming patch
      # (`forward-blocking-replication-online-pre-pilot`)
      30275L, # LABELS
      30832L, # acquaintances
      30829L # family
    ),
    result_file = NULL,
    key = "id",
    valid_only = FALSE
  ),
  `fba-allergy-online-02` = list(
    batch_ids = 34730L, # The LABELS batch
    result_file = "jspsych-data.json",
    key = "id_sr",
    valid_only = TRUE
  ),
  `fba-allergy-online-02-test` = list(
    batch_ids = 34728L, # Test runs of the experimenter
    result_file = "jspsych-data.json",
    key = "id_sr",
    valid_only = TRUE
  )
)

study <- rlang::arg_match0(study, names(studies))
settings <- studies[[study]]

results <-
  pull_jatos_batches(
    url = "https://jatos.mindprobe.eu",
    batch_ids = settings$batch_ids,
    token = Sys.getenv("mindprobe_catlas_token"),
    result_file = settings$result_file
  ) |>
  parse_jatos_results()

# The e-mail screen repeats until the entry is valid. Consequently, the last
# entry is the one that counts. Builds that skip the screen (English-language
# runs of `fba-allergy-online-01` from 18 June 2026 on) have no `email` column
# at all, so `email_entry()` returns `NA` for them.
email_entry <- function(trials, valid_only) {
  needed <- c("email", if (valid_only) "valid_email")
  if (!all(needed %in% names(trials))) {
    return(NA_character_)
  }
  keep <- trials$trial_type %in% "email-collection" & !is.na(trials$email)
  if (valid_only) {
    keep <- keep & trials$valid_email %in% TRUE
  }
  entries <- trials$email[keep]
  if (length(entries) == 0L) {
    NA_character_
  } else {
    entries[[length(entries)]]
  }
}

emails <-
  results |>
  filter(has_data) |>
  mutate(
    email = vapply(
      jspsych,
      email_entry,
      character(1L),
      valid_only = settings$valid_only
    )
  ) |>
  select(all_of(c(settings$key, "email"))) |>
  # "x" is the anonymous-participation answer
  filter(!is.na(email), email != "x")

# E-mail addresses serve administration only (contacting participants, course
# credit), never analysis. Consequently, they stay out of the data and any
# repository; `write_private_csv()` refuses any folder inside a git work tree.
path <- write_private_csv(
  emails,
  file = file.path(study, "emails.csv"),
  overwrite = TRUE
)

cli::cli_alert_success(
  "Wrote {nrow(emails)} ID/e-mail pair{?s} to {.path {path}}."
)
