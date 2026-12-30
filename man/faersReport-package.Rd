\name{faersReport-package}
\alias{faersReport-package}
\alias{faersReport}
\docType{package}
\title{Automated Pharmacovigilance Reports and Dashboard for FAERS}
\description{
An end-to-end wrapper around the Bioconductor \pkg{faers} package that adds an
interactive Shiny dashboard and parameterised report generation. Given analysis
options (year/quarter), a disease (MedDRA preferred term or FAERS reaction
term) and a set of drugs, the package loads FAERS data, runs disproportionality
signal detection (ROR, PRR, chi-square, BCPNN, EBGM) and renders an automatic
HTML report.
}
\details{
The package is self-contained: it uses the Bioconductor \pkg{faers} package
when installed, otherwise it parses raw FDA FAERS ASCII quarterly files or
falls back to a bundled demo dataset. Key entry points are
\code{\link{run_dashboard}} (Shiny GUI) and \code{\link{generate_report}}
(automatic HTML report).
}
\author{Van Hung Huynh-Tran}
\keyword{package}
