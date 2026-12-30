# BILAN primary summary + drug-level table + route wrapper ----------------

#' Primary 24-cell / three-background summary figure
#' @param revision_dir Path to results/revision.
#' @param fig_dir Output directory.
#' @export
bilan_fig_primary_summary <- function(revision_dir, fig_dir) {
  cfg <- bilan_config()
  hl <- .bilan_read_csv(file.path(revision_dir, "headline_2x2_three_backgrounds.csv"))
  prim <- .bilan_read_csv(file.path(revision_dir, "primary_24cell_allfaers.csv"))

  bg_col <- c("all-FAERS" = cfg$navy, "AD-therapy" = cfg$orange,
              "AD-indication" = "#17855F")

  # Panel A: headline forest
  if (!"background_lbl" %in% names(hl) && "background" %in% names(hl)) {
    hl$background_lbl <- hl$background
  }
  hl$row <- paste(hl$class_lbl, hl$domain_lbl, sep = " | ")
  pA <- ggplot2::ggplot(hl, ggplot2::aes(ror, row, colour = background_lbl)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2) +
    ggplot2::geom_linerange(
      ggplot2::aes(xmin = ror_ci_lower, xmax = ror_ci_upper),
      position = ggplot2::position_dodge(width = 0.55)
    ) +
    ggplot2::geom_point(position = ggplot2::position_dodge(width = 0.55), size = 2) +
    ggplot2::scale_x_log10() +
    ggplot2::scale_colour_manual(values = bg_col, name = NULL) +
    ggplot2::labs(title = "A. Headline contrasts (three backgrounds)",
                  x = "ROR (log)", y = NULL) +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold", colour = cfg$navy))

  # Panel B: 3 x 8 heatmap from primary_24cell
  class_col <- intersect(c("class_lbl", "drug_class", "class"), names(prim))[1]
  dom_col <- intersect(c("domain_lbl", "domain"), names(prim))[1]
  ror_col <- intersect(c("ror", "ROR"), names(prim))[1]
  prim$class_lbl <- prim[[class_col]]
  prim$domain_lbl <- prim[[dom_col]]
  # map domain codes if needed
  if (all(prim$domain_lbl %in% names(cfg$domain8))) {
    prim$domain_lbl <- unname(cfg$domain8[prim$domain_lbl])
  }
  if (all(prim$class_lbl %in% names(cfg$class_label))) {
    prim$class_lbl <- unname(cfg$class_label[prim$class_lbl])
  }
  prim$ror <- as.numeric(prim[[ror_col]])
  prim$log2_ror <- log2(pmax(prim$ror, 1e-6))
  pB <- ggplot2::ggplot(prim, ggplot2::aes(domain_lbl, class_lbl, fill = log2_ror)) +
    ggplot2::geom_tile(colour = "white") +
    ggplot2::geom_text(ggplot2::aes(label = sprintf("%.1f", ror)), size = 2.8) +
    ggplot2::scale_fill_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = 0, name = expression(log[2]*ROR)
    ) +
    ggplot2::labs(title = "B. Primary 3 x 8 all-FAERS ROR heatmap",
                  x = NULL, y = NULL) +
    ggplot2::theme_minimal(base_size = 9) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 30, hjust = 1),
      panel.grid = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", colour = cfg$navy)
    )

  p <- pA / pB + patchwork::plot_layout(heights = c(1.1, 1))
  .bilan_save(p, "bilan_fig_primary_summary", fig_dir,
              width = 12, height = 10, dpi = 200)
}

#' Route stacked bars for AD11 (manuscript filename)
#' @param intermediate_dir Path to intermediate/.
#' @param fig_dir,table_dir Output directories.
#' @export
bilan_fig_route <- function(intermediate_dir, fig_dir, table_dir) {
  cfg <- bilan_config()
  if (!requireNamespace("arrow", quietly = TRUE)) {
    stop("Package 'arrow' is required for bilan_fig_route().")
  }
  keep <- as.data.frame(arrow::read_parquet(
    .bilan_require(file.path(intermediate_dir, "faers_case_keep_map.parquet"))
  ))
  kept <- keep$primaryid[isTRUE(keep$kept) | keep$kept == TRUE | keep$kept == 1]
  drug <- as.data.frame(arrow::read_parquet(
    .bilan_require(file.path(intermediate_dir, "faers_drug_dedup_matched_allroute.parquet")),
    col_select = c("primaryid", "caseid", "canonical_drug", "role_cod",
                   "route", "include_primary")
  ))
  drug <- drug[drug$canonical_drug %in% cfg$ad11 &
                 toupper(as.character(drug$role_cod)) %in% c("PS", "SS") &
                 drug$primaryid %in% kept, ]
  if ("include_primary" %in% names(drug)) {
    ip <- as.character(drug$include_primary)
    drug <- drug[ip %in% c("1", "True", "true") | drug$include_primary == 1 |
                   is.na(drug$include_primary), ]
  }
  mix <- phv_route_counts(
    drug, drugs = cfg$ad11, drug_col = "canonical_drug",
    case_col = "caseid", roles = c("PS", "SS"),
    drug_labels = cfg$drug_label
  )
  p <- phv_route_ggplot(
    mix,
    title = "FAERS route mix for 11 systemic AD therapies",
    subtitle = "PS+SS unique cases; each segment shows % and n"
  )
  paths <- .bilan_save(p, "PROPOSAL_route_stacked_bars_ad11", fig_dir,
                       width = 9.2, height = 6.8, dpi = 180)
  # also manuscript-ish alias
  paths2 <- .bilan_save(p, "bilan_fig_route_mix", fig_dir,
                        width = 9.2, height = 6.8, dpi = 180)
  dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)
  csv_out <- file.path(table_dir, "route_caselevel_mix_ad11.csv")
  utils::write.csv(mix, csv_out, row.names = FALSE)
  c(paths, paths2, csv = csv_out)
}

#' Drug-level Table 1 (known-sys vs all-route + dupilumab contrasts)
#' @param revision_dir Path to results/revision.
#' @param table_dir Output directory.
#' @export
bilan_table_drug_level <- function(revision_dir, table_dir) {
  cfg <- bilan_config()
  route <- .bilan_read_csv(file.path(revision_dir, "route_all_vs_known_systemic_drug_domain.csv"))
  unadj <- .bilan_read_csv(file.path(revision_dir, "dupilumab_comparator.csv"))
  unadj <- unadj[unadj$level == "drug", , drop = FALSE]
  adj_path <- file.path(revision_dir, "drug_level_adjusted_or_dupiref.csv")
  adj <- if (file.exists(adj_path)) .bilan_read_csv(adj_path) else NULL

  fmt_ror <- function(x) {
    x <- as.numeric(x)
    ifelse(is.na(x), "---", ifelse(x < 1, sprintf("%.2f", x), sprintf("%.1f", x)))
  }
  fmt_ci <- function(est, lo, hi) {
    paste0(fmt_ror(est), " (", fmt_ror(lo), "--", fmt_ror(hi), ")")
  }

  known <- route[route$scope == "known_systemic", ]
  allr <- route[route$scope == "all_route", ]
  rows <- list()
  for (dr in cfg$ad11) {
    for (dom in names(cfg$domain8)) {
      k <- known[known$canonical_drug == dr & known$domain == dom, , drop = FALSE]
      a <- allr[allr$canonical_drug == dr & allr$domain == dom, , drop = FALSE]
      u <- unadj[unadj$index_group == dr & unadj$domain == dom, , drop = FALSE]
      aj <- if (!is.null(adj)) {
        adj[adj$canonical_drug == dr & adj$domain == dom, , drop = FALSE]
      } else {
        data.frame()
      }
      unadj_s <- if (nrow(u)) {
        fmt_ci(u$ror[1], u$ror_ci_lower[1], u$ror_ci_upper[1])
      } else if (dr == "dupilumab") {
        "reference"
      } else {
        "---"
      }
      or_col <- if (!is.null(adj)) {
        intersect(c("or_adj", "or", "adjusted_or", "OR"), names(adj))[1]
      } else NA_character_
      lo_col <- if (!is.null(adj)) {
        intersect(c("or_ci_lower", "or_lower", "ci_lower"), names(adj))[1]
      } else NA_character_
      hi_col <- if (!is.null(adj)) {
        intersect(c("or_ci_upper", "or_upper", "ci_upper"), names(adj))[1]
      } else NA_character_
      adj_s <- if (nrow(aj) && !is.na(or_col)) {
        if (!is.na(lo_col) && !is.na(hi_col)) {
          fmt_ci(aj[[or_col]][1], aj[[lo_col]][1], aj[[hi_col]][1])
        } else {
          fmt_ror(aj[[or_col]][1])
        }
      } else if (dr == "dupilumab") {
        "reference"
      } else {
        "---"
      }
      rows[[length(rows) + 1]] <- data.frame(
        Drug = cfg$drug_label[dr],
        Domain = cfg$domain8[dom],
        Known_sys_ROR = if (nrow(k)) {
          fmt_ci(k$ror[1], k$ror_ci_lower[1], k$ror_ci_upper[1])
        } else "---",
        All_route_ROR = if (nrow(a)) {
          fmt_ci(a$ror[1], a$ror_ci_lower[1], a$ror_ci_upper[1])
        } else "---",
        Dupilumab_unadj = unadj_s,
        Dupilumab_adj = adj_s,
        stringsAsFactors = FALSE
      )
    }
  }
  tab <- do.call(rbind, rows)
  dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)
  csv_out <- file.path(table_dir, "drug_level_table.csv")
  utils::write.csv(tab, csv_out, row.names = FALSE)

  # simple LaTeX tabular
  tex_out <- file.path(table_dir, "drug_level_table.tex")
  lines <- c(
    "% Auto-generated by faersReport::bilan_table_drug_level()",
    "\\begin{tabular}{llllll}",
    "\\hline",
    "Drug & Domain & Known-sys ROR & All-route ROR & Dupilumab unadj & Dupilumab adj \\\\",
    "\\hline"
  )
  for (i in seq_len(nrow(tab))) {
    lines <- c(lines, paste(
      tab$Drug[i], tab$Domain[i], tab$Known_sys_ROR[i], tab$All_route_ROR[i],
      tab$Dupilumab_unadj[i], tab$Dupilumab_adj[i],
      sep = " & "
    ), " \\\\")
  }
  lines <- c(lines, "\\hline", "\\end{tabular}")
  writeLines(lines, tex_out)
  c(csv = csv_out, tex = tex_out)
}
