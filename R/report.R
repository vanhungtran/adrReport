# Automatic report generation ---------------------------------------------

#' Generate an automatic pharmacovigilance report
#'
#' Renders a parameterised HTML report for a given disease and set of drugs
#' using the bundled R Markdown template. The report contains a summary of the
#' data, per-drug case counts, a signal detection table (ROR / PRR / BCPNN /
#' EBGM) and forest plots.
#'
#' @param disease Character; adverse event / MedDRA preferred term of interest.
#' @param drugs Character vector of drugs to screen.
#' @param year,quarters Period of interest (see \code{\link{faers_load_data}}).
#' @param data Optional pre-loaded case-level data.frame; if given, \code{year}
#'   and \code{quarters} are ignored.
#' @param dir Directory with FAERS files / download location.
#' @param output_file Output file name (without path). If \code{NULL}, a
#'   timestamped name is generated.
#' @param output_dir Directory for the output HTML. Defaults to the current
#'   working directory.
#' @param methods Signal detection methods.
#' @param min_cases Minimum count for reporting a pair.
#' @param author Author name shown in the report.
#' @param drug_dictionary Optional drug-name dictionary passed to
#'   \code{\link{phv_analysis}} (see \code{\link{match_drug_names}}).
#' @param comparator Optional comparator/background passed to
#'   \code{\link{phv_analysis}} (see its documentation for the accepted
#'   \code{NULL}/character/logical forms).
#' @param indication_terms,expanded_indication,exclude_indication Optional
#'   indication restriction arguments forwarded to \code{\link{phv_analysis}}.
#' @param event_groups Optional clinical event group dictionary forwarded to
#'   \code{\link{phv_analysis}}.
#' @param drug_classes,reference_drug Optional active-comparator class/reference
#'   arguments forwarded to \code{\link{phv_analysis}}.
#' @param warning_date Optional regulatory warning date (\code{"YYYY-MM-DD"})
#'   forwarded to \code{\link{phv_analysis}}.
#' @param databases Character vector of databases to include: any subset of
#'   \code{c("faers", "canada", "jader", "eudravigilance")} or \code{"all"}.
#'   Default \code{"faers"}.
#' @param db_dirs Optional named list of per-database directories or archive
#'   paths forwarded to \code{\link{phv_analysis}}.
#' @param role_codes,download Optional data-loading arguments forwarded to
#'   \code{\link{phv_analysis}}.
#' @param run_sensitivity Logical; include sensitivity, calendar-year, and
#'   time-to-onset sections when supported by the loaded data. Default
#'   \code{TRUE}.
#' @param bilan_root Optional path to an ideaB/BILAN analysis repository. When
#'   provided, manuscript-style figures are regenerated via
#'   \code{\link{generate_bilan_figures}} and embedded in the HTML report.
#' @param quiet Suppress console output from \code{rmarkdown::render}.
#' @param ... Extra arguments passed to \code{rmarkdown::render}.
#'
#' @return The path to the rendered HTML report (invisibly).
#' @export
#'
#' @examples
#' \dontrun{
#' generate_report(
#'   disease = "Gastrointestinal haemorrhage",
#'   drugs = c("aspirin", "ibuprofen"),
#'   year = 2021, quarter = "q1",
#'   output_dir = "reports"
#' )
#' }
generate_report <- function(disease, drugs,
                            year = 2021, quarters = NULL, data = NULL,
                            dir = tempdir(),
                            output_file = NULL, output_dir = ".",
                            methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                            min_cases = 3, author = "adrReport",
                            drug_dictionary = NULL, comparator = NULL,
                            indication_terms = NULL, expanded_indication = NULL,
                            exclude_indication = NULL, event_groups = NULL,
                            drug_classes = NULL, reference_drug = NULL,
                            warning_date = NULL, role_codes = "PS",
                            download = FALSE, run_sensitivity = TRUE,
                            databases = "faers", db_dirs = NULL,
                            bilan_root = NULL,
                            quiet = TRUE, ...) {
  template <- system.file("rmd", "adr_report.Rmd", package = "adrReport")
  if (template == "") {
    stop("Report template not found; install adrReport from source.")
  }

  if (is.null(output_file)) {
    ts <- format(Sys.time(), "%Y%m%d-%H%M%S")
    slug <- gsub("[^a-zA-Z0-9]+", "_", tolower(disease))
    output_file <- paste0("adr_report_", slug, "_", ts, ".html")
  }

  if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)

  params <- list(
    disease = disease,
    drugs = drugs,
    year = year,
    quarters = quarters,
    data = data,
    dir = dir,
    methods = methods,
    min_cases = min_cases,
    author = author,
    generated_at = format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
    drug_dictionary = drug_dictionary,
    comparator = comparator,
    indication_terms = indication_terms,
    expanded_indication = expanded_indication,
    exclude_indication = exclude_indication,
    event_groups = event_groups,
    drug_classes = drug_classes,
    reference_drug = reference_drug,
    warning_date = warning_date,
    role_codes = role_codes,
    download = download,
    run_sensitivity = run_sensitivity,
    databases = databases,
    db_dirs = db_dirs,
    bilan_root = bilan_root
  )

  rmarkdown::render(
    input = template,
    output_file = output_file,
    output_dir = output_dir,
    params = params,
    quiet = quiet,
    envir = new.env(parent = globalenv()),
    ...
  )

  invisible(file.path(output_dir, output_file))
}
