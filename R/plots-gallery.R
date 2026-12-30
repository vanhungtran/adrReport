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

  if (!"drug_category" %in% names(d) || all(is.na(d$drug_category))) {
    cmap <- .drug_category_map()
    d$drug_category <- unname(cmap[tolower(trimws(d$drug))])
    d$drug_category[is.na(d$drug_category)] <- "Other"
  }
  d$fill_val <- if (metric == "ic") d$val else log2(d$val)
  d$fill_val <- pmax(pmin(d$fill_val, 4), -4)
  d$lbl <- ifelse(d$val >= 10, sprintf("%.1f", d$val), sprintf("%.2f", d$val))
  d$f_face <- ifelse(!is.na(d$a) & d$a < 10, "italic", "plain")
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$event <- factor(d$event, levels = unique(d$event))

  ggplot2::ggplot(d, ggplot2::aes(x = event, y = drug, fill = fill_val)) +
    ggplot2::geom_tile(colour = "white", linewidth = 1.0) +
    ggplot2::geom_text(ggplot2::aes(label = lbl, fontface = f_face),
                       size = 3.1, colour = "#1F2937") +
    ggplot2::scale_x_discrete(position = "top") +
    ggplot2::scale_fill_gradient2(
      low = "#3B6FB6", mid = "#F7F7F7", high = "#B93B32",
      midpoint = 0, limits = c(-4, 4),
      name = if (metric == "ic") "IC" else paste0("log2(", toupper(metric), ")")
    ) +
    ggplot2::facet_grid(drug_category ~ ., scales = "free_y", space = "free_y", switch = "y") +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% paste("Reporting odds ratio by drug, grouped by therapeutic category"),
      subtitle = "Darker red = higher ROR, darker blue = lower. Italic values: a < 10 exposed cases."
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x.top = ggplot2::element_text(face = "bold", colour = "#103F6F", angle = 20, hjust = 0),
      strip.placement = "outside",
      strip.text.y.left = ggplot2::element_text(angle = 0, face = "bold", colour = "#103F6F"),
      panel.grid = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 12.5),
      plot.subtitle = ggplot2::element_text(colour = "#4B5563", size = 9.5)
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

#' Top adverse events (preferred terms) horizontal bar chart
#'
#' Displays the most frequently reported MedDRA preferred terms by unique case
#' count across the screened drugs, stacked by drug.
#'
#' @param data Case-level \code{data.frame}.
#' @param drugs Optional character vector of drugs to include.
#' @param n Number of top preferred terms to show (default \code{12}).
#' @param drug_col,event_col Column names for drug and event.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_top_events_bar_ggplot <- function(data, drugs = NULL, n = 12,
                                      drug_col = "drugname", event_col = "pt",
                                      title = NULL) {
  d <- data
  if (!is.null(drugs) && drug_col %in% names(d)) {
    drugs_l <- unique(tolower(trimws(drugs)))
    d <- d[tolower(trimws(as.character(d[[drug_col]]))) %in% drugs_l, , drop = FALSE]
  }
  if (nrow(d) == 0) stop("No rows available for top-events bar chart.", call. = FALSE)
  d$drug_lbl <- tolower(trimws(as.character(d[[drug_col]])))
  d$pt_lbl <- trimws(as.character(d[[event_col]]))
  d <- d[!is.na(d$pt_lbl) & nzchar(d$pt_lbl), , drop = FALSE]
  if ("primaryid" %in% names(d)) {
    d <- d[!duplicated(paste(as.character(d$primaryid), d$drug_lbl, d$pt_lbl, sep = "\r")), , drop = FALSE]
  }
  pt_tot <- sort(table(d$pt_lbl), decreasing = TRUE)
  top_pts <- names(pt_tot)[seq_len(min(n, length(pt_tot)))]
  sub <- d[d$pt_lbl %in% top_pts, , drop = FALSE]
  agg <- as.data.frame(table(pt = sub$pt_lbl, drug = sub$drug_lbl), stringsAsFactors = FALSE)
  names(agg)[3] <- "n"
  agg$pt <- factor(agg$pt, levels = rev(top_pts))

  ggplot2::ggplot(agg, ggplot2::aes(x = n, y = pt, fill = drug)) +
    ggplot2::geom_col(position = "stack", width = 0.7) +
    ggplot2::labs(
      x = "Number of cases", y = NULL, fill = "Drug",
      title = title %||% paste("Top", length(top_pts), "reported adverse events")
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Geographic / regional reporting distribution plot
#'
#' Horizontal stacked percentage bar chart of reporting regions
#' (\code{Americas}, \code{Europe}, \code{Asia}, \code{Other},
#' \code{Unknown}) per drug or database.
#'
#' @param data Case-level \code{data.frame} containing a \code{region} column.
#' @param drugs Optional character vector of drugs to include.
#' @param drug_col Column name for drug (default \code{"drugname"}).
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_region_ggplot <- function(data, drugs = NULL, drug_col = "drugname",
                              title = NULL) {
  if (!"region" %in% names(data)) {
    stop("`region` column is required for phv_region_ggplot().", call. = FALSE)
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
  d$reg <- as.character(d$region)
  d$reg[is.na(d$reg) | !nzchar(trimws(d$reg))] <- "Unknown"

  lvls <- c("Americas", "Europe", "Asia", "Other", "Unknown")
  agg <- as.data.frame(table(drug = d$drug_lbl, reg = factor(d$reg, levels = lvls)),
                       stringsAsFactors = FALSE)
  names(agg)[3] <- "n"
  tots <- stats::aggregate(n ~ drug, data = agg, FUN = sum)
  names(tots)[2] <- "n_tot"
  agg <- merge(agg, tots, by = "drug", all.x = TRUE)
  agg$pct <- ifelse(agg$n_tot > 0, 100 * agg$n / agg$n_tot, 0)
  agg$reg <- factor(agg$reg, levels = lvls)
  agg$drug <- factor(agg$drug, levels = rev(unique(agg$drug)))

  pal <- c("Americas" = "#103F6F", "Europe" = "#009E73", "Asia" = "#D95F02",
           "Other" = "#7B3294", "Unknown" = "#CBD5E1")

  ggplot2::ggplot(agg, ggplot2::aes(x = pct, y = drug, fill = reg)) +
    ggplot2::geom_col(position = "stack", width = 0.65) +
    ggplot2::scale_fill_manual(values = pal, name = "Region") +
    ggplot2::labs(
      x = "Cases (%)", y = NULL,
      title = title %||% "Geographic reporting distribution by drug"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}

#' Cohort filtering and ROR cascade plot
#'
#' Visualizes how exposed case counts (\code{a}) and ROR (95% CI) evolve
#' step-by-step across progressive cohort restrictions (e.g. primary,
#' indication-restricted, serious-only, hospitalization/death, role-code
#' sensitivity) from \code{\link{phv_sensitivity_analysis}}.
#'
#' @param sensitivity Output of \code{\link{phv_sensitivity_analysis}}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_cascade_ggplot <- function(sensitivity, title = NULL) {
  if (is.null(sensitivity) || nrow(sensitivity) == 0) {
    stop("No sensitivity rows available for cascade plot.", call. = FALSE)
  }
  d <- sensitivity[is.finite(sensitivity$ror) & sensitivity$ror > 0 &
                     is.finite(sensitivity$ror_lower) & sensitivity$ror_lower > 0, , drop = FALSE]
  if (nrow(d) == 0) stop("No positive ROR rows for cascade plot.", call. = FALSE)

  d$step <- factor(d$sensitivity, levels = unique(d$sensitivity))
  ggplot2::ggplot(d, ggplot2::aes(x = step, y = ror, colour = drug, group = drug)) +
    ggplot2::geom_hline(yintercept = 1, linetype = 2, colour = "grey55") +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = ror_lower, ymax = ror_upper),
                           width = 0.15, alpha = 0.7) +
    ggplot2::geom_line(linewidth = 0.85) +
    ggplot2::geom_point(ggplot2::aes(size = a), alpha = 0.9) +
    ggplot2::scale_y_log10() +
    ggplot2::scale_size_continuous(range = c(2, 6), name = "Cases (a)") +
    ggplot2::labs(
      x = "Cohort restriction step", y = "ROR (log scale)", colour = "Drug",
      title = title %||% "Cohort-restriction ROR cascade"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 20, hjust = 1),
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold")
    )
}

#' Paired heatmap comparing two ROR backgrounds or registries side-by-side
#'
#' Faceted diverging \code{log2(ROR)} heatmap from
#' \code{\link{compare_ror_modes}} showing Classical (all-drugs) alongside
#' Active-comparator ROR tiles with numeric annotations and \code{*} flags.
#'
#' @param ror_modes Output of \code{\link{compare_ror_modes}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_paired_heatmap_ggplot <- function(ror_modes,
                                      metric = c("ror", "prr", "ic", "ebgm"),
                                      title = NULL) {
  metric <- match.arg(metric)
  d <- ror_modes
  d$val <- as.numeric(d[[metric]])
  d <- d[is.finite(d$val), , drop = FALSE]
  if (metric != "ic") d <- d[d$val > 0, , drop = FALSE]
  if (nrow(d) == 0) stop("No valid rows for paired heatmap.", call. = FALSE)

  d$fill_val <- if (metric == "ic") d$val else log2(d$val)
  d$fill_val <- pmax(pmin(d$fill_val, 4), -4)
  sig_mark <- if ("signal" %in% names(d)) ifelse(isTRUE_vec(d$signal), "*", "") else ""
  d$lbl <- sprintf("%.2f%s\n(a=%d)", d$val, sig_mark, as.integer(d$a))
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$ror_mode <- factor(d$ror_mode, levels = unique(d$ror_mode))

  ggplot2::ggplot(d, ggplot2::aes(x = event, y = drug, fill = fill_val)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = lbl), size = 3.1, lineheight = 0.9) +
    ggplot2::facet_wrap(~ ror_mode) +
    ggplot2::scale_fill_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = 0, limits = c(-4, 4),
      name = if (metric == "ic") "IC" else paste0("log2(", toupper(metric), ")")
    ) +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% paste("Paired", toupper(metric), "heatmap: classical vs. active comparator")
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 20, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold")
    )
}

#' Combined BCPNN Information Component (IC) and Time-to-Onset paired panel
#'
#' Side-by-side two-panel composite combining BCPNN \code{IC} (95% CI) forest
#' plot on the left and time-to-onset bucket distribution on the right using
#' \pkg{patchwork}.
#'
#' @param signals Output of \code{\link{signal_detection}} containing \code{ic},
#'   \code{ic025}, \code{ic975}.
#' @param tto Output of \code{\link{compute_time_to_onset}}.
#' @param title Optional overall composite title.
#'
#' @return A \pkg{patchwork} \code{ggplot} composite.
#' @export
phv_bcpnn_tto_ggplot <- function(signals, tto, title = NULL) {
  sd <- signals
  sd <- sd[is.finite(sd$ic) & is.finite(sd$ic025), , drop = FALSE]
  if (nrow(sd) == 0) stop("No valid BCPNN IC rows.", call. = FALSE)
  sd <- sd[order(sd$drug, -sd$ic), , drop = FALSE]
  sd <- sd[!duplicated(sd$drug), , drop = FALSE]
  cmap <- .drug_category_map()
  if (!"drug_category" %in% names(sd) || all(is.na(sd$drug_category))) {
    sd$drug_category <- unname(cmap[tolower(trimws(sd$drug))])
    sd$drug_category[is.na(sd$drug_category)] <- "Other"
  }
  sd$drug_f <- factor(sd$drug, levels = sd$drug[order(sd$ic)])
  sd$ev_lbl <- if ("event" %in% names(sd)) as.character(sd$event) else ""

  p_ic <- ggplot2::ggplot(sd, ggplot2::aes(x = ic, y = drug_f, fill = drug_category)) +
    ggplot2::geom_vline(xintercept = 0, colour = "grey40", linewidth = 0.4) +
    ggplot2::geom_col(width = 0.65) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = ic025, xmax = ic975),
                           width = 0.2, orientation = "y", colour = "#1F2937") +
    ggplot2::geom_text(ggplot2::aes(x = pmax(ic, ic975, na.rm = TRUE), label = ev_lbl),
                       hjust = -0.15, size = 3.0, colour = "#374151") +
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.05, 0.3))) +
    ggplot2::labs(
      title = "A. Drugs ranked by BCPNN information component (IC)",
      subtitle = "95% credibility interval shown; label = adverse event",
      x = "BCPNN information component (IC)", y = NULL, fill = "Drug category"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 11.5),
      plot.subtitle = ggplot2::element_text(colour = "#4B5563", size = 9)
    )

  ts <- tto$summary
  if (is.null(ts) || nrow(ts) == 0) stop("No time-to-onset summary rows.", call. = FALSE)
  ts$drug_category <- unname(cmap[tolower(trimws(ts$drug))])
  ts$drug_category[is.na(ts$drug_category)] <- "Other"
  ts$drug_f <- factor(ts$drug, levels = ts$drug[order(-ts$median_days)])
  ts$shape_code <- ifelse(ts$n < 10, 1L, 16L)

  p_tto <- ggplot2::ggplot(ts, ggplot2::aes(y = drug_f, colour = drug_category)) +
    ggplot2::geom_segment(
      ggplot2::aes(x = pmax(q25_days, 0.5), xend = pmax(q75_days, 0.5), yend = drug_f),
      linewidth = 1.0
    ) +
    ggplot2::geom_point(ggplot2::aes(x = pmax(median_days, 0.5), shape = factor(n >= 10)),
                        size = 3.0, stroke = 1.0) +
    ggplot2::scale_shape_manual(values = c("FALSE" = 1, "TRUE" = 16), guide = "none") +
    ggplot2::scale_x_log10(breaks = c(1, 10, 30, 100, 300, 1000)) +
    ggplot2::labs(
      title = "B. Median time to onset (Q1-Q3, log scale)",
      subtitle = "Days from therapy start to event; open circle = n < 10",
      x = "Days from therapy start to onset (log scale)", y = NULL, colour = "Drug category"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      legend.position = "none",
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 11.5),
      plot.subtitle = ggplot2::element_text(colour = "#4B5563", size = 9)
    )

  patchwork::wrap_plots(p_ic, p_tto, ncol = 1) +
    patchwork::plot_annotation(
      title = title,
      theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 13))
    )
}

#' World geographic choropleth map of reported cases
#'
#' Renders a world map shaded by unique case count (\code{log10(cases + 1)}
#' scale) using \code{ggplot2::map_data("world")} (requires the \pkg{maps}
#' package). Automatically uses country-level counts when a country column
#' (\code{reporter_country}, \code{occr_country}, or \code{country}) is
#' present, or shades countries by macro-region (\code{Americas},
#' \code{Europe}, \code{Asia}, \code{Other}) when only a \code{region} column
#' is available.
#'
#' @param data Case-level \code{data.frame}.
#' @param drugs Optional character vector of drugs to restrict to.
#' @param country_col Optional column name holding country codes/names
#'   (auto-detected from \code{reporter_country}, \code{occr_country},
#'   \code{country} when \code{NULL}).
#' @param region_col Column name holding macro-region labels (default
#'   \code{"region"}).
#' @param drug_col Column name holding drug names (default \code{"drugname"}).
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
#'
#' @examples
#' if (requireNamespace("maps", quietly = TRUE)) {
#'   # Country-level example (matching real FAERS reporter_country)
#'   ctry_demo <- data.frame(
#'     primaryid = as.character(seq_len(1200)),
#'     drugname = rep("dupilumab", 1200),
#'     reporter_country = c(
#'       rep("US", 520), rep("CA", 130), rep("JP", 110), rep("DE", 85),
#'       rep("GB", 75), rep("FR", 65), rep("CN", 55), rep("AU", 40),
#'       rep("IT", 35), rep("ES", 28), rep("BR", 22), rep("KR", 15),
#'       rep("NL", 8), rep("CH", 6), rep("MX", 4), rep("IN", 2)
#'     ),
#'     stringsAsFactors = FALSE
#'   )
#'   phv_geo_map_ggplot(ctry_demo)
#' }
phv_geo_map_ggplot <- function(data, drugs = NULL, country_col = NULL,
                               region_col = "region", drug_col = "drugname",
                               title = NULL) {
  if (!requireNamespace("maps", quietly = TRUE)) {
    stop("The 'maps' package is required for phv_geo_map_ggplot(). ",
         "Install it with install.packages('maps').", call. = FALSE)
  }
  d <- data
  if (!is.null(drugs) && drug_col %in% names(d)) {
    drugs_l <- unique(tolower(trimws(drugs)))
    d <- d[tolower(trimws(as.character(d[[drug_col]]))) %in% drugs_l, , drop = FALSE]
  }
  if ("primaryid" %in% names(d)) {
    d <- d[!duplicated(as.character(d$primaryid)), , drop = FALSE]
  }
  if (nrow(d) == 0) stop("No cases available for geographic map.", call. = FALSE)

  world <- ggplot2::map_data("world")
  world <- world[world$region != "Antarctica", , drop = FALSE]

  if (is.null(country_col)) {
    country_col <- .pick_col(d, c("reporter_country", "occr_country", "country"))
  }

  use_country <- !is.na(country_col) && country_col %in% names(d) &&
    any(!is.na(d[[country_col]]) & nzchar(trimws(as.character(d[[country_col]]))))

  if (use_country) {
    raw_c <- toupper(trimws(as.character(d[[country_col]])))
    iso_map <- c(
      US = "USA", USA = "USA", "UNITED STATES" = "USA", "UNITED STATES OF AMERICA" = "USA",
      GB = "UK", UK = "UK", "UNITED KINGDOM" = "UK", "GREAT BRITAIN" = "UK", ENGLAND = "UK",
      CA = "Canada", CANADA = "Canada", JP = "Japan", JAPAN = "Japan",
      DE = "Germany", GERMANY = "Germany", FR = "France", FRANCE = "France",
      IT = "Italy", ITALY = "Italy", ES = "Spain", SPAIN = "Spain",
      CN = "China", CHINA = "China", KR = "South Korea", "SOUTH KOREA" = "South Korea",
      BR = "Brazil", BRAZIL = "Brazil", AU = "Australia", AUSTRALIA = "Australia",
      NL = "Netherlands", NETHERLANDS = "Netherlands", CH = "Switzerland", SWITZERLAND = "Switzerland",
      SE = "Sweden", SWEDEN = "Sweden", BE = "Belgium", BELGIUM = "Belgium",
      AT = "Austria", AUSTRIA = "Austria", PL = "Poland", POLAND = "Poland",
      IN = "India", INDIA = "India", MX = "Mexico", MEXICO = "Mexico",
      RU = "Russia", RUSSIA = "Russia", TW = "Taiwan", TAIWAN = "Taiwan",
      DK = "Denmark", DENMARK = "Denmark", NO = "Norway", NORWAY = "Norway",
      FI = "Finland", FINLAND = "Finland", IE = "Ireland", IRELAND = "Ireland",
      PT = "Portugal", PORTUGAL = "Portugal", GR = "Greece", GREECE = "Greece",
      AR = "Argentina", ARGENTINA = "Argentina", CL = "Chile", CHILE = "Chile",
      CO = "Colombia", COLOMBIA = "Colombia", ZA = "South Africa", "SOUTH AFRICA" = "South Africa",
      NZ = "New Zealand", "NEW ZEALAND" = "New Zealand", TR = "Turkey", TURKEY = "Turkey",
      SA = "Saudi Arabia", "SAUDI ARABIA" = "Saudi Arabia", IL = "Israel", ISRAEL = "Israel"
    )
    mapped <- unname(iso_map[raw_c])
    world_lu <- stats::setNames(unique(world$region), toupper(unique(world$region)))
    miss <- is.na(mapped) & !is.na(raw_c)
    mapped[miss] <- unname(world_lu[raw_c[miss]])
    cnt <- as.data.frame(table(region = mapped[!is.na(mapped)]), stringsAsFactors = FALSE)
    names(cnt)[2] <- "cases"
    map_df <- merge(world, cnt, by = "region", all.x = TRUE, sort = FALSE)
    sub_lbl <- NULL
  } else if (region_col %in% names(d)) {
    w_reg <- .map_region(world$region)
    w_reg[is.na(w_reg)] <- "Other"
    world$macro_region <- w_reg
    cnt <- as.data.frame(table(macro_region = as.character(d[[region_col]])),
                         stringsAsFactors = FALSE)
    names(cnt)[2] <- "cases"
    map_df <- merge(world, cnt, by = "macro_region", all.x = TRUE, sort = FALSE)
    sub_lbl <- "Macro-region case counts (provide reporter_country for country-level detail)"
  } else {
    stop("Data must contain a country column or `", region_col, "` for phv_geo_map_ggplot().",
         call. = FALSE)
  }

  map_df <- map_df[order(map_df$order), , drop = FALSE]
  map_df$cases_pos <- ifelse(!is.na(map_df$cases) & map_df$cases > 0, map_df$cases, NA_real_)
  has_cases <- map_df[!is.na(map_df$cases_pos), , drop = FALSE]

  # Clean log10 breaks (1, 10, 100, 1k, 10k, 100k, 1m) matching BILAN map
  max_c <- max(map_df$cases_pos, na.rm = TRUE)
  cand_brks <- c(1, 10, 100, 1000, 10000, 100000, 1000000)
  brks <- cand_brks[cand_brks <= max(10, max_c * 1.5)]
  if (length(brks) < 2) brks <- c(1, max(2, round(max_c)))
  fmt_brk <- function(x) {
    ifelse(x >= 1e6, paste0(x / 1e6, "m"),
    ifelse(x >= 1e3, paste0(x / 1e3, "k"), as.character(x)))
  }

  # RdYlBu-reversed palette matching bilan_fig_baseline_supp_map_panel.png
  rdylbu_rev <- c("#2C7BB6", "#74ADD1", "#ABD9E9", "#E0F3F8",
                  "#FFFFBF", "#FEE090", "#FDAE61", "#F46D43", "#D7191C")

  p <- ggplot2::ggplot(map_df, ggplot2::aes(x = long, y = lat, group = group)) +
    ggplot2::geom_polygon(fill = "#E5E7EB", colour = "white", linewidth = 0.18) +
    ggplot2::geom_polygon(
      data = has_cases,
      ggplot2::aes(fill = cases_pos),
      colour = "#374151", linewidth = 0.22
    ) +
    ggplot2::coord_quickmap(xlim = c(-170, 180), ylim = c(-56, 78)) +
    ggplot2::scale_fill_gradientn(
      colours = rdylbu_rev,
      trans = "log10",
      breaks = brks,
      labels = fmt_brk,
      na.value = "#E5E7EB",
      name = "Unique\ncases",
      guide = ggplot2::guide_colorbar(
        barwidth = grid::unit(0.35, "cm"),
        barheight = grid::unit(5.5, "cm"),
        ticks = FALSE
      )
    ) +
    ggplot2::labs(title = title, subtitle = sub_lbl, x = NULL, y = NULL) +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(
      legend.position = "right",
      legend.title = ggplot2::element_text(size = 10, colour = "#374151"),
      legend.text = ggplot2::element_text(size = 9, colour = "#374151"),
      plot.title = ggplot2::element_text(face = "bold", hjust = 0.01, size = 12),
      plot.subtitle = ggplot2::element_text(hjust = 0.01, colour = "grey40", size = 9.5),
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      panel.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.margin = ggplot2::margin(4, 6, 4, 4)
    )
  p
}

#' Multi-panel executive summary composite figure
#'
#' Combines four complementary views from a \code{\link{phv_analysis}} result
#' into one publication-ready 2x2 \pkg{patchwork} composite:
#' (A) ROR forest plot, (B) Case counts by drug, (C) Seriousness & outcome mix,
#' and (D) Route-of-administration mix (or geographic region mix when route is
#' absent).
#'
#' @param res Output list returned by \code{\link{phv_analysis}}.
#' @param title Optional composite title.
#'
#' @return A \pkg{patchwork} \code{ggplot} composite.
#' @export
phv_summary_composite_ggplot <- function(res, title = NULL) {
  p_a <- phv_report_ggplot(res$signals, "ror", title = "A. Reporting Odds Ratio (ROR)")
  p_b <- phv_count_ggplot(res$summary, disease = res$disease) +
    ggplot2::labs(title = "B. Case counts by drug")
  p_c <- tryCatch(
    phv_seriousness_ggplot(res$data, drugs = res$drugs, title = "C. Seriousness & outcome"),
    error = function(e) NULL
  )
  p_d <- tryCatch(
    if ("route" %in% names(res$data)) {
      phv_route_ggplot(res$data, drugs = res$drugs, title = "D. Route of administration")
    } else {
      phv_region_ggplot(res$data, drugs = res$drugs, title = "D. Reporting region")
    },
    error = function(e) NULL
  )
  panels <- Filter(Negate(is.null), list(p_a, p_b, p_c, p_d))
  patchwork::wrap_plots(panels, ncol = 2) +
    patchwork::plot_annotation(
      title = title %||% paste("Pharmacovigilance summary:", res$disease),
      theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", size = 14))
    )
}

#' Build a complete gallery of all applicable plots for a phv_analysis() result
#'
#' Automatically constructs every applicable \code{ggplot2} figure from the
#' output of \code{\link{phv_analysis}} (forest, volcano, case counts, top-AE
#' bars, cohort flow, seriousness mix, age-sex pyramid, region distribution,
#' route mix, domain heatmap, sensitivity forest, filtering cascade, calendar
#' trend, time-to-onset, BCPNN+TTO paired panel, adjustment forest & shift,
#' classical vs. comparator forest & paired heatmap, cross-database forest,
#' cross-database heatmap, concordance, and 2x2 executive composite) and
#' returns them as a named list.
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
    summary_composite   = safe(phv_summary_composite_ggplot(res)),
    baseline_dashboard  = safe(phv_baseline_dashboard_ggplot(res$data, drugs = res$drugs)),
    multimetric_forest  = safe(phv_multimetric_forest_ggplot(res$signals)),
    counts              = safe(phv_count_ggplot(res$summary, disease = res$disease)),
    top_events_bar      = safe(phv_top_events_bar_ggplot(res$data, drugs = res$drugs)),
    forest              = safe(phv_report_ggplot(res$signals, metric = metric)),
    volcano             = safe(phv_volcano_ggplot(res$signals, metric = if (metric %in% c("ror", "prr")) metric else "ror")),
    flow                = safe(phv_flow_ggplot(res$data, drugs = res$drugs, disease = res$disease)),
    seriousness         = safe(phv_seriousness_ggplot(res$data, drugs = res$drugs)),
    sex_age             = safe(phv_sex_age_ggplot(res$data, drugs = res$drugs)),
    region              = if ("region" %in% names(res$data)) safe(phv_region_ggplot(res$data, drugs = res$drugs)) else NULL,
    geo_map             = safe(phv_geo_map_ggplot(res$data, drugs = res$drugs)),
    route               = if ("route" %in% names(res$data)) safe(phv_route_ggplot(res$data, drugs = res$drugs)) else NULL,
    domain_heatmap        = if (!is.null(res$group_signals)) safe(phv_class_domain_heatmap_ggplot(res$group_signals, metric = metric)) else NULL,
    domain_forest_grid    = if (!is.null(res$group_signals)) safe(phv_domain_forest_grid_ggplot(res$group_signals)) else NULL,
    bubble_matrix         = if (!is.null(res$group_signals)) safe(phv_bubble_matrix_ggplot(res$group_signals)) else NULL,
    circular_atlas        = if (!is.null(res$group_signals)) safe(phv_circular_atlas_ggplot(res$group_signals)) else NULL,
    adjusted_forest       = if (!is.null(res$adjusted_signals)) safe(phv_adjusted_ggplot(res$adjusted_signals)) else NULL,
    adjustment_shift      = if (!is.null(res$adjusted_signals)) safe(phv_adjustment_shift_ggplot(res$adjusted_signals)) else NULL,
    ror_modes             = if (!is.null(res$ror_comparison)) safe(phv_ror_modes_ggplot(res$ror_comparison, metric = metric)) else NULL,
    paired_heatmap        = if (!is.null(res$ror_comparison)) safe(phv_paired_heatmap_ggplot(res$ror_comparison, metric = metric)) else NULL,
    two_contrasts_heatmap = if (!is.null(res$ror_comparison)) safe(phv_two_contrasts_heatmap_ggplot(res$ror_comparison)) else NULL,
    sensitivity           = if (!is.null(res$sensitivity)) safe(phv_sensitivity_ggplot(res$sensitivity, metric = metric)) else NULL,
    cascade               = if (!is.null(res$sensitivity)) safe(phv_cascade_ggplot(res$sensitivity)) else NULL,
    calendar              = if (!is.null(res$calendar_signals)) safe(phv_calendar_ggplot(res$calendar_signals, metric = metric)) else NULL,
    tto                   = if (!is.null(res$time_to_onset)) safe(phv_tto_ggplot(res$time_to_onset, type = "buckets")) else NULL,
    bcpnn_tto             = if (!is.null(res$time_to_onset)) safe(phv_bcpnn_tto_ggplot(res$signals, res$time_to_onset)) else NULL,
    fourdb_design         = if (!is.null(res$cross_database)) safe(phv_fourdb_design_ggplot(data = res$data)) else NULL,
    crossdb_forest        = if (!is.null(res$cross_database)) safe(phv_crossdb_ggplot(res$cross_database, metric = metric)) else NULL,
    crossdb_heatmap       = if (!is.null(res$cross_database)) safe(phv_crossdb_heatmap_ggplot(res$cross_database, metric = metric)) else NULL,
    fourdb_heatmap_grid   = if (!is.null(res$cross_database)) safe(phv_fourdb_heatmap_grid_ggplot(res$cross_database)) else NULL,
    crossdb_concordance   = if (!is.null(res$cross_database)) safe(phv_concordance_ggplot(res$cross_database)) else NULL,
    fourdb_agreement      = if (!is.null(res$cross_database)) safe(phv_fourdb_agreement_ggplot(res$cross_database)) else NULL
  )
  Filter(Negate(is.null), plots)
}
