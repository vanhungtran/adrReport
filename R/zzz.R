#' faersReport: Automated Pharmacovigilance Reports and Dashboard for FAERS
#'
#' An end-to-end wrapper around the Bioconductor \code{faers} package that
#' adds an interactive Shiny dashboard and parameterised report generation.
#' Given analysis options (year/quarter), a disease (MedDRA preferred term or
#' FAERS reaction term) and a set of drugs, the package loads FAERS data,
#' runs disproportionality signal detection (ROR, PRR, chi-square, BCPNN,
#' EBGM) and renders an automatic HTML report.
#'
#' @docType package
#' @name faersReport-package
#' @aliases faersReport
#' @keywords internal
"_PACKAGE"

.datatable.aware <- TRUE

utils::globalVariables(c(
  ".", "primaryid", "role_cod", "pt", "indi_pt",
  "start_raw", "start_int", "drug", "n_drugs", "report_year",
  "lower", "upper", "sensitivity", "pct", "onset_bucket", "tto_days"
))

.onAttach <- function(libname, pkgname) {
  faers_ok <- requireNamespace("faers", quietly = TRUE)
  if (faers_ok) {
    packageStartupMessage(
      "faersReport: Bioconductor 'faers' detected - full pipeline available.\n",
      "Use faers_load_data() to pull raw FAERS data, or run_dashboard() for the GUI."
    )
  } else {
    packageStartupMessage(
      "faersReport: Bioconductor 'faers' not installed - using self-contained mode\n",
      "(local ASCII parsing + bundled demo data). Install it via:\n",
      "  BiocManager::install('faers')"
    )
  }
}
