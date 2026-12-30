# Extended pharmacovigilance figure gallery --------------------------------
# General-purpose ggplot2 implementations of all publication figure families
# from the multi-database pharmacovigilance analysis workflow.

#' Cross-database ROR heatmap
#'
#' Diverging log2-metric tile heatmap across databases (\code{FAERS},
#' \code{CVARD}, \code{JADER}, \code{EudraVigilance}) and drugs (faceted by
#' event when multiple events are present), with numeric labels and
#' significance markers (\code{*}).
#'
#' @param cross_signals Output of \code{\link{cross_database_signals}} (full
#'   list or \code{$signals} data.frame).
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_crossdb_heatmap_ggplot <- function(cross_signals,
                                       metric = c("ror", "prr", "ic", "ebgm"),
                                       title = NULL) {
  metric <- match.arg(metric)
  df <- if (is.list(cross_signals) && !is.data.frame(cross_signals) &&
            "signals" %in% names(cross_signals)) {
    cross_signals$signals
  } else {
    cross_signals
  }
  val_col <- metric
  if (!all(c("database", "drug", "event", val_col) %in% names(df))) {
    stop("Missing required columns for cross-database heatmap.", call. = FALSE)
  }
  d <- df[, intersect(c("database", "drug", "event", val_col, "a", "signal"), names(df)),
          drop = FALSE]
  d$val <- as.numeric(d[[val_col]])
  d <- d[!is.na(d$val) & is.finite(d$val), , drop = FALSE]
  if (metric != "ic") d <- d[d$val > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No valid rows for cross-database heatmap.", call. = FALSE)
  }

  d$fill_val <- if (metric == "ic") d$val else log2(d$val)
  d$fill_val <- pmax(pmin(d$fill_val, 4), -4)
  sig_mark <- if ("signal" %in% names(d)) ifelse(isTRUE_vec(d$signal), "*", "") else ""
  d$lbl <- sprintf("%.2f%s", d$val, sig_mark)
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$database <- factor(d$database, levels = unique(d$database))

  p <- ggplot2::ggplot(d, ggplot2::aes(x = database, y = drug, fill = fill_val)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = lbl), size = 3.2, colour = "#111111") +
    ggplot2::scale_fill_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = 0, limits = c(-4, 4),
      name = if (metric == "ic") "IC" else paste0("log2(", toupper(metric), ")")
    )
  if (length(unique(d$event)) > 1) {
    p <- p + ggplot2::facet_wrap(~ event, scales = "free_y")
  }
  p +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% paste("Cross-database", toupper(metric), "heatmap"),
      subtitle = "Asterisk (*) indicates a statistically flagged signal"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 20, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold")
    )
}

#' Cross-database signal concordance tile plot
#'
#' Visualizes per-database signal direction (\code{"Elevated"},
#' \code{"Reduced"}, \code{"Null / NA"}) and overall concordance across
#' registries from \code{\link{cross_database_signals}}.
#'
#' @param cross_signals Output of \code{\link{cross_database_signals}}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_concordance_ggplot <- function(cross_signals, title = NULL) {
  df <- if (is.list(cross_signals) && !is.data.frame(cross_signals) &&
            "signals" %in% names(cross_signals)) {
    cross_signals$signals
  } else {
    cross_signals
  }
  if (is.null(df) || nrow(df) == 0) {
    stop("No cross-database signal rows available for concordance plot.", call. = FALSE)
  }
  d <- df
  d$direction <- ifelse(
    !is.na(d$ror_lower) & d$ror_lower > 1, "Elevated (LCL > 1)",
    ifelse(!is.na(d$ror_upper) & d$ror_upper < 1, "Reduced (UCL < 1)", "Null / insufficient")
  )
  d$sym <- ifelse(d$direction == "Elevated (LCL > 1)", "+",
           ifelse(d$direction == "Reduced (UCL < 1)", "-", "."))
  d$pair <- paste0(d$drug, " : ", d$event)
  d$pair <- factor(d$pair, levels = rev(unique(d$pair)))
  d$database <- factor(d$database, levels = unique(d$database))

  pal <- c(
    "Elevated (LCL > 1)" = "#C44536",
    "Reduced (UCL < 1)"  = "#2B8CBE",
    "Null / insufficient" = "#E2E6EA"
  )

  ggplot2::ggplot(d, ggplot2::aes(x = database, y = pair, fill = direction)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.7) +
    ggplot2::geom_text(ggplot2::aes(label = sym), size = 4.2, fontface = "bold") +
    ggplot2::scale_fill_manual(values = pal, name = "Signal direction") +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% "Cross-database signal concordance",
      subtitle = "+ elevated (95% CI > 1), - reduced (95% CI < 1), . null/insufficient"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 20, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold")
    )
}

#' Adjustment-shift dumbbell plot (Crude ROR -> Covariate-adjusted ROR)
#'
#' Displays the directional shift from crude ROR to covariate-adjusted ROR on
#' a log10 scale for each drug-event pair from
#' \code{\link{adjusted_signal_detection}}, highlighting whether covariate
#' adjustment attenuated or amplified the reporting odds ratio.
#'
#' @param adj_signals Output of \code{\link{adjusted_signal_detection}}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_adjustment_shift_ggplot <- function(adj_signals, title = NULL) {
  d <- adj_signals
  d <- d[is.finite(d$crude_ror) & is.finite(d$adj_ror) &
           d$crude_ror > 0 & d$adj_ror > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No complete positive crude/adjusted ROR pairs for shift plot.", call. = FALSE)
  }
  d$shift_dir <- ifelse(
    abs(log(d$adj_ror / d$crude_ror)) < 0.05, "Minimal (<5%)",
    ifelse(d$adj_ror < d$crude_ror, "Attenuated", "Amplified")
  )
  d$label <- if (length(unique(d$event)) > 1) {
    paste0(d$drug, " (", d$event, ")")
  } else {
    d$drug
  }
  d$label <- factor(d$label, levels = rev(unique(d$label)))

  pal <- c("Attenuated" = "#2B8CBE", "Amplified" = "#C44536", "Minimal (<5%)" = "#6C757D")

  ggplot2::ggplot(d, ggplot2::aes(y = label)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "grey55") +
    ggplot2::geom_segment(
      ggplot2::aes(x = crude_ror, xend = adj_ror, yend = label, colour = shift_dir),
      linewidth = 1.1,
      arrow = grid::arrow(length = grid::unit(0.18, "cm"), type = "closed")
    ) +
    ggplot2::geom_point(ggplot2::aes(x = crude_ror), size = 2.8, colour = "#7A8B99") +
    ggplot2::geom_point(ggplot2::aes(x = adj_ror, colour = shift_dir), size = 3.0) +
    ggplot2::scale_x_log10() +
    ggplot2::scale_colour_manual(values = pal, name = "Adjustment shift") +
    ggplot2::labs(
      x = "Reporting Odds Ratio (log scale; grey = crude, arrow = adjusted)",
      y = NULL,
      title = title %||% "Covariate adjustment shift (crude -> adjusted ROR)"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Pharmacovigilance volcano plot (log2 ROR vs -log10 p-value)
#'
#' Plots effect size (\code{log2(ROR)} or \code{log2(PRR)}) against
#' statistical strength (\code{-log10(p)}), sized by case count \code{a} and
#' coloured by signal status, labelling top hits.
#'
#' @param signals Output of \code{\link{signal_detection}} or
#'   \code{\link{signal_detection_groups}}.
#' @param metric \code{"ror"} (default) or \code{"prr"}.
#' @param p_thresh Significance threshold drawn as a horizontal dashed line
#'   (default \code{0.05}).
#' @param ror_thresh Ratio threshold drawn as a vertical dashed line (default
#'   \code{2}).
#' @param top_n Number of top signals to label (default \code{10}).
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_volcano_ggplot <- function(signals, metric = c("ror", "prr"),
                               p_thresh = 0.05, ror_thresh = 2,
                               top_n = 10, title = NULL) {
  metric <- match.arg(metric)
  p_col <- paste0(metric, "_p")
  if (!all(c(metric, p_col, "a") %in% names(signals))) {
    stop("Signals table must contain '", metric, "', '", p_col, "', and 'a'.",
         call. = FALSE)
  }
  d <- signals
  d$ratio <- as.numeric(d[[metric]])
  d$pval  <- as.numeric(d[[p_col]])
  d <- d[is.finite(d$ratio) & d$ratio > 0 & is.finite(d$pval), , drop = FALSE]
  if (nrow(d) == 0) stop("No complete rows for volcano plot.", call. = FALSE)

  d$log2_r <- log2(d$ratio)
  d$neg_log10_p <- -log10(pmax(d$pval, 1e-300))
  d$status <- ifelse(
    d$ratio >= ror_thresh & d$pval < p_thresh, "Elevated signal",
    ifelse(d$ratio <= (1 / ror_thresh) & d$pval < p_thresh, "Reduced", "Not flagged")
  )
  d$pair_lbl <- paste0(d$drug, " / ", d$event)
  ord <- order(-d$neg_log10_p, -abs(d$log2_r))
  top_idx <- ord[seq_len(min(top_n, nrow(d)))]
  d$show_lbl <- ""
  d$show_lbl[top_idx] <- d$pair_lbl[top_idx]

  pal <- c("Elevated signal" = "#C44536", "Reduced" = "#2B8CBE", "Not flagged" = "#9AA5B1")

  ggplot2::ggplot(d, ggplot2::aes(x = log2_r, y = neg_log10_p,
                                  colour = status, size = a)) +
    ggplot2::geom_vline(xintercept = c(-log2(ror_thresh), log2(ror_thresh)),
                        linetype = 2, colour = "grey65") +
    ggplot2::geom_hline(yintercept = -log10(p_thresh), linetype = 2, colour = "grey65") +
    ggplot2::geom_point(alpha = 0.8) +
    ggplot2::geom_text(
      data = d[nzchar(d$show_lbl), , drop = FALSE],
      ggplot2::aes(label = show_lbl),
      size = 3.0, vjust = -0.7, show.legend = FALSE, check_overlap = TRUE
    ) +
    ggplot2::scale_colour_manual(values = pal, name = NULL) +
    ggplot2::scale_size_continuous(range = c(2, 7), name = "Cases (a)") +
    ggplot2::labs(
      x = paste0("log2(", toupper(metric), ")"),
      y = "-log10(p-value)",
      title = title %||% paste("Pharmacovigilance volcano plot (", toupper(metric), ")", sep = "")
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Drug x clinical event domain ROR heatmap
#'
#' Diverging log2(ROR) heatmap across drugs (or therapeutic categories) and
#' clinical event domains from \code{\link{signal_detection_groups}}, with
#' cell annotations showing \code{ROR} and case count \code{(a)}.
#'
#' @param group_signals Output of \code{\link{signal_detection_groups}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_class_domain_heatmap_ggplot <- function(group_signals,
                                            metric = c("ror", "prr", "ic", "ebgm"),
                                            title = NULL) {
  metric <- match.arg(metric)
  if (is.null(group_signals) || nrow(group_signals) == 0 ||
      !metric %in% names(group_signals)) {
    stop("No valid group signals for domain heatmap.", call. = FALSE)
  }
  d <- group_signals
  d$val <- as.numeric(d[[metric]])
  d <- d[is.finite(d$val), , drop = FALSE]
  if (metric != "ic") d <- d[d$val > 0, , drop = FALSE]
  if (nrow(d) == 0) stop("No positive rows for domain heatmap.", call. = FALSE)

  d$fill_val <- if (metric == "ic") d$val else log2(d$val)
  d$fill_val <- pmax(pmin(d$fill_val, 4), -4)
  sig_mark <- if ("robust" %in% names(d)) {
    ifelse(isTRUE_vec(d$robust), "*", "")
  } else if ("signal" %in% names(d)) {
    ifelse(isTRUE_vec(d$signal), "*", "")
  } else ""
  d$lbl <- sprintf("%.2f%s\n(n=%d)", d$val, sig_mark, as.integer(d$a))
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$event <- factor(d$event, levels = unique(d$event))

  ggplot2::ggplot(d, ggplot2::aes(x = event, y = drug, fill = fill_val)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = lbl), size = 3.0, lineheight = 0.9) +
    ggplot2::scale_fill_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = 0, limits = c(-4, 4),
      name = if (metric == "ic") "IC" else paste0("log2(", toupper(metric), ")")
    ) +
    ggplot2::labs(
      x = "Adverse event domain", y = NULL,
      title = title %||% paste("Drug x adverse event domain", toupper(metric), "atlas"),
      subtitle = "Cell labels show estimate and exposed case count (a); * = flagged signal"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 25, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold")
    )
}

#' Age-group x sex population pyramid by drug
#'
#' Diverging horizontal bar chart (Female left, Male right) across age groups,
#' faceted by drug when multiple drugs are selected.
#'
#' @param data Case-level \code{data.frame} with \code{age_group} and
#'   \code{sex}.
#' @param drugs Optional character vector of drugs to include.
#' @param drug_col Column name holding drug names (default \code{"drugname"}).
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_sex_age_ggplot <- function(data, drugs = NULL, drug_col = "drugname",
                               title = NULL) {
  if (!all(c("age_group", "sex") %in% names(data))) {
    stop("`age_group` and `sex` columns are required for phv_sex_age_ggplot().",
         call. = FALSE)
  }
  d <- data
  if (!is.null(drugs) && drug_col %in% names(d)) {
    drugs_l <- unique(tolower(trimws(drugs)))
    d <- d[tolower(trimws(as.character(d[[drug_col]]))) %in% drugs_l, , drop = FALSE]
  }
  d$drug_lbl <- if (drug_col %in% names(d)) tolower(trimws(as.character(d[[drug_col]]))) else "All"
  if ("primaryid" %in% names(d)) {
    d <- d[!duplicated(paste(as.character(d$primaryid), d$drug_lbl, sep = "\r")), , drop = FALSE]
  }
  d <- d[d$sex %in% c("Female", "Male") & !is.na(d$age_group) & nzchar(d$age_group), , drop = FALSE]
  if (nrow(d) == 0) stop("No cases with known sex and age_group.", call. = FALSE)

  agg <- as.data.frame(table(drug = d$drug_lbl, age_group = d$age_group, sex = d$sex),
                       stringsAsFactors = FALSE)
  names(agg)[4] <- "n"
  agg$signed_n <- ifelse(agg$sex == "Female", -agg$n, agg$n)
  age_ord <- intersect(c("0-17", "18-44", "45-64", "65-74", "75+"), unique(agg$age_group))
  age_ord <- c(age_ord, setdiff(unique(agg$age_group), age_ord))
  agg$age_group <- factor(agg$age_group, levels = age_ord)

  p <- ggplot2::ggplot(agg, ggplot2::aes(x = signed_n, y = age_group, fill = sex)) +
    ggplot2::geom_col(width = 0.7) +
    ggplot2::geom_vline(xintercept = 0, colour = "grey30", linewidth = 0.4) +
    ggplot2::scale_x_continuous(labels = function(x) abs(x)) +
    ggplot2::scale_fill_manual(values = c("Female" = "#C8631E", "Male" = "#103F6F"),
                               name = "Sex")
  if (length(unique(agg$drug)) > 1) {
    p <- p + ggplot2::facet_wrap(~ drug, scales = "free_x")
  }
  p +
    ggplot2::labs(
      x = "Number of cases (Female <- 0 -> Male)", y = "Age group",
      title = title %||% "Age and sex distribution of reported cases"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Seriousness and clinical outcome composition stacked bar chart
#'
#' Case-level 100% stacked horizontal bars showing serious outcome severity
#' (\code{Death}, \code{Life-threatening}, \code{Hospitalization},
#' \code{Disability}, \code{Other serious}, \code{Non-serious}) per drug.
#'
#' @param data Case-level \code{data.frame} with \code{severity} and/or
#'   \code{outcome}.
#' @param drugs Optional character vector of drugs to include.
#' @param drug_col Column name holding drug names (default \code{"drugname"}).
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_seriousness_ggplot <- function(data, drugs = NULL, drug_col = "drugname",
                                   title = NULL) {
  if (!"severity" %in% names(data) && !"outcome" %in% names(data)) {
    stop("`severity` or `outcome` column is required for phv_seriousness_ggplot().",
         call. = FALSE)
  }
  d <- data
  if (!is.null(drugs) && drug_col %in% names(d)) {
    drugs_l <- unique(tolower(trimws(drugs)))
    d <- d[tolower(trimws(as.character(d[[drug_col]]))) %in% drugs_l, , drop = FALSE]
  }
  d$drug_lbl <- if (drug_col %in% names(d)) tolower(trimws(as.character(d[[drug_col]]))) else "All"
  if ("primaryid" %in% names(d)) {
    d <- d[!duplicated(paste(as.character(d$primaryid), d$drug_lbl, sep = "\r")), , drop = FALSE]
  }
  if (nrow(d) == 0) stop("No cases available for seriousness plot.", call. = FALSE)

  sev <- if ("severity" %in% names(d)) as.character(d$severity) else rep("Serious", nrow(d))
  outc <- if ("outcome" %in% names(d)) as.character(d$outcome) else rep("Other", nrow(d))
  d$tier <- ifelse(
    !is.na(sev) & tolower(sev) == "non-serious", "Non-serious",
    ifelse(outc %in% c("Death", "Life-threatening", "Hospitalization", "Disability"),
           outc, "Other serious")
  )
  lvls <- c("Death", "Life-threatening", "Hospitalization",
            "Disability", "Other serious", "Non-serious")
  agg <- as.data.frame(table(drug = d$drug_lbl, tier = factor(d$tier, levels = lvls)),
                       stringsAsFactors = FALSE)
  names(agg)[3] <- "n"
  totals <- stats::aggregate(n ~ drug, data = agg, FUN = sum)
  names(totals)[2] <- "n_tot"
  agg <- merge(agg, totals, by = "drug", all.x = TRUE)
  agg$pct <- ifelse(agg$n_tot > 0, 100 * agg$n / agg$n_tot, 0)
  agg$tier <- factor(agg$tier, levels = lvls)
  agg$drug <- factor(agg$drug, levels = rev(unique(agg$drug)))

  pal <- c(
    "Death" = "#8B0000",
    "Life-threatening" = "#C44536",
    "Hospitalization" = "#E09F3E",
    "Disability" = "#7B3294",
    "Other serious" = "#2969B0",
    "Non-serious" = "#CBD5E1"
  )

  ggplot2::ggplot(agg, ggplot2::aes(x = pct, y = drug, fill = tier)) +
    ggplot2::geom_col(position = "stack", width = 0.65) +
    ggplot2::scale_fill_manual(values = pal, name = "Outcome severity") +
    ggplot2::labs(
      x = "Cases (%)", y = NULL,
      title = title %||% "Seriousness and clinical outcome mix by drug"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Build a complete gallery of all applicable plots for a phv_analysis() result
#'
#' Automatically constructs every applicable \code{ggplot2} figure from the
#' output of \code{\link{phv_analysis}} (forest, volcano, case counts,
#' seriousness mix, age-sex pyramid, route mix, domain heatmap, sensitivity,
#' calendar trend, time-to-onset, adjustment shift, classical vs. comparator,
#' cross-database forest, cross-database heatmap, and concordance) and returns
#' them as a named list.
#'
#' @param res Output list returned by \code{\link{phv_analysis}}.
#' @param metric Metric for ratio-based plots (default \code{"ror"}).
#'
#' @return A named list of \code{ggplot} objects (skipping any plot whose
#'   required inputs are absent from \code{res}).
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
#' d <- read.csv(demo, stringsAsFactors = FALSE)
#' res <- phv_analysis("Gastrointestinal haemorrhage", c("aspirin", "ibuprofen"), data = d)
#' gal <- phv_plot_gallery(res)
#' names(gal)
phv_plot_gallery <- function(res, metric = "ror") {
  safe <- function(expr) tryCatch(expr, error = function(e) NULL)
  plots <- list(
    counts             = safe(phv_count_ggplot(res$summary, disease = res$disease)),
    forest             = safe(phv_report_ggplot(res$signals, metric = metric)),
    volcano            = safe(phv_volcano_ggplot(res$signals, metric = if (metric %in% c("ror", "prr")) metric else "ror")),
    flow               = safe(phv_flow_ggplot(res$data, drugs = res$drugs, disease = res$disease)),
    seriousness        = safe(phv_seriousness_ggplot(res$data, drugs = res$drugs)),
    sex_age            = safe(phv_sex_age_ggplot(res$data, drugs = res$drugs)),
    route              = if ("route" %in% names(res$data)) safe(phv_route_ggplot(res$data, drugs = res$drugs)) else NULL,
    domain_heatmap     = if (!is.null(res$group_signals)) safe(phv_class_domain_heatmap_ggplot(res$group_signals, metric = metric)) else NULL,
    adjusted_forest    = if (!is.null(res$adjusted_signals)) safe(phv_adjusted_ggplot(res$adjusted_signals)) else NULL,
    adjustment_shift   = if (!is.null(res$adjusted_signals)) safe(phv_adjustment_shift_ggplot(res$adjusted_signals)) else NULL,
    ror_modes          = if (!is.null(res$ror_comparison)) safe(phv_ror_modes_ggplot(res$ror_comparison, metric = metric)) else NULL,
    sensitivity        = if (!is.null(res$sensitivity)) safe(phv_sensitivity_ggplot(res$sensitivity, metric = metric)) else NULL,
    calendar           = if (!is.null(res$calendar_signals)) safe(phv_calendar_ggplot(res$calendar_signals, metric = metric)) else NULL,
    tto                = if (!is.null(res$time_to_onset)) safe(phv_tto_ggplot(res$time_to_onset, type = "buckets")) else NULL,
    crossdb_forest     = if (!is.null(res$cross_database)) safe(phv_crossdb_ggplot(res$cross_database, metric = metric)) else NULL,
    crossdb_heatmap    = if (!is.null(res$cross_database)) safe(phv_crossdb_heatmap_ggplot(res$cross_database, metric = metric)) else NULL,
    crossdb_concordance = if (!is.null(res$cross_database)) safe(phv_concordance_ggplot(res$cross_database)) else NULL
  )
  Filter(Negate(is.null), plots)
}
