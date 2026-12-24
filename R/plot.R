# Single-case trajectory plot -- delegates to PhysioAppKit::phase_plot; the only
# domain differences are the MCID target line and an amber intervention palette.

#' Plot a single-case trajectory with phase line, 2-SD band and MCID target
#' @param ep a `rehab_episode`.
#' @param measure primary measure column.
#' @param mcid MCID (distance from the baseline mean to the target line).
#' @param file optional PNG path; if NULL, draws to the current device.
#' @param ylab y-axis label.
#' @param direction improvement direction for the target line.
#' @return (invisibly) the file path, or NULL.
#' @export
#' @examples
#' ep <- simulate_stroke_gait_case()
#' # Use a PNG device for the Japanese title and labels.
#' plot_file <- tempfile(fileext = ".png")
#' plot_trajectory(ep, mcid = 0.16, file = plot_file)
#' stopifnot(file.size(plot_file) > 0)
#' unlink(plot_file)
plot_trajectory <- function(ep, measure = "gait_speed", mcid = 0.16,
                            file = NULL, ylab = NULL,
                            direction = c("increase", "decrease")) {
  direction <- match.arg(direction)
  s <- ep$sessions
  y <- s[[measure]]; x <- s$session
  a_idx <- which(s$phase == "baseline"); b_idx <- which(s$phase == "intervention")
  bmean <- mean(y[a_idx], na.rm = TRUE); bsd <- stats::sd(y[a_idx], na.rm = TRUE)
  PhysioAppKit::phase_plot(
    x, y, a_idx, b_idx, center = bmean, lo = bmean - 2 * bsd, hi = bmean + 2 * bsd,
    thr = if (direction == "decrease") bmean - mcid else bmean + mcid,
    thr_lab = "MCID\u76ee\u6a19",
    ylab = ylab %||% measure,
    main = sprintf("\u5358\u4e00\u4e8b\u4f8b\u30c8\u30e9\u30b8\u30a7\u30af\u30c8\u30ea\uff1a%s\uff08%s\uff09", ep$patient_id, ep$condition),
    a_lab = "\u57fa\u6e96(A)", b_lab = "\u4ecb\u5165(B)",
    b_col = "#d95f0e", b_bg = "#fec44f", file = file)
}
