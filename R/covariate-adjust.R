# Baseline covariate description (Table 1) and covariate-adjusted ROR ------

#' Describe baseline covariates by group (Table 1)
#'
#' Summarizes categorical covariates (\code{sex}, \code{age_group},
#' \code{severity}, \code{outcome}, \code{region}, \code{reporter_type},
#' \code{route}, \code{source_db}, or any user-specified column) and continuous
#' covariates (e.g. \code{age}) stratified by a grouping variable such as
#' \code{"drug"}, \code{"drug_category"}, \code{"source_db"},
#' \code{"severity"}, or any covariate column. Deduplicates to one row per
#' unique \code{primaryid} within each group so multi-reaction cases are not
#' double-counted.
#'
#' @param data Case-level FAERS / multi-database \code{data.frame}.
#' @param group_by Character; column name to group by (default \code{"drug"},
#'   which maps to \code{drug_col}). Also accepts \code{"drug_category"},
#'   \code{"source_db"}, or any covariate column present in \code{data}.
#' @param covariates Optional character vector of covariate column names to
#'   describe. Defaults to all columns from \code{\link{faers_covariates}} plus
#'   \code{"age"} and \code{"route"} that are present in \code{data} (excluding
#'   \code{group_by}).
#' @param drugs Optional character vector of drugs to restrict to before
#'   describing.
#' @param drug_col Column name holding drug names (default \code{"drugname"}).
#' @param drug_dictionary Optional drug dictionary passed to
#'   \code{\link{match_drug_names}}.
#' @param include_missing Logical; display missing categorical values as
#'   \code{"Unknown"} (default \code{TRUE}).
#'
#' @return A list with three \code{data.frame}s:
#'   \item{categorical}{Long-format counts and percentages (\code{group},
#'     \code{covariate}, \code{level}, \code{n}, \code{group_n}, \code{pct},
#'     \code{n_pct}).}
#'   \item{continuous}{Per-group continuous summaries (\code{group},
#'     \code{covariate}, \code{n_nonmissing}, \code{mean}, \code{sd},
#'     \code{median}, \code{q25}, \code{q75}, \code{mean_sd},
#'     \code{median_iqr}).}
#'   \item{table1}{Wide publication-style Table 1 (\code{covariate},
#'     \code{level}, and one formatted column per group).}
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
#' d <- read.csv(demo, stringsAsFactors = FALSE)
#' tab <- phv_describe_covariates(d, group_by = "drug",
#'                                drugs = c("aspirin", "ibuprofen"))
#' tab$table1
phv_describe_covariates <- function(data, group_by = "drug",
                                    covariates = NULL, drugs = NULL,
                                    drug_col = "drugname",
                                    drug_dictionary = NULL,
                                    include_missing = TRUE) {
  d <- data
  if (!is.null(drug_dictionary) && drug_col %in% names(d)) {
    ai_vec <- if ("prod_ai" %in% names(d)) d[["prod_ai"]] else NULL
    d[[drug_col]] <- match_drug_names(d[[drug_col]], drug_dictionary, prod_ai = ai_vec)
  }
  if (!is.null(drugs) && drug_col %in% names(d)) {
    drugs_l <- unique(tolower(trimws(if (!is.null(drug_dictionary)) {
      match_drug_names(drugs, drug_dictionary)
    } else drugs)))
    d <- d[tolower(trimws(as.character(d[[drug_col]]))) %in% drugs_l, , drop = FALSE]
  }
  if (nrow(d) == 0) {
    return(list(categorical = data.frame(), continuous = data.frame(),
                table1 = data.frame()))
  }

  # Resolve group_by column
  grp_col <- if (identical(group_by, "drug")) drug_col else group_by
  if (identical(grp_col, "drug_category") && !"drug_category" %in% names(d) &&
      drug_col %in% names(d)) {
    cmap <- .drug_category_map()
    d$drug_category <- unname(cmap[tolower(trimws(as.character(d[[drug_col]])))])
  }
  if (!grp_col %in% names(d)) {
    stop("Grouping column '", group_by, "' not found in data.", call. = FALSE)
  }

  d$.grp <- as.character(d[[grp_col]])
  if (identical(grp_col, drug_col)) d$.grp <- tolower(trimws(d$.grp))
  d$.grp[is.na(d$.grp) | !nzchar(trimws(d$.grp))] <- "Unknown"

  # Deduplicate to one case per (primaryid, group)
  if ("primaryid" %in% names(d)) {
    key <- paste(as.character(d$primaryid), d$.grp, sep = "\r")
    d <- d[!duplicated(key), , drop = FALSE]
  }

  default_covs <- unique(c(unname(faers_covariates()), "age", "route", "source_db"))
  covs <- if (is.null(covariates)) {
    setdiff(intersect(default_covs, names(d)), grp_col)
  } else {
    setdiff(intersect(covariates, names(d)), grp_col)
  }

  groups <- sort(unique(d$.grp))
  grp_sizes <- stats::setNames(
    vapply(groups, function(g) sum(d$.grp == g), integer(1)),
    groups
  )

  cat_rows <- list()
  cont_rows <- list()

  for (cv in covs) {
    v <- d[[cv]]
    if (is.numeric(v) && !is.factor(v)) {
      for (g in groups) {
        vg <- v[d$.grp == g]
        vg <- vg[!is.na(vg)]
        if (length(vg) == 0) next
        qs <- stats::quantile(vg, probs = c(0.25, 0.5, 0.75), names = FALSE)
        m <- mean(vg); s <- stats::sd(vg)
        cont_rows[[length(cont_rows) + 1]] <- data.frame(
          group = g, covariate = cv, n_nonmissing = length(vg),
          mean = round(m, 1), sd = round(s, 1),
          median = round(qs[2], 1), q25 = round(qs[1], 1), q75 = round(qs[3], 1),
          mean_sd = sprintf("%.1f (%.1f)", m, ifelse(is.na(s), 0, s)),
          median_iqr = sprintf("%.1f (%.1f-%.1f)", qs[2], qs[1], qs[3]),
          stringsAsFactors = FALSE
        )
      }
    } else {
      vc <- as.character(v)
      if (isTRUE(include_missing)) {
        vc[is.na(vc) | !nzchar(trimws(vc))] <- "Unknown"
      }
      lvls <- sort(unique(vc[!is.na(vc)]))
      for (g in groups) {
        sub_v <- vc[d$.grp == g]
        if (!isTRUE(include_missing)) sub_v <- sub_v[!is.na(sub_v)]
        denom <- length(sub_v)
        for (lv in lvls) {
          n_lv <- sum(sub_v == lv, na.rm = TRUE)
          pct <- if (denom > 0) round(100 * n_lv / denom, 1) else NA_real_
          cat_rows[[length(cat_rows) + 1]] <- data.frame(
            group = g, covariate = cv, level = lv,
            n = n_lv, group_n = denom, pct = pct,
            n_pct = sprintf("%d (%.1f%%)", n_lv, ifelse(is.na(pct), 0, pct)),
            stringsAsFactors = FALSE
          )
        }
      }
    }
  }

  cat_df <- if (length(cat_rows) > 0) do.call(rbind, cat_rows) else data.frame()
  cont_df <- if (length(cont_rows) > 0) do.call(rbind, cont_rows) else data.frame()
  if (nrow(cat_df) > 0) rownames(cat_df) <- NULL
  if (nrow(cont_df) > 0) rownames(cont_df) <- NULL

  # Build wide Table 1
  t1_rows <- list()
  # Top row: total N per group
  n_row <- data.frame(covariate = "Cases (N)", level = "Total", stringsAsFactors = FALSE)
  for (g in groups) n_row[[g]] <- as.character(grp_sizes[[g]])
  t1_rows[[1]] <- n_row

  if (nrow(cont_df) > 0) {
    for (cv in unique(cont_df$covariate)) {
      r <- data.frame(covariate = cv, level = "Median (IQR)", stringsAsFactors = FALSE)
      for (g in groups) {
        hit <- cont_df$median_iqr[cont_df$covariate == cv & cont_df$group == g]
        r[[g]] <- if (length(hit) > 0) hit[1] else "NA"
      }
      t1_rows[[length(t1_rows) + 1]] <- r
    }
  }
  if (nrow(cat_df) > 0) {
    pairs <- unique(cat_df[, c("covariate", "level"), drop = FALSE])
    for (i in seq_len(nrow(pairs))) {
      cv <- pairs$covariate[i]; lv <- pairs$level[i]
      r <- data.frame(covariate = cv, level = lv, stringsAsFactors = FALSE)
      for (g in groups) {
        hit <- cat_df$n_pct[cat_df$covariate == cv & cat_df$level == lv & cat_df$group == g]
        r[[g]] <- if (length(hit) > 0) hit[1] else "0 (0.0%)"
      }
      t1_rows[[length(t1_rows) + 1]] <- r
    }
  }
  table1 <- do.call(rbind, t1_rows)
  rownames(table1) <- NULL

  list(categorical = cat_df, continuous = cont_df, table1 = table1)
}

#' Covariate-adjusted disproportionality signal detection (adjusted ROR)
#'
#' Estimates crude and covariate-adjusted reporting odds ratios (aROR) for
#' each drug-event pair using either:
#' \itemize{
#'   \item \code{"logistic"} (default): case-level multivariable logistic
#'         regression (\code{stats::glm(..., family = binomial())}) adjusting
#'         for \code{adjust_by} covariates (e.g. \code{c("sex", "age_group",
#'         "region")}).
#'   \item \code{"mh"}: Mantel-Haenszel pooled ROR across the joint strata of
#'         \code{adjust_by} (\code{stats::mantelhaen.test()}).
#' }
#'
#' @inheritParams signal_detection
#' @param adjust_by Character vector of covariate column names to adjust for
#'   (e.g. \code{c("sex", "age_group")} or \code{c("sex", "age_group",
#'   "region", "reporter_type")}). Columns missing from \code{data} or having
#'   fewer than 2 non-missing levels are dropped automatically and noted in
#'   \code{adjusted_for}.
#' @param method \code{"logistic"} (default) or \code{"mh"} (Mantel-Haenszel).
#'
#' @return A \code{data.frame} with one row per drug-event pair containing
#'   counts (\code{a}, \code{b}, \code{c}, \code{d}), crude ROR
#'   (\code{crude_ror}, \code{crude_lower}, \code{crude_upper}), adjusted ROR
#'   (\code{adj_ror}, \code{adj_lower}, \code{adj_upper}, \code{adj_p},
#'   \code{adj_q}, \code{adj_signal}), \code{method}, \code{n_cases_model},
#'   and \code{adjusted_for}.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
#' d <- read.csv(demo, stringsAsFactors = FALSE)
#' adjusted_signal_detection(d, c("aspirin", "ibuprofen"),
#'                           "Gastrointestinal haemorrhage",
#'                           adjust_by = c("sex", "age_group"))
adjusted_signal_detection <- function(data, drugs, events,
                                      adjust_by = c("sex", "age_group"),
                                      method = c("logistic", "mh"),
                                      min_cases = 3,
                                      drug_col = "drugname", event_col = "pt",
                                      drug_dictionary = NULL,
                                      comparator = NULL) {
  method <- match.arg(method)
  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
    if (is.character(comparator)) {
      comparator <- match_drug_names(comparator, drug_dictionary)
    }
  }
  drugs_l <- unique(tolower(trimws(drugs)))
  events_l <- unique(tolower(trimws(events)))
  bg <- .resolve_comparator(data, drugs_l, comparator, drug_col)

  sub_data <- data[bg, , drop = FALSE]
  present_covs <- intersect(adjust_by, names(sub_data))
  if (length(present_covs) == 0) {
    stop("None of `adjust_by` columns (", paste(adjust_by, collapse = ", "),
         ") found in data.", call. = FALSE)
  }

  drug_v <- tolower(trimws(as.character(sub_data[[drug_col]])))
  pt_v   <- tolower(trimws(as.character(sub_data[[event_col]])))
  has_id <- "primaryid" %in% names(sub_data) && nrow(sub_data) > 0

  # Build one row per unique case (primaryid) for covariates
  if (has_id) {
    pid <- as.character(sub_data$primaryid)
    first_idx <- !duplicated(pid)
    case_df <- sub_data[first_idx, c("primaryid", present_covs), drop = FALSE]
    u_ids <- as.character(case_df$primaryid)
  } else {
    case_df <- sub_data[, present_covs, drop = FALSE]
    u_ids <- NULL
  }

  # Standardize missing categorical covariates to "Unknown" so cases aren't dropped
  for (cv in present_covs) {
    if (!is.numeric(case_df[[cv]])) {
      v <- as.character(case_df[[cv]])
      v[is.na(v) | !nzchar(trimws(v))] <- "Unknown"
      case_df[[cv]] <- factor(v)
    }
  }

  pairs <- expand.grid(drug = drugs_l, event = events_l, stringsAsFactors = FALSE)
  rows <- lapply(seq_len(nrow(pairs)), function(i) {
    dr <- pairs$drug[i]; ev <- pairs$event[i]
    if (has_id) {
      exp_flag <- u_ids %in% unique(pid[drug_v == dr])
      evt_flag <- u_ids %in% unique(pid[pt_v == ev])
    } else {
      exp_flag <- drug_v == dr
      evt_flag <- pt_v == ev
    }
    a <- sum(exp_flag & evt_flag)
    b <- sum(exp_flag & !evt_flag)
    c_cnt <- sum(!exp_flag & evt_flag)
    d_cnt <- sum(!exp_flag & !evt_flag)

    cr <- if (a >= min_cases) ror_signal(a, b, c_cnt, d_cnt) else NULL
    out <- data.frame(
      drug = dr, event = ev,
      a = a, b = b, c = c_cnt, d = d_cnt,
      crude_ror = if (!is.null(cr)) cr$ror else NA_real_,
      crude_lower = if (!is.null(cr)) cr$lower else NA_real_,
      crude_upper = if (!is.null(cr)) cr$upper else NA_real_,
      adj_ror = NA_real_, adj_lower = NA_real_, adj_upper = NA_real_,
      adj_p = NA_real_, adj_signal = NA,
      method = method,
      n_cases_model = length(exp_flag),
      adjusted_for = "",
      stringsAsFactors = FALSE
    )
    if (a < min_cases || c_cnt == 0 || b == 0) return(out)

    mdf <- case_df
    mdf$.exp <- as.integer(exp_flag)
    mdf$.evt <- as.integer(evt_flag)

    # Keep only covariates with >= 2 distinct non-NA values
    usable <- character(0)
    for (cv in present_covs) {
      vals <- mdf[[cv]][!is.na(mdf[[cv]])]
      if (length(unique(vals)) >= 2L) usable <- c(usable, cv)
    }
    out$adjusted_for <- paste(usable, collapse = ", ")

    if (length(usable) == 0) {
      out$adj_ror <- out$crude_ror
      out$adj_lower <- out$crude_lower
      out$adj_upper <- out$crude_upper
      out$adj_p <- if (!is.null(cr)) cr$p else NA_real_
      out$adj_signal <- !is.na(out$adj_lower) && out$adj_ror > 1 && out$adj_lower > 1
      return(out)
    }

    if (method == "logistic") {
      fml <- stats::as.formula(paste(".evt ~ .exp +", paste(usable, collapse = " + ")))
      fit <- tryCatch(
        suppressWarnings(stats::glm(fml, data = mdf, family = stats::binomial())),
        error = function(e) NULL
      )
      if (!is.null(fit)) {
        sm <- summary(fit)$coefficients
        if (".exp" %in% rownames(sm)) {
          est <- sm[".exp", "Estimate"]
          se  <- sm[".exp", "Std. Error"]
          pv  <- sm[".exp", "Pr(>|z|)"]
          if (is.finite(est) && is.finite(se) && se > 0) {
            out$adj_ror <- exp(est)
            out$adj_lower <- exp(est - 1.96 * se)
            out$adj_upper <- exp(est + 1.96 * se)
            out$adj_p <- pv
            out$adj_signal <- out$adj_ror > 1 && out$adj_lower > 1
            out$n_cases_model <- stats::nobs(fit)
          }
        }
      }
    } else {
      # Mantel-Haenszel stratified ROR across joint strata of `usable`
      stratum <- interaction(mdf[, usable, drop = FALSE], drop = TRUE)
      tab3 <- table(
        exposed = factor(mdf$.exp, levels = c(1, 0)),
        event = factor(mdf$.evt, levels = c(1, 0)),
        stratum = stratum
      )
      # Keep strata with non-zero exposure and event margins
      keep_st <- apply(tab3, 3, function(m) sum(m) > 0 && sum(m[1, ]) > 0 && sum(m[2, ]) > 0)
      if (sum(keep_st) >= 1L) {
        mh <- tryCatch(
          suppressWarnings(stats::mantelhaen.test(tab3[, , keep_st, drop = FALSE],
                                                  correct = FALSE)),
          error = function(e) NULL
        )
        if (!is.null(mh) && is.finite(mh$estimate)) {
          out$adj_ror <- unname(as.numeric(mh$estimate))
          out$adj_lower <- mh$conf.int[1]
          out$adj_upper <- mh$conf.int[2]
          out$adj_p <- mh$p.value
          out$adj_signal <- is.finite(out$adj_lower) && out$adj_ror > 1 && out$adj_lower > 1
        }
      }
    }
    out
  })

  res <- do.call(rbind, rows)
  rownames(res) <- NULL
  res$adj_q <- stats::p.adjust(res$adj_p, method = "BH")
  res
}

#' Forest plot comparing crude and covariate-adjusted ROR
#'
#' Visualizes output from \code{\link{adjusted_signal_detection}} as a dodged
#' horizontal forest plot comparing crude ROR versus covariate-adjusted ROR
#' (95% CI) for each drug.
#'
#' @param adj_signals Output of \code{\link{adjusted_signal_detection}}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_adjusted_ggplot <- function(adj_signals, title = NULL) {
  cr <- data.frame(
    drug = adj_signals$drug,
    event = adj_signals$event,
    estimate = "Crude ROR",
    pt = adj_signals$crude_ror,
    lower = adj_signals$crude_lower,
    upper = adj_signals$crude_upper,
    stringsAsFactors = FALSE
  )
  ad <- data.frame(
    drug = adj_signals$drug,
    event = adj_signals$event,
    estimate = "Adjusted ROR",
    pt = adj_signals$adj_ror,
    lower = adj_signals$adj_lower,
    upper = adj_signals$adj_upper,
    stringsAsFactors = FALSE
  )
  d <- rbind(cr, ad)
  d <- d[stats::complete.cases(d) & d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  if (nrow(d) == 0) {
    stop("No complete positive crude/adjusted ROR rows to plot.", call. = FALSE)
  }
  d$drug <- factor(d$drug, levels = rev(unique(d$drug)))
  d$estimate <- factor(d$estimate, levels = c("Crude ROR", "Adjusted ROR"))

  pd <- ggplot2::position_dodge(width = 0.45)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = pt, y = drug, colour = estimate)) +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "grey50") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                           width = 0.18, orientation = "y", position = pd) +
    ggplot2::geom_point(size = 2.5, position = pd) +
    ggplot2::scale_x_log10() +
    ggplot2::scale_colour_manual(values = c("Crude ROR" = "#7A8B99",
                                            "Adjusted ROR" = "#103F6F"))
  if (length(unique(d$event)) > 1) {
    p <- p + ggplot2::facet_wrap(~ event, scales = "free_x")
  }
  p +
    ggplot2::labs(
      x = "Reporting Odds Ratio (log scale)", y = NULL, colour = NULL,
      title = title %||% "Crude vs. covariate-adjusted ROR"
    ) +
    ggplot2::theme_bw(base_size = 12) +
    ggplot2::theme(legend.position = "bottom",
                   plot.title = ggplot2::element_text(face = "bold"))
}
