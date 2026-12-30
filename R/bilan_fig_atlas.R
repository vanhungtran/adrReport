# BILAN route-aware reporting atlas ---------------------------------------

#' Route-aware reporting atlas (mix + clustered heatmap + top forest)
#' @param results_dir Path to results/.
#' @param fig_dir Output directory.
#' @export
bilan_fig_atlas <- function(results_dir, fig_dir) {
  cfg <- bilan_config()
  type_lbl <- c(
    serious_infection = "Serious infection",
    herpesvirus_viral_infection = "Herpesvirus / viral",
    ocular_inflammation = "Ocular inflammation",
    cardiovascular_thrombotic = "Cardiovascular / thrombotic",
    malignancy = "Malignancy",
    hematologic = "Hematologic",
    hepatic_laboratory = "Hepatic laboratory",
    metabolic_lipid = "Metabolic / lipid",
    skin_cutaneous = "Skin / cutaneous",
    musculoskeletal = "Musculoskeletal",
    gastrointestinal = "Gastrointestinal",
    nervous_system = "Nervous system",
    respiratory = "Respiratory",
    general_constitutional = "General / constitutional",
    hypersensitivity = "Hypersensitivity",
    administration_site = "Administration site",
    product_use = "Product use / ineffectiveness",
    immune_inflammatory = "Immune / inflammatory",
    psychiatric = "Psychiatric",
    renal = "Renal",
    pregnancy = "Pregnancy / exposure",
    other = "Other / unclassified"
  )
  type_col <- c(
    "Serious infection" = "#c44536", "Herpesvirus / viral" = "#7b3294",
    "Ocular inflammation" = "#2b8cbe", "Cardiovascular / thrombotic" = "#b2182b",
    "Malignancy" = "#6c757d", "Hematologic" = "#5f6f95",
    "Hepatic laboratory" = "#e09f3e", "Metabolic / lipid" = "#009688",
    "Skin / cutaneous" = "#f4a261", "Musculoskeletal" = "#2a9d8f",
    "Gastrointestinal" = "#e76f51", "Nervous system" = "#6d597a",
    "Respiratory" = "#457b9d", "General / constitutional" = "#adb5bd",
    "Hypersensitivity" = "#e63946", "Administration site" = "#bc6c25",
    "Product use / ineffectiveness" = "#495057",
    "Immune / inflammatory" = "#9b2226", "Psychiatric" = "#577590",
    "Renal" = "#4d908e", "Pregnancy / exposure" = "#b5179e",
    "Other / unclassified" = "#868e96"
  )

  as_logi <- function(x) {
    if (is.logical(x)) return(x)
    toupper(as.character(x)) %in% c("TRUE", "T", "1")
  }

  d <- .bilan_read_tsv(file.path(results_dir, "route_sensitivity_drug_aetype_delta.tsv"))
  d <- d[d$canonical_drug %in% cfg$ad11, , drop = FALSE]
  d$type_lbl <- factor(unname(type_lbl[d$ae_type]), levels = unname(type_lbl))
  d$drug_lbl <- unname(cfg$drug_label[d$canonical_drug])
  d$robust <- as_logi(d$signal_robust_systemic_only)
  d$log2_ror <- log2(pmax(as.numeric(d$ror_systemic_only), 1e-6))
  d$route_sens <- is.finite(as.numeric(d$log2_ratio)) & abs(as.numeric(d$log2_ratio)) >= 0.15
  d$a_sys <- as.numeric(d$a_systemic_only)
  d$fill_value <- ifelse(d$a_sys >= 10, pmin(pmax(d$log2_ror, -2.5), 4), NA_real_)
  d$lab <- ifelse(
    d$a_sys >= 10,
    sprintf("%.1f%s\n%.1f\u2013%.1f",
            as.numeric(d$ror_systemic_only),
            ifelse(d$robust, "*", ""),
            as.numeric(d$ror_ci_lower_systemic_only),
            as.numeric(d$ror_ci_upper_systemic_only)),
    ""
  )
  d$txtcol <- ifelse(abs(d$log2_ror) >= 1.55 & d$a_sys >= 10, "white", "grey15")

  primary8 <- names(cfg$domain8)
  d8 <- d[d$ae_type %in% primary8, , drop = FALSE]
  d8$type_lbl <- factor(unname(cfg$domain8[d8$ae_type]), levels = cfg$domain8_order)

  # cluster on log2 ROR matrix
  wide <- reshape(
    d8[, c("drug_lbl", "type_lbl", "fill_value")],
    idvar = "drug_lbl", timevar = "type_lbl", direction = "wide"
  )
  rownames(wide) <- wide$drug_lbl
  mat <- as.matrix(wide[, -1, drop = FALSE])
  colnames(mat) <- sub("^fill_value\\.", "", colnames(mat))
  mat[is.na(mat)] <- 0
  if (nrow(mat) >= 2) {
    drug_order <- rownames(mat)[stats::hclust(stats::dist(mat))$order]
  } else {
    drug_order <- rownames(mat)
  }
  if (ncol(mat) >= 2) {
    type_order <- colnames(mat)[stats::hclust(stats::dist(t(mat)))$order]
  } else {
    type_order <- colnames(mat)
  }
  d$drug_lbl <- factor(d$drug_lbl, levels = drug_order)
  d8$drug_lbl <- factor(d8$drug_lbl, levels = drug_order)
  d8$type_lbl <- factor(as.character(d8$type_lbl), levels = type_order)

  stack_df <- d
  stack_df$a <- ifelse(is.na(stack_df$a_sys), 0, stack_df$a_sys)
  stack_df$pct <- ave(stack_df$a, stack_df$drug_lbl, FUN = function(x) x / max(sum(x), 1))
  stack_df$slice_lab <- ifelse(stack_df$pct >= 0.10, scales::percent(stack_df$pct, accuracy = 1), "")

  pA <- ggplot2::ggplot(stack_df, ggplot2::aes(a, drug_lbl, fill = type_lbl)) +
    ggplot2::geom_col(position = "fill", width = 0.9, colour = "white", linewidth = 0.1) +
    ggplot2::geom_text(
      ggplot2::aes(label = slice_lab),
      position = ggplot2::position_fill(vjust = 0.5), size = 1.7, colour = "grey15"
    ) +
    ggplot2::scale_x_continuous(labels = scales::percent_format(accuracy = 25),
                                breaks = c(0, 0.5, 1), position = "top") +
    ggplot2::scale_fill_manual(values = type_col, drop = FALSE, name = "AE type") +
    ggplot2::labs(title = "A. AE-type mix", x = NULL, y = NULL) +
    ggplot2::theme_minimal(base_size = 8) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.major.y = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold")
    ) +
    ggplot2::guides(fill = ggplot2::guide_legend(nrow = 3, byrow = TRUE))

  pB <- ggplot2::ggplot(d8, ggplot2::aes(type_lbl, drug_lbl, fill = fill_value)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.2) +
    ggplot2::geom_tile(
      data = d8[d8$route_sens, , drop = FALSE],
      fill = NA, colour = "#d95f02", linewidth = 0.8
    ) +
    ggplot2::geom_text(
      ggplot2::aes(label = lab, colour = txtcol),
      size = 2.2, lineheight = 0.9, fontface = "bold", show.legend = FALSE
    ) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_x_discrete(position = "top") +
    ggplot2::scale_fill_gradient2(
      low = "#2166ac", mid = "#f7f7f7", high = "#b2182b",
      midpoint = 0, limits = c(-2.5, 4), oob = scales::squish,
      na.value = "#eeeeee", name = expression(log[2] * "(ROR)")
    ) +
    ggplot2::labs(title = "B. Clustered systemic ROR (eight primary domains)",
                  x = NULL, y = NULL) +
    ggplot2::theme_minimal(base_size = 8) +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(angle = 35, hjust = 0, vjust = 0, size = 6),
      plot.title = ggplot2::element_text(face = "bold")
    )

  top <- .bilan_read_tsv(file.path(results_dir, "faers_drug_domain_disproportionality.tsv"))
  top <- top[top$role_scope == "primary_ps_ss" & top$background == "all_faers" &
               top$canonical_drug %in% cfg$ad11 & top$domain %in% primary8 &
               top$a >= 10 & top$ror >= 2 & top$ror_ci_lower > 1, , drop = FALSE]
  top <- do.call(rbind, lapply(split(top, top$canonical_drug), function(g) {
    g[which.max(g$ror), , drop = FALSE]
  }))
  top$drug_lbl <- unname(cfg$drug_label[top$canonical_drug])
  top$domain_lbl <- unname(cfg$domain8[top$domain])
  top$row <- paste(top$drug_lbl, "\u00b7", top$domain_lbl)
  top <- top[order(-top$ror), ]
  top$row <- factor(top$row, levels = rev(unique(top$row)))
  top$ci_label <- sprintf("%.1f (%.1f\u2013%.1f)", top$ror, top$ror_ci_lower, top$ror_ci_upper)

  pC <- ggplot2::ggplot(top, ggplot2::aes(ror, row, colour = domain_lbl)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "#666666") +
    ggplot2::geom_errorbar(
      ggplot2::aes(xmin = ror_ci_lower, xmax = ror_ci_upper),
      orientation = "y", width = 0.18, linewidth = 0.45
    ) +
    ggplot2::geom_point(size = 1.9) +
    ggplot2::geom_text(ggplot2::aes(x = Inf, label = ci_label),
                       hjust = 1.05, size = 2.1, colour = "#17212b") +
    ggplot2::scale_x_log10(expand = ggplot2::expansion(mult = c(0.02, 0.55))) +
    ggplot2::scale_colour_manual(values = cfg$domain_color, name = "Domain") +
    ggplot2::labs(title = "C. Each drug's largest all-FAERS domain ROR (a >= 10)",
                  x = "ROR (log scale, 95% CI)", y = NULL) +
    ggplot2::theme_minimal(base_size = 8.3) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))

  p <- (pA | pB) / pC + patchwork::plot_layout(heights = c(1.35, 1))
  .bilan_save(p, "bilan_fig_atlas", fig_dir, width = 15.6, height = 11, dpi = 220)
}
