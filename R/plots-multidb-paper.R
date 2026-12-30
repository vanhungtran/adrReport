# Signature 4-database & methodological paper figures ----------------------
# General-purpose ggplot2 implementations matching the 4-database agreement,
# study design, two-contrast, domain forest grid, and route-contamination
# figures from the multi-database pharmacovigilance manuscripts.

#' Four-database study design and harmonization flow diagram
#'
#' Draws a publication-style study-design flow diagram modeled on
#' \code{dupiref_ev_fig1_design.png}: four colour-coded database cards across
#' the top (FAERS, EudraVigilance, Canada Vigilance, JADER), connected by
#' arrows to harmonized filtering rules, primary contrast definition, and
#' agreement/sensitivity boxes below.
#'
#' @param db_stats Optional named list or \code{data.frame} with columns
#'   \code{database}, \code{period}, \code{n_cases}, \code{role}, \code{dedup}.
#'   When \code{NULL}, uses a clean generic template (or summarizes \code{data}
#'   if passed via \code{data}).
#' @param data Optional combined multi-database \code{data.frame} (with
#'   \code{source_db}) used to auto-populate case counts per database.
#' @param title Optional diagram title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_fourdb_design_ggplot <- function(db_stats = NULL, data = NULL, title = NULL) {
  if (is.null(db_stats)) {
    n_of <- function(lbl, fallback) {
      if (!is.null(data) && "source_db" %in% names(data)) {
        sub <- data[as.character(data$source_db) == lbl, , drop = FALSE]
        if (nrow(sub) > 0) {
          n <- if ("primaryid" %in% names(sub)) length(unique(sub$primaryid)) else nrow(sub)
          return(paste0(format(n, big.mark = ","), " cases"))
        }
      }
      fallback
    }
    db_stats <- data.frame(
      database = c("FAERS (United States)", "EudraVigilance (EEA)",
                   "Canada Vigilance", "JADER (Japan)"),
      header_col = c("#14613A", "#6A1B78", "#1E64A8", "#A61C63"),
      body = c(
        paste0(n_of("FAERS", "Quarterly ASCII / Parquet"), "\nPrimary / secondary suspect\nLatest case version\nFDA-deleted removed"),
        paste0(n_of("EudraVigilance", "EMA Level 1 EEA"), "\nSuspect or interacting\nOne record per EU local no.\nSpontaneous reports"),
        paste0(n_of("CVARD", "Health Canada extract"), "\nSuspect drugs\nLinked duplicates merged\nActive ingredient mapped"),
        paste0(n_of("JADER", "PMDA quarterly CSVs"), "\nSuspected drugs (PS)\nFiscal year-quarter\nJapanese MedDRA terms")
      ),
      stringsAsFactors = FALSE
    )
  }

  n_db <- nrow(db_stats)
  xs <- seq(1, 9, length.out = n_db)
  bw <- (8.4 / n_db) * 0.92
  cards <- data.frame(
    xmin = xs - bw / 2, xmax = xs + bw / 2,
    xc = xs,
    title = db_stats$database,
    body = db_stats$body,
    hcol = db_stats$header_col,
    stringsAsFactors = FALSE
  )

  arr <- grid::arrow(length = grid::unit(0.16, "cm"), type = "closed")

  ggplot2::ggplot() +
    # Top 4 database cards
    ggplot2::geom_rect(data = cards, ggplot2::aes(xmin = xmin, xmax = xmax, ymin = 7.1, ymax = 9.4, colour = hcol),
                       fill = "white", linewidth = 0.8) +
    ggplot2::geom_rect(data = cards, ggplot2::aes(xmin = xmin, xmax = xmax, ymin = 8.75, ymax = 9.4, fill = hcol),
                       colour = NA) +
    ggplot2::scale_fill_identity() +
    ggplot2::scale_colour_identity() +
    ggplot2::geom_text(data = cards, ggplot2::aes(x = xc, y = 9.08, label = title),
                       colour = "white", fontface = "bold", size = 3.1) +
    ggplot2::geom_text(data = cards, ggplot2::aes(x = xmin + 0.12, y = 8.55, label = body),
                       hjust = 0, vjust = 1, size = 2.6, lineheight = 1.15, colour = "#1F2937") +
    # Downward arrows from DB cards
    ggplot2::geom_segment(data = cards, ggplot2::aes(x = xc, xend = xc, y = 7.05, yend = 6.55),
                          arrow = arr, colour = "#4B5563", linewidth = 0.55) +
    # Harmonized rules box
    ggplot2::geom_rect(ggplot2::aes(xmin = 0.15, xmax = 9.85, ymin = 4.95, ymax = 6.5),
                       fill = "#EBF2FA", colour = NA) +
    ggplot2::annotate("text", x = 0.35, y = 6.28, label = "Harmonized rules across selected databases",
                      hjust = 0, fontface = "bold", size = 3.3, colour = "#103F6F") +
    ggplot2::annotate("text", x = 0.35, y = 5.95,
                      label = paste(
                        "• Drug names standardized via generic + brand/active-ingredient dictionary; co-exposures excluded.",
                        "• Clinical event domains defined via curated MedDRA preferred-term dictionaries.",
                        "• Route-of-administration bucketing and optional indication restriction applied consistently.",
                        sep = "\n"
                      ),
                      hjust = 0, vjust = 1, size = 2.7, lineheight = 1.25, colour = "#1F2937") +
    ggplot2::geom_segment(ggplot2::aes(x = 5, xend = 5, y = 4.9, yend = 4.42),
                          arrow = arr, colour = "#4B5563", linewidth = 0.6) +
    # Primary contrast box
    ggplot2::geom_rect(ggplot2::aes(xmin = 0.15, xmax = 9.85, ymin = 2.95, ymax = 4.38),
                       fill = "white", colour = "#103F6F", linewidth = 0.7) +
    ggplot2::annotate("text", x = 0.35, y = 4.15, label = "Primary disproportionality contrast (ROR / PRR / BCPNN / EBGM)",
                      hjust = 0, fontface = "bold", size = 3.3, colour = "#103F6F") +
    ggplot2::annotate("text", x = 0.35, y = 3.82,
                      label = paste(
                        "• Classical (all-drugs) and/or active-comparator ROR per database and adverse event domain.",
                        "• Optional multivariable logistic or Mantel-Haenszel covariate adjustment (sex, age group, region, reporter).",
                        sep = "\n"
                      ),
                      hjust = 0, vjust = 1, size = 2.7, lineheight = 1.25, colour = "#1F2937") +
    # Split arrows to bottom boxes
    ggplot2::geom_segment(ggplot2::aes(x = 2.6, xend = 2.6, y = 2.9, yend = 2.38),
                          arrow = arr, colour = "#4B5563", linewidth = 0.6) +
    ggplot2::geom_segment(ggplot2::aes(x = 7.4, xend = 7.4, y = 2.9, yend = 2.38),
                          arrow = arr, colour = "#4B5563", linewidth = 0.6) +
    # Bottom left: Agreement
    ggplot2::geom_rect(ggplot2::aes(xmin = 0.15, xmax = 4.85, ymin = 0.3, ymax = 2.35),
                       fill = "#F3F6FA", colour = NA) +
    ggplot2::annotate("text", x = 0.35, y = 2.12, label = "Cross-database agreement",
                      hjust = 0, fontface = "bold", size = 3.2, colour = "#103F6F") +
    ggplot2::annotate("text", x = 0.35, y = 1.80,
                      label = paste(
                        "• Same side of 1 across all estimable cells",
                        "• Agreement where both 95% CIs exclude 1",
                        "• Agreement expected by chance & ROR ratios",
                        sep = "\n"
                      ),
                      hjust = 0, vjust = 1, size = 2.65, lineheight = 1.25, colour = "#1F2937") +
    # Bottom right: Sensitivity
    ggplot2::geom_rect(ggplot2::aes(xmin = 5.15, xmax = 9.85, ymin = 0.3, ymax = 2.35),
                       fill = "#F3F6FA", colour = NA) +
    ggplot2::annotate("text", x = 5.35, y = 2.12, label = "Sensitivity & temporal checks",
                      hjust = 0, fontface = "bold", size = 3.2, colour = "#103F6F") +
    ggplot2::annotate("text", x = 5.35, y = 1.80,
                      label = paste(
                        "• Serious reports only & hospitalization/death",
                        "• Strict vs. expanded indication; PS vs. PS+SS",
                        "• Calendar-year trends, warning periods & TTO",
                        sep = "\n"
                      ),
                      hjust = 0, vjust = 1, size = 2.65, lineheight = 1.25, colour = "#1F2937") +
    ggplot2::coord_cartesian(xlim = c(0, 10), ylim = c(0.1, 9.6), expand = FALSE) +
    ggplot2::labs(title = title) +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", hjust = 0.02),
      plot.background = ggplot2::element_rect(fill = "white", colour = NA)
    )
}

#' Four-database 2x2 paneled drug x domain ROR heatmap grid
#'
#' Faceted 2x2 panel heatmap (\code{FAERS}, \code{EudraVigilance},
#' \code{CVARD}, \code{JADER}) modeled on \code{dupiref_ev_fig2_vs_dupilumab.png},
#' with a shared log-scale colorbar, grey \code{"NE"} tiles for non-estimable
#' cells, and bold labels where the 95% CI excludes 1.
#'
#' @param cross_signals Output of \code{\link{cross_database_signals}}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_fourdb_heatmap_grid_ggplot <- function(cross_signals, title = NULL) {
  df <- if (is.list(cross_signals) && !is.data.frame(cross_signals) &&
            "signals" %in% names(cross_signals)) {
    cross_signals$signals
  } else {
    cross_signals
  }
  if (is.null(df) || nrow(df) == 0) stop("No cross-database signal rows.", call. = FALSE)

  dbs <- unique(df$database)
  drugs_u <- unique(df$drug)
  events_u <- unique(df$event)
  full <- expand.grid(database = dbs, drug = drugs_u, event = events_u,
                      stringsAsFactors = FALSE)
  d <- merge(full, df, by = c("database", "drug", "event"), all.x = TRUE)
  d$is_est <- is.finite(d$ror) & d$ror > 0
  d$fill_val <- ifelse(d$is_est, pmax(pmin(log10(d$ror), 2), -2), NA_real_)
  d$ci_excl1 <- d$is_est & ((!is.na(d$ror_lower) & d$ror_lower > 1) |
                            (!is.na(d$ror_upper) & d$ror_upper < 1))
  d$lbl <- ifelse(!d$is_est, "NE",
           ifelse(d$ror >= 10, sprintf("%.0f", d$ror),
           ifelse(d$ror >= 1, sprintf("%.1f", d$ror), sprintf("%.2f", d$ror))))
  d$f_face <- ifelse(d$ci_excl1, "bold", "plain")
  d$txt_col <- ifelse(!d$is_est, "#6B7280",
               ifelse(abs(d$fill_val) >= 1.2, "white", "#111827"))
  d$drug <- factor(d$drug, levels = rev(drugs_u))
  d$event <- factor(d$event, levels = events_u)

  ggplot2::ggplot(d, ggplot2::aes(x = event, y = drug, fill = fill_val)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = lbl, fontface = f_face, colour = txt_col),
                       size = 3.0, show.legend = FALSE) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_fill_gradient2(
      low = "#3B6FB6", mid = "#F7F7F7", high = "#B93B32",
      midpoint = 0, limits = c(-2, 2),
      breaks = c(-2, -1, 0, 1, 2), labels = c("0.01", "0.1", "1", "10", "100"),
      na.value = "#E5E7EB", name = "ROR (log scale)"
    ) +
    ggplot2::facet_wrap(~ database, ncol = 2) +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% "Disproportionality across pharmacovigilance databases",
      subtitle = "Bold = 95% CI excludes 1; NE = not estimable (below min_cases)"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 30, hjust = 1),
      strip.text = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 11),
      panel.grid = ggplot2::element_blank(),
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 12.5)
    )
}

#' Cross-database agreement composite (vs. reference database)
#'
#' Modeled on \code{dupiref_ev_fig3_agreement.png}: pairs per-database
#' direction-agreement ratio heatmaps (showing \code{xRatio} vs. \code{ref_db},
#' blue = same side of 1, pink = opposite side of 1, grey = NE) with an
#' agreement-summary dot panel showing the percentage of cells agreeing with
#' \code{ref_db} versus chance expectation.
#'
#' @param cross_signals Output of \code{\link{cross_database_signals}}.
#' @param ref_db Name of the reference database (default \code{"FAERS"}).
#' @param title Optional composite title.
#'
#' @return A \pkg{patchwork} \code{ggplot} composite.
#' @export
phv_fourdb_agreement_ggplot <- function(cross_signals, ref_db = "FAERS",
                                        title = NULL) {
  df <- if (is.list(cross_signals) && !is.data.frame(cross_signals) &&
            "signals" %in% names(cross_signals)) {
    cross_signals$signals
  } else {
    cross_signals
  }
  if (is.null(df) || nrow(df) == 0 || !ref_db %in% df$database) {
    stop("Reference database '", ref_db, "' not found in cross_signals.", call. = FALSE)
  }
  other_dbs <- setdiff(unique(df$database), ref_db)
  if (length(other_dbs) == 0) stop("Need at least one non-reference database.", call. = FALSE)

  ref_df <- df[df$database == ref_db, c("drug", "event", "ror", "ror_lower", "ror_upper"),
               drop = FALSE]
  names(ref_df)[3:5] <- c("ref_ror", "ref_lo", "ref_hi")

  drugs_u <- unique(df$drug)
  events_u <- unique(df$event)

  comp_list <- list()
  sum_rows <- list()

  for (odb in other_dbs) {
    sub <- df[df$database == odb, c("drug", "event", "ror", "ror_lower", "ror_upper"), drop = FALSE]
    m <- merge(expand.grid(drug = drugs_u, event = events_u, stringsAsFactors = FALSE),
               ref_df, by = c("drug", "event"), all.x = TRUE)
    m <- merge(m, sub, by = c("drug", "event"), all.x = TRUE)
    est <- is.finite(m$ror) & m$ror > 0 & is.finite(m$ref_ror) & m$ref_ror > 0
    same_dir <- est & ((m$ror >= 1 & m$ref_ror >= 1) | (m$ror < 1 & m$ref_ror < 1))
    both_sig <- est & (((!is.na(m$ror_lower) & m$ror_lower > 1) | (!is.na(m$ror_upper) & m$ror_upper < 1)) &
                       ((!is.na(m$ref_lo) & m$ref_lo > 1) | (!is.na(m$ref_hi) & m$ref_hi < 1)))
    m$ratio <- ifelse(est, m$ror / m$ref_ror, NA_real_)
    m$dir_cat <- ifelse(!est, "NE", ifelse(same_dir, "Same direction", "Opposite direction"))
    m$lbl <- ifelse(!est, "NE",
             ifelse(m$ratio >= 10, sprintf("x%.0f", m$ratio),
             ifelse(m$ratio >= 1, sprintf("x%.1f", m$ratio), sprintf("x%.2f", m$ratio))))
    m$database <- paste0(odb, " vs ", ref_db)
    comp_list[[odb]] <- m

    n_est <- sum(est)
    n_same <- sum(same_dir)
    n_bsig <- sum(both_sig)
    n_bsig_same <- sum(same_dir & both_sig)
    p_ref_pos <- if (n_est > 0) mean(m$ref_ror[est] >= 1) else 0.5
    p_odb_pos <- if (n_est > 0) mean(m$ror[est] >= 1) else 0.5
    chance_pct <- 100 * (p_ref_pos * p_odb_pos + (1 - p_ref_pos) * (1 - p_odb_pos))

    sum_rows[[odb]] <- data.frame(
      db = odb,
      all_pct = if (n_est > 0) 100 * n_same / n_est else NA_real_,
      all_lbl = sprintf("%d/%d", n_same, n_est),
      sig_pct = if (n_bsig > 0) 100 * n_bsig_same / n_bsig else NA_real_,
      sig_lbl = if (n_bsig > 0) sprintf("%d/%d", n_bsig_same, n_bsig) else "",
      chance_pct = chance_pct,
      stringsAsFactors = FALSE
    )
  }

  comp_df <- do.call(rbind, comp_list)
  comp_df$drug <- factor(comp_df$drug, levels = rev(drugs_u))
  comp_df$event <- factor(comp_df$event, levels = events_u)

  p_tiles <- ggplot2::ggplot(comp_df, ggplot2::aes(x = event, y = drug, fill = dir_cat)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = lbl), size = 3.0, colour = "#1F2937") +
    ggplot2::scale_fill_manual(
      values = c("Same direction" = "#BDD7EE", "Opposite direction" = "#F5B7D2", "NE" = "#E5E7EB"),
      name = NULL
    ) +
    ggplot2::facet_wrap(~ database, ncol = 2) +
    ggplot2::labs(x = NULL, y = NULL, title = paste("Direction & ROR ratio vs", ref_db)) +
    ggplot2::theme_minimal(base_size = 10.5) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 25, hjust = 1),
      strip.text = ggplot2::element_text(face = "bold", colour = "#103F6F"),
      panel.grid = ggplot2::element_blank(),
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F")
    )

  sdf <- do.call(rbind, sum_rows)
  sdf$db <- factor(sdf$db, levels = rev(other_dbs))
  sdf$y_pos <- as.numeric(sdf$db)

  p_sum <- ggplot2::ggplot(sdf, ggplot2::aes(y = y_pos)) +
    ggplot2::geom_segment(ggplot2::aes(x = chance_pct, xend = chance_pct,
                                       y = y_pos - 0.3, yend = y_pos + 0.3),
                          linetype = 2, colour = "#6B7280", linewidth = 0.7) +
    ggplot2::geom_point(ggplot2::aes(x = all_pct), size = 3.5, colour = "#103F6F") +
    ggplot2::geom_text(ggplot2::aes(x = all_pct, label = all_lbl),
                       hjust = -0.25, size = 3.0, colour = "#1F2937") +
    ggplot2::geom_point(data = sdf[!is.na(sdf$sig_pct), , drop = FALSE],
                        ggplot2::aes(x = sig_pct), shape = 1, size = 3.5,
                        stroke = 1.1, colour = "#103F6F") +
    ggplot2::scale_y_continuous(breaks = seq_along(levels(sdf$db)),
                                labels = levels(sdf$db),
                                limits = c(0.4, length(levels(sdf$db)) + 0.6)) +
    ggplot2::scale_x_continuous(limits = c(0, 118), breaks = seq(0, 100, 20),
                                labels = function(x) paste0(x, "%")) +
    ggplot2::labs(
      x = paste0("Same direction as ", ref_db, "\n(dashed = chance)"),
      y = NULL, title = "Agreement summary"
    ) +
    ggplot2::theme_minimal(base_size = 10.5) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F"))

  patchwork::wrap_plots(p_tiles, p_sum, widths = c(2.1, 1.1)) +
    patchwork::plot_annotation(
      title = title %||% paste("Cross-database agreement with", ref_db),
      theme = ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 13))
    )
}

#' Dual-value two-contrast tile heatmap (active comparator vs. classical)
#'
#' Modeled on \code{dupiref_ev_figS9_two_contrasts.png}: each drug x event
#' cell displays the active-comparator ROR on top and the classical
#' (all-drugs) ROR on bottom, shaded light blue when both are on the same
#' side of 1 and pink when they fall on opposite sides of 1.
#'
#' @param ror_modes Output of \code{\link{compare_ror_modes}} run with
#'   \code{mode = "both"}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_two_contrasts_heatmap_ggplot <- function(ror_modes, title = NULL) {
  cl <- ror_modes[ror_modes$ror_mode == "Classical (all drugs)",
                  c("drug", "event", "ror"), drop = FALSE]
  cm <- ror_modes[ror_modes$ror_mode == "Active comparator",
                  c("drug", "event", "ror"), drop = FALSE]
  if (nrow(cl) == 0 || nrow(cm) == 0) {
    stop("Need both 'Classical (all drugs)' and 'Active comparator' rows.", call. = FALSE)
  }
  names(cl)[3] <- "ror_classical"
  names(cm)[3] <- "ror_comp"
  m <- merge(cm, cl, by = c("drug", "event"), all = TRUE)
  est <- is.finite(m$ror_comp) & is.finite(m$ror_classical) &
    m$ror_comp > 0 & m$ror_classical > 0
  same <- est & ((m$ror_comp >= 1 & m$ror_classical >= 1) |
                 (m$ror_comp < 1 & m$ror_classical < 1))
  m$side <- ifelse(!est, "NE", ifelse(same, "Same side of 1", "Opposite sides of 1"))
  fmt <- function(x) ifelse(!is.finite(x), "NE",
                     ifelse(x >= 10, sprintf("%.0f", x),
                     ifelse(x >= 1, sprintf("%.1f", x), sprintf("%.2f", x))))
  m$lbl <- paste0(fmt(m$ror_comp), "\n", fmt(m$ror_classical))
  m$drug <- factor(m$drug, levels = rev(unique(m$drug)))

  ggplot2::ggplot(m, ggplot2::aes(x = event, y = drug, fill = side)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.7) +
    ggplot2::geom_text(ggplot2::aes(label = lbl), size = 3.1, lineheight = 0.95, colour = "#111827") +
    ggplot2::scale_fill_manual(
      values = c("Same side of 1" = "#BDD7EE", "Opposite sides of 1" = "#F5B7D2", "NE" = "#E5E7EB"),
      name = NULL
    ) +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% "Two contrasts: active comparator (upper) vs. classical all-drugs (lower)",
      subtitle = "Blue = both RORs on same side of 1; pink = opposite sides of 1"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 20, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 12)
    )
}

#' Multi-column domain-faceted horizontal log10 forest grid
#'
#' Modeled on \code{bilan_fig_comparator_three_row.png}: displays one forest
#' column per adverse event domain/event on a shared log10 scale, coloured by
#' \code{drug_category}, with filled circles where 95% CI excludes 1 and open
#' circles where 95% CI crosses unity.
#'
#' @param group_signals Output of \code{\link{signal_detection_groups}} or
#'   \code{\link{signal_detection}} with multiple events.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_domain_forest_grid_ggplot <- function(group_signals, title = NULL) {
  d <- group_signals
  d <- d[is.finite(d$ror) & d$ror > 0 & is.finite(d$ror_lower) & d$ror_lower > 0 &
           is.finite(d$ror_upper) & d$ror_upper > 0, , drop = FALSE]
  if (nrow(d) == 0) stop("No complete positive ROR rows for domain forest grid.", call. = FALSE)

  if (!"drug_category" %in% names(d) || all(is.na(d$drug_category))) {
    cmap <- .drug_category_map()
    d$drug_category <- unname(cmap[tolower(trimws(d$drug))])
    d$drug_category[is.na(d$drug_category)] <- "Other"
  }
  d$ci_excl1 <- d$ror_lower > 1 | d$ror_upper < 1
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))

  ggplot2::ggplot(d, ggplot2::aes(x = ror, y = drug, colour = drug_category)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "grey50", linewidth = 0.5) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = ror_lower, xmax = ror_upper),
                           width = 0, orientation = "y", linewidth = 0.65) +
    ggplot2::geom_point(ggplot2::aes(shape = ci_excl1), size = 2.6, stroke = 0.9) +
    ggplot2::scale_shape_manual(
      values = c("FALSE" = 1, "TRUE" = 16),
      labels = c("FALSE" = "95% CI crosses 1", "TRUE" = "95% CI excludes 1"),
      name = NULL
    ) +
    ggplot2::scale_x_log10() +
    ggplot2::facet_wrap(~ event, nrow = 1, scales = "free_x") +
    ggplot2::labs(
      x = "ROR (log10 scale, 95% CI)", y = NULL, colour = "Drug category",
      title = title %||% "Domain-stratified disproportionality forest grid"
    ) +
    ggplot2::theme_minimal(base_size = 10.5) +
    ggplot2::theme(
      strip.text = ggplot2::element_text(face = "bold", colour = "#103F6F"),
      legend.position = "bottom",
      panel.grid.minor = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", size = 12.5)
    )
}

#' Route-contamination gradient scatter plot
#'
#' Modeled on \code{exemplar_fig_gradient.png}: plots cell-conditional
#' local-route fraction (\code{local_fraction}, 0 to 1) on the x-axis against
#' the all-route / systemic-only ROR ratio (\code{ror_ratio}, log scale, null
#' line at 1) on the y-axis, coloured by formulation group with drug labels.
#'
#' @param df A \code{data.frame} with columns \code{drug},
#'   \code{local_fraction}, \code{ror_ratio}, and optional \code{group}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_route_contamination_ggplot <- function(df, title = NULL) {
  if (!all(c("drug", "local_fraction", "ror_ratio") %in% names(df))) {
    stop("`df` must have columns `drug`, `local_fraction`, and `ror_ratio`.", call. = FALSE)
  }
  d <- df[is.finite(df$local_fraction) & is.finite(df$ror_ratio) & df$ror_ratio > 0, , drop = FALSE]
  if (nrow(d) == 0) stop("No valid rows for route contamination plot.", call. = FALSE)
  if (!"group" %in% names(d)) d$group <- "All drugs"

  ggplot2::ggplot(d, ggplot2::aes(x = local_fraction, y = ror_ratio, colour = group)) +
    ggplot2::geom_hline(yintercept = 1, linetype = 2, colour = "#94A3B8", linewidth = 0.6) +
    ggplot2::geom_point(size = 3.2, alpha = 0.9) +
    ggplot2::geom_text(ggplot2::aes(label = drug), hjust = -0.15, vjust = -0.35,
                       size = 3.0, colour = "#1F2937", show.legend = FALSE, check_overlap = TRUE) +
    ggplot2::scale_x_continuous(limits = c(0, 1.12), breaks = seq(0, 1, 0.2)) +
    ggplot2::scale_y_log10() +
    ggplot2::scale_colour_manual(values = c("#3B78B5", "#C8631E", "#14613A", "#7B3294"),
                                 name = NULL) +
    ggplot2::labs(
      x = "Cell-conditional local-route fraction",
      y = "All-route ROR / route-aware systemic ROR",
      title = title %||% "Formulation contamination scales with local-route fraction"
    ) +
    ggplot2::theme_classic(base_size = 11) +
    ggplot2::theme(
      legend.position = "top",
      legend.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", hjust = 0.5)
    )
}

#' Domain-conditional local-route fraction heatmap
#'
#' Modeled on \code{method_v2_fig_pidomain.png}: computes for each drug x
#' adverse event domain the fraction of route-resolved cases attributed to
#' local (topical / ophthalmic / nasal) administration, and plots a 0.0-to-1.0
#' RdYlBu-reversed heatmap with 2-decimal annotations.
#'
#' @param data Case-level \code{data.frame} with \code{route},
#'   \code{drug_col}, and \code{event_col}.
#' @param drugs Character vector of target drugs.
#' @param event_groups Clinical event group dictionary accepted by
#'   \code{\link{read_event_dictionary}}.
#' @param drug_col,event_col Column names for drug and event.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_local_fraction_heatmap_ggplot <- function(data, drugs, event_groups,
                                              drug_col = "drugname",
                                              event_col = "pt",
                                              title = NULL) {
  if (!"route" %in% names(data)) {
    stop("`route` column is required for phv_local_fraction_heatmap_ggplot().", call. = FALSE)
  }
  dict <- read_event_dictionary(event_groups)
  d <- flag_event_groups(data, dict, event_col = event_col, prefix = ".lf_")
  d$drug_l <- tolower(trimws(as.character(d[[drug_col]])))
  drugs_l <- unique(tolower(trimws(drugs)))
  d <- d[d$drug_l %in% drugs_l, , drop = FALSE]
  d$rbucket <- faers_route_bucket(d$route)
  d <- d[d$rbucket != "Missing/unknown", , drop = FALSE]
  if (nrow(d) == 0) stop("No route-resolved cases for local-fraction heatmap.", call. = FALSE)

  groups <- unique(dict$group)
  rows <- list()
  for (dr in drugs_l) {
    sub_dr <- d[d$drug_l == dr, , drop = FALSE]
    for (g in groups) {
      sub_g <- sub_dr[isTRUE_vec(sub_dr[[paste0(".lf_", g)]]), , drop = FALSE]
      if ("primaryid" %in% names(sub_g)) sub_g <- sub_g[!duplicated(sub_g$primaryid), , drop = FALSE]
      n_tot <- nrow(sub_g)
      frac <- if (n_tot > 0) mean(sub_g$rbucket == "Local") else 0
      rows[[length(rows) + 1]] <- data.frame(
        drug = dr, domain = g, local_frac = frac,
        lbl = sprintf("%.2f", frac), stringsAsFactors = FALSE
      )
    }
  }
  hdf <- do.call(rbind, rows)
  hdf$drug <- factor(hdf$drug, levels = rev(drugs_l))
  hdf$domain <- factor(hdf$domain, levels = groups)
  hdf$txt_col <- ifelse(hdf$local_frac >= 0.25 & hdf$local_frac <= 0.75, "#111827", "white")

  rdylbu_rev <- c("#2C3E99", "#3B78B5", "#ABD9E9", "#FFFFBF", "#FDAE61", "#D7191C", "#A50026")

  ggplot2::ggplot(hdf, ggplot2::aes(x = domain, y = drug, fill = local_frac)) +
    ggplot2::geom_tile(colour = NA) +
    ggplot2::geom_text(ggplot2::aes(label = lbl, colour = txt_col), size = 3.2, show.legend = FALSE) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_fill_gradientn(
      colours = rdylbu_rev, limits = c(0, 1),
      name = "Local-only\nfraction"
    ) +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% "Domain-conditional local-route fraction among route-resolved cases"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 30, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      panel.border = ggplot2::element_rect(colour = "#1F2937", fill = NA, linewidth = 0.7),
      plot.title = ggplot2::element_text(face = "bold", colour = "#103F6F", hjust = 0.5)
    )
}
