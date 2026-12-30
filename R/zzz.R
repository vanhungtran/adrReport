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
  "database", "estimate", "ror_mode", "fill_val", "lbl", "pair",
  "direction", "sym", "label", "crude_ror", "adj_ror", "shift_dir",
  "log2_r", "neg_log10_p", "status", "a", "show_lbl", "event",
  "signed_n", "age_group", "sex", "tier", "n", "reg", "step",
  "ror", "ror_lower", "ror_upper", "long", "lat", "group", "cases", "cases_pos",
  "drug_f", "ymin", "ymax", "cat", "inline_lbl", "metric", "norm_v",
  "drug_lbl", "pct_vol", "pct_lbl", "txt_col", "x", "y", "edge_id", "weight",
  "tot", "lx", "ly", "value", "stage", "year", "outcome", "f_face",
  "ic", "ic025", "ic975", "ev_lbl", "drug_category", "q25_days", "q75_days", "median_days",
  "xmin", "xmax", "xc", "hcol", "title", "body", "dir_cat", "db", "chance_pct",
  "all_pct", "all_lbl", "sig_pct", "side", "ci_excl1", "local_fraction", "ror_ratio",
  "domain", "local_frac", "y_pos"
))

.onAttach <- function(libname, pkgname) {
  packageStartupMessage(
    "adrReport: multi-database pharmacovigilance ETL, signal detection & reporting.\n",
    "Use pv_download_database() / pv_clean_database(), phv_analysis(), or run_dashboard()."
  )
}
