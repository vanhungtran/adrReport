# BILAN combined context + bubble network figures -------------------------

#' Combined reporting context figure
#'
#' Panels: A cumulative timeline, B route mix, C bubble matrix, D network
#' (ggraph), E time-to-onset.
#'
#' @param results_dir,revision_dir,intermediate_dir Input directories.
#' @param fig_dir Output directory.
#' @export
bilan_fig_combined_context <- function(results_dir, revision_dir,
                                       intermediate_dir, fig_dir) {
  cfg <- bilan_config()
  panels <- list()

  # A: cumulative unique cases
  tl <- .bilan_read_csv(file.path(revision_dir, "drug_followup_timeline.csv"))
  qpath <- file.path(results_dir, "faers_drug_domain_quarterly.tsv")
  if (file.exists(qpath)) {
    q <- .bilan_read_tsv(qpath)
    q <- q[q$canonical_drug %in% cfg$ad11, ]
    q$qx <- as.numeric(q$year) + (as.numeric(q$quarter) - 1) / 4
    # unique n_drug per drug-quarter (take max across domains)
    qq <- aggregate(n_drug ~ canonical_drug + qx + drug_class, data = q, FUN = max)
    qq <- qq[order(qq$canonical_drug, qq$qx), ]
    qq$n_cum <- ave(qq$n_drug, qq$canonical_drug, FUN = cumsum)
    qq$drug <- factor(cfg$drug_label[qq$canonical_drug],
                      levels = cfg$drug_label[cfg$ad11])
    panels$A <- ggplot2::ggplot(qq, ggplot2::aes(qx, n_cum, colour = drug)) +
      ggplot2::geom_line(linewidth = 0.7) +
      ggplot2::scale_y_log10(labels = scales::comma, breaks = c(1e2, 1e3, 1e4, 1e5, 1e6)) +
      ggplot2::coord_cartesian(ylim = c(50, NA)) +
      ggplot2::labs(title = "A. Cumulative unique cases", x = NULL, y = "Cases (log)",
                    colour = NULL) +
      ggplot2::theme_bw(base_size = 8) +
      ggplot2::theme(legend.position = "bottom",
                     plot.title = ggplot2::element_text(face = "bold")) +
      ggplot2::guides(colour = ggplot2::guide_legend(nrow = 2))
  }

  # B: route mix from proposal-style case data or sensitivity file
  rpath <- file.path(results_dir, "route_sensitivity_drug_aetype.tsv")
  if (requireNamespace("arrow", quietly = TRUE) &&
      file.exists(file.path(intermediate_dir, "faers_drug_dedup_matched_allroute.parquet")) &&
      file.exists(file.path(intermediate_dir, "faers_case_keep_map.parquet"))) {
    panels$B <- tryCatch({
      keep <- as.data.frame(arrow::read_parquet(
        file.path(intermediate_dir, "faers_case_keep_map.parquet")
      ))
      kept <- keep$primaryid[keep$kept]
      drug <- as.data.frame(arrow::read_parquet(
        file.path(intermediate_dir, "faers_drug_dedup_matched_allroute.parquet"),
        col_select = c("primaryid", "caseid", "canonical_drug", "role_cod",
                       "route", "include_primary")
      ))
      drug <- drug[drug$canonical_drug %in% cfg$ad11 &
                     toupper(drug$role_cod) %in% c("PS", "SS") &
                     drug$primaryid %in% kept, ]
      # prefer include_primary if present
      if ("include_primary" %in% names(drug)) {
        ip <- as.character(drug$include_primary)
        drug <- drug[ip %in% c("1", "True", "true") | drug$include_primary == 1, ]
      }
      mix <- phv_route_counts(drug, drugs = cfg$ad11, drug_col = "canonical_drug",
                              case_col = "caseid", roles = c("PS", "SS"),
                              drug_labels = cfg$drug_label)
      phv_route_ggplot(mix, title = "B. Route mix", subtitle = NULL,
                       label_min_pct = 8)
    }, error = function(e) NULL)
  }

  # C + D from route_sensitivity systemic_only
  if (file.exists(rpath)) {
    rs <- .bilan_read_tsv(rpath)
    if ("scope" %in% names(rs)) {
      rs <- rs[rs$scope == "systemic_only" | is.na(rs$scope), ]
    }
    # tolerate ae_type or domain
    ae_col <- if ("ae_type" %in% names(rs)) "ae_type" else "domain"
    rs <- rs[rs$canonical_drug %in% cfg$ad11, ]
    rs$drug <- factor(cfg$drug_label[rs$canonical_drug],
                      levels = cfg$drug_label[cfg$ad11])
    if (ae_col %in% names(rs) && "a" %in% names(rs)) {
      rs$ae <- rs[[ae_col]]
      # top domains overall
      top_ae <- names(sort(tapply(rs$a, rs$ae, sum), decreasing = TRUE))[1:12]
      rs2 <- rs[rs$ae %in% top_ae, ]
      panels$C <- ggplot2::ggplot(rs2, ggplot2::aes(drug, ae, size = a, colour = a)) +
        ggplot2::geom_point(alpha = 0.85) +
        ggplot2::scale_size_area(max_size = 12) +
        ggplot2::scale_colour_gradient(low = "#DEEBF7", high = "#08519C") +
        ggplot2::labs(title = "C. Drug x AE-family bubble", x = NULL, y = NULL) +
        ggplot2::theme_bw(base_size = 8) +
        ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 35, hjust = 1),
                       plot.title = ggplot2::element_text(face = "bold"))

      if (requireNamespace("igraph", quietly = TRUE) &&
          requireNamespace("ggraph", quietly = TRUE)) {
        edges <- rs2[rs2$a > 0, c("canonical_drug", "ae", "a")]
        names(edges) <- c("from", "to", "weight")
        edges$from <- cfg$drug_label[edges$from]
        g <- igraph::graph_from_data_frame(edges, directed = FALSE)
        panels$D <- ggraph::ggraph(g, layout = "linear", circular = TRUE) +
          ggraph::geom_edge_arc(ggplot2::aes(width = weight), alpha = 0.25,
                                colour = "#5B7C99") +
          ggraph::geom_node_point(size = 3, colour = cfg$navy) +
          ggraph::geom_node_text(ggplot2::aes(label = name), size = 2.4,
                                 repel = TRUE) +
          ggraph::scale_edge_width(range = c(0.2, 2.5), guide = "none") +
          ggplot2::labs(title = "D. Drug–domain network") +
          ggplot2::theme_void(base_size = 9) +
          ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", hjust = 0.5))
      }
    }
  }

  # E: TTO bins
  tto <- file.path(revision_dir, "drug_tto_bins.csv")
  if (file.exists(tto)) {
    tb <- .bilan_read_csv(tto)
    tb <- tb[tb$canonical_drug %in% cfg$ad11, ]
    tb$drug <- factor(cfg$drug_label[tb$canonical_drug],
                      levels = rev(cfg$drug_label[cfg$ad11]))
    bin_col <- intersect(c("bin", "tto_bin", "window"), names(tb))[1]
    pct_col <- intersect(c("pct", "percent", "proportion"), names(tb))[1]
    if (!is.na(bin_col) && !is.na(pct_col)) {
      tb$bin <- tb[[bin_col]]
      tb$pct <- as.numeric(tb[[pct_col]])
      if (max(tb$pct, na.rm = TRUE) <= 1.5) tb$pct <- 100 * tb$pct
      panels$E <- ggplot2::ggplot(tb, ggplot2::aes(pct, drug, fill = bin)) +
        ggplot2::geom_col(width = 0.72) +
        ggplot2::labs(title = "E. Time-to-onset bins", x = "%", y = NULL, fill = NULL) +
        ggplot2::theme_minimal(base_size = 8) +
        ggplot2::theme(legend.position = "bottom",
                       plot.title = ggplot2::element_text(face = "bold"))
    }
  }

  if (!length(panels)) stop("No combined-context panels could be built.")
  p <- patchwork::wrap_plots(panels, ncol = 2)
  .bilan_save(p, "bilan_fig_combined_context", fig_dir,
              width = 14, height = 10, dpi = 200)
}

#' Bubble matrix + circular network combined figure
#' @param results_dir Path to results/.
#' @param fig_dir Output directory.
#' @export
bilan_fig_bubble_combined <- function(results_dir, fig_dir) {
  cfg <- bilan_config()
  rpath <- .bilan_require(file.path(results_dir, "route_sensitivity_drug_aetype.tsv"))
  rs <- .bilan_read_tsv(rpath)
  if ("scope" %in% names(rs)) rs <- rs[rs$scope == "systemic_only", ]
  ae_col <- if ("ae_type" %in% names(rs)) "ae_type" else "domain"
  rs <- rs[rs$canonical_drug %in% cfg$ad11, ]
  rs$drug <- factor(cfg$drug_label[rs$canonical_drug], levels = cfg$drug_label[cfg$ad11])
  rs$ae <- rs[[ae_col]]
  top_ae <- names(sort(tapply(rs$a, rs$ae, sum), decreasing = TRUE))
  top_ae <- top_ae[seq_len(min(16, length(top_ae)))]
  rs <- rs[rs$ae %in% top_ae, ]

  p_mat <- ggplot2::ggplot(rs, ggplot2::aes(drug, ae, size = a, colour = log2(pmax(ror, 1e-6)))) +
    ggplot2::geom_point(alpha = 0.9) +
    ggplot2::scale_size_area(max_size = 14, name = "a") +
    ggplot2::scale_colour_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = 0, name = expression(log[2]*ROR)
    ) +
    ggplot2::labs(title = "B. Drug x AE-family matrix", x = NULL, y = NULL) +
    ggplot2::theme_bw(base_size = 8) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 35, hjust = 1),
                   plot.title = ggplot2::element_text(face = "bold"))

  p_net <- NULL
  if (requireNamespace("igraph", quietly = TRUE) &&
      requireNamespace("ggraph", quietly = TRUE)) {
    edges <- rs[rs$a > 0, c("canonical_drug", "ae", "a")]
    names(edges) <- c("from", "to", "weight")
    edges$from <- cfg$drug_label[edges$from]
    g <- igraph::graph_from_data_frame(edges, directed = FALSE)
    p_net <- ggraph::ggraph(g, layout = "linear", circular = TRUE) +
      ggraph::geom_edge_arc(ggplot2::aes(width = weight), alpha = 0.3,
                            colour = "#FF5A76") +
      ggraph::geom_node_point(size = 3.2, colour = "#103F6F") +
      ggraph::geom_node_text(ggplot2::aes(label = name), size = 2.3, repel = TRUE) +
      ggraph::scale_edge_width(range = c(0.15, 2.2), guide = "none") +
      ggplot2::labs(title = "A. Circular reporting network") +
      ggplot2::theme_void() +
      ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", hjust = 0.5))
  }

  p <- if (is.null(p_net)) p_mat else p_net | p_mat
  .bilan_save(p, "bilan_fig_bubble_combined", fig_dir,
              width = 14, height = 7.5, dpi = 200)
}
