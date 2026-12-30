# Derive case-level covariates and deduplicate FAERS case versions

FAERS reissues a case under the same `caseid` every time it is amended
(a new `caseversion`), so raw DEMO rows must be deduplicated to one row
per case before use. Real DEMO/OUTC tables also don't carry ready-to-use
`sex`/`age_group`/`region`/`reporter_type`/ `severity`/`outcome` columns
directly: they have to be derived from raw fields (`sex`/`gndr_cod`,
`age`+`age_cod`, `reporter_country`/`occr_country`, `occp_cod`) and from
the OUTC outcome-code table. This function does both steps and returns a
table with exactly the six column names expected by
[`faers_covariates`](https://vanhungtran.github.io/faersReport/reference/faers_covariates.md)
(plus `primaryid` and the raw `age` in years), so its output can be
merged straight onto any case-level drug/event table by `primaryid`.

## Usage

``` r
faers_derive_covariates(
  demo,
  outc = NULL,
  age_breaks = c(0, 17, 44, 64, 74, Inf),
  age_labels = c("0-17", "18-44", "45-64", "65-74", "75+"),
  region_map = NULL,
  dedup = TRUE
)
```

## Arguments

- demo:

  Raw DEMO data.frame (one row per case \*version\*), as parsed from a
  FAERS ASCII quarterly file or returned by
  `faers::faers_get(obj, "demo")`.

- outc:

  Optional raw OUTC data.frame (one or more outcome-code rows per
  `primaryid`). If `NULL`, every case is treated as not having a
  recorded serious outcome (see Details).

- age_breaks, age_labels:

  Bin edges and labels used to derive `age_group` from age in years.
  Defaults match the bundled demo dataset's convention
  (`"0-17","18-44","45-64","65-74","75+"`).

- region_map:

  Optional named character vector of `COUNTRY NAME = "Region"`
  overrides/additions layered on top of a small built-in
  country-to-region lookup (Americas/Europe/Asia, else `"Other"`).

- dedup:

  Logical; keep only the latest version of each `caseid` (ordered by
  `caseversion`, then `fda_dt`, `init_fda_dt`, `primaryid`). Default
  `TRUE`. Set `FALSE` to keep every case version as its own row (matches
  today's un-deduplicated behavior).

## Value

A list with:

- data:

  One row per (deduplicated) `primaryid`, with columns `primaryid`,
  `sex`, `age`, `age_group`, `region`, `reporter_type`, `severity`,
  `outcome`.

- dedup_summary:

  A one-row data.frame with `raw_rows`, `unique_caseid`,
  `retained_rows`, `removed_rows`, or `NULL` when `dedup = FALSE`.

## Details

Column names are resolved defensively from a short list of known aliases
(e.g. `sex` or the pre-2014Q3 `gndr_cod`; `reporter_country` or the
older `occr_country`) since real FAERS ASCII files drift across
vintages.

A case with no OUTC row at all is treated as `severity = "Non-serious"`,
`outcome = "Other"` — absence from OUTC is itself informative in FAERS
(a case is only "serious" if at least one OUTC code was reported for
it). This is different from `sex`/`region`/`reporter_type`/ `age_group`,
where a missing source field genuinely means "unknown" and is left `NA`
(downstream stratification already reports unknown levels as
`"Unknown"`).

Case-version deduplication only collapses re-submitted versions of the
\*same\* `caseid`. It cannot detect - and does not attempt to detect -
the same real-world event independently filed under two different case
IDs by different reporters; that is a separate, well-known FAERS
limitation.

## Examples

``` r
demo <- data.frame(
  primaryid = c(101, 102, 103), caseid = c(1, 1, 2),
  caseversion = c(1, 2, 1), fda_dt = c(20200101, 20200601, 20200101),
  init_fda_dt = c(20200101, 20200101, 20200101),
  sex = c("F", "F", "M"), age = c(45, 45, 8), age_cod = c("YR", "YR", "YR"),
  reporter_country = c("UNITED STATES", "UNITED STATES", "JAPAN"),
  occp_cod = c("MD", "MD", "CN"), stringsAsFactors = FALSE
)
outc <- data.frame(primaryid = c(102), outc_cod = c("HO"),
                   stringsAsFactors = FALSE)
cov <- faers_derive_covariates(demo, outc)
cov$data
#>   primaryid    sex age age_group   region reporter_type    severity
#> 1       102 Female  45     45-64 Americas     Physician     Serious
#> 2       103   Male   8      0-17     Asia      Consumer Non-serious
#>           outcome
#> 1 Hospitalization
#> 2           Other
cov$dedup_summary
#>   raw_rows unique_caseid retained_rows removed_rows
#> 1        3             2             2            1
```
