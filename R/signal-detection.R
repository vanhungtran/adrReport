# Disproportionality signal detection -------------------------------------

#' Build a 2x2 contingency table for a drug-event pair
#'
#' From case-level FAERS data (one row per drug-event), counts:
#' \itemize{
#'   \item \code{a}: cases with the drug and the event
#'   \item \code{b}: cases with the drug but not the event
#'   \item \code{c}: cases without the drug but with the event
#'   \item \code{d}: cases with neither
#' }
#'
#' @param data Case-level data.frame with columns \code{drugname} and \code{pt}.
#' @param drug Character; the drug of interest.
#' @param event Character; the adverse event / preferred term of interest.
#' @param drug_col,event_col Column names for drug and event. Defaults to
#'   \code{"drugname"} and \code{"pt"}.
#' @param background Optional logical vector the length of \code{nrow(data)}
#'   restricting all four cells to a background population (e.g. an active
#'   comparator group). \code{NULL} (default) uses the whole of \code{data},
#'   reproducing today's behavior exactly.
#'
#' @return A named numeric vector \code{c(a = , b = , c = , d = )}.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo)
#' contingency_table(d, "aspirin", "Gastrointestinal haemorrhage")
contingency_table <- function(data, drug, event,
                              drug_col = "drugname", event_col = "pt",
                              background = NULL) {
  drug <- tolower(trimws(drug))
  event <- tolower(trimws(event))
  dd <- tolower(trimws(as.character(data[[drug_col]])))
  ev <- tolower(trimws(as.character(data[[event_col]])))
  bg <- if (is.null(background)) rep(TRUE, nrow(data)) else as.logical(background)

  a <- sum(dd %in% drug & ev %in% event & bg)
  b <- sum(dd %in% drug & !(ev %in% event) & bg)
  c <- sum(!(dd %in% drug) & ev %in% event & bg)
  d <- sum(!(dd %in% drug) & !(ev %in% event) & bg)
  c(a = a, b = b, c = c, d = d)
}

#' Reporting odds ratio (ROR) signal
#'
#' @param a,b,c,d Cells of the 2x2 table (see \code{\link{contingency_table}}).
#' @return Named list with \code{ror}, \code{se} (log scale), \code{lower},
#'   \code{upper} (95% CI) and \code{p} (two-sided z-test).
#' @export
ror_signal <- function(a, b, c, d) {
  if (a == 0 || b == 0 || c == 0 || d == 0) {
    # Haldane-Anscombe correction
    a <- a + 0.5; b <- b + 0.5; c <- c + 0.5; d <- d + 0.5
  }
  ror <- (a / c) / (b / d)
  se <- sqrt(1 / a + 1 / b + 1 / c + 1 / d)
  z <- log(ror) / se
  p <- 2 * stats::pnorm(-abs(z))
  lower <- exp(log(ror) - 1.96 * se)
  upper <- exp(log(ror) + 1.96 * se)
  list(ror = ror, se = se, lower = lower, upper = upper, p = p,
       signal = ror > 1 & lower > 1)
}

#' Proportional reporting ratio (PRR) signal
#'
#' @param a,b,c,d Cells of the 2x2 table (see \code{\link{contingency_table}}).
#' @return Named list with \code{prr}, \code{lower}, \code{upper} (95% CI),
#'   \code{chisq} and \code{p}.
#' @export
prr_signal <- function(a, b, c, d) {
  if (a == 0 || b == 0 || c == 0 || d == 0) {
    a <- a + 0.5; b <- b + 0.5; c <- c + 0.5; d <- d + 0.5
  }
  prr <- (a / (a + b)) / (c / (c + d))
  se <- sqrt(1 / a - 1 / (a + b) + 1 / c - 1 / (c + d))
  lower <- exp(log(prr) - 1.96 * se)
  upper <- exp(log(prr) + 1.96 * se)
  tab <- matrix(c(a, b, c, d), nrow = 2)
  cs <- tryCatch(
    suppressWarnings(stats::chisq.test(tab, correct = FALSE)),
    error = function(e) NULL
  )
  chisq <- if (!is.null(cs)) unname(cs$statistic) else NA_real_
  p <- if (!is.null(cs)) cs$p.value else NA_real_
  list(prr = prr, lower = lower, upper = upper, chisq = chisq, p = p,
       signal = prr >= 2 & chisq >= 4 & a >= 3)
}

#' Empirical Bayes Geometric Mean (EBGM) signal
#'
#' A pragmatic, self-contained implementation using a Gamma-Poisson shrinkage
#' that approximates the Multi-Item Gamma Poisson Shrinker used by FDA. The
#' prior is estimated from the full data marginals.
#'
#' @param a Observed count for the drug-event pair.
#' @param e Expected count under independence (see \code{expected_count}).
#' @param prior_alpha,prior_beta Shape/rate of the Gamma prior on the relative
#'   rate. Defaults to an approximately non-informative Gamma(0.5, 1).
#' @param a_prior Weight of the prior (pseudo-count). Default 1 (standard
#'   formulation where the expected count enters the posterior rate directly).
#' @return Named list with \code{ebgm}, \code{eb05} and \code{eb95}.
#' @export
ebgm_signal <- function(a, e, prior_alpha = 0.5, prior_beta = 1, a_prior = 1) {
  if (e <= 0) e <- 0.5
  alpha <- prior_alpha + a
  beta <- prior_beta + a_prior * e
  # posterior mean of log(lambda): digamma(alpha) - log(beta)
  m <- digamma(alpha) - log(beta)
  v <- trigamma(alpha)
  ebgm <- exp(m)
  eb05 <- exp(m - 1.645 * sqrt(v))
  eb95 <- exp(m + 1.645 * sqrt(v))
  list(ebgm = ebgm, eb05 = eb05, eb95 = eb95, signal = eb05 > 1)
}

#' Bayesian Confidence Propagation Neural Network (BCPNN) signal
#'
#' Information component (IC) approach: \code{IC = log2(p(drug,event) /
#' (p(drug)*p(event)))} with a Beta(1,1) prior on the joint cell.
#'
#' @param a,b,c,d Cells of the 2x2 table.
#' @return Named list with \code{ic}, \code{ic025} and \code{ic975}.
#' @export
bcpnn_signal <- function(a, b, c, d) {
  n <- a + b + c + d
  # Beta-binomial posterior for the joint cell
  alpha1 <- a + 1
  beta1 <- n - a + 1
  p_join <- alpha1 / (alpha1 + beta1)
  # marginal probabilities from data
  p_drug <- (a + b) / n
  p_event <- (a + c) / n
  ic <- log2(p_join / (p_drug * p_event))
  # approximate variance of IC
  var_ic <- (1 / log(2)^2) * (1 / alpha1 + 1 / beta1 + 1 / (a + b) + 1 / (a + c))
  ic025 <- ic - 1.96 * sqrt(var_ic)
  ic975 <- ic + 1.96 * sqrt(var_ic)
  list(ic = ic, ic025 = ic025, ic975 = ic975, signal = ic025 > 0)
}

#' Expected count for a drug-event pair under independence
#'
#' @param a,b,c,d Cells of the 2x2 table.
#' @return Expected count \code{(a+b)*(a+c)/n}.
#' @export
expected_count <- function(a, b, c, d) {
  n <- a + b + c + d
  ((a + b) * (a + c)) / n
}

#' Run disproportionality signal detection for a set of drug-event pairs
#'
#' Computes a 2x2 contingency table for every requested drug-event combination
#' and applies ROR, PRR, BCPNN and EBGM, returning one row per pair.
#'
#' @param data Case-level data.frame with \code{drugname} and \code{pt}.
#' @param drugs Character vector of drugs of interest.
#' @param events Character vector of adverse events / preferred terms of
#'   interest.
#' @param min_cases Minimum count \code{a} required to report a pair
#'   (default 3).
#' @param drug_col,event_col Column names for drug and event.
#' @param methods Character vector of methods to compute. Any subset of
#'   \code{c("ROR","PRR","BCPNN","EBGM")}.
#' @param drug_dictionary Optional drug-name dictionary passed to
#'   \code{\link{match_drug_names}} to canonicalize \code{data[[drug_col]]}
#'   and \code{drugs} before counting (e.g. so \code{"Dupixent"} rows count
#'   toward \code{"dupilumab"}). \code{NULL} (default) preserves today's
#'   exact-string-match behavior.
#' @param comparator Background/comparator passed to
#'   \code{\link{contingency_table}}. \code{NULL} (default) uses the whole of
#'   \code{data} as background, reproducing today's behavior. A character
#'   vector names comparator drug(s) - the background becomes that group's
#'   reports unioned with the target \code{drugs}' own reports (an
#'   active-comparator design). A logical vector the length of \code{data}'s
#'   rows is used as-is (e.g. for an indication-restricted background).
#'
#' @return A \code{data.frame} with one row per drug-event pair and columns for
#'   counts, each requested metric, confidence bounds, p-values, Benjamini-
#'   Hochberg FDR q-values for ROR/PRR (\code{ror_q}, \code{prr_q} - a
#'   within-this-call ranking aid, not a population-inference guarantee; see
#'   the package vignette) and a \code{signal} flag (any method crossing its
#'   nominal threshold; q-values never gate this flag).
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo)
#' signal_detection(d, c("aspirin", "ibuprofen"), "Gastrointestinal haemorrhage")
signal_detection <- function(data, drugs, events, min_cases = 3,
                             drug_col = "drugname", event_col = "pt",
                             methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                             drug_dictionary = NULL, comparator = NULL) {
  if (!is.null(drug_dictionary)) {
    rec <- .apply_drug_dictionary(data, drugs, drug_col, drug_dictionary)
    data <- rec$data
    drugs <- rec$drugs
  }
  drugs <- unique(tolower(trimws(drugs)))
  events <- unique(tolower(trimws(events)))

  # Always resolved here (even when phv_analysis() already resolved its own
  # copy for the summary/stratified counts) so a direct call with a raw
  # logical comparator still gets the same length/overlap validation.
  bg <- .resolve_comparator(data, drugs, comparator, drug_col)

  pairs <- expand.grid(drug = drugs, event = events, stringsAsFactors = FALSE)
  rows <- lapply(seq_len(nrow(pairs)), function(i) {
    dr <- pairs$drug[i]
    ev <- pairs$event[i]
    ct <- contingency_table(data, dr, ev, drug_col, event_col, background = bg)
    a <- ct["a"]; b <- ct["b"]; c <- ct["c"]; d <- ct["d"]

    row <- data.frame(
      drug = dr, event = ev,
      a = a, b = b, c = c, d = d, n = sum(ct),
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
        row$ror <- NA; row$ror_lower <- NA; row$ror_upper <- NA
        row$ror_p <- NA; row$ror_signal <- NA
      }
      if ("PRR" %in% methods) {
        row$prr <- NA; row$prr_lower <- NA; row$prr_upper <- NA
        row$prr_chisq <- NA; row$prr_p <- NA; row$prr_signal <- NA
      }
      if ("BCPNN" %in% methods) {
        row$ic <- NA; row$ic025 <- NA; row$ic975 <- NA; row$bcpnn_signal <- NA
      }
      if ("EBGM" %in% methods) {
        row$ebgm <- NA; row$eb05 <- NA; row$eb95 <- NA; row$ebgm_signal <- NA
      }
    }
    row
  })

  res <- do.call(rbind, rows)

  # Benjamini-Hochberg q-values across this one call's drug-event pairs (one
  # call = one FDR family; stratified_signal() calling this once per stratum
  # therefore gets per-stratum families automatically). These are a ranking
  # aid, not a population-inference guarantee - FAERS reports aren't
  # independent, and this does not bound the family-wise error rate across
  # multiple signal_detection() calls (e.g. several strata or methods). They
  # never gate `signal`, which stays driven only by each method's own nominal
  # threshold. stats::p.adjust() already excludes NA p-values (rows below
  # min_cases) from both the adjustment and its denominator.
  if ("ror_p" %in% names(res)) res$ror_q <- stats::p.adjust(res$ror_p, method = "BH")
  if ("prr_p" %in% names(res)) res$prr_q <- stats::p.adjust(res$prr_p, method = "BH")

  sig_cols <- grep("signal$", names(res), value = TRUE)
  if (length(sig_cols)) {
    res$signal <- rowSums(res[sig_cols] == TRUE, na.rm = TRUE) > 0
  } else {
    res$signal <- FALSE
  }
  res
}
