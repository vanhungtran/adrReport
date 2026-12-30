# BILAN class-background supplementary figure -----------------------------

#' Class-level domain maps and three-background forest
#' @param results_dir Path to results/.
#' @param revision_dir Path to results/revision.
#' @param fig_dir Output directory.
#' @export
bilan_fig_classbg <- function(results_dir, revision_dir, fig_dir) {
  cfg <- bilan_config()
  cl <- cfg$class_label[c("conventional_immunosuppressant", "il4_il13_biologic",
                          "jak_inhibitor")]
  dl <- cfg$domain8

  cd <- .bilan_read_tsv(file.path(results_dir, "faers_class_domain_disproportionality.tsv"))
  cd <- cd[cd$background == "all_faers" & cd$role_scope == "primary_ps_ss" &
             cd$drug_class != "statin", , drop = FALSE]
  cd$class_lbl <- unname(cl[cd$drug_class])
  cd$domain_lbl <- unname(dl[cd$domain])
  cd <- cd[!is.na(cd$class_lbl) & !is.na(cd$domain_lbl), , drop = FALSE]

  stack <- aggregate(a ~ class_lbl + domain_lbl, data = cd, FUN = sum)
  stack$prop <- ave(stack$a, stack$class_lbl, FUN = function(x) x / sum(x))
  stack$prop_label <- ifelse(stack$prop > 0.06, scales::percent(stack$prop, accuracy = 1), "")
  stack$domain_lbl <- factor(stack$domain_lbl, levels = cfg$domain8_order)
  stack$class_short <- dplyr::recode(
    as.character(stack$class_lbl),
    "Immunosuppressants" = "Immuno-\nsuppressants",
    "IL-4/IL-13 biologics" = "IL-4/IL-13\nbiologics",
    "JAK inhibitors" = "JAK\ninhibitors"
  )
  stack$class_short <- factor(
    stack$class_short,
    levels = c("Immuno-\nsuppressants", "IL-4/IL-13\nbiologics", "JAK\ninhibitors")
  )

  pA <- ggplot2::ggplot(stack, ggplot2::aes(class_short, prop, fill = domain_lbl)) +
    ggplot2::geom_col(width = 0.62, colour = "white", linewidth = 0.25) +
    ggplot2::geom_text(
      ggplot2::aes(label = prop_label),
      position = ggplot2::position_stack(vjust = 0.5),
      colour = "white", size = 2.4
    ) +
    ggplot2::scale_y_continuous(labels = scales::percent) +
    ggplot2::scale_fill_manual(values = cfg$domain_color, name = NULL) +
    ggplot2::labs(title = "A. Class AE-domain mix", x = NULL, y = NULL) +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold")
    ) +
    ggplot2::guides(fill = ggplot2::guide_legend(nrow = 2))

  cd <- cd[order(cd$class_lbl, cd$ror), ]
  cd$row <- paste(cd$class_lbl, "~", cd$domain_lbl)
  cd$row <- factor(cd$row, levels = rev(unique(cd$row)))
  pB <- ggplot2::ggplot(cd, ggplot2::aes(ror, row, colour = class_lbl)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "grey50") +
    ggplot2::geom_point(size = 1.8) +
    ggplot2::geom_errorbar(
      ggplot2::aes(xmin = ror_ci_lower, xmax = ror_ci_upper),
      orientation = "y", width = 0.2
    ) +
    ggplot2::scale_x_log10(expand = ggplot2::expansion(mult = c(0.02, 0.35))) +
    ggplot2::scale_colour_manual(values = cfg$class_color, name = NULL) +
    ggplot2::scale_y_discrete(labels = function(x) sub("^.* ~ ", "", x)) +
    ggplot2::labs(title = "B. Class x domain ROR (all-FAERS)",
                  x = "ROR (log)", y = NULL) +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))

  hl <- .bilan_read_csv(file.path(revision_dir, "headline_2x2_three_backgrounds.csv"))
  row_ord <- c(
    "IL-4/IL-13 biologics | Ocular inflammation",
    "Immunosuppressants | Herpesvirus / viral",
    "Immunosuppressants | Hepatic laboratory",
    "Immunosuppressants | Serious infection",
    "JAK inhibitors | Cardiovascular / thrombotic",
    "JAK inhibitors | Herpesvirus / viral",
    "JAK inhibitors | Serious infection",
    "JAK inhibitors | Metabolic / lipid"
  )
  hl$row <- paste(hl$class_lbl, hl$domain_lbl, sep = " | ")
  hl <- hl[hl$row %in% row_ord, , drop = FALSE]
  hl$row <- factor(hl$row, levels = rev(row_ord))
  hl$background_lbl <- factor(
    hl$background_lbl,
    levels = c("all-FAERS", "AD-therapy", "AD-indication")
  )
  bg_col <- c("all-FAERS" = "#103f6f", "AD-therapy" = "#d55e00",
              "AD-indication" = "#009e73")
  pC <- ggplot2::ggplot(hl, ggplot2::aes(ror, row, colour = background_lbl,
                                         shape = background_lbl)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2) +
    ggplot2::geom_linerange(
      ggplot2::aes(xmin = ror_ci_lower, xmax = ror_ci_upper),
      position = ggplot2::position_dodge(width = 0.62), linewidth = 0.55
    ) +
    ggplot2::geom_point(position = ggplot2::position_dodge(width = 0.62), size = 2) +
    ggplot2::scale_x_log10(breaks = c(0.5, 1, 2, 4, 8, 16, 24),
                           limits = c(0.45, 28)) +
    ggplot2::scale_colour_manual(values = bg_col, name = NULL) +
    ggplot2::scale_shape_manual(values = c(16, 17, 15), name = NULL) +
    ggplot2::labs(title = "C. Headline contrasts across three backgrounds",
                  x = "ROR (log)", y = NULL) +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))

  p <- (pA | pB) / pC + patchwork::plot_layout(heights = c(1.15, 0.95))
  .bilan_save(p, "bilan_fig_classbg", fig_dir, width = 13.2, height = 10.2, dpi = 220)
}
