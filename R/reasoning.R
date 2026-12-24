# ---------------------------------------------------------------------------
# Pillar B: hypothesis -> evidence reasoning scaffold.
#
# Rehab reasoning is qualitative and hypothesis-driven. The tool does not
# replace the clinician's judgement; it SCAFFOLDS it: the clinician states an
# expectation ("intervention will push gait speed past MCID and improve ICF
# d450 by >=1"), and the tool reports, item by item, whether the data support
# it -- and, crucially, honestly flags what is NOT supported. This is the same
# discipline as the ecosystem's provenance substrate (grounding claims, catching
# over-claiming / HARKing), turned toward clinical inference.
# ---------------------------------------------------------------------------

#' State a clinical hypothesis about expected change
#'
#' @param statement free-text clinical hypothesis.
#' @param expect_speed_mcid logical: expect the primary measure to exceed MCID.
#' @param expect_icf named integer vector of ICF codes -> minimum expected
#'   qualifier improvement, e.g. `c(d450 = 1, b735 = 1)`.
#' @return an object of class `rehab_hypothesis`.
#' @export
#' @examples
#' rehab_hypothesis("task-oriented training improves gait",
#'                  expect_speed_mcid = TRUE, expect_icf = c(d450 = 1))
rehab_hypothesis <- function(statement, expect_speed_mcid = TRUE,
                             expect_icf = c(d450 = 1)) {
  structure(list(statement = statement,
                 expect_speed_mcid = expect_speed_mcid,
                 expect_icf = expect_icf),
            class = "rehab_hypothesis")
}

#' Evaluate a hypothesis against the episode's evidence
#'
#' @param ep a `rehab_episode`.
#' @param hyp a `rehab_hypothesis`.
#' @param sced the result of [sced_analyze] on the primary measure.
#' @return list(verdict, overall, items) where each item is one checked
#'   expectation with its supported/refuted status and the evidence used.
#' @export
#' @examples
#' ep   <- simulate_stroke_gait_case()
#' hyp  <- rehab_hypothesis("task-oriented training improves gait",
#'                          expect_icf = c(d450 = 1))
#' sced <- sced_analyze(ep)
#' evaluate_hypothesis(ep, hyp, sced)$overall
evaluate_hypothesis <- function(ep, hyp, sced) {
  items <- list()

  if (isTRUE(hyp$expect_speed_mcid)) {
    supported <- sced$exceeds_mcid
    items[[length(items) + 1]] <- list(
      claim = sprintf("%s \u304cMCID(%.2f)\u4ee5\u4e0a\u6539\u5584", sced$measure, sced$mcid),
      supported = supported,
      evidence = if (is.na(supported)) "\u6e2c\u5b9a\u4e0d\u8db3\uff08\u5224\u5b9a\u4e0d\u80fd\uff09" else
        sprintf("\u6539\u5584\u91cf=%.2f %s\uff08\u57fa\u6e96\u5e73\u5747%.2f\u2192\u6700\u65b0%.2f\uff09, NAP=%.2f\uff08%s\uff09",
                sced$signed, if (supported) "\u2265MCID" else "<MCID",
                sced$baseline_mean, sced$latest,
                sced$nap, sced$interpretation)
    )
  }

  for (code in names(hyp$expect_icf)) {
    need <- hyp$expect_icf[[code]]
    ch <- icf_change(ep, code)
    if (is.null(ch)) {
      items[[length(items) + 1]] <- list(
        claim = sprintf("ICF %s \u304c%d\u6bb5\u968e\u4ee5\u4e0a\u6539\u5584", code, need),
        supported = NA, evidence = "\u8a72\u5f53ICF\u306e\u8a18\u9332\u304c2\u56de\u672a\u6e80\uff08\u5224\u5b9a\u4e0d\u80fd\uff09")
    } else {
      supported <- ch$improved >= need
      items[[length(items) + 1]] <- list(
        claim = sprintf("ICF %s \u304c%d\u6bb5\u968e\u4ee5\u4e0a\u6539\u5584", code, need),
        supported = supported,
        evidence = sprintf("qualifier %d\u2192%d\uff08%d\u6bb5\u968e\u6539\u5584\uff09",
                           ch$from, ch$to, ch$improved))
    }
  }

  structure(list(statement = hyp$statement,
                 overall = PhysioAppKit::combine_verdicts(items), items = items),
            class = "rehab_reasoning")
}
