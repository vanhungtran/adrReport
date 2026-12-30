# High-level analysis orchestration ---------------------------------------

#' Run a full pharmacovigilance analysis for a disease and set of drugs
#'
#' Loads FAERS data (see \code{\link{faers_load_data}}), filters to the target
#' disease (preferred term) and drugs, and runs disproportionality signal
#' detection. This is the main analysis function used by both the dashboard
#' and the automatic report.
#'
#' @param disease Character; adverse event / MedDRA preferred term of interest.
#'   Optional when \code{ae_domain} is supplied.
#' @param drugs Character vector of drugs to screen. Optional when
#'   \code{drug_category} is supplied.
#' @param drug_category Optional character vector of therapeutic categories
#'   from \code{\link{drug_categories}} (or \code{"all"}). Automatically
#'   expands to matching drugs via \code{\link{drug_names}} and unions with
#'   any explicitly named \code{drugs}.
#' @param ae_domain Optional character vector of adverse event domain keys
#'   from \code{\link{ae_domains}} (or \code{"all"}). Automatically populates
#'   \code{event_groups} via \code{\link{ae_domain_terms}} so domain-level
#'   disproportionality signals are computed in \code{res$group_signals}.
#' @param describe_by Optional grouping variable passed to
#'   \code{\link{phv_describe_covariates}} (e.g. \code{"drug"},
#'   \code{"drug_category"}, \code{"source_db"}, or any covariate column) to
#'   build a baseline Table 1 in \code{res$covariate_table}.
#' @param adjust_by Optional character vector of covariate column names passed
#'   to \code{\link{adjusted_signal_detection}} (e.g. \code{c("sex",
#'   "age_group", "region")}) to compute covariate-adjusted RORs in
#'   \code{res$adjusted_signals}.
#' @param adjust_method Adjustment method (\code{"logistic"} or \code{"mh"})
#'   passed to \code{\link{adjusted_signal_detection}}. Default
#'   \code{"logistic"}.
#' @param ror_mode One of \code{"classical"} (whole-database all-drugs
#'   background), \code{"comparator"} (active-comparator background), or
#'   \code{"both"} (runs both side-by-side via \code{\link{compare_ror_modes}}
#'   and stores the unified comparison in \code{res$ror_comparison}). Defaults
#'   to \code{"classical"} when \code{comparator} is \code{NULL}, or
#'   \code{"comparator"} when \code{comparator} is supplied.
#' @param year,quarters Period of interest (see \code{\link{faers_load_data}}).
#' @param data Optional pre-loaded case-level data.frame; if given, \code{year}
#'   and \code{quarters} are ignored.
#' @param dir Directory with FAERS files / download location.
#' @param methods Signal detection methods (see \code{\link{signal_detection}}).
#' @param min_cases Minimum count for reporting a pair.
#' @param drug_col,event_col Column names for drug and event.
#' @param drug_dictionary Optional drug-name dictionary passed to
#'   \code{\link{match_drug_names}} to canonicalize both \code{data} and
#'   \code{drugs} before analysis (see \code{\link{signal_detection}}).
#'   \code{NULL} (default) preserves today's exact-string-match behavior.
#' @param comparator Background/comparator for signal detection. \code{NULL}
#'   (default) reproduces today's behavior of comparing each drug against the
#'   whole loaded database. A character vector names comparator drug(s) - the
#'   background becomes that comparator group's reports plus the target
#'   drugs' own reports (an active-comparator design; the exposure must be
#'   inside its own background). A logical vector the length of \code{data}'s
#'   rows is used as-is as the background flag, for arbitrary restrictions
#'   (e.g. an indication-restricted population). See the package vignette.
#'
#' @param indication_terms Optional character vector of strict indication terms
#'   for indication-restricted analysis (see \code{\link{flag_indications}}).
#' @param expanded_indication Optional character vector of expanded indication
#'   terms for sensitivity analysis.
#' @param exclude_indication Optional character vector of indication terms to
#'   exclude.
#' @param event_groups Optional clinical event group dictionary (named list,
#'   data.frame, or file path; see \code{\link{signal_detection_groups}}).
#' @param drug_classes Optional named list mapping drug classes to drug vectors
#'   for class-vs-class active-comparator contrasts (see
#'   \code{\link{active_comparator_signals}}).
#' @param reference_drug Optional reference drug for pairwise active-comparator
#'   contrasts.
#' @param warning_date Optional regulatory warning date (\code{"YYYY-MM-DD"})
#'   for pre/post-warning analysis (\code{\link{warning_period_signals}}).
#' @param databases Character vector of databases to load when \code{data} is
#'   \code{NULL}: any subset of \code{c("faers", "canada", "jader",
#'   "eudravigilance")} or \code{"all"}. Default \code{"faers"} preserves
#'   single-database behavior.
#' @param db_dirs Optional named list of per-database directories or archive
#'   paths passed to \code{\link{pv_load_databases}}.
#' @param role_codes Optional FAERS role codes passed to
#'   \code{\link{faers_load_data}} (e.g. \code{"PS"} or \code{c("PS", "SS")}).
#' @param download Logical; passed to \code{\link{faers_load_data}} to
#'   download missing FDA ASCII zips automatically. Default \code{FALSE}.
#' @param run_sensitivity Logical; if \code{TRUE}, also runs
#'   \code{\link{phv_sensitivity_analysis}},
#'   \code{\link{calendar_year_signals}},
#'   \code{\link{warning_period_signals}} (when \code{warning_date} is set),
#'   and \code{\link{compute_time_to_onset}} (when date columns are present).
#'   Default \code{FALSE}.
#'
#' @return A list with components:
#'   \item{data}{the loaded case-level data}
#'   \item{disease}{the target disease}
#'   \item{drugs}{the drugs screened}
#'   \item{n_cases_total}{total number of cases (unique primaryids)}
#'   \item{n_cases_disease}{cases reporting the disease}
#'   \item{n_cases_comparator}{cases within the comparator background (equals
#'     \code{n_cases_total} when \code{comparator = NULL})}
#'   \item{signals}{data.frame from \code{\link{signal_detection}}}
#'   \item{summary}{per-drug case counts (within the comparator background)}
#'   \item{stratified}{covariate-stratified counts, within the comparator
#'     background}
#'   \item{covariates}{covariate columns found in \code{data}}
#'   \item{comparator}{the \code{comparator} argument as passed, echoed back
#'     for display}
#'   \item{sensitivity}{optional data.frame from
#'     \code{\link{phv_sensitivity_analysis}}}
#'   \item{calendar_signals}{optional data.frame from
#'     \code{\link{calendar_year_signals}}}
#'   \item{warning_signals}{optional data.frame from
#'     \code{\link{warning_period_signals}}}
#'   \item{group_signals}{optional data.frame from
#'     \code{\link{signal_detection_groups}}}
#'   \item{active_comparator}{optional data.frame from
#'     \code{\link{active_comparator_signals}}}
#'   \item{time_to_onset}{optional list from
#'     \code{\link{compute_time_to_onset}}}
#' @export
#'
#' @examples
#' \dontrun{
#' phv_analysis("Gastrointestinal haemorrhage", c("aspirin", "ibuprofen"),
#'              year = 2021, quarter = "q1")
#' }
phv_analysis <- function(disease = NULL, drugs = NULL,
                         year = 2021, quarters = NULL, data = NULL,
                         dir = tempdir(),
                         methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                         min_cases = 3,
                         drug_col = "drugname", event_col = "pt",
                         drug_dictionary = NULL, comparator = NULL,
                         indication_terms = NULL, expanded_indication = NULL,
                         exclude_indication = NULL, event_groups = NULL,
                         drug_classes = NULL, reference_drug = NULL,
                         warning_date = NULL, role_codes = "PS",
                         download = FALSE, run_sensitivity = FALSE,
                         databases = "faers", db_dirs = NULL,
                         drug_category = NULL, ae_domain = NULL,
                         describe_by = NULL, adjust_by = NULL,
                         adjust_method = "logistic",
                         ror_mode = NULL) {
  # Resolve drug_category -> drugs and ae_domain -> event_groups
  if (!is.null(drug_category) && length(drug_category) > 0) {
    cat_drugs <- drug_names(drug_category)
    drugs <- unique(c(as.character(drugs), cat_drugs))
  }
  if (is.null(drugs) || length(drugs) == 0) {
    stop("Provide `drugs`, `drug_category`, or both. See drug_categories() and drug_names().",
         call. = FALSE)
  }

  if (!is.null(ae_domain) && length(ae_domain) > 0) {
    dom_terms <- ae_domain_terms(ae_domain)
    event_groups <- if (is.null(event_groups)) {
      dom_terms
    } else if (is.list(event_groups) && !is.data.frame(event_groups)) {
      c(event_groups, dom_terms[setdiff(names(dom_terms), names(event_groups))])
    } else {
      dom_terms
    }
    if (is.null(disease) || length(disease) == 0 || !nzchar(disease[1])) {
      disease <- dom_terms[[1]][1]
    }
  }
  if (is.null(disease) || length(disease) == 0) {
    stop("Provide `disease`, `ae_domain`, or both. See ae_domains() and standard_meddra_terms().",
         call. = FALSE)
  }

  if (is.null(data)) {
    use_multi <- !identical(tolower(databases), "faers") || !is.null(db_dirs)
    if (use_multi) {
      resolved_dirs <- if (is.null(db_dirs)) pv_detect_dirs(dir, databases = databases) else db_dirs
      data <- pv_load_databases(databases = databases, dirs = resolved_dirs,
                                year = year, quarters = quarters,
                                role_codes = role_codes, download = download)
    } else {
      data <- faers_load_data(year, quarters, dir = dir,
                              role_codes = role_codes, download = download)
    }
  }
  if (is.null(data) || nrow(data) == 0) {
    stop("No data available for analysis.")
  }

  # Canonicalize once here (data + drugs + a character comparator all need
  # the same recoding); the nested signal_detection() call below then passes
  # its own drug_dictionary = NULL since its inputs are already canonical.
  drugs_m <- drugs
  comparator_m <- comparator
  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs_m, drug_col, drug_dictionary)
    data <- rec$data
    drugs_m <- rec$drugs
    if (is.character(comparator_m)) {
      comparator_m <- match_drug_names(comparator_m, drug_dictionary)
    }
  }

  disease_l <- tolower(trimws(disease))
  drugs_l <- unique(tolower(trimws(drugs_m)))

  dd <- tolower(trimws(as.character(data[[event_col]])))
  drugv <- tolower(trimws(as.character(data[[drug_col]])))

  # Optional indication restriction applied to primary background when
  # comparator is NULL and indication_terms is provided
  if (!is.null(indication_terms) && "indi_pt" %in% names(data)) {
    data <- flag_indications(data, strict_terms = indication_terms,
                             expanded_terms = expanded_indication,
                             exclude_terms = exclude_indication)
    if (is.null(comparator_m)) {
      comparator_m <- data$strict_indication
    }
  }

  # Background is the whole database by default (comparator = NULL,
  # unchanged from before), or a specified active-comparator group/flag.
  bg <- .resolve_comparator(data, drugs_l, comparator_m, drug_col)

  signals <- signal_detection(
    data, drugs = drugs_l, events = disease, min_cases = min_cases,
    drug_col = drug_col, event_col = event_col, methods = methods,
    comparator = bg
  )

  # annotate each drug with its therapeutic category
  cat_map <- .drug_category_map()
  signals$drug_category <- unname(cat_map[signals$drug])

  # per-drug summary within the disease and within the comparator background
  case_disease <- dd %in% disease_l
  summary <- data.frame(
    drug = drugs_l,
    drug_category = unname(cat_map[drugs_l]),
    n_total_reports = vapply(drugs_l, function(x) sum(drugv %in% x & bg), integer(1)),
    n_disease_reports = vapply(drugs_l, function(x) sum(drugv %in% x & bg & case_disease), integer(1)),
    stringsAsFactors = FALSE
  )

  # Case counts are reported at the CASE level (unique primaryids) so that
  # "total cases" and "cases with the disease" are on the same unit. A case
  # may contribute several rows (one per drug), so row counts would inflate
  # the disease-case figure. Fall back to rows when no primaryid is present.
  has_id <- "primaryid" %in% names(data)
  n_cases_total <- if (has_id) length(unique(data$primaryid)) else nrow(data)
  n_cases_disease <- if (has_id) {
    length(unique(data$primaryid[case_disease]))
  } else {
    sum(case_disease)
  }
  n_cases_comparator <- if (has_id) {
    length(unique(data$primaryid[bg]))
  } else {
    sum(bg)
  }

  # stratified counts for every covariate column present in the data,
  # restricted to the requested comparator background
  covs <- intersect(unname(faers_covariates()), names(data))
  data_bg <- data[bg, , drop = FALSE]
  stratified <- if (length(covs) > 0) {
    do.call(rbind, lapply(covs, function(cv) {
      tryCatch(
        phv_stratified_counts(data_bg, drugs_l, disease, cv,
                              drug_col = drug_col, event_col = event_col),
        error = function(e) NULL
      )
    }))
  } else NULL

  # Optional paper-grade modules -----------------------------------------
  group_signals <- if (!is.null(event_groups)) {
    tryCatch(
      signal_detection_groups(data, drugs = drugs_l, event_groups = event_groups,
                              min_cases = min_cases, drug_col = drug_col,
                              event_col = event_col, methods = methods,
                              comparator = bg),
      error = function(e) NULL
    )
  } else NULL

  active_comparator <- if ((!is.null(drug_classes) || !is.null(reference_drug)) &&
                           length(drugs_l) >= 2) {
    tryCatch(
      active_comparator_signals(
        data, drugs = drugs_l,
        events = if (is.null(event_groups)) disease else NULL,
        event_groups = event_groups,
        drug_classes = drug_classes, reference_drug = reference_drug,
        background = bg, min_cases = min_cases,
        drug_col = drug_col, event_col = event_col, methods = methods
      ),
      error = function(e) NULL
    )
  } else NULL

  sensitivity <- if (isTRUE(run_sensitivity)) {
    tryCatch(
      phv_sensitivity_analysis(
        data, drugs = drugs_l, disease = disease,
        drug_col = drug_col, event_col = event_col,
        min_cases = min_cases, methods = methods, comparator = bg,
        strict_indication = indication_terms,
        expanded_indication = expanded_indication,
        exclude_indication = exclude_indication
      ),
      error = function(e) NULL
    )
  } else NULL

  calendar_signals <- if (isTRUE(run_sensitivity)) {
    tryCatch(
      calendar_year_signals(
        data, drugs = drugs_l, events = disease,
        min_cases = min_cases, drug_col = drug_col, event_col = event_col,
        methods = methods, comparator = bg
      ),
      error = function(e) NULL
    )
  } else NULL

  warning_signals <- if (!is.null(warning_date)) {
    tryCatch(
      warning_period_signals(
        data, drugs = drugs_l, events = disease, warning_date = warning_date,
        min_cases = min_cases, drug_col = drug_col, event_col = event_col,
        methods = methods, comparator = bg
      ),
      error = function(e) NULL
    )
  } else NULL

  time_to_onset <- if (isTRUE(run_sensitivity) &&
                       all(c("start_dt", "event_dt") %in% names(data))) {
    tryCatch(
      compute_time_to_onset(data[bg, , drop = FALSE], drugs = drugs_l,
                            disease = disease, drug_col = drug_col,
                            event_col = event_col),
      error = function(e) NULL
    )
  } else NULL

  cross_database <- if ("source_db" %in% names(data) &&
                        length(unique(stats::na.omit(data$source_db))) > 1L) {
    tryCatch(
      cross_database_signals(
        data, drugs = drugs_l,
        events = if (is.null(event_groups)) disease else NULL,
        event_groups = event_groups,
        min_cases = min_cases, drug_col = drug_col, event_col = event_col,
        methods = methods, comparator = bg
      ),
      error = function(e) NULL
    )
  } else NULL

  covariate_table <- if (!is.null(describe_by) && length(describe_by) > 0) {
    tryCatch(
      phv_describe_covariates(data_bg, group_by = describe_by[1],
                              drugs = drugs_l, drug_col = drug_col),
      error = function(e) NULL
    )
  } else NULL

  adjusted_signals <- if (!is.null(adjust_by) && length(adjust_by) > 0) {
    tryCatch(
      adjusted_signal_detection(
        data, drugs = drugs_l, events = disease,
        adjust_by = adjust_by, method = adjust_method,
        min_cases = min_cases, drug_col = drug_col, event_col = event_col,
        comparator = bg
      ),
      error = function(e) NULL
    )
  } else NULL

  ror_comparison <- if (!is.null(ror_mode) && identical(tolower(ror_mode), "both")) {
    tryCatch(
      compare_ror_modes(
        data, drugs = drugs_l,
        events = if (is.null(event_groups)) disease else NULL,
        event_groups = event_groups,
        comparator = comparator_m, reference_drug = reference_drug,
        mode = "both", min_cases = min_cases,
        drug_col = drug_col, event_col = event_col, methods = methods,
        adjust_by = adjust_by, adjust_method = adjust_method
      ),
      error = function(e) NULL
    )
  } else NULL

  out <- list(
    data = data,
    disease = disease,
    drugs = drugs,
    n_cases_total = n_cases_total,
    n_cases_disease = n_cases_disease,
    n_cases_comparator = n_cases_comparator,
    signals = signals,
    summary = summary,
    stratified = stratified,
    covariates = covs,
    comparator = comparator
  )
  if (!is.null(sensitivity)) out$sensitivity <- sensitivity
  if (!is.null(calendar_signals)) out$calendar_signals <- calendar_signals
  if (!is.null(warning_signals)) out$warning_signals <- warning_signals
  if (!is.null(group_signals)) out$group_signals <- group_signals
  if (!is.null(active_comparator)) out$active_comparator <- active_comparator
  if (!is.null(time_to_onset)) out$time_to_onset <- time_to_onset
  if (!is.null(covariate_table)) out$covariate_table <- covariate_table
  if (!is.null(adjusted_signals)) out$adjusted_signals <- adjusted_signals
  if (!is.null(ror_comparison)) out$ror_comparison <- ror_comparison
  if (!is.null(cross_database)) {
    out$databases <- unique(stats::na.omit(as.character(data$source_db)))
    out$cross_database <- cross_database
  }
  out
}

# Resolve `comparator` to a background logical vector for phv_analysis()/
# signal_detection(). Generalizes the reference pipeline's
# compute_group_signals_by_flag() exposure/background-flag idea
# (paper1_faers_r/R/signals.R) into a reusable, drug-set-agnostic mechanism.
.resolve_comparator <- function(data, drugs, comparator, drug_col) {
  n <- nrow(data)
  if (is.null(comparator)) return(rep(TRUE, n))

  if (is.logical(comparator)) {
    stopifnot(length(comparator) == n)
    drugv <- tolower(trimws(as.character(data[[drug_col]])))
    if (sum(comparator & drugv %in% tolower(trimws(drugs))) == 0) {
      warning("`comparator` excludes all rows for the requested drug(s); ",
              "check it includes your target-drug rows.")
    }
    return(comparator)
  }

  if (is.character(comparator)) {
    # Active-comparator design: the target drugs must be inside their own
    # background, or their contingency tables degenerate (a's own group
    # would be entirely absent from `bg`).
    comp_l <- unique(tolower(trimws(comparator)))
    drugv <- tolower(trimws(as.character(data[[drug_col]])))
    return(drugv %in% union(comp_l, tolower(trimws(drugs))))
  }

  stop("`comparator` must be NULL, a character vector, or a logical vector.")
}

#' Produce a formatted signal table for a report
#'
#' Wraps \code{\link{phv_analysis}} and returns a clean, rounded data.frame
#' ready to be printed by \code{knitr::kable} / \code{DT::datatable}.
#'
#' @inheritParams phv_analysis
#' @return A \code{data.frame} of signals with rounded statistics.
#' @export
faers_phv_signal_report <- function(disease, drugs, year = 2021, quarters = NULL,
                                    data = NULL, dir = tempdir(),
                                    min_cases = 3,
                                    drug_dictionary = NULL, comparator = NULL) {
  res <- phv_analysis(disease, drugs, year = year, quarters = quarters,
                      data = data, dir = dir, min_cases = min_cases,
                      drug_dictionary = drug_dictionary, comparator = comparator)
  s <- res$signals
  keep <- c("drug", "event", "a", "b", "c", "d")
  for (col in c("ror", "ror_lower", "ror_upper", "prr", "prr_lower", "prr_upper",
                "ic", "ic025", "ic975", "ebgm", "eb05", "eb95")) {
    if (col %in% names(s)) s[[col]] <- round(s[[col]], 2)
  }
  for (col in c("ror_p", "prr_p", "ror_q", "prr_q")) {
    if (col %in% names(s)) s[[col]] <- formatC(s[[col]], format = "e", digits = 2)
  }
  s
}
