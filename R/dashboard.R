# Shiny dashboard launcher -------------------------------------------------

#' Launch the FAERS pharmacovigilance dashboard
#'
#' Starts the interactive Shiny dashboard bundled with the package. The
#' dashboard lets you:
#' \itemize{
#'   \item pick a disease (adverse event / MedDRA PT),
#'   \item select one or more drugs,
#'   \item choose the analysis period (year / quarters) or upload a case-level
#'         CSV,
#'   \item run disproportionality signal detection (ROR / PRR / BCPNN / EBGM),
#'   \item inspect interactive tables and plots,
#'   \item download a pre-analysed report or generate a fresh HTML report.
#' }
#'
#' @param ... Arguments passed to \code{shiny::runApp} (e.g.
#'   \code{launch.browser = TRUE}, \code{port = 7788}).
#'
#' @return Invisibly, the value returned by \code{shiny::runApp}.
#' @export
#'
#' @examples
#' \dontrun{
#' run_dashboard()
#' run_dashboard(port = 7788, launch.browser = TRUE)
#' }
run_dashboard <- function(...) {
  app_dir <- system.file("shiny", package = "faersReport")
  if (app_dir == "") {
    stop("Shiny app not found; install faersReport from source.")
  }
  shiny::runApp(appDir = app_dir, ...)
}
