# Load and parse FAERS data

This is the primary data-loading entry point. It uses four strategies,
in order of preference:

1.  If `dir` contains pre-parsed FAERS Parquet tables
    (`faers_demo_dedup.parquet` or `faers_demo.parquet` plus
    `faers_drug.parquet`) and the arrow package is installed, loads them
    with
    [`load_faers_parquet`](https://vanhungtran.github.io/faersReport/reference/load_faers_parquet.md).

2.  If the Bioconductor faers package is installed, calls
    `faers::faers(year, quarters, dir = dir)` to download and parse
    quarterly data (ASCII or XML as supported by the package).

3.  Otherwise, if `dir` contains local FDA `faers_ascii_*` zips covering
    the requested period (or if `download = TRUE`, after downloading
    them with
    [`faers_download_ascii`](https://vanhungtran.github.io/faersReport/reference/faers_download_ascii.md)),
    parses them with
    [`load_faers_ascii`](https://vanhungtran.github.io/faersReport/reference/load_faers_ascii.md).

4.  Otherwise returns the bundled demo dataset
    (`system.file("extdata", "faers_demo.csv", package = "faersReport")`)
    so downstream code always runs.

## Usage

``` r
faers_load_data(
  year = 2021,
  quarters = NULL,
  dir = tempdir(),
  format = "ascii",
  derive_covariates = TRUE,
  role_codes = "PS",
  download = FALSE,
  ...
)
```

## Arguments

- year:

  Integer vector of years (e.g. `2020:2022`).

- quarters:

  Character vector of quarters (`"q1"`..`"q4"`). Defaults to all four
  quarters.

- dir:

  Directory where FAERS files live / will be downloaded to.

- format:

  Passed to `faers::faers` when the Bioconductor package is used
  (`"ascii"` or `"xml"`).

- derive_covariates:

  Logical; derive `sex`/`age_group`/
  `region`/`reporter_type`/`severity`/`outcome` from the raw DEMO/OUTC
  tables and deduplicate FAERS case versions (see
  [`faers_derive_covariates`](https://vanhungtran.github.io/faersReport/reference/faers_derive_covariates.md)).
  Default `TRUE`. Applies to Parquet, Bioconductor `faers`, and
  local-ASCII strategies; has no effect on the bundled demo dataset
  (already case-level). Set `FALSE` to reproduce
  pre-covariate-derivation behavior.

- role_codes:

  Optional character vector of FAERS drug role codes to keep (e.g.
  `"PS"` or `c("PS", "SS")`). Defaults to `"PS"` for local ASCII and
  Parquet ingestion; pass `NULL` to keep all roles.

- download:

  Logical; if `TRUE` and local ASCII zips are missing for the requested
  `year`/`quarters`, download them from FDA via
  [`faers_download_ascii`](https://vanhungtran.github.io/faersReport/reference/faers_download_ascii.md)
  before parsing. Default `FALSE`.

- ...:

  Extra arguments passed to `faers::faers` (e.g. `file = "demo"`).

## Value

A `data.frame` with at least the columns `primaryid`, `year`, `quarter`,
`drugname`, `role_cod`, `route` (when present in DRUG; otherwise `NA`),
`pt` (preferred term / adverse event) and `indi_pt` (indication
preferred term), ready for signal detection. When loaded from raw ASCII
or Parquet tables, also preserves `prod_ai`, `fda_dt`, `event_dt`, and
`start_dt` (earliest therapy start date from THER) when present. When
`derive_covariates = TRUE` and DEMO data is available, also includes the
six covariate columns from
[`faers_derive_covariates`](https://vanhungtran.github.io/faersReport/reference/faers_derive_covariates.md),
and reports the number of duplicate case-versions removed via
[`message()`](https://rdrr.io/r/base/message.html).

## Examples

``` r
if (FALSE) { # \dontrun{
d <- faers_load_data(2021, c("q1", "q2"), dir = "./faers_data")
} # }
```
