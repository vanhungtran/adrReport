# BILAN active-comparator figures -----------------------------------------

#' Class-level dupilumab comparator forest (bilan_fig_comparator)
#' @param revision_dir Path to results/revision.
#' @param fig_dir Output directory.
#' @return Named path vector.
#' @export
bilan_fig_comparator <- function(revision_dir, fig_dir) {
  cfg <- bilan_config()
  main <- .bilan_read_csv(file.path(revision_dir, "dupilumab_comparator.csv"))
  main <- main[main$level == "class", , drop = FALSE]
  st <- .bilan_read_csv(file.path(revision_dir, "dupilumab_comparator_strata.csv"))

  span <- dplyr::summarise(
    dplyr::group_by(st, .data$index_group, .data$domain),
    lo_s = min(.data$ror),
    hi_s = max(.data$ror),
    stable = all(.data$ror_ci_lower > 1) | all(.data$ror_ci_upper < 1),
    swing = max(.data$ror) / min(.data$ror),
    .groups = "drop"
  )

  dat <- dplyr::left_join(
    dplyr::select(main, .data$index_group, .data$domain, .data$a, .data$ror,
                  .data$ror_ci_lower, .data$ror_ci_upper),
    span,
    by = c("index_group", "domain")
  )
  grp_lbl <- c(jak_inhibitor = "JAK inhibitors",
               conventional_immunosuppressant = "Immunosuppressants")
  dat$grp <- factor(grp_lbl[dat$index_group], levels = unname(grp_lbl))
  dat$dom <- factor(cfg$domain8[dat$domain], levels = rev(cfg$domain8_order))
  dat$verdict <- ifelse(
    dat$stable,
    "Direction-stable across report channel",
    "Crosses unity within channel strata"
  )
  dat$lab <- ifelse(dat$ror >= 1, sprintf("%.1f", dat$ror), sprintf("%.2f", dat$ror))
  dat$swing_lab <- sprintf("%.1f\u00d7", dat$swing)

  p <- ggplot2::ggplot(dat, ggplot2::aes(y = dom)) +
    ggplot2::geom_vline(xintercept = 1, colour = "grey35", linewidth = 0.45) +
    ggplot2::geom_linerange(
      ggplot2::aes(xmin = lo_s, xmax = hi_s),
      colour = cfg$grey, linewidth = 3.1, alpha = 0.9
    ) +
    ggplot2::geom_errorbar(
      ggplot2::aes(xmin = ror_ci_lower, xmax = ror_ci_upper),
      orientation = "y", width = 0, colour = cfg$navy, linewidth = 0.6
    ) +
    ggplot2::geom_point(
      ggplot2::aes(x = ror, shape = verdict, colour = verdict),
      size = 2.4, fill = "white", stroke = 0.9
    ) +
    ggplot2::geom_text(
      ggplot2::aes(x = ror, label = lab),
      vjust = -1.15, size = 2.65, colour = cfg$navy
    ) +
    ggplot2::geom_text(
      ggplot2::aes(x = 110, label = swing_lab),
      size = 2.4, colour = "#555555"
    ) +
    ggplot2::scale_x_log10(limits = c(0.05, 150),
                           breaks = c(0.1, 0.5, 1, 5, 25, 100)) +
    ggplot2::scale_shape_manual(values = c(21, 24)) +
    ggplot2::scale_colour_manual(values = c(cfg$navy, cfg$accent)) +
    ggplot2::facet_wrap(~grp, ncol = 2) +
    ggplot2::labs(
      title = "A. Class-level active-comparator contrasts against dupilumab",
      x = "ROR vs dupilumab (log scale)", y = NULL,
      colour = NULL, shape = NULL
    ) +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold", colour = cfg$navy),
      strip.text = ggplot2::element_text(face = "bold", colour = cfg$navy)
    )

  paths <- .bilan_save(p, "bilan_fig_comparator", fig_dir,
                       width = 6.5, height = 3.9, dpi = 300)

  # Merged active-comparator figure: class forest + drug heatmap
  heat_paths <- bilan_fig_comparator_drugs(revision_dir, fig_dir)
  # Also write merged composite name expected by manuscript
  merged <- patchwork::wrap_plots(
    p, .bilan_read_heatmap_gg(revision_dir), ncol = 1, heights = c(0.9, 1.2)
  )
  extra <- .bilan_save(merged, "bilan_fig_active_comparator_merged", fig_dir,
                       width = 12, height = 11, dpi = 220)
  c(paths, heat_paths, extra)
}

.bilan_read_heatmap_gg <- function(revision_dir) {
  # internal: return ggplot only (no save)
  cfg <- bilan_config()
  df <- .bilan_read_csv(file.path(revision_dir, "dupilumab_comparator.csv"))
  df <- df[df$level == "drug", , drop = FALSE]
  drug_order <- setdiff(cfg$ad11, "dupilumab")
  df <- df[df$index_group %in% drug_order, , drop = FALSE]
  df$drug <- factor(cfg$drug_label[df$index_group],
                    levels = rev(cfg$drug_label[drug_order]))
  df$dom <- factor(cfg$domain8[df$domain], levels = cfg$domain8_order)
  df$lab <- ifelse(df$ror >= 1, sprintf("%.1f", df$ror), sprintf("%.2f", df$ror))
  df$italic <- df$a < 10
  # mark max ROR >= 2 per drug
  df$max_flag <- FALSE
  for (dr in unique(df$index_group)) {
    rows <- which(df$index_group == dr)
    i <- rows[which.max(df$ror[rows])]
    if (df$ror[i] >= 2) df$max_flag[i] <- TRUE
  }
  ggplot2::ggplot(df, ggplot2::aes(dom, drug, fill = ror)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.6) +
    ggplot2::geom_tile(
      data = df[df$max_flag, , drop = FALSE],
      fill = NA, colour = "#E8A33D", linewidth = 1.4
    ) +
    ggplot2::geom_text(
      ggplot2::aes(label = lab, fontface = ifelse(italic, "italic", "plain")),
      size = 3.1
    ) +
    ggplot2::scale_fill_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = 1, trans = "log10",
      breaks = c(0.1, 0.5, 1, 5, 25, 100),
      name = "ROR vs\ndupilumab"
    ) +
    ggplot2::scale_x_discrete(position = "top") +
    ggplot2::labs(
      title = "B. Drug-level active-comparator contrasts against dupilumab",
      x = NULL, y = NULL
    ) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", colour = cfg$navy),
      axis.text.x = ggplot2::element_text(face = "bold", colour = cfg$navy, size = 8)
    )
}

#' Drug-level dupilumab comparator ROR heatmap
#' @inheritParams bilan_fig_comparator
#' @export
bilan_fig_comparator_drugs <- function(revision_dir, fig_dir) {
  p <- .bilan_read_heatmap_gg(revision_dir)
  .bilan_save(p, "bilan_fig_comparator_drugs", fig_dir,
              width = 14.5, height = 9.5, dpi = 220)
}

#' Drug-level unadjusted ROR forest vs dupilumab
#' @inheritParams bilan_fig_comparator
#' @export
bilan_fig_comparator_forest <- function(revision_dir, fig_dir) {
  cfg <- bilan_config()
  df <- .bilan_read_csv(file.path(revision_dir, "dupilumab_comparator.csv"))
  df <- df[df$level == "drug", , drop = FALSE]
  drug_order <- setdiff(cfg$ad11, "dupilumab")
  df <- df[df$index_group %in% drug_order, , drop = FALSE]
  df$drug <- factor(cfg$drug_label[df$index_group],
                    levels = rev(cfg$drug_label[drug_order]))
  df$dom <- factor(cfg$domain8[df$domain], levels = rev(cfg$domain8_order))
  df$row <- interaction(df$dom, df$drug, sep = " | ", lex.order = TRUE)

  p <- ggplot2::ggplot(df, ggplot2::aes(x = ror, y = drug)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "grey40") +
    ggplot2::geom_errorbar(
      ggplot2::aes(xmin = ror_ci_lower, xmax = ror_ci_upper),
      orientation = "y", width = 0.2, colour = cfg$navy
    ) +
    ggplot2::geom_point(colour = cfg$navy, size = 1.8) +
    ggplot2::scale_x_log10() +
    ggplot2::facet_wrap(~dom, ncol = 2) +
    ggplot2::labs(
      title = "Drug-level ROR forest vs dupilumab (unadjusted)",
      x = "ROR (log scale)", y = NULL
    ) +
    ggplot2::theme_bw(base_size = 9) +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", colour = cfg$navy))

  paths <- .bilan_save(p, "bilan_fig_comparator_drugs_forest", fig_dir,
                       width = 11, height = 12, dpi = 200)

  # Paired heatmap using adjusted OR when available
  adj_path <- file.path(revision_dir, "drug_level_adjusted_or_dupiref.csv")
  if (file.exists(adj_path)) {
    adj <- .bilan_read_csv(adj_path)
    adj$drug <- factor(cfg$drug_label[adj$canonical_drug],
                       levels = rev(cfg$drug_label[drug_order]))
    adj$dom <- factor(cfg$domain8[adj$domain], levels = cfg$domain8_order)
    or_col <- if ("or_adj" %in% names(adj)) "or_adj" else if ("or" %in% names(adj)) "or" else "ror"
    if (!or_col %in% names(adj)) {
      # try common names
      cand <- grep("or|ror", names(adj), value = TRUE, ignore.case = TRUE)
      or_col <- cand[1]
    }
    adj$val <- as.numeric(adj[[or_col]])
    p2 <- ggplot2::ggplot(adj, ggplot2::aes(dom, drug, fill = val)) +
      ggplot2::geom_tile(colour = "white") +
      ggplot2::scale_fill_gradient2(
        low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
        midpoint = 1, trans = "log10", name = "Adj OR"
      ) +
      ggplot2::scale_x_discrete(position = "top") +
      ggplot2::labs(title = "Adjusted OR vs dupilumab", x = NULL, y = NULL) +
      ggplot2::theme_minimal(base_size = 10) +
      ggplot2::theme(
        panel.grid = ggplot2::element_blank(),
        plot.title = ggplot2::element_text(face = "bold", colour = cfg$navy)
      )
    unadj <- .bilan_read_heatmap_gg(revision_dir) +
      ggplot2::labs(title = "Unadjusted ROR vs dupilumab")
    paired <- patchwork::wrap_plots(unadj, p2, ncol = 1)
    paths <- c(paths, .bilan_save(paired, "bilan_fig_comparator_drugs_paired",
                                  fig_dir, width = 12, height = 14, dpi = 200))
  }
  paths
}
