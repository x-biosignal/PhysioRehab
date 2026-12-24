# ---------------------------------------------------------------------------
# The clinician-facing payoff: an auto-drafted, ICF-structured progress note.
#
# The adoption hook is workflow: allied-health staff already have to write a
# progress note every session. If the tool DRAFTS that note -- ICF-structured,
# with the SCED result, MCID verdict, GAS and an honest reasoning summary, all
# traceable -- the measurement and analysis ride along for free. This returns
# Markdown; PhysioReport renders it to the clinic's template.
# ---------------------------------------------------------------------------

#' Draft an ICF-structured progress note from an analysed episode
#'
#' @param ep a `rehab_episode`.
#' @param sced result of [sced_analyze].
#' @param reasoning optional result of [evaluate_hypothesis].
#' @param mcid MCID used (must equal the threshold in `sced`).
#' @param constructs optional list of [new_icf_construct] objects; when supplied,
#'   a cross-modal capacity-vs-performance section is added.
#' @param fall_risk optional result of [fall_risk_from_episode()]; when supplied,
#'   an integrated fall-risk section is added.
#' @return a single Markdown string (also the object printed in the demo).
#' @export
#' @examples
#' ep   <- simulate_stroke_gait_case()
#' sced <- sced_analyze(ep)
#' note <- draft_progress_note(ep, sced)
#' cat(substr(note, 1, 160))
draft_progress_note <- function(ep, sced, reasoning = NULL, mcid = sced$mcid,
                                constructs = NULL, fall_risk = NULL) {
  s <- ep$sessions
  period <- sprintf("%s \u301c %s", min(s$date), max(s$date))
  L <- c()
  add <- function(...) L[[length(L) + 1]] <<- paste0(...)

  add("# \u30ea\u30cf\u30d3\u30ea\u30c6\u30fc\u30b7\u30e7\u30f3\u7d4c\u904e\u8a18\u9332\uff08\u81ea\u52d5\u4e0b\u66f8\u304d\uff09")
  add("")
  add(sprintf("- **\u60a3\u8005**: %s\u3000**\u75c5\u614b**: %s\u3000**\u5358\u4e00\u4e8b\u4f8b\u8a08\u753b**: %s",
              ep$patient_id, ep$condition, ep$design))
  add(sprintf("- **\u8a55\u4fa1\u671f\u9593**: %s\uff08\u5168%d\u56de\uff1a\u57fa\u6e96%d\uff0f\u4ecb\u5165%d\uff09", period,
              nrow(s), sum(s$phase == "baseline"),
              sum(s$phase == "intervention")))
  add("")

  # --- Activity (d): the primary, life-level outcome ---
  add("## \u6d3b\u52d5\uff08ICF d\uff1a\u751f\u6d3b\u30ec\u30d9\u30eb\u306e\u4e3b\u8981\u30a2\u30a6\u30c8\u30ab\u30e0\uff09")
  if (!isTRUE(all.equal(mcid, sced$mcid))) {
    stop("'mcid' must match the threshold used by sced_analyze().")
  }
  speed <- identical(sced$measure, "gait_speed")
  outcome <- if (speed) "\u5feb\u9069\u6b69\u884c\u901f\u5ea6" else sced$measure
  unit <- if (speed) " m/s" else ""
  verdict <- if (is.na(sced$exceeds_mcid)) "\u6e2c\u5b9a\u4e0d\u8db3\uff08\u5224\u5b9a\u4e0d\u80fd\uff09"
             else if (sced$exceeds_mcid) "**MCID\u4ee5\u4e0a\u306e\u6539\u5584**"
             else if (isTRUE(sced$adverse)) "**MCID\u4ee5\u4e0a\u306e\u60aa\u5316**"
             else "\u5909\u5316\u91cf\u306fMCID\u672a\u6e80"
  add(sprintf("- **%s**\uff1a\u57fa\u6e96\u5e73\u5747 %.2f \u2192 \u6700\u65b0 %.2f%s\uff08\u0394%.2f\uff09\u3002%s\u3002",
              outcome, sced$baseline_mean, sced$latest, unit, sced$delta, verdict))
  add(sprintf("- \u5358\u4e00\u4e8b\u4f8b\u52b9\u679c\u91cf **NAP=%.2f\uff08%s\uff09**\u3001Tau=%.2f\u30022SD\u5e2f\u8d85\u3048\u306e\u4ecb\u5165\u70b9 %d/%d\u3002",
              sced$nap, sced$interpretation, sced$tau,
              sced$band_beyond, sced$n_intervention))
  add(sprintf("  \uff08MCID=%.2f%s \u3092\u5224\u5b9a\u57fa\u6e96\u306b\u4f7f\u7528\uff09", mcid, unit))
  for (code in c("d450", "d4500")) {
    ch <- icf_change(ep, code)
    if (!is.null(ch))
      add(sprintf("- %s\uff1a%s \u2192 %s\uff08qualifier %d\u2192%d\uff09", .icf_title(code),
                  icf_qualifier_label(ch$from), icf_qualifier_label(ch$to),
                  ch$from, ch$to))
  }
  add("")

  # --- Cross-modal capacity vs performance (ICF d, two qualifiers) ---
  if (length(constructs)) {
    add("## \u80fd\u529b\u2194\u5b9f\u884c\u306e\u7d71\u5408\uff08ICF d\uff1a\u30af\u30ed\u30b9\u30e2\u30fc\u30c0\u30eb\uff09")
    for (cn in constructs) {
      g <- capacity_performance_gap(cn)
      if (is.na(g$gap)) {
        add(sprintf("- %s\uff1a\u80fd\u529b\u307e\u305f\u306f\u5b9f\u884c\u306e\u6e2c\u5b9a\u304c\u4e0d\u8db3\u3002", .icf_title(g$code)))
        next
      }
      add(sprintf(
        "- %s\uff1a\u80fd\u529b(clinic) qualifier %d \uff0f \u5b9f\u884c(free-living) qualifier %d \u2192 **\u30ae\u30e3\u30c3\u30d7 %+d**\u3002%s",
        .icf_title(g$code), as.integer(g$capacity),
        as.integer(g$performance), as.integer(g$gap), g$interpretation))
    }
    add("")
  }

  # --- Fall risk (integrated multi-domain index) ---
  if (!is.null(fall_risk)) {
    add("## \u8ee2\u5012\u30ea\u30b9\u30af\uff08\u7d71\u5408\u6307\u6a19\uff09")
    for (nm in names(fall_risk$domains)) {
      zz <- fall_risk$z[nm]
      add(sprintf("- %s\uff1a%.4g%s", nm, fall_risk$domains[[nm]],
                  if (is.finite(zz)) sprintf("\uff08z %+.2f\uff09", zz) else ""))
    }
    if (is.na(fall_risk$composite)) {
      add("- **\u7d71\u5408\u30b9\u30b3\u30a2**\uff1a\u672a\u7b97\u51fa\uff08\u5065\u5e38 reference \u672a\u6307\u5b9a\u306e\u305f\u3081\u5404\u30c9\u30e1\u30a4\u30f3\u751f\u5024\u306e\u307f\uff09\u3002")
    } else {
      add(sprintf("- **\u7d71\u5408 z=%.2f\uff08%.0f \u767e\u5206\u4f4d\uff09**\u3002%s", fall_risk$composite,
                  fall_risk$percentile,
                  if (is.na(fall_risk$stratum))
                    "\u30ea\u30b9\u30af\u5c64\u306f\u672a\u8f03\u6b63\uff08\u691c\u8a3c\u6e08 cutpoints \u672a\u6307\u5b9a\uff09\u3002" else
                    sprintf("\u30ea\u30b9\u30af\u5c64\uff1a**%s**\u3002", fall_risk$stratum)))
    }
    add("")
  }

  # --- Body functions (b): the impairment level ---
  add("## \u5fc3\u8eab\u6a5f\u80fd\uff08ICF b\uff1a\u6a5f\u80fd\u969c\u5bb3\u30ec\u30d9\u30eb\uff09")
  for (code in c("b730", "b735", "b770")) {
    ch <- icf_change(ep, code)
    if (is.null(ch)) next
    tag <- if (ch$improved > 0) "\u6539\u5584" else if (ch$improved < 0) "\u60aa\u5316" else "\u4e0d\u5909"
    add(sprintf("- %s\uff1a%s \u2192 %s\uff08%s\uff09", .icf_title(code),
                icf_qualifier_label(ch$from), icf_qualifier_label(ch$to), tag))
  }
  add("")

  # --- Goal attainment ---
  if (length(ep$goals)) {
    add("## \u76ee\u6a19\u9054\u6210\uff08GAS\uff09")
    for (g in ep$goals) {
      col <- paste0("gas_", g$id)
      if (col %in% names(s)) {
        fl <- PhysioAppKit::first_last(s[[col]])
        add(sprintf("- \u300c%s\u300d\uff1aGAS %+d\uff08%s\uff09\u2192 %+d\uff08%s\uff09",
                    g$statement, fl[1], .gas_label(fl[1]),
                    fl[2], .gas_label(fl[2])))
      } else {
        add(sprintf("- \u300c%s\u300d", g$statement))
      }
    }
    add("")
  }

  # --- Clinical reasoning (honest, in-the-loop) ---
  if (!is.null(reasoning)) {
    add("## \u81e8\u5e8a\u63a8\u8ad6\uff08\u4eee\u8aac\u2192\u6839\u62e0\uff09")
    add(sprintf("- **\u4eee\u8aac**\uff1a%s", reasoning$statement))
    add(sprintf("- **\u7dcf\u5408\u5224\u5b9a**\uff1a%s", reasoning$overall))
    for (it in reasoning$items) {
      mark <- if (is.na(it$supported)) "\uff0d" else if (it$supported) "\u25cb" else "\u00d7"
      add(sprintf("  - [%s] %s \u2014 %s", mark, it$claim, it$evidence))
    }
    add("")
  }

  # --- Provenance / defensibility ---
  add("## \u6839\u62e0\u30fb\u8ffd\u8de1\u53ef\u80fd\u6027")
  add(sprintf("- \u624b\u6cd5\uff1aNAP\uff08Parker & Vannest 2009, \u5206\u5e03\u306b\u3088\u3089\u306a\u3044\u5358\u4e00\u4e8b\u4f8b\u52b9\u679c\u91cf\uff09\u30012SD\u5e2f\u3001MCID\u5224\u5b9a\u3002"))
  add(sprintf("- \u30c7\u30fc\u30bf\uff1a%d \u30bb\u30c3\u30b7\u30e7\u30f3\u306e\u5b9f\u6e2c\u5024\u306b\u57fa\u3065\u304f\u3002\u5168\u6570\u5024\u306f\u5404\u30bb\u30c3\u30b7\u30e7\u30f3\u8a18\u9332\u306b\u8ffd\u8de1\u53ef\u80fd\u3002",
              nrow(s)))
  add("- \u203b \u672c\u8a18\u9332\u306f\u4e0b\u66f8\u304d\u3067\u3059\u3002\u6700\u7d42\u5224\u65ad\u306f\u30bb\u30e9\u30d4\u30b9\u30c8\u304c\u884c\u3044\u3001\u5fc5\u8981\u306b\u5fdc\u3058\u3066\u4fee\u6b63\u3057\u3066\u304f\u3060\u3055\u3044\u3002")

  paste(unlist(L), collapse = "\n")
}
