# Parse raw FDA FAERS ASCII quarterly zip files into a tidy data.frame

FDA ASCII quarterly zips (`faers_ascii_YYYYqN.zip`) contain space- or
dollar-delimited text files (DEMO, DRUG, REAC, INDI, OUTC, ...). This
function unzips the requested quarters in memory, reads
DEMO/DRUG/REAC/INDI and merges them into one case-level table suitable
for signal detection.

## Usage

``` r
load_faers_ascii(
  year,
  quarters = c("q1", "q2", "q3", "q4"),
  dir = ".",
  clean_reactions = TRUE,
  derive_covariates = TRUE,
  role_codes = NULL
)
```

## Arguments

- year:

  Integer vector of years.

- quarters:

  Character vector of quarters (`"q1"`..`"q4"`).

- dir:

  Directory containing the zips.

- clean_reactions:

  Logical; when `TRUE` and `role_codes` is `NULL`, keep only primary
  suspect (`PS`) role drugs (FDA's standard for signal detection).
  Default `TRUE`.

- derive_covariates:

  Logical; derive covariate columns from DEMO/OUTC and deduplicate FAERS
  case versions across the whole requested period (see
  [`faers_derive_covariates`](https://vanhungtran.github.io/faersReport/reference/faers_derive_covariates.md)).
  Default `TRUE`.

- role_codes:

  Optional character vector of FAERS drug role codes to keep (e.g.
  `"PS"` or `c("PS", "SS")`). Overrides `clean_reactions` when
  non-`NULL`.

## Value

A `data.frame` with columns `primaryid`, `year`, `quarter`, `drugname`,
`prod_ai`, `role_cod`, `route` (when present in DRUG; otherwise `NA`),
`pt`, `indi_pt`, `fda_dt`, `event_dt`, and `start_dt` (earliest therapy
start date per case when THER is present), plus (when
`derive_covariates = TRUE` and DEMO data is found) `sex`, `age`,
`age_group`, `region`, `reporter_type`, `severity`, `outcome`.

## Examples

``` r
if (FALSE) { # \dontrun{
d <- load_faers_ascii(2020:2021, c("q1", "q2"), dir = "~/faers_data")
} # }
```
