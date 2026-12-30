# BILAN baseline supplementary figure (panels A-F) ------------------------

#' Baseline and reporter characteristics (supp figure)
#'
#' Panels A (age/sex), D (occupation), F (countries) from revision CSVs;
#' B (year x sex), C (route), E (seriousness) from intermediate parquets
#' when \pkg{arrow} is available.
#'
#' @param revision_dir Path to results/revision.
#' @param intermediate_dir Path to intermediate/.
#' @param fig_dir Output directory.
#' @export
bilan_fig_baseline <- function(revision_dir, intermediate_dir, fig_dir) {
  cfg <- bilan_config()
  class_order <- c("il4_il13_biologic", "conventional_immunosuppressant", "jak_inhibitor")
  class_lbl <- cfg$class_label[class_order]
  sex_col <- c(F = "#2E9E8F", M = "#B0342D")

  plots <- list()

  # Panel A: age-sex pyramids from sex_age_demographics.csv
  demo <- .bilan_read_csv(file.path(revision_dir, "sex_age_demographics.csv"))
  demo <- demo[demo$drug_class %in% class_order & demo$sex_c %in% c("F", "M"), ]
  bins <- c(seq(0, 95, 5), 200)
  labels <- c(paste0(seq(0, 90, 5), "-", seq(4, 94, 5)), "95+")
  demo$age_bin <- cut(demo$age_years, breaks = bins, labels = labels, right = FALSE)
  pyr <- list()
  for (i in seq_along(class_order)) {
    cls <- class_order[i]
    sub <- demo[demo$drug_class == cls, ]
    tab <- as.data.frame(table(age_bin = sub$age_bin, sex_c = sub$sex_c),
                         stringsAsFactors = FALSE)
    names(tab)[3] <- "n"
    wide <- reshape(tab, idvar = "age_bin", timevar = "sex_c", direction = "wide")
    wide$n.F <- ifelse(is.na(wide$n.F), 0, wide$n.F)
    wide$n.M <- ifelse(is.na(wide$n.M), 0, wide$n.M)
    wide$age_bin <- factor(wide$age_bin, levels = labels)
    pyr[[i]] <- ggplot2::ggplot(wide, ggplot2::aes(y = age_bin)) +
      ggplot2::geom_col(ggplot2::aes(x = -n.M), fill = sex_col["M"], width = 0.78) +
      ggplot2::geom_col(ggplot2::aes(x = n.F), fill = sex_col["F"], width = 0.78) +
      ggplot2::geom_vline(xintercept = 0, colour = "#8A94A6", linewidth = 0.4) +
      ggplot2::labs(title = unname(class_lbl[cls]), x = NULL, y = NULL) +
      ggplot2::theme_minimal(base_size = 7) +
      ggplot2::theme(
        plot.title = ggplot2::element_text(
          face = "bold", size = 8, colour = cfg$class_color[unname(class_lbl[cls])]
        ),
        axis.text.y = ggplot2::element_text(size = 5.5)
      )
  }
  plots$A <- patchwork::wrap_plots(pyr, nrow = 1) +
    patchwork::plot_annotation(title = "A. Age-sex pyramids by headline class")

  # Panel D: occupation from sample_categorical.csv
  catg <- .bilan_read_csv(file.path(revision_dir, "sample_categorical.csv"))
  if ("variable" %in% names(catg)) {
    want <- grepl("occup|reporter", catg$variable, ignore.case = TRUE)
    if (!any(want)) want <- grepl("^Sex$", catg$variable, ignore.case = TRUE)
    occ <- catg[want, , drop = FALSE]
  } else {
    occ <- catg
  }
  # flexible column names
  cls_col <- intersect(c("class_lbl", "drug_class", "class"), names(occ))[1]
  lev_col <- intersect(c("level", "category", "value", "label"), names(occ))[1]
  n_col <- intersect(c("n", "count", "freq"), names(occ))[1]
  if (!is.na(cls_col) && !is.na(lev_col) && !is.na(n_col)) {
    occ2 <- occ[, c(cls_col, lev_col, n_col)]
    names(occ2) <- c("class_lbl", "level", "n")
    occ2$pct <- ave(occ2$n, occ2$class_lbl, FUN = function(x) 100 * x / sum(x))
    plots$D <- ggplot2::ggplot(occ2, ggplot2::aes(x = pct, y = class_lbl, fill = level)) +
      ggplot2::geom_col(width = 0.7) +
      ggplot2::labs(title = "D. Reporter / occupation mix", x = "%", y = NULL, fill = NULL) +
      ggplot2::theme_minimal(base_size = 9) +
      ggplot2::theme(legend.position = "bottom",
                     plot.title = ggplot2::element_text(face = "bold"))
  }

  # Panel F: top countries
  ctry <- .bilan_read_csv(file.path(revision_dir, "sample_country.csv"))
  c_cls <- intersect(c("class_lbl", "drug_class", "class"), names(ctry))[1]
  c_cty <- intersect(c("country", "reporter_country", "region", "level"), names(ctry))[1]
  c_n <- intersect(c("n", "count", "freq"), names(ctry))[1]
  if (!is.na(c_cls) && !is.na(c_cty) && !is.na(c_n)) {
    ctry2 <- ctry[, c(c_cls, c_cty, c_n)]
    names(ctry2) <- c("class_lbl", "country", "n")
    # top 8 overall
    topc <- names(sort(tapply(ctry2$n, ctry2$country, sum), decreasing = TRUE))[1:8]
    ctry2 <- ctry2[ctry2$country %in% topc, ]
    plots$F <- ggplot2::ggplot(ctry2, ggplot2::aes(n, reorder(country, n), fill = class_lbl)) +
      ggplot2::geom_col(position = "dodge", width = 0.7) +
      ggplot2::scale_fill_manual(values = cfg$class_color, name = NULL) +
      ggplot2::labs(title = "F. Top reporting countries", x = "Cases", y = NULL) +
      ggplot2::theme_minimal(base_size = 9) +
      ggplot2::theme(legend.position = "bottom",
                     plot.title = ggplot2::element_text(face = "bold"))
  }

  # Optional parquet panels
  if (requireNamespace("arrow", quietly = TRUE)) {
    demo_pq <- file.path(intermediate_dir, "ideab_primary_cohort_demo.parquet")
    if (file.exists(demo_pq)) {
      dem <- as.data.frame(arrow::read_parquet(demo_pq))
      dem <- dem[dem$drug_class %in% class_order & dem$sex %in% c("F", "M"), ]
      dem <- dem[!duplicated(paste(dem$caseid, dem$drug_class)), ]
      agg <- aggregate(caseid ~ drug_class + year + sex, data = dem,
                       FUN = function(x) length(unique(x)))
      names(agg)[4] <- "n"
      agg$class_lbl <- unname(class_lbl[agg$drug_class])
      plots$B <- ggplot2::ggplot(agg, ggplot2::aes(year, n, colour = sex,
                                                   linetype = sex)) +
        ggplot2::geom_line(linewidth = 0.7) +
        ggplot2::facet_wrap(~class_lbl, nrow = 1, scales = "free_y") +
        ggplot2::scale_colour_manual(values = sex_col) +
        ggplot2::labs(title = "B. Reports by year and sex", x = NULL, y = "Cases") +
        ggplot2::theme_minimal(base_size = 8) +
        ggplot2::theme(legend.position = "bottom",
                       plot.title = ggplot2::element_text(face = "bold"))
    }

    case_pq <- file.path(intermediate_dir, "ideab_primary_cohort_caselevel.parquet")
    drug_pq <- file.path(intermediate_dir, "faers_drug_dedup_matched.parquet")
    if (file.exists(case_pq) && file.exists(drug_pq)) {
      cases <- as.data.frame(arrow::read_parquet(
        case_pq, col_select = c("caseid", "canonical_drug", "drug_class")
      ))
      drugs <- as.data.frame(arrow::read_parquet(
        drug_pq,
        col_select = c("caseid", "canonical_drug", "role_cod", "route")
      ))
      drugs <- drugs[toupper(drugs$role_cod) %in% c("PS", "SS"), ]
      m <- merge(cases, drugs, by = c("caseid", "canonical_drug"))
      m <- m[m$drug_class %in% class_order, ]
      m$bucket <- faers_route_bucket(m$route)
      m <- m[!duplicated(paste(m$caseid, m$drug_class)), ]
      rt <- as.data.frame(table(class = m$drug_class, bucket = m$bucket),
                          stringsAsFactors = FALSE)
      names(rt)[3] <- "n"
      rt$class_lbl <- unname(class_lbl[rt$class])
      rt$pct <- ave(rt$n, rt$class_lbl, FUN = function(x) 100 * x / sum(x))
      plots$C <- ggplot2::ggplot(rt, ggplot2::aes(pct, class_lbl, fill = bucket)) +
        ggplot2::geom_col(width = 0.7) +
        ggplot2::scale_fill_manual(values = faers_route_buckets()$colours, name = NULL) +
        ggplot2::labs(title = "C. Route mix by class", x = "%", y = NULL) +
        ggplot2::theme_minimal(base_size = 9) +
        ggplot2::theme(legend.position = "bottom",
                       plot.title = ggplot2::element_text(face = "bold"))
    }

    outc_pq <- file.path(intermediate_dir, "faers_outc.parquet")
    if (file.exists(case_pq) && file.exists(outc_pq)) {
      cases <- as.data.frame(arrow::read_parquet(
        case_pq, col_select = c("caseid", "drug_class")
      ))
      cases <- cases[!duplicated(cases), ]
      outc <- as.data.frame(arrow::read_parquet(outc_pq))
      mo <- merge(cases, outc, by = "caseid")
      mo <- mo[mo$drug_class %in% class_order, ]
      oc <- as.data.frame(table(class = mo$drug_class, outc = mo$outc_cod),
                          stringsAsFactors = FALSE)
      names(oc)[3] <- "n"
      keep_o <- c("HO", "OT", "DE", "LT", "DS", "CA", "RI")
      oc <- oc[oc$outc %in% keep_o, ]
      oc$class_lbl <- unname(class_lbl[oc$class])
      plots$E <- ggplot2::ggplot(oc, ggplot2::aes(n, outc, fill = class_lbl)) +
        ggplot2::geom_col(position = "dodge", width = 0.7) +
        ggplot2::scale_fill_manual(values = cfg$class_color, name = NULL) +
        ggplot2::labs(title = "E. Seriousness outcomes", x = "Cases", y = NULL) +
        ggplot2::theme_minimal(base_size = 9) +
        ggplot2::theme(legend.position = "bottom",
                       plot.title = ggplot2::element_text(face = "bold"))
    }
  }

  # Assemble available panels
  order_keys <- c("A", "B", "C", "D", "E", "F")
  plots <- plots[intersect(order_keys, names(plots))]
  if (!length(plots)) stop("No baseline panels could be built.")
  p <- patchwork::wrap_plots(plots, ncol = 1)
  .bilan_save(p, "bilan_fig_baseline_supp", fig_dir,
              width = 12, height = 3.2 * length(plots), dpi = 200)
}
