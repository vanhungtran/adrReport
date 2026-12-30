# Stratification by covariates (sex, age, severity, ...) -------------------

#' Available covariate columns for stratification
#'
#' Covariates that FAERS case data can be stratified by. If a column with that
#' name exists in the loaded data it is used; otherwise stratification is
#' skipped gracefully.
#'
#' @return A named character vector: \code{value = column name},
#'   \code{name = human-readable label}.
#' @export
faers_covariates <- function() {
  c(
    "Sex"             = "sex",
    "Age group"       = "age_group",
    "Severity"        = "severity",
    "Outcome"         = "outcome",
    "Region"          = "region",
    "Reporter type"   = "reporter_type"
  )
}

#' Stratified case counts by drug and covariate level
#'
#' Counts, for each target drug, the number of case reports overall and the
#' number reporting the disease of interest, broken down by the levels of a
#' covariate (e.g. \code{sex}, \code{severity}). Useful for stacked-bar plots
#' and for checking whether a signal is driven by a particular subgroup.
#'
#' @param data Case-level data.frame with drug, event and covariate columns.
#' @param drugs Character vector of target drugs.
#' @param disease Character; adverse event / preferred term of interest.
#' @param covariate Character; column name to stratify by (one of
#'   \code{\link{faers_covariates}}).
#' @param drug_col,event_col Column names for drug and event.
#'
#' @return A \code{data.frame} with one row per drug x covariate level, and
#'   columns \code{drug}, \code{drug_category}, \code{covariate},
#'   \code{level}, \code{n_total_reports}, \code{n_disease_reports}.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo)
#' strat <- phv_stratified_counts(d, c("aspirin", "warfarin"),
#'                                "Gastrointestinal haemorrhage", "severity")
phv_stratified_counts <- function(data, drugs, disease, covariate,
                                  drug_col = "drugname", event_col = "pt") {
  if (!covariate %in% names(data)) {
    stop("Covariate column '", covariate, "' not found in data.")
  }
  drugs_l <- unique(tolower(trimws(drugs)))
  dd <- tolower(trimws(as.character(data[[event_col]])))
  drugv <- tolower(trimws(as.character(data[[drug_col]])))
  covv <- as.character(data[[covariate]])
  covv[is.na(covv)] <- "Unknown"

  case_disease <- dd %in% tolower(trimws(disease))
  cat_map <- .drug_category_map()

  levels_v <- sort(unique(covv))
  out <- expand.grid(
    drug = drugs_l, level = levels_v, stringsAsFactors = FALSE
  )
  out$n_total_reports <- vapply(seq_len(nrow(out)), function(k) {
    sum(drugv %in% out$drug[k] & covv == out$level[k])
  }, integer(1))
  out$n_disease_reports <- vapply(seq_len(nrow(out)), function(k) {
    sum(drugv %in% out$drug[k] & covv == out$level[k] & case_disease)
  }, integer(1))

  out$drug_category <- unname(cat_map[out$drug])
  out$covariate <- covariate
  out[, c("drug", "drug_category", "covariate", "level",
          "n_total_reports", "n_disease_reports")]
}

#' Stacked bar chart of case counts stratified by a covariate
#'
#' Horizontal stacked bars: for each drug, the total report count is shown as
#' a stack of its covariate-level segments. Two panels are shown when
#' \code{metric = "disease"} (disease reports vs total reports).
#'
#' @param strat Output of \code{\link{phv_stratified_counts}}.
#' @param disease Disease label for the axis/legend.
#' @param metric \code{"total"} to show only total reports, or
#'   \code{"disease"} to show both disease and total reports as facets.
#' @param palette Optional named character vector of level -> colour.
#'
#' @return A \code{ggplot} object.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo)
#' strat <- phv_stratified_counts(d, c("aspirin", "warfarin"),
#'                                "Gastrointestinal haemorrhage", "severity")
#' phv_stacked_ggplot(strat, "Gastrointestinal haemorrhage")
phv_stacked_ggplot <- function(strat, disease = "disease",
                               metric = c("disease", "total"),
                               palette = NULL) {
  metric <- match.arg(metric)
  d <- strat
  if ("drug_category" %in% names(d) && all(nzchar(d$drug_category))) {
    d$label <- paste0(d$drug, " (", d$drug_category, ")")
  } else {
    d$label <- d$drug
  }
  d$label <- factor(d$label, levels = rev(unique(d$label)))

  if (metric == "total") {
    pdat <- d
    pdat$count <- pdat$n_total_reports
    p <- ggplot2::ggplot(pdat, ggplot2::aes(x = count, y = label,
                                            fill = level)) +
      ggplot2::geom_col(position = "stack", width = 0.7) +
      ggplot2::labs(x = "Total case reports", y = NULL, fill = "Level") +
      ggplot2::theme_bw(base_size = 13)
  } else {
    long <- tidyr::pivot_longer(
      d, cols = c("n_disease_reports", "n_total_reports"),
      names_to = "type", values_to = "count"
    )
    long$type <- factor(long$type,
                        levels = c("n_disease_reports", "n_total_reports"),
                        labels = c(paste("Reports:", disease), "All reports"))
    p <- ggplot2::ggplot(long, ggplot2::aes(x = count, y = label,
                                            fill = level)) +
      ggplot2::geom_col(position = "stack", width = 0.7) +
      ggplot2::facet_wrap(~ type, scales = "free_x") +
      ggplot2::labs(x = "Number of case reports", y = NULL, fill = "Level") +
      ggplot2::theme_bw(base_size = 13)
  }

  if (!is.null(palette)) {
    p <- p + ggplot2::scale_fill_manual(values = palette)
  }
  p + ggplot2::theme(legend.position = "bottom",
                     plot.title = ggplot2::element_text(face = "bold"))
}

#' Stratified signal detection by a covariate
#'
#' Runs \code{\link{signal_detection}} separately within each level of a
#' covariate, so signals can be compared across subgroups (e.g. serious vs
#' non-serious, male vs female).
#'
#' @inheritParams signal_detection
#' @param covariate Character; column name to stratify by.
#'
#' @return A \code{data.frame} like \code{\link{signal_detection}} with an
#'   additional \code{level} column naming the stratum. \code{ror_q}/
#'   \code{prr_q} are computed \emph{per stratum} (one \code{signal_detection}
#'   call per level = one FDR family per level), not pooled across strata.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo)
#' s <- stratified_signal(d, c("aspirin", "warfarin"),
#'                        "Gastrointestinal haemorrhage", "severity")
stratified_signal <- function(data, drugs, events, covariate,
                              min_cases = 3,
                              drug_col = "drugname", event_col = "pt",
                              methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                              drug_dictionary = NULL, comparator = NULL) {
  if (!covariate %in% names(data)) {
    stop("Covariate column '", covariate, "' not found in data.")
  }
  covv <- as.character(data[[covariate]])
  covv[is.na(covv)] <- "Unknown"
  levels_v <- sort(unique(covv))

  out <- lapply(levels_v, function(lv) {
    mask <- covv == lv
    sub <- data[mask, , drop = FALSE]
    # A logical comparator is a flag over *all* of `data` and must be
    # re-indexed to this stratum's rows before being passed down; a NULL or
    # character comparator needs no adjustment.
    comp_sub <- if (is.logical(comparator) && length(comparator) == nrow(data)) {
      comparator[mask]
    } else {
      comparator
    }
    s <- signal_detection(sub, drugs = drugs, events = events,
                          min_cases = min_cases,
                          drug_col = drug_col, event_col = event_col,
                          methods = methods,
                          drug_dictionary = drug_dictionary, comparator = comp_sub)
    if (nrow(s) > 0) s$level <- lv
    s
  })
  res <- do.call(rbind, out)
  # reorder columns: level first
  res <- res[, c("level", setdiff(names(res), "level")), drop = FALSE]
  rownames(res) <- NULL
  res
}
