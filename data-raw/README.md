# data-raw

Scripts that build the package data sets of `{catlasr}` and handle study
administration. The folder is not part of the installed package
(`.Rbuildignore`) and only its R code is tracked here (`.gitignore`): data,
participant identifiers and e-mail addresses never enter this folder. They live
in the private folder named by `CATLAS_PRIVATE_DIR`.

## Scripts and their freeze status

The freeze policy of `{catlasr}` is stated in [`NEWS.md`](../NEWS.md) (section
"Freeze policy" of version 0.0.1). It covers the exported preprocessing
functions and, through the table below, the scripts of this folder that are
named by registrations.

| Script | Purpose | Status | What a change means |
|:---|:---|:---|:---|
| `fba-allergy-online-02.R` | Imports `fba-allergy-online-02`, applies the registered exclusion rules and builds the shared data set `fba_allergy_online_02` | Registered (CATLAS A1), frozen at `v0.0.1` | Any change that can alter a reported number is a deviation, recorded in `NEWS.md` |
| `fba-emails.R` | Exports the participant ID and e-mail pairs of a study, for administration only | Administrative, not frozen | No effect on any reported number |
| `api-record.R` | Records the exported signatures of a release in `inst/api/` | Release tooling, not frozen | No effect on any reported number |

The import of the pilot `fba-allergy-online-01` is documented in the vignette
`vignettes/import-jatos-data.Rmd`, not a script of this folder.

## Before running

Both study scripts need two entries in `.Renviron` (opened, e.g., via
`usethis::edit_r_environ()`):

- `mindprobe_catlas_token`, the JATOS API token;
- `CATLAS_PRIVATE_DIR`, the private folder, outside any git work tree.

## `fba-allergy-online-02.R`

- Set `test_run` in the settings to:
  - `TRUE` to read the experimenter's test batch and write to the study folder
    `fba-allergy-online-02-test/` only;
  - `FALSE` to read the study batch and also write the package data set.
- The script never reads the test stage data; blocking indices are computed in
  the CATLAS analysis notebooks only, after the import is complete.
- It can run repeatedly as data arrive. The participant ID key and the
  debriefing coding file in the study folder grow with every run, so earlier
  IDs and codes stay as they were.
- It stops at exclusion rule 5 (prior knowledge) until every free-text
  debriefing answer in `debrief-coding.csv` is coded, blind to the test data.
  Code the `blocking_naive` column, save the file and run the script again.
- It saves four bundles to the study folder (`data-imported.rds`,
  `data-full.rds`, `data-learned.rds`, `data-naive.rds`) and, for the study
  proper, the Full sample as `data/fba_allergy_online_02.rda`, with rules 4
  and 5 recorded as deferred exclusions.

## `fba-emails.R`

- Set `study` to the study to be exported; the test runs of
  `fba-allergy-online-02` are an entry of their own.
- The script writes `emails.csv` to the study folder in the private folder.
- From `fba-allergy-online-02` on, delete the file once course credit has been
  confirmed (CATLAS A1, M4.5).
