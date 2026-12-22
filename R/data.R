#' Forward blocking in the modified allergist task, online replication
#'
#' The shared data set of `fba-allergy-online-02`, the pre-registered online
#' replication of three-stage forward blocking (Beesley & Le Pelley, 2011) in
#' the modified allergist task.
#'
#' @format A `catlas_fba_rawdata` object, i.e., a list of four components:
#' \describe{
#'   \item{`meta`}{151 x 12 tibble, one row per participant:
#'     \describe{
#'       \item{`id`}{Character. Random six-digit identifier.}
#'       \item{`batch_id`}{Integer. JATOS batch.}
#'       \item{`data_source`}{Character. `"file"` for the result file
#'         `jspsych-data.json`, `"stream"` for the streamed data.}
#'       \item{`duration_min`}{Numeric. Duration of the run in minutes, for
#'         finished runs only.}
#'       \item{`width`, `height`, `browser`, `browser_version`, `os`,
#'         `vsync_rate`}{Browser data.}
#'       \item{`prior_knowledge`}{Logical. The yes/no answer to the first
#'         debriefing question, asking whether the participant has ever taken
#'         part in a similar experiment.}
#'       \item{`debrief_timed_out`}{Logical. Did the debriefing screen time
#'         out? Can be `TRUE` even with both debriefing answers recorded, in
#'         which case the participant is not excluded by rule 5 (see
#'         `NEWS.md`).}
#'     }
#'   }
#'   \item{`stimuli`}{151 x 37 tibble, one row per participant:
#'     \describe{
#'       \item{`id`}{Character. Random six-digit identifier.}
#'       \item{`A` to `Z`, `alpha`, `beta`}{Character. The chemical name shown
#'         for each abstract cue.}
#'       \item{`o1` to `o4`}{Character. The side effect shown for each outcome.}
#'       \item{`o1_context` to `o4_context`}{Character. The patient each outcome
#'         was coupled with.}
#'     }
#'   }
#'   \item{`trials`}{36,240 x 13 tibble, one row per trial:
#'     \describe{
#'       \item{`id`}{Character. Random six-digit identifier.}
#'       \item{`stage`}{Character. Stage of the experiment. One of `"stage1"`
#'         (elemental learning), `"stage2"` (compound learning), `"stage3"`
#'         (novel learning) or `"test"` (testing).}
#'       \item{`block`}{Integer. Block order within the stage.}
#'       \item{`type`}{Character. Type of the trial. One of `"control"` or
#'         `blocking` in Stages 1 and 2, `"legit"` or `"filler"` in Stage 3, and
#'         always `"test"` in the Test stage.}
#'       \item{`cue1`, `cue2`}{Character. Abstract cue label, matching a cue
#'         column of `$stimuli`. On single-cue trials (Stage 1), `cue2` is
#'         `NA`.}
#'       \item{`cues_reversed`}{Logical. Indicates left-right order of the cues.
#'         If `FALSE`, participant saw `cue1 + cue2`, if `TRUE`, they saw
#'         `cue2 + cue1`. If `NA` (Stage 1 only), participant saw centred
#'         `cue1`.}
#'       \item{`response`}{Character. Raw trial response, matching an outcome
#'         column of `$stimuli`. Takes on values `"o1"` or `"o2"` in Stages 1
#'         and 2, `"o3"` or `"o4"` in Stage 3 and the Test stage. `NA` if the
#'         trial timed out.}
#'       \item{`is_correct`}{Logical. Indicates correct answer in Stages 1 to 3
#'         and answer consistent with blocking in the Test stage.}
#'       \item{`confidence`}{Integer. Confidence rating, in the Test stage only,
#'         ranging from 1 to 10.}
#'       \item{`rt1`, `rt2`}{Numeric. Milliseconds from the start of the trial
#'         to the choice and from the choice to the confidence rating,
#'         respectively.}
#'       \item{`timed_out`}{Logical. Did the trial time out?}
#'     }
#'   }
#'   \item{`provenance`}{A `catlas_provenance` record, see [provenance()].}
#' }
#'
#' @details
#' # Analysis sets
#'
#' The data contain the Full sample analysis set (`"full"`), for which the
#' structural exclusion rules 1 to 3 (declined consent, no jsPsych data,
#' incomplete run) are applied, while rules 4 (learning check) and 5 (prior
#' knowledge) are recorded in the provenance as deferred exclusions, each naming
#' the analysis set it leads to (`"learned"`, `"naive"`). Analysis functions
#' refuse the data set until a set has been chosen via [select_analysis_set()].
#' The Naive set is the registered primary analysis set.
#'
#' # Participant anonymity
#'
#' Age and sex are not shared, nor are the free-text debriefing answers, e-mail
#' addresses or platform identifiers, to ensure participants' anonymity, in line
#' with the informed consent the participants agreed to before participating in
#' the study.
#'
#' # Ethics and licence
#'
#' The experiment and its data handling were approved by the Ethics Committee of
#' the Institute of Psychology of the Czech Academy of Sciences under the file
#' number PSU-1750/Brno/2026. The data set is licensed under CC BY 4.0.
#'
#' @source Collected online through JATOS with the `catlaslab` release
#'   `fba-allergy-online-02` and built by `data-raw/fba-allergy-online-02.R`
#'   on 22 December 2026.
#'
#' @references Beesley, T., & Le Pelley, M. E. (2011). The influence of blocking
#'   on overt attention and associability in human learning. *Journal of
#'   Experimental Psychology: Animal Behavior Processes, 37*(1), 114--120.
#'   \doi{10.1037/a0019526}
#'
#' @examples
#' fba_allergy_online_02
#' print(provenance(fba_allergy_online_02), exclusions = "long")
#' main_set <- select_analysis_set(fba_allergy_online_02, "naive")
"fba_allergy_online_02"
