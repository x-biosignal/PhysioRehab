# ---------------------------------------------------------------------------
# Goal-referenced, individualised outcomes.
#
# Rehab targets disability and life-reconstruction, not disease: the unit of
# success is the individual's trajectory toward a PERSONAL goal, not a group
# effect. Goal Attainment Scaling (GAS) encodes that: each goal has a 5-point
# scale from -2 (much less than expected) to +2 (much more than expected),
# with 0 = the expected outcome. GAS makes a personalised goal quantitatively
# trackable without pretending it is a population biomarker.
# ---------------------------------------------------------------------------

#' Define a rehabilitation goal (ICF-linked, GAS-scaled)
#'
#' @param id short identifier, e.g. "G1".
#' @param statement free-text clinical goal (the patient's own words are ideal).
#' @param icf_codes character vector of ICF codes this goal maps to.
#' @param baseline,target numeric baseline and target on the primary measure.
#' @param unit measurement unit, e.g. "m/s".
#' @param gas optional named character vector describing GAS levels
#'   "-2","-1","0","+1","+2".
#' @return an object of class `rehab_goal`.
#' @export
#' @examples
#' # Synthetic, goal-referenced target on a personal measure (not clinical advice).
#' rehab_goal("G1", "Walk 10 m indoors unaided",
#'            icf_codes = c("d450", "d4500"),
#'            baseline = 0.40, target = 0.70, unit = "m/s")
rehab_goal <- function(id, statement, icf_codes, baseline, target, unit,
                       gas = NULL) {
  structure(
    list(id = id, statement = statement, icf_codes = icf_codes,
         baseline = baseline, target = target, unit = unit, gas = gas),
    class = "rehab_goal"
  )
}

.gas_label <- function(level) {
  labs <- c("-2" = "\u4e88\u60f3\u3092\u5927\u304d\u304f\u4e0b\u56de\u308b",
            "-1" = "\u4e88\u60f3\u3092\u3084\u3084\u4e0b\u56de\u308b",
            "0"  = "\u4e88\u60f3\u3069\u304a\u308a\u9054\u6210",
            "1"  = "\u4e88\u60f3\u3092\u3084\u3084\u4e0a\u56de\u308b",
            "2"  = "\u4e88\u60f3\u3092\u5927\u304d\u304f\u4e0a\u56de\u308b")
  out <- labs[as.character(level)]
  out[is.na(out)] <- "\u672a\u8a55\u4fa1"
  unname(out)
}
