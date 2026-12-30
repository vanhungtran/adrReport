\name{run_dashboard}
\alias{run_dashboard}
\title{Launch the FAERS Pharmacovigilance Dashboard}
\usage{
run_dashboard(...)
}
\arguments{
\item{...}{Arguments passed to \code{\link[shiny]{runApp}} (e.g.
\code{launch.browser = TRUE}, \code{port = 7788}).}
}
\value{
Invisibly, the value returned by \code{\link[shiny]{runApp}}.
}
\description{
Starts the interactive Shiny dashboard bundled with the package. Users can
pick a disease, select drugs, choose the analysis period, run signal detection
and download/generate reports.
}
\examples{
\dontrun{
run_dashboard()
run_dashboard(port = 7788, launch.browser = TRUE)
}
}
