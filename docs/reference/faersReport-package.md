# Automated Pharmacovigilance Reports and Dashboard for FAERS

An end-to-end wrapper around the Bioconductor faers package that adds an
interactive Shiny dashboard and parameterised report generation. Given
analysis options (year/quarter), a disease (MedDRA preferred term or
FAERS reaction term) and a set of drugs, the package loads FAERS data,
runs disproportionality signal detection (ROR, PRR, chi-square, BCPNN,
EBGM) and renders an automatic HTML report.

## Details

The package is self-contained: it uses the Bioconductor faers package
when installed, otherwise it parses raw FDA FAERS ASCII quarterly files
or falls back to a bundled demo dataset. Key entry points are
[`run_dashboard`](https://vanhungtran.github.io/faersReport/reference/run_dashboard.md)
(Shiny GUI) and
[`generate_report`](https://vanhungtran.github.io/faersReport/reference/generate_report.md)
(automatic HTML report).

## Author

Van Hung Huynh-Tran
