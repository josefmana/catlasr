# catlasr (development version)

* **Deviation from the registered workflow of `fba-allergy-online-02`.**  
  In `data-raw/fba-allergy-online-02.R`, rule 5 (`prior_knowledge_reported`)
  no longer excludes participants whose debriefing timed out, if both answers
  were recorded; however, it still excludes participants with a missing answer
  to either question. The time-out was registered as a stand-in for missing
  answers (CATLAS A1, AP1 rule 5 and the handling of missing data), but as of
  13th December 2026, the debriefing of eight participants timed out with both
  answers recorded. The change was decided before any blocking index was
  computed. The rule description recorded in the provenance is amended
  accordingly, so it no longer matches the registered text of rule 5 exactly.

* **Data scripts.**  
  - `data-raw/fba-emails.R` replaces the per-study e-mail exports
    (`fba-allergy-online-01-emails.R`, `fba-allergy-online-02-emails.R`). The
    exported files are unchanged. It does not affect the registered analysis of
    `fba-allergy-online-02`.
  - `data-raw/fba-allergy-online-02.R` saves its four bundles as
    `data-<set>.rds` in the study folder of the private folder
    (`data-imported.rds`, `data-full.rds`, `data-learned.rds`,
    `data-naive.rds`). The bundles are unchanged, except that the collection
    period in their provenance ignores the first record, made before the study
    link was circulated.
  - `data-raw/fba-allergy-online-02.R` builds the shared data set with
    `share_analysis_sets()`, labels the four private bundles with their
    analysis set and the registered primary one (the Naive set), and checks
    that every analysis set selected from the shared data set reproduces its
    private bundle in term of participants, stimuli, shared columns and
    exclusion records. No reported number changes.

* **Provenance.**  
  The provenance validator, run by `build_fba_rawdata()` and
  `validate_fba_rawdata()`, now also checks the fields of a shared data set:
  `analysis_set`, `primary_set` and `deferred_exclusions` (complete records,
  unique exclusion rules and analysis sets, deferred participants present in the
  bundle, counted correctly and named by one rule only). The fields are
  documented under `provenance()`. Bundles without these fields, among them
  every private bundle of `fba-allergy-online-01`, are validated as before.
  The private bundles of `fba-allergy-online-02` carry only `analysis_set` and
  `primary_set`, the change thus does not affect the registered analysis.

* **Analysis sets.**  
  - `share_analysis_sets()` prepares a bundle for sharing. It records in the
    provenance of the bundle which analysis set it contains, the registered
    primary analysis set of its study and, as deferred exclusions copied
    verbatim from nested bundles of the same import, the rules leading to each
    more restricted analysis set. When only labelling a bundle, `primary_set`
    may name a set the bundle does not contain. A new function, so no existing
    output changes.
  - `select_analysis_set()` selects an analysis set of a shared bundle. It
    applies the deferred exclusion rules up to the chosen set, exactly as they
    were recorded at import, drops the rest, and records the set chosen. Called
    without `set`, it lists the sets on offer. A new function, so no existing
    output changes.

  Both functions validate only what they change, i.e., the provenance and, for
  deferred rules, the participants these name, so the warnings already shown
  when a bundle was built are not repeated.

* **Analysis-set gates.**  
  `score_learning()`, `score_blocking()`, `trace_progress()` and
  `record_exclusion()` refuse a data bundle that still contains deferred
  exclusion rules and point to `select_analysis_set()` as a solution. The two
  scoring functions also warn, once per session for each set, when a bundle
  states an analysis set other than the registered primary one. These frozen
  functions change no number: the private bundles do not contain any deferred
  rules and the Naive set does not raise any warning, so the registered analysis
  is not affected.

* **Data.**  
  The package ships `fba_allergy_online_02`, the shared data set of the
  pre-registered replication, built by `data-raw/fba-allergy-online-02.R` from
  the final import of 22nd December 2026. It contains the Full sample (151
  participants) and offers the Learned (109) and Naive (102) sets through
  deferred exclusions, selected with `select_analysis_set()`. It is a new data
  set, so no existing output changes.

* **Tests.**  
  A `testthat` suite starts (#36) with the analysis sets of the shared data
  set. Tests on a shared data set are skipped where it is absent, and never
  compute a blocking index before the registered analysis has run. Every
  data set the package ships must name its analysis set and the primary set
  of its study, record its deferred exclusions in the format compatible with
  `share_analysis_sets()`, pass validation and survive selecting each set
  and sharing them again unchanged.

# catlasr 0.0.1

First pre-release, tagged `v0.0.1` before data collection of
`fba-allergy-online-02`, the pre-registered replication of three-stage forward
blocking (Beesley & Le Pelley, 2011). The pre-registration names this version
and its preprocessing functions, which are frozen from this tag on. The
pre-release contains no data.

## Freeze policy

The preprocessing layer is frozen at `v0.0.1` (#32). It covers every exported
function that imports, validates, excludes or scores data:

* **import:** `pull_jatos_batches()`, `parse_jatos_results()`,
  `repair_jatos_json()`;
* **data bundles:** `build_provenance()`, `build_fba_rawdata()`,
  `validate_fba_rawdata()`, `record_exclusion()`, `provenance()`,
  `extract_meta()`, `extract_stimuli()`, `extract_trials()`, `fba_cues_map()`;
* **personal data:** `update_id_key()`, `write_debrief_coding()`,
  `read_debrief_coding()`, `write_private_rds()`, `write_private_csv()`,
  `read_private_rds()`;
* **learning check:** `score_learning()`, `test_learning()`,
  `screen_learning()`, `aggregate_learning()`;
* **blocking indices:** `score_blocking()`, `index_blocking()`,
  `aggregate_blocking()`.

The plotting functions, `trace_progress()` and the stimulus functions do not
change any reported number and stay outside the freeze.

The exported surface of this version, every exported function and S3 method
with its arguments and defaults, is recorded in `inst/api/v0.0.1.txt`. From
this tag on:

* every change to a frozen function gets an entry in this file stating whether
  it affects the registered analysis of `fba-allergy-online-02`;
* any change that can alter a reported number, including a bug fix, is a
  deviation from the registered analysis and is labelled as such here.

## Contents

* **Import from JATOS.**  
  `pull_jatos_batches()` downloads the results of one or more batches. It reads
  the complete jsPsych data from the result file when the experiment uploaded
  one (`result_file`), falls back on the streamed data otherwise, records the
  source of every study result in `data_source` and reports the trials the file
  recovered (#38). `parse_jatos_results()` and `repair_jatos_json()` turn the
  results into trial tables.

* **Data bundles and provenance.**  
  `build_provenance()` records where the data come from (#26);
  `build_fba_rawdata()` builds and `validate_fba_rawdata()` validates a
  forward-blocking bundle of participant metadata, stimulus mappings and trials,
  checking the trials against the design registry and aborting on imbalanced
  complete runs. Bundles refuse identifying and free-text columns; `sex` and
  `age` are optional, so that shared data sets can leave them out.

* **Exclusions.**  
  `record_exclusion()` removes participants and records the exclusion rule, its
  description and the participants it removed in the provenance. A provenance
  can also carry deferred exclusions, each naming the analysis set it leads to,
  so that a shared data set can hold just one sample from which all analysis
  sets are derived. `print(provenance(x))` lists the rules by name and count;
  `exclusions = "long"` adds their descriptions.

* **Learning check.**  
  `score_learning()`, `test_learning()` (one-sided exact binomial test against
  chance, `alpha = 0.1`), `screen_learning()`, `aggregate_learning()` and
  `plot_learning()`.

* **Blocking indices.**  
  `score_blocking()` scores the test stage, dropping the confidence rating of
  timed-out test trials; `index_blocking()` computes the confidence-weighted
  choice score of Beesley and Le Pelley (2011) and the choice-proportion score
  of Paskewitz and Jones (2020) (#34); `aggregate_blocking()` and
  `plot_blocking()`.

* **Personal data.**  
  `write_private_rds()`, `write_private_csv()` and `read_private_rds()` keep
  personal data in a private folder outside every repository (#16), with one
  subfolder per study and a guard against subfolders that link elsewhere.
  `update_id_key()` replaces platform identifiers with random six-digit
  participant IDs, keeping the key in the private folder.
  `write_debrief_coding()` and `read_debrief_coding()` code the free-text
  debriefing answers blind to the test data (#40).

* **Monitoring.**  
  `trace_progress()` reports how far every participant got, without reading any
  test response.

* **Stimuli.**  
  `catlas_stimulus()`, `render_stimulus()` and `write_stimulus()` compose the
  cue and outcome images of the allergist task.

* **Data scripts.**  
  `data-raw/` holds the import of `fba-allergy-online-02`, which builds the
  shared data set `fba_allergy_online_02` (the Full sample, with the learning
  and prior-knowledge rules deferred; #39), and the e-mail exports of both
  studies. They are not part of the installed package.
