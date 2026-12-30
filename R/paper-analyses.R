# Paper-derived pharmacovigilance analyses ---------------------------------
# Generalized from ideaB_network_pharmacovigilance/paper1_faers_r/R/
# (signals.R and sensitivity.R).

# Parse FAERS YYYYMMDD date strings into Date objects ----------------------
.parse_faers_date <- function(x) {
  s <- gsub("[^0-9]", "", as.character(x))
  out <- rep(as.Date(NA), length(s))
  ok8 <- !is.na(s) & nchar(s) == 8L
  if (any(ok8)) {
    out[ok8] <- suppressWarnings(as.Date(s[ok8], format = "%Y%m%d"))
  }
  out
}

# Derive a case-level report Date from fda_dt -> event_dt -> year/quarter --
.derive_report_date <- function(data) {
  n <- nrow(data)
  d <- rep(as.Date(NA), n)
  if ("fda_dt" %in% names(data)) {
    d <- .parse_faers_date(data$fda_dt)
  }
  if ("event_dt" %in% names(data)) {
    ev_d <- .parse_faers_date(data$event_dt)
    miss <- is.na(d) & !is.na(ev_d)
    d[miss] <- ev_d[miss]
  }
  if ("year" %in% names(data) && any(is.na(d))) {
    yr <- suppressWarnings(as.integer(data$year))
    q_mon <- rep("07-01", n)
    if ("quarter" %in% names(data)) {
      ql <- tolower(trimws(as.character(data$quarter)))
      q_mon <- ifelse(ql == "q1", "02-15",
               ifelse(ql == "q2", "05-15",
               ifelse(ql == "q3", "08-15",
               ifelse(ql == "q4", "11-15", "07-01"))))
    }
    miss <- is.na(d) & !is.na(yr)
    if (any(miss)) {
      d[miss] <- suppressWarnings(as.Date(paste0(yr[miss], "-", q_mon[miss])))
    }
  }
  d
}

# Compute 2x2 signal row for a logical exposure/event/background triple ----
.compute_flag_signal_row <- function(exp_flag, evt_flag, bg_flag,
                                     label_drug, label_event,
                                     min_cases = 3,
                                     methods = c("ROR", "PRR", "BCPNN", "EBGM")) {
  a <- sum(exp_flag & bg_flag & evt_flag, na.rm = TRUE)
  b <- sum(exp_flag & bg_flag & !evt_flag, na.rm = TRUE)
  c <- sum(!exp_flag & bg_flag & evt_flag, na.rm = TRUE)
  d <- sum(!exp_flag & bg_flag & !evt_flag, na.rm = TRUE)

  row <- data.frame(
    drug = label_drug,
    event = label_event,
    a = a, b = b, c = c, d = d, n = a + b + c + d,
    reporting_proportion = if ((a + b) > 0) a / (a + b) else NA_real_,
    stringsAsFactors = FALSE
  )

  if (a >= min_cases) {
    if ("ROR" %in% methods) {
      r <- ror_signal(a, b, c, d)
      row$ror <- r$ror; row$ror_lower <- r$lower; row$ror_upper <- r$upper
      row$ror_p <- r$p; row$ror_signal <- r$signal
    }
    if ("PRR" %in% methods) {
      r <- prr_signal(a, b, c, d)
      row$prr <- r$prr; row$prr_lower <- r$lower; row$prr_upper <- r$upper
      row$prr_chisq <- r$chisq; row$prr_p <- r$p; row$prr_signal <- r$signal
    }
    if ("BCPNN" %in% methods) {
      r <- bcpnn_signal(a, b, c, d)
      row$ic <- r$ic; row$ic025 <- r$ic025; row$ic975 <- r$ic975
      row$bcpnn_signal <- r$signal
    }
    if ("EBGM" %in% methods) {
      e <- expected_count(a, b, c, d)
      r <- ebgm_signal(a, e)
      row$ebgm <- r$ebgm; row$eb05 <- r$eb05; row$eb95 <- r$eb95
      row$ebgm_signal <- r$signal
    }
  } else {
    if ("ROR" %in% methods) {
      row$ror <- NA_real_; row$ror_lower <- NA_real_; row$ror_upper <- NA_real_
      row$ror_p <- NA_real_; row$ror_signal <- NA
    }
    if ("PRR" %in% methods) {
      row$prr <- NA_real_; row$prr_lower <- NA_real_; row$prr_upper <- NA_real_
      row$prr_chisq <- NA_real_; row$prr_p <- NA_real_; row$prr_signal <- NA
    }
    if ("BCPNN" %in% methods) {
      row$ic <- NA_real_; row$ic025 <- NA_real_; row$ic975 <- NA_real_
      row$bcpnn_signal <- NA
    }
    if ("EBGM" %in% methods) {
      row$ebgm <- NA_real_; row$eb05 <- NA_real_; row$eb95 <- NA_real_
      row$ebgm_signal <- NA
    }
  }
  row
}

# Finalize BH q-values, signal, and robust flags on a signal table ---------
.finalize_signal_df <- function(rows, min_cases = 3) {
  if (length(rows) == 0) {
    return(data.frame(
      drug = character(), event = character(),
      a = integer(), b = integer(), c = integer(), d = integer(),
      n = integer(), reporting_proportion = numeric(),
      signal = logical(), robust = logical(),
      stringsAsFactors = FALSE
    ))
  }
  res <- do.call(rbind, rows)
  rownames(res) <- NULL
  if ("ror_p" %in% names(res)) res$ror_q <- stats::p.adjust(res$ror_p, method = "BH")
  if ("prr_p" %in% names(res)) res$prr_q <- stats::p.adjust(res$prr_p, method = "BH")
  sig_cols <- grep("signal$", names(res), value = TRUE)
  res$signal <- if (length(sig_cols)) rowSums(res[sig_cols] == TRUE, na.rm = TRUE) > 0 else FALSE
  res$robust <- if ("ror_lower" %in% names(res)) {
    !is.na(res$ror_lower) & res$a >= min_cases & res$ror_lower > 1
  } else {
    res$signal
  }
  res
}

#' Case-level signal detection across clinical event groups (safety domains)
#'
#' Flags each case for presence of any preferred term in each clinical event
#' group (via \code{\link{flag_event_groups}}) and computes ROR, PRR, BCPNN,
#' and EBGM at the case level (one unit per unique \code{primaryid} when
#' present). Mirrors \code{compute_primary_drug_signals()} in
#' \code{paper1_faers_r/R/signals.R}.
#'
#' @param data FAERS \code{data.frame}.
#' @param drugs Character vector of target drugs.
#' @param event_groups Named list, \code{data.frame}, or dictionary path
#'   accepted by \code{\link{read_event_dictionary}}.
#' @param min_cases Minimum count \code{a} required to compute metrics
#'   (default 3).
#' @param drug_col,event_col Column names for drug and event.
#' @param methods Signal detection methods.
#' @param drug_dictionary Optional drug dictionary passed to
#'   \code{\link{match_drug_names}}.
#' @param comparator Optional comparator/background (\code{NULL}, character
#'   vector of comparator drugs, or logical vector of length \code{nrow(data)}).
#'
#' @return A \code{data.frame} with one row per drug x event group, including
#'   \code{reporting_proportion}, \code{ror_q}/\code{prr_q}, \code{signal},
#'   and \code{robust}.
#' @export
signal_detection_groups <- function(data, drugs, event_groups, min_cases = 3,
                                    drug_col = "drugname", event_col = "pt",
                                    methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                                    drug_dictionary = NULL, comparator = NULL) {
  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
    if (is.character(comparator)) {
      comparator <- match_drug_names(comparator, drug_dictionary)
    }
  }
  drugs_l <- unique(tolower(trimws(drugs)))
  dict <- read_event_dictionary(event_groups)
  groups <- unique(dict$group)
  bg_row <- .resolve_comparator(data, drugs_l, comparator, drug_col)

  d_flagged <- flag_event_groups(data, dict, event_col = event_col, prefix = ".eg_")
  drug_l <- tolower(trimws(as.character(d_flagged[[drug_col]])))

  has_id <- "primaryid" %in% names(d_flagged) && nrow(d_flagged) > 0
  if (has_id) {
    pid <- as.character(d_flagged$primaryid)
    u_ids <- unique(pid)
    bg_ids <- unique(pid[bg_row])
    bg_case <- u_ids %in% bg_ids

    # Pre-index event group membership per unique primaryid
    eg_case <- lapply(groups, function(g) {
      u_ids %in% unique(pid[isTRUE_vec(d_flagged[[paste0(".eg_", g)]])])
    })
    names(eg_case) <- groups

    rows <- list()
    for (dr in drugs_l) {
      exp_case <- u_ids %in% unique(pid[drug_l == dr])
      for (g in groups) {
        rows[[length(rows) + 1]] <- .compute_flag_signal_row(
          exp_case, eg_case[[g]], bg_case,
          label_drug = dr, label_event = g,
          min_cases = min_cases, methods = methods
        )
      }
    }
  } else {
    rows <- list()
    for (dr in drugs_l) {
      exp_row <- drug_l == dr
      for (g in groups) {
        evt_row <- isTRUE_vec(d_flagged[[paste0(".eg_", g)]])
        rows[[length(rows) + 1]] <- .compute_flag_signal_row(
          exp_row, evt_row, bg_row,
          label_drug = dr, label_event = g,
          min_cases = min_cases, methods = methods
        )
      }
    }
  }

  .finalize_signal_df(rows, min_cases = min_cases)
}

isTRUE_vec <- function(x) !is.na(x) & as.logical(x)

#' Structured active-comparator disproportionality analysis
#'
#' Runs active-comparator contrasts modeled on
#' \code{compute_active_comparator_signals()} in
#' \code{paper1_faers_r/R/signals.R}:
#' \enumerate{
#'   \item Class vs class (when \code{drug_classes} has two or more named
#'         classes, e.g. \code{jak_inhibitor} vs \code{biologic}).
#'   \item Each target drug vs \code{reference_drug} (e.g. each JAK inhibitor
#'         vs \code{"dupilumab"}).
#'   \item Leave-one-out: each target drug vs the remaining target drugs.
#' }
#'
#' @param data FAERS \code{data.frame}.
#' @param drugs Character vector of target drugs. If \code{NULL}, inferred from
#'   \code{unlist(drug_classes)}.
#' @param events Character vector of preferred terms (mutually exclusive with
#'   \code{event_groups}).
#' @param event_groups Optional clinical event group dictionary accepted by
#'   \code{\link{read_event_dictionary}}.
#' @param drug_classes Optional named list mapping class names to character
#'   vectors of drugs (e.g. \code{list(jak = c("upadacitinib", "abrocitinib"),
#'   biologic = c("dupilumab", "tralokinumab"))}).
#' @param reference_drug Optional single reference drug for pairwise
#'   active-comparator contrasts.
#' @param background Optional logical vector of length \code{nrow(data)}
#'   restricting the cohort (e.g. \code{data$strict_indication}).
#' @param exclude_multi_target Logical; exclude cases reporting more than one
#'   target drug so exposures are single-agent (default \code{TRUE}).
#' @param min_cases Minimum count \code{a} required to compute metrics.
#' @param drug_col,event_col Column names for drug and event.
#' @param methods Signal detection methods.
#' @param drug_dictionary Optional drug dictionary passed to
#'   \code{\link{match_drug_names}}.
#'
#' @return A \code{data.frame} with columns \code{comparison},
#'   \code{comparison_type} (\code{"class_vs_class"},
#'   \code{"drug_vs_reference"}, or \code{"drug_vs_remaining"}), \code{event},
#'   counts (\code{a}, \code{b}, \code{c}, \code{d}, \code{n}),
#'   \code{reporting_proportion}, requested signal metrics, \code{ror_q},
#'   \code{signal}, and \code{robust}.
#' @export
active_comparator_signals <- function(data, drugs = NULL, events = NULL,
                                      event_groups = NULL,
                                      drug_classes = NULL,
                                      reference_drug = NULL,
                                      background = NULL,
                                      exclude_multi_target = TRUE,
                                      min_cases = 3,
                                      drug_col = "drugname", event_col = "pt",
                                      methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                                      drug_dictionary = NULL) {
  if (is.null(drugs) && !is.null(drug_classes)) {
    drugs <- unique(unlist(drug_classes, use.names = FALSE))
  }
  if (is.null(drugs) || length(drugs) < 2) {
    stop("`active_comparator_signals()` requires at least 2 target drugs.",
         call. = FALSE)
  }
  if (is.null(events) && is.null(event_groups)) {
    stop("Provide either `events` or `event_groups`.", call. = FALSE)
  }

  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
    if (!is.null(reference_drug)) {
      reference_drug <- match_drug_names(reference_drug, drug_dictionary)
    }
    if (!is.null(drug_classes)) {
      drug_classes <- lapply(drug_classes, match_drug_names,
                             drug_dictionary = drug_dictionary)
    }
  }

  drugs_l <- unique(tolower(trimws(drugs)))
  ref_l <- if (!is.null(reference_drug)) tolower(trimws(reference_drug[1])) else NULL
  if (!is.null(drug_classes)) {
    drug_classes <- lapply(drug_classes, function(v) unique(tolower(trimws(v))))
  }

  bg_row <- if (is.null(background)) rep(TRUE, nrow(data)) else as.logical(background)
  stopifnot(length(bg_row) == nrow(data))

  if (isTRUE(exclude_multi_target) && "primaryid" %in% names(data)) {
    keep_single <- exclude_multi_target_cases(data, drugs_l, drug_col = drug_col,
                                              keep_flag = TRUE)
    bg_row <- bg_row & keep_single
  }

  # Build event indicator map (at case level if primaryid present)
  if (!is.null(event_groups)) {
    dict <- read_event_dictionary(event_groups)
    d_ev <- flag_event_groups(data, dict, event_col = event_col, prefix = ".ev_")
    ev_names <- unique(dict$group)
  } else {
    ev_names <- unique(tolower(trimws(events)))
    d_ev <- data
    pt_l <- tolower(trimws(as.character(d_ev[[event_col]])))
    for (ev in ev_names) {
      d_ev[[paste0(".ev_", ev)]] <- pt_l == ev
    }
  }

  drug_l <- tolower(trimws(as.character(d_ev[[drug_col]])))
  has_id <- "primaryid" %in% names(d_ev) && nrow(d_ev) > 0

  if (has_id) {
    pid <- as.character(d_ev$primaryid)
    u_ids <- unique(pid[bg_row])
    if (length(u_ids) == 0) return(.finalize_signal_df(list(), min_cases))
    sub_idx <- pid %in% u_ids
    pid_s <- pid[sub_idx]
    drug_s <- drug_l[sub_idx]
    d_ev_s <- d_ev[sub_idx, , drop = FALSE]

    ev_case <- lapply(ev_names, function(ev) {
      u_ids %in% unique(pid_s[isTRUE_vec(d_ev_s[[paste0(".ev_", ev)]])])
    })
    names(ev_case) <- ev_names

    has_drugs <- function(dset) u_ids %in% unique(pid_s[drug_s %in% dset])
  } else {
    d_ev_s <- d_ev[bg_row, , drop = FALSE]
    drug_s <- drug_l[bg_row]
    if (nrow(d_ev_s) == 0) return(.finalize_signal_df(list(), min_cases))
    ev_case <- lapply(ev_names, function(ev) isTRUE_vec(d_ev_s[[paste0(".ev_", ev)]]))
    names(ev_case) <- ev_names
    has_drugs <- function(dset) drug_s %in% dset
  }

  rows <- list()
  add_contrast <- function(exp_set, bg_set, comp_label, comp_type) {
    exp_f <- has_drugs(exp_set)
    bg_f <- has_drugs(bg_set)
    if (sum(exp_f & bg_f) == 0 || sum(!exp_f & bg_f) == 0) return(invisible(NULL))
    for (ev in ev_names) {
      r <- .compute_flag_signal_row(
        exp_f, ev_case[[ev]], bg_f,
        label_drug = comp_label, label_event = ev,
        min_cases = min_cases, methods = methods
      )
      r$comparison <- comp_label
      r$comparison_type <- comp_type
      rows[[length(rows) + 1]] <<- r
    }
  }

  # 1) Class vs class
  if (!is.null(drug_classes) && length(drug_classes) >= 2) {
    cls_names <- names(drug_classes)
    for (i in seq_len(length(cls_names) - 1)) {
      for (j in seq(i + 1, length(cls_names))) {
        c1 <- cls_names[i]; c2 <- cls_names[j]
        add_contrast(
          drug_classes[[c1]],
          union(drug_classes[[c1]], drug_classes[[c2]]),
          paste0(c1, "_vs_", c2),
          "class_vs_class"
        )
      }
    }
  }

  # 2) Each drug vs reference drug
  if (!is.null(ref_l) && ref_l %in% drugs_l) {
    for (dr in setdiff(drugs_l, ref_l)) {
      add_contrast(dr, c(dr, ref_l), paste0(dr, "_vs_", ref_l), "drug_vs_reference")
    }
  }

  # 3) Each drug vs remaining target drugs
  for (dr in drugs_l) {
    add_contrast(dr, drugs_l, paste0(dr, "_vs_remaining"), "drug_vs_remaining")
  }

  res <- .finalize_signal_df(rows, min_cases = min_cases)
  if ("comparison" %in% names(res)) {
    front <- c("comparison", "comparison_type", "event")
    rest <- setdiff(names(res), c(front, "drug"))
    res <- res[, c(front, rest), drop = FALSE]
  }
  res
}

#' Structured pharmacovigilance sensitivity analyses
#'
#' Evaluates whether primary signals persist across standard pharmacovigilance
#' sensitivity definitions modeled on \code{paper1_faers_r/R/sensitivity.R}:
#' \itemize{
#'   \item \code{"primary"}: primary dataset / comparator background.
#'   \item \code{"indication_strict"} and \code{"indication_expanded"}: when
#'         indication terms are supplied and \code{indi_pt} is present.
#'   \item \code{"serious_only"}: restricted to serious reports
#'         (\code{severity == "Serious"}).
#'   \item \code{"hospitalization_or_death"}: restricted to fatal or
#'         hospitalization outcomes.
#'   \item \code{"role_ps_only"} and \code{"role_ps_or_ss"}: when
#'         \code{role_cod} contains both \code{PS} and \code{SS} rows.
#' }
#'
#' @inheritParams phv_analysis
#' @param strict_indication Optional character vector of strict indication
#'   terms (passed to \code{\link{flag_indications}}).
#' @param expanded_indication Optional character vector of expanded indication
#'   terms.
#' @param exclude_indication Optional character vector of exclusion indication
#'   terms.
#'
#' @return A \code{data.frame} combining \code{\link{signal_detection}} results
#'   across all applicable sensitivity definitions, with a \code{sensitivity}
#'   column identifying each run.
#' @export
phv_sensitivity_analysis <- function(data, drugs, disease,
                                     drug_col = "drugname", event_col = "pt",
                                     min_cases = 3,
                                     methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                                     drug_dictionary = NULL, comparator = NULL,
                                     strict_indication = NULL,
                                     expanded_indication = NULL,
                                     exclude_indication = NULL) {
  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
    if (is.character(comparator)) {
      comparator <- match_drug_names(comparator, drug_dictionary)
    }
  }
  drugs_l <- unique(tolower(trimws(drugs)))
  base_bg <- .resolve_comparator(data, drugs_l, comparator, drug_col)

  run_one <- function(sub_mask, label) {
    keep <- base_bg & sub_mask
    if (sum(keep, na.rm = TRUE) == 0) return(NULL)
    sub <- data[keep, , drop = FALSE]
    sig <- tryCatch(
      signal_detection(sub, drugs = drugs_l, events = disease,
                       min_cases = min_cases, drug_col = drug_col,
                       event_col = event_col, methods = methods),
      error = function(e) NULL
    )
    if (is.null(sig) || nrow(sig) == 0) return(NULL)
    sig$sensitivity <- label
    sig
  }

  out <- list()
  out[[length(out) + 1]] <- run_one(rep(TRUE, nrow(data)), "primary")

  # Indication restriction sensitivity
  if (!is.null(strict_indication) && "indi_pt" %in% names(data)) {
    d_ind <- flag_indications(data, strict_terms = strict_indication,
                              expanded_terms = expanded_indication,
                              exclude_terms = exclude_indication)
    out[[length(out) + 1]] <- run_one(d_ind$strict_indication, "indication_strict")
    if ("expanded_indication" %in% names(d_ind)) {
      out[[length(out) + 1]] <- run_one(d_ind$expanded_indication, "indication_expanded")
    }
  }

  # Seriousness sensitivity
  if ("severity" %in% names(data)) {
    sev <- tolower(trimws(as.character(data$severity)))
    out[[length(out) + 1]] <- run_one(!is.na(sev) & sev == "serious", "serious_only")
  }

  # Hospitalization or death sensitivity
  if ("outcome" %in% names(data)) {
    oc <- tolower(trimws(as.character(data$outcome)))
    out[[length(out) + 1]] <- run_one(
      !is.na(oc) & oc %in% c("death", "hospitalization"),
      "hospitalization_or_death"
    )
  }

  # Role code sensitivity (PS only vs PS + SS) when both are present
  if ("role_cod" %in% names(data)) {
    rc <- toupper(trimws(as.character(data$role_cod)))
    if (any(rc == "PS", na.rm = TRUE) && any(rc == "SS", na.rm = TRUE)) {
      out[[length(out) + 1]] <- run_one(!is.na(rc) & rc == "PS", "role_ps_only")
      out[[length(out) + 1]] <- run_one(!is.na(rc) & rc %in% c("PS", "SS"), "role_ps_or_ss")
    }
  }

  out <- Filter(Negate(is.null), out)
  if (length(out) == 0) return(data.frame())
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  front <- c("sensitivity", "drug", "event")
  res[, c(front, setdiff(names(res), front)), drop = FALSE]
}

#' Calendar-year disproportionality trend analysis
#'
#' Computes signal detection separately for each calendar year present in
#' \code{data} (derived from \code{fda_dt}, \code{event_dt}, or \code{year}),
#' mirroring \code{compute_calendar_year_signals()} in
#' \code{paper1_faers_r/R/sensitivity.R}.
#'
#' @inheritParams signal_detection
#' @param min_year_rows Minimum number of rows required in a year to evaluate
#'   signals (default 10).
#'
#' @return A \code{data.frame} with \code{report_year} and all columns from
#'   \code{\link{signal_detection}}.
#' @export
calendar_year_signals <- function(data, drugs, events, min_cases = 3,
                                  min_year_rows = 10,
                                  drug_col = "drugname", event_col = "pt",
                                  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                                  drug_dictionary = NULL, comparator = NULL) {
  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
    if (is.character(comparator)) {
      comparator <- match_drug_names(comparator, drug_dictionary)
    }
  }
  drugs_l <- unique(tolower(trimws(drugs)))
  bg <- .resolve_comparator(data, drugs_l, comparator, drug_col)

  rdate <- .derive_report_date(data)
  ryear <- suppressWarnings(as.integer(format(rdate, "%Y")))
  if (all(is.na(ryear)) && "year" %in% names(data)) {
    ryear <- suppressWarnings(as.integer(data$year))
  }

  years <- sort(unique(ryear[!is.na(ryear)]))
  out <- list()
  for (yr in years) {
    idx <- bg & !is.na(ryear) & ryear == yr
    if (sum(idx) < min_year_rows) next
    sub <- data[idx, , drop = FALSE]
    sig <- tryCatch(
      signal_detection(sub, drugs = drugs_l, events = events,
                       min_cases = min_cases, drug_col = drug_col,
                       event_col = event_col, methods = methods),
      error = function(e) NULL
    )
    if (!is.null(sig) && nrow(sig) > 0) {
      sig$report_year <- yr
      out[[length(out) + 1]] <- sig
    }
  }
  if (length(out) == 0) return(data.frame())
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  front <- c("report_year", "drug", "event")
  res[, c(front, setdiff(names(res), front)), drop = FALSE]
}

#' Pre- versus post-regulatory-warning period signal detection
#'
#' Splits reports around a regulatory safety communication date (e.g.
#' \code{"2021-09-01"} for the FDA JAK-inhibitor boxed warning) into
#' \code{"pre_warning"} and \code{"post_warning"} periods and evaluates
#' disproportionality in each period to assess stimulated reporting /
#' Weber-like effects. Mirrors \code{compute_warning_period_signals()} in
#' \code{paper1_faers_r/R/sensitivity.R}.
#'
#' @inheritParams signal_detection
#' @param warning_date Date or ISO date string (\code{"YYYY-MM-DD"}) marking
#'   the boundary between \code{"pre_warning"} (\code{< warning_date}) and
#'   \code{"post_warning"} (\code{>= warning_date}).
#'
#' @return A \code{data.frame} with column \code{warning_period} and all
#'   columns from \code{\link{signal_detection}}.
#' @export
warning_period_signals <- function(data, drugs, events, warning_date,
                                   min_cases = 3,
                                   drug_col = "drugname", event_col = "pt",
                                   methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                                   drug_dictionary = NULL, comparator = NULL) {
  wdate <- as.Date(warning_date)
  if (is.na(wdate)) stop("Invalid `warning_date`: ", warning_date, call. = FALSE)

  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
    if (is.character(comparator)) {
      comparator <- match_drug_names(comparator, drug_dictionary)
    }
  }
  drugs_l <- unique(tolower(trimws(drugs)))
  bg <- .resolve_comparator(data, drugs_l, comparator, drug_col)

  rdate <- .derive_report_date(data)
  period <- ifelse(is.na(rdate), NA_character_,
            ifelse(rdate < wdate, "pre_warning", "post_warning"))

  out <- list()
  for (per in c("pre_warning", "post_warning")) {
    idx <- bg & !is.na(period) & period == per
    if (sum(idx) == 0) next
    sub <- data[idx, , drop = FALSE]
    sig <- tryCatch(
      signal_detection(sub, drugs = drugs_l, events = events,
                       min_cases = min_cases, drug_col = drug_col,
                       event_col = event_col, methods = methods),
      error = function(e) NULL
    )
    if (!is.null(sig) && nrow(sig) > 0) {
      sig$warning_period <- per
      sig$warning_date <- as.character(wdate)
      out[[length(out) + 1]] <- sig
    }
  }
  if (length(out) == 0) return(data.frame())
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  front <- c("warning_period", "warning_date", "drug", "event")
  res[, c(front, setdiff(names(res), front)), drop = FALSE]
}

#' Compute time-to-onset (TTO) from therapy start and event dates
#'
#' Calculates exact calendar-day intervals (\code{event_date - start_date})
#' using \code{as.Date()} (avoiding integer YYYYMMDD subtraction artifacts),
#' filters valid non-negative intervals up to \code{max_days}, and summarizes
#' per-drug medians, interquartile ranges, and onset buckets
#' (\code{"0-30"}, \code{"31-90"}, \code{"91-365"}, \code{">365"} days).
#'
#' @param data FAERS \code{data.frame} containing \code{start_dt} (from THER)
#'   and \code{event_dt} (from DEMO).
#' @param drugs Optional character vector of target drugs to restrict to.
#' @param disease Optional adverse event preferred term to restrict to.
#' @param drug_col,event_col Column names for drug and event.
#' @param start_col,event_date_col Column names for therapy start date and
#'   event onset date. Defaults to \code{"start_dt"} and \code{"event_dt"}.
#' @param drug_dictionary Optional drug dictionary passed to
#'   \code{\link{match_drug_names}}.
#' @param max_days Maximum plausible TTO in days (default 3650, i.e. 10 years).
#'
#' @return A list with three \code{data.frame}s:
#'   \item{cases}{Case-level TTO records (\code{primaryid}, \code{drug},
#'     \code{start_date}, \code{event_date}, \code{tto_days},
#'     \code{onset_bucket}).}
#'   \item{summary}{Per-drug summary (\code{drug}, \code{n},
#'     \code{median_days}, \code{q25_days}, \code{q75_days}, \code{min_days},
#'     \code{max_days}).}
#'   \item{buckets}{Per-drug x \code{onset_bucket} counts and percentages.}
#' @export
compute_time_to_onset <- function(data, drugs = NULL, disease = NULL,
                                  drug_col = "drugname", event_col = "pt",
                                  start_col = "start_dt",
                                  event_date_col = "event_dt",
                                  drug_dictionary = NULL,
                                  max_days = 3650) {
  empty <- list(
    cases = data.frame(primaryid = character(), drug = character(),
                       start_date = as.Date(character()),
                       event_date = as.Date(character()),
                       tto_days = numeric(), onset_bucket = character(),
                       stringsAsFactors = FALSE),
    summary = data.frame(drug = character(), n = integer(),
                         median_days = numeric(), q25_days = numeric(),
                         q75_days = numeric(), min_days = numeric(),
                         max_days = numeric(), stringsAsFactors = FALSE),
    buckets = data.frame(drug = character(), onset_bucket = character(),
                         n = integer(), pct = numeric(),
                         stringsAsFactors = FALSE)
  )
  if (!start_col %in% names(data) || !event_date_col %in% names(data)) {
    return(empty)
  }

  ai_vec <- if ("prod_ai" %in% names(data)) data[["prod_ai"]] else NULL
  drug_v <- match_drug_names(data[[drug_col]], drug_dictionary, prod_ai = ai_vec)
  keep <- rep(TRUE, nrow(data))
  if (!is.null(drugs)) {
    drugs_l <- unique(match_drug_names(drugs, drug_dictionary))
    keep <- keep & (drug_v %in% drugs_l)
  }
  if (!is.null(disease) && event_col %in% names(data)) {
    pt_l <- tolower(trimws(as.character(data[[event_col]])))
    keep <- keep & (pt_l %in% tolower(trimws(disease)))
  }

  sub <- data[keep, , drop = FALSE]
  if (nrow(sub) == 0) return(empty)
  sub$drug <- drug_v[keep]
  sub$start_date <- .parse_faers_date(sub[[start_col]])
  sub$event_date <- .parse_faers_date(sub[[event_date_col]])
  sub$tto_days <- as.numeric(sub$event_date - sub$start_date)

  sub <- sub[!is.na(sub$tto_days) & sub$tto_days >= 0 & sub$tto_days <= max_days,
             , drop = FALSE]
  if (nrow(sub) == 0) return(empty)

  pid <- if ("primaryid" %in% names(sub)) as.character(sub$primaryid) else as.character(seq_len(nrow(sub)))
  cases <- data.frame(
    primaryid = pid,
    drug = sub$drug,
    start_date = sub$start_date,
    event_date = sub$event_date,
    tto_days = sub$tto_days,
    stringsAsFactors = FALSE
  )
  cases <- cases[!duplicated(paste(cases$primaryid, cases$drug, sep = "\r")), , drop = FALSE]
  cases$onset_bucket <- ifelse(cases$tto_days <= 30, "0-30",
                        ifelse(cases$tto_days <= 90, "31-90",
                        ifelse(cases$tto_days <= 365, "91-365", ">365")))
  cases$onset_bucket <- factor(cases$onset_bucket,
                               levels = c("0-30", "31-90", "91-365", ">365"))
  rownames(cases) <- NULL

  u_drugs <- sort(unique(cases$drug))
  sum_rows <- lapply(u_drugs, function(dr) {
    v <- cases$tto_days[cases$drug == dr]
    qs <- stats::quantile(v, probs = c(0.25, 0.5, 0.75), names = FALSE)
    data.frame(
      drug = dr, n = length(v),
      median_days = qs[2], q25_days = qs[1], q75_days = qs[3],
      min_days = min(v), max_days = max(v),
      stringsAsFactors = FALSE
    )
  })
  summary_df <- do.call(rbind, sum_rows)

  b_rows <- lapply(u_drugs, function(dr) {
    sub_b <- cases$onset_bucket[cases$drug == dr]
    tab <- table(sub_b)
    tot <- length(sub_b)
    data.frame(
      drug = dr,
      onset_bucket = names(tab),
      n = as.integer(tab),
      pct = round(100 * as.numeric(tab) / tot, 1),
      stringsAsFactors = FALSE
    )
  })
  buckets_df <- do.call(rbind, b_rows)
  rownames(buckets_df) <- NULL

  list(cases = cases, summary = summary_df, buckets = buckets_df)
}

#' Compare classical (all-drugs) and active-comparator ROR analyses
#'
#' Runs disproportionality signal detection under two complementary
#' backgrounds:
#' \enumerate{
#'   \item \code{"classical"}: each target drug compared against all other
#'         drugs in the database (whole-database background).
#'   \item \code{"comparator"}: each target drug compared against a selected
#'         active comparator (named comparator drug(s), a \code{reference_drug}
#'         such as \code{"dupilumab"}, a \code{drug_classes} list, or a custom
#'         logical background restriction).
#' }
#' Set \code{mode = "both"} (default) to compute and return both side-by-side
#' in one table for direct comparison via \code{\link{phv_ror_modes_ggplot}}.
#'
#' @inheritParams signal_detection
#' @param events Character vector of preferred terms (used when
#'   \code{event_groups} is \code{NULL}).
#' @param event_groups Optional clinical event group dictionary passed to
#'   \code{\link{signal_detection_groups}}.
#' @param comparator Optional comparator specification (\code{character} vector
#'   of comparator drugs or \code{logical} background vector).
#' @param reference_drug Optional single reference drug (e.g.
#'   \code{"dupilumab"}) used when \code{comparator} is \code{NULL} to compare
#'   each target drug against that reference drug.
#' @param mode One of \code{"both"} (default), \code{"classical"}, or
#'   \code{"comparator"}.
#' @param adjust_by Optional character vector of covariate columns for
#'   covariate-adjusted ROR (\code{\link{adjusted_signal_detection}}) within
#'   each mode.
#' @param adjust_method \code{"logistic"} (default) or \code{"mh"}.
#'
#' @return A \code{data.frame} with leading columns \code{ror_mode}
#'   (\code{"Classical (all drugs)"} or \code{"Active comparator"}),
#'   \code{comparator_label}, \code{drug}, \code{event}, counts, and signal
#'   metrics (plus \code{adj_ror}, \code{adj_lower}, \code{adj_upper},
#'   \code{adj_p} when \code{adjust_by} is supplied).
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
#' d <- read.csv(demo, stringsAsFactors = FALSE)
#' cmp <- compare_ror_modes(
#'   d, drugs = c("aspirin", "ibuprofen"),
#'   events = "Gastrointestinal haemorrhage",
#'   comparator = c("atorvastatin", "metformin"),
#'   mode = "both"
#' )
#' cmp[, c("ror_mode", "drug", "a", "ror", "ror_lower", "ror_upper", "signal")]
compare_ror_modes <- function(data, drugs, events = NULL, event_groups = NULL,
                              comparator = NULL, reference_drug = NULL,
                              mode = c("both", "classical", "comparator"),
                              min_cases = 3,
                              drug_col = "drugname", event_col = "pt",
                              methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                              drug_dictionary = NULL,
                              adjust_by = NULL, adjust_method = "logistic") {
  mode <- match.arg(mode)
  if (is.null(events) && is.null(event_groups)) {
    stop("Provide either `events` or `event_groups`.", call. = FALSE)
  }

  run_bg <- function(bg_arg, mode_label, cmp_label) {
    sig <- if (!is.null(event_groups)) {
      signal_detection_groups(
        data, drugs = drugs, event_groups = event_groups,
        min_cases = min_cases, drug_col = drug_col, event_col = event_col,
        methods = methods, drug_dictionary = drug_dictionary,
        comparator = bg_arg
      )
    } else {
      signal_detection(
        data, drugs = drugs, events = events,
        min_cases = min_cases, drug_col = drug_col, event_col = event_col,
        methods = methods, drug_dictionary = drug_dictionary,
        comparator = bg_arg
      )
    }
    if (!is.null(adjust_by) && length(adjust_by) > 0 && is.null(event_groups)) {
      adj <- tryCatch(
        adjusted_signal_detection(
          data, drugs = drugs, events = events,
          adjust_by = adjust_by, method = adjust_method,
          min_cases = min_cases, drug_col = drug_col, event_col = event_col,
          drug_dictionary = drug_dictionary, comparator = bg_arg
        ),
        error = function(e) NULL
      )
      if (!is.null(adj) && nrow(adj) > 0) {
        sig <- merge(
          sig,
          adj[, c("drug", "event", "adj_ror", "adj_lower", "adj_upper",
                  "adj_p", "adj_q", "adj_signal", "adjusted_for"), drop = FALSE],
          by = c("drug", "event"), all.x = TRUE, sort = FALSE
        )
      }
    }
    sig$ror_mode <- mode_label
    sig$comparator_label <- cmp_label
    sig
  }

  parts <- list()
  if (mode %in% c("classical", "both")) {
    parts[[length(parts) + 1]] <- run_bg(NULL, "Classical (all drugs)", "All drugs in database")
  }
  if (mode %in% c("comparator", "both")) {
    cmp_arg <- if (!is.null(comparator)) comparator else reference_drug
    if (is.null(cmp_arg)) {
      if (mode == "comparator") {
        stop("Provide `comparator` or `reference_drug` when mode = 'comparator'.",
             call. = FALSE)
      }
    } else {
      cmp_lbl <- if (is.logical(cmp_arg)) {
        "Custom cohort restriction"
      } else {
        paste(cmp_arg, collapse = ", ")
      }
      parts[[length(parts) + 1]] <- run_bg(cmp_arg, "Active comparator", cmp_lbl)
    }
  }

  if (length(parts) == 0) return(data.frame())
  res <- do.call(rbind, parts)
  rownames(res) <- NULL
  front <- c("ror_mode", "comparator_label", "drug", "event")
  res[, c(front, setdiff(names(res), front)), drop = FALSE]
}
