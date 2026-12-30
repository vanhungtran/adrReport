# ggplot2 figure helpers for reports ---------------------------------------

#' Forest plot of a signal metric from \code{\link{signal_detection}}
#'
#' Renders a horizontal forest plot with 95% confidence intervals for a chosen
#' metric (ROR, PRR, IC or EBGM). A vertical reference line is drawn at the
#' null value (1 for ratios, 0 for IC).
#'
#' @param signals Output of \code{\link{signal_detection}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Plot title.
#' @param drug_labels Named vector mapping drug keys to display labels.
#'
#' @return A \code{ggplot} object.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
#' d <- read.csv(demo)
#' sig <- signal_detection(d, c("aspirin", "ibuprofen"), "Gastrointestinal haemorrhage")
#' phv_report_ggplot(sig, "ror")
phv_report_ggplot <- function(signals, metric = c("ror", "prr", "ic", "ebgm"),
                              title = NULL, drug_labels = NULL) {
  metric <- match.arg(metric)
  cols <- switch(metric,
                 ror  = c(pt = "ror", lower = "ror_lower", upper = "ror_upper"),
                 prr  = c(pt = "prr", lower = "prr_lower", upper = "prr_upper"),
                 ic   = c(pt = "ic",  lower = "ic025",     upper = "ic975"),
                 ebgm = c(pt = "ebgm", lower = "eb05",     upper = "eb95"))
  nullv <- if (metric == "ic") 0 else 1
  # ROR/PRR/EBGM are ratio-scale metrics (always positive, log10 axis). IC is
  # already a log2 quantity and can legitimately be zero or negative, so it
  # keeps a linear axis and is never filtered to positive-only values - doing
  # so can otherwise wipe out every row for a narrow comparator background.
  is_log_scale <- metric != "ic"

  d <- signals[, c("drug", cols), drop = FALSE]
  names(d) <- c("drug", "pt", "lower", "upper")
  d <- d[complete.cases(d), , drop = FALSE]
  if (is_log_scale) {
    d <- d[d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  }
  if (nrow(d) == 0) {
    stop("No complete rows", if (is_log_scale) " with positive values",
        " for metric '", metric, "'.")
  }

  if (!is.null(drug_labels)) {
    d$label <- unname(drug_labels[d$drug] %||% d$drug)
  } else {
    d$label <- d$drug
  }
  d$label <- factor(d$label, levels = rev(unique(d$label)))

  p <- ggplot2::ggplot(d, ggplot2::aes(x = pt, y = label)) +
    ggplot2::geom_vline(xintercept = nullv, linetype = 2, colour = "grey50") +
    ggplot2::geom_point(size = 2.6, colour = "#1f77b4") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                           width = 0.18, orientation = "y", colour = "#1f77b4")
  if (is_log_scale) p <- p + ggplot2::scale_x_log10()
  p <- p +
    ggplot2::labs(
      x = toupper(metric), y = NULL,
      title = title %||% paste("Forest plot of", toupper(metric), "by drug")
    ) +
    ggplot2::theme_bw(base_size = 13) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", hjust = 0))
  p
}

#' Bar chart of case counts by drug for the disease of interest
#'
#' @param summary Per-drug summary data.frame with columns \code{drug},
#'   \code{n_total_reports}, \code{n_disease_reports}.
#' @param disease Disease label for the axis title.
#' @return A \code{ggplot} object.
#' @export
phv_count_ggplot <- function(summary, disease = "disease") {
  d <- summary
  if ("drug_category" %in% names(d) && all(nzchar(d$drug_category))) {
    d$label <- paste0(d$drug, " (", d$drug_category, ")")
  } else {
    d$label <- d$drug
  }
  d$label <- factor(d$label, levels = rev(unique(d$label)))
  long <- tidyr::pivot_longer(
    d, cols = c("n_total_reports", "n_disease_reports"),
    names_to = "type", values_to = "count"
  )
  long$type <- factor(long$type,
                      levels = c("n_total_reports", "n_disease_reports"),
                      labels = c("Total reports", paste("Reports:", disease)))

  ggplot2::ggplot(long, ggplot2::aes(x = count, y = label, fill = type)) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.75),
                      width = 0.65) +
    ggplot2::geom_text(ggplot2::aes(label = count),
                       position = ggplot2::position_dodge(width = 0.75),
                       hjust = -0.15, size = 3.2) +
    ggplot2::scale_fill_manual(values = c("#66c2a5", "#fc8d62")) +
    ggplot2::labs(x = "Number of case reports", y = NULL, fill = NULL) +
    ggplot2::theme_bw(base_size = 13) +
    ggplot2::theme(legend.position = "bottom")
}

#' Forest plot comparing signal estimates across sensitivity analyses
#'
#' Visualizes output from \code{\link{phv_sensitivity_analysis}} as a dodged
#' horizontal forest plot across sensitivity definitions (e.g. primary,
#' strict vs expanded indication, serious-only, hospitalization/death, PS vs
#' PS+SS).
#'
#' @param sensitivity Output of \code{\link{phv_sensitivity_analysis}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_sensitivity_ggplot <- function(sensitivity,
                                   metric = c("ror", "prr", "ic", "ebgm"),
                                   title = NULL) {
  metric <- match.arg(metric)
  cols <- switch(metric,
                 ror  = c(pt = "ror", lower = "ror_lower", upper = "ror_upper"),
                 prr  = c(pt = "prr", lower = "prr_lower", upper = "prr_upper"),
                 ic   = c(pt = "ic",  lower = "ic025",     upper = "ic975"),
                 ebgm = c(pt = "ebgm", lower = "eb05",     upper = "eb95"))
  nullv <- if (metric == "ic") 0 else 1
  is_log <- metric != "ic"

  d <- sensitivity[, c("sensitivity", "drug", cols), drop = FALSE]
  names(d) <- c("sensitivity", "drug", "pt", "lower", "upper")
  d <- d[stats::complete.cases(d), , drop = FALSE]
  if (is_log) d <- d[d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No complete rows for sensitivity forest plot (metric = '", metric, "').",
         call. = FALSE)
  }
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$sensitivity <- factor(d$sensitivity, levels = unique(d$sensitivity))

  pd <- ggplot2::position_dodge(width = 0.55)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = pt, y = drug, colour = sensitivity)) +
    ggplot2::geom_vline(xintercept = nullv, linetype = 2, colour = "grey50") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                           width = 0.2, orientation = "y", position = pd) +
    ggplot2::geom_point(size = 2.4, position = pd)
  if (is_log) p <- p + ggplot2::scale_x_log10()
  p +
    ggplot2::labs(
      x = toupper(metric), y = NULL, colour = "Sensitivity",
      title = title %||% paste("Sensitivity analysis:", toupper(metric))
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Calendar-year disproportionality trajectory plot
#'
#' Plots year-by-year signal estimates with 95% confidence intervals from
#' \code{\link{calendar_year_signals}}, with an optional vertical reference
#' line marking a regulatory warning date.
#'
#' @param cal_signals Output of \code{\link{calendar_year_signals}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param warning_date Optional Date or \code{"YYYY-MM-DD"} string drawn as a
#'   dashed vertical reference line.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_calendar_ggplot <- function(cal_signals,
                                metric = c("ror", "prr", "ic", "ebgm"),
                                warning_date = NULL, title = NULL) {
  metric <- match.arg(metric)
  cols <- switch(metric,
                 ror  = c(pt = "ror", lower = "ror_lower", upper = "ror_upper"),
                 prr  = c(pt = "prr", lower = "prr_lower", upper = "prr_upper"),
                 ic   = c(pt = "ic",  lower = "ic025",     upper = "ic975"),
                 ebgm = c(pt = "ebgm", lower = "eb05",     upper = "eb95"))
  nullv <- if (metric == "ic") 0 else 1
  is_log <- metric != "ic"

  d <- cal_signals[, c("report_year", "drug", cols), drop = FALSE]
  names(d) <- c("report_year", "drug", "pt", "lower", "upper")
  d <- d[stats::complete.cases(d), , drop = FALSE]
  if (is_log) d <- d[d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No complete rows for calendar-year plot (metric = '", metric, "').",
         call. = FALSE)
  }

  p <- ggplot2::ggplot(d, ggplot2::aes(x = report_year, y = pt,
                                       colour = drug, group = drug)) +
    ggplot2::geom_hline(yintercept = nullv, linetype = 2, colour = "grey50") +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = lower, ymax = upper),
                           width = 0.15, alpha = 0.75) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_point(size = 2.3) +
    ggplot2::scale_x_continuous(breaks = sort(unique(d$report_year)))

  if (!is.null(warning_date)) {
    wd <- suppressWarnings(as.Date(warning_date))
    if (!is.na(wd)) {
      wy <- as.numeric(format(wd, "%Y")) +
        (as.numeric(format(wd, "%j")) - 1) / 365.25
      p <- p + ggplot2::geom_vline(xintercept = wy, linetype = 3,
                                   colour = "#B63737", linewidth = 0.7)
    }
  }
  if (is_log) p <- p + ggplot2::scale_y_log10()

  p +
    ggplot2::labs(
      x = "Report year", y = toupper(metric), colour = "Drug",
      title = title %||% paste("Calendar-year", toupper(metric), "trend")
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Time-to-onset (TTO) distribution plot
#'
#' Visualizes output from \code{\link{compute_time_to_onset}} either as
#' stacked percentage bars across onset buckets (\code{"0-30"},
#' \code{"31-90"}, \code{"91-365"}, \code{">365"} days) or as boxplots of
#' days to onset.
#'
#' @param tto Output of \code{\link{compute_time_to_onset}}.
#' @param type \code{"buckets"} (default) or \code{"boxplot"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_tto_ggplot <- function(tto, type = c("buckets", "boxplot"), title = NULL) {
  type <- match.arg(type)
  if (type == "buckets") {
    b <- tto$buckets
    if (is.null(b) || nrow(b) == 0) {
      stop("No time-to-onset bucket data available.", call. = FALSE)
    }
    b$onset_bucket <- factor(b$onset_bucket,
                             levels = c("0-30", "31-90", "91-365", ">365"))
    b$drug <- factor(b$drug, levels = rev(unique(b$drug)))
    pal <- c("0-30" = "#103F6F", "31-90" = "#2969B0",
             "91-365" = "#E09F3E", ">365" = "#C8631E")
    ggplot2::ggplot(b, ggplot2::aes(x = pct, y = drug, fill = onset_bucket)) +
      ggplot2::geom_col(position = "stack", width = 0.65) +
      ggplot2::scale_fill_manual(values = pal) +
      ggplot2::labs(
        x = "Cases (%)", y = NULL, fill = "Onset (days)",
        title = title %||% "Time-to-onset distribution by drug"
      ) +
      ggplot2::theme_bw(base_size = 12) +
      ggplot2::theme(legend.position = "bottom",
                     plot.title = ggplot2::element_text(face = "bold"))
  } else {
    cc <- tto$cases
    if (is.null(cc) || nrow(cc) == 0) {
      stop("No case-level time-to-onset data available.", call. = FALSE)
    }
    cc$drug <- factor(cc$drug, levels = rev(unique(cc$drug)))
    ggplot2::ggplot(cc, ggplot2::aes(x = tto_days + 1, y = drug)) +
      ggplot2::geom_boxplot(fill = "#2969B0", alpha = 0.35, outlier.alpha = 0.4) +
      ggplot2::scale_x_log10() +
      ggplot2::labs(
        x = "Days to onset (log10(days + 1))", y = NULL,
        title = title %||% "Time-to-onset (days) by drug"
      ) +
      ggplot2::theme_bw(base_size = 12) +
      ggplot2::theme(plot.title = ggplot2::element_text(face = "bold"))
  }
}

#' Cross-database signal comparison forest plot
#'
#' Visualizes per-database signal estimates with 95% confidence intervals from
#' \code{\link{cross_database_signals}} across FAERS, Canada Vigilance
#' (CVARD), JADER, and EudraVigilance.
#'
#' @param cross_signals Output of \code{\link{cross_database_signals}} (either
#'   the full list or its \code{$signals} data.frame).
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_crossdb_ggplot <- function(cross_signals,
                               metric = c("ror", "prr", "ic", "ebgm"),
                               title = NULL) {
  metric <- match.arg(metric)
  df <- if (is.list(cross_signals) && !is.data.frame(cross_signals) &&
            "signals" %in% names(cross_signals)) {
    cross_signals$signals
  } else {
    cross_signals
  }
  cols <- switch(metric,
                 ror  = c(pt = "ror", lower = "ror_lower", upper = "ror_upper"),
                 prr  = c(pt = "prr", lower = "prr_lower", upper = "prr_upper"),
                 ic   = c(pt = "ic",  lower = "ic025",     upper = "ic975"),
                 ebgm = c(pt = "ebgm", lower = "eb05",     upper = "eb95"))
  nullv <- if (metric == "ic") 0 else 1
  is_log <- metric != "ic"

  d <- df[, c("database", "drug", "event", cols), drop = FALSE]
  names(d) <- c("database", "drug", "event", "pt", "lower", "upper")
  d <- d[stats::complete.cases(d), , drop = FALSE]
  if (is_log) d <- d[d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No complete rows for cross-database forest plot (metric = '", metric, "').",
         call. = FALSE)
  }

  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$database <- factor(d$database, levels = unique(d$database))
  db_pal <- c(
    "FAERS" = "#103F6F",
    "CVARD" = "#009E73",
    "JADER" = "#D95F02",
    "EudraVigilance" = "#7B3294"
  )

  pd <- ggplot2::position_dodge(width = 0.55)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = pt, y = drug, colour = database)) +
    ggplot2::geom_vline(xintercept = nullv, linetype = 2, colour = "grey50") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                           width = 0.2, orientation = "y", position = pd) +
    ggplot2::geom_point(size = 2.5, position = pd) +
    ggplot2::scale_colour_manual(values = db_pal, na.value = "#444444")
  if (is_log) p <- p + ggplot2::scale_x_log10()
  if (length(unique(d$event)) > 1) {
    p <- p + ggplot2::facet_wrap(~ event, scales = "free_x")
  }
  p +
    ggplot2::labs(
      x = toupper(metric), y = NULL, colour = "Database",
      title = title %||% paste("Cross-database comparison:", toupper(metric))
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Forest plot comparing classical (all-drugs) vs. active-comparator ROR
#'
#' Visualizes output from \code{\link{compare_ror_modes}} as a dodged
#' horizontal forest plot contrasting whole-database classical ROR against
#' active-comparator ROR (with 95% CI).
#'
#' @param ror_modes Output of \code{\link{compare_ror_modes}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_ror_modes_ggplot <- function(ror_modes,
                                 metric = c("ror", "prr", "ic", "ebgm"),
                                 title = NULL) {
  metric <- match.arg(metric)
  cols <- switch(metric,
                 ror  = c(pt = "ror", lower = "ror_lower", upper = "ror_upper"),
                 prr  = c(pt = "prr", lower = "prr_lower", upper = "prr_upper"),
                 ic   = c(pt = "ic",  lower = "ic025",     upper = "ic975"),
                 ebgm = c(pt = "ebgm", lower = "eb05",     upper = "eb95"))
  nullv <- if (metric == "ic") 0 else 1
  is_log <- metric != "ic"

  d <- ror_modes[, c("ror_mode", "drug", "event", cols), drop = FALSE]
  names(d) <- c("ror_mode", "drug", "event", "pt", "lower", "upper")
  d <- d[stats::complete.cases(d), , drop = FALSE]
  if (is_log) d <- d[d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No complete rows for ROR mode comparison plot (metric = '", metric, "').",
         call. = FALSE)
  }
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$ror_mode <- factor(d$ror_mode, levels = unique(d$ror_mode))

  pd <- ggplot2::position_dodge(width = 0.5)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = pt, y = drug, colour = ror_mode)) +
    ggplot2::geom_vline(xintercept = nullv, linetype = 2, colour = "grey50") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                           width = 0.18, orientation = "y", position = pd) +
    ggplot2::geom_point(size = 2.5, position = pd) +
    ggplot2::scale_colour_manual(values = c(
      "Classical (all drugs)" = "#103F6F",
      "Active comparator" = "#C8631E"
    ))
  if (is_log) p <- p + ggplot2::scale_x_log10()
  if (length(unique(d$event)) > 1) {
    p <- p + ggplot2::facet_wrap(~ event, scales = "free_x")
  }
  p +
    ggplot2::labs(
      x = toupper(metric), y = NULL, colour = "Background",
      title = title %||% paste("Classical vs. active-comparator", toupper(metric))
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}
