#' adrReport: Multi-Database Pharmacovigilance ETL, Signal Detection, and Reporting
#'
#' Self-contained multi-database pharmacovigilance toolkit for downloading,
#' cleaning, and harmonizing spontaneous adverse drug reaction reports from
#' FDA FAERS, Canada Vigilance (CVARD), Japan PMDA JADER, and EMA
#' EudraVigilance, running disproportionality signal detection (ROR, PRR,
#' BCPNN, EBGM), sensitivity, temporal, and time-to-onset analyses, and
#' rendering automated HTML reports or launching an interactive Shiny
#' dashboard.
#'
#' @docType package
#' @name adrReport-package
#' @aliases adrReport
#' @keywords internal
"_PACKAGE"

.datatable.aware <- TRUE

utils::globalVariables(c(
  ".", "primaryid", "role_cod", "pt", "indi_pt",
  "start_raw", "start_int", "drug", "n_drugs", "report_year",
  "lower", "upper", "sensitivity", "pct", "onset_bucket", "tto_days",
  "database", "estimate", "ror_mode"
))

.onAttach <- function(libname, pkgname) {
  packageStartupMessage(
    "adrReport: multi-database pharmacovigilance ETL, signal detection & reporting.\n",
    "Use pv_download_database() / pv_clean_database(), phv_analysis(), or run_dashboard()."
  )
}
