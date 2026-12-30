# Compute time-to-onset (TTO) from therapy start and event dates

Calculates exact calendar-day intervals (`event_date - start_date`)
using [`as.Date()`](https://rdrr.io/r/base/as.Date.html) (avoiding
integer YYYYMMDD subtraction artifacts), filters valid non-negative
intervals up to `max_days`, and summarizes per-drug medians,
interquartile ranges, and onset buckets (`"0-30"`, `"31-90"`,
`"91-365"`, `">365"` days).

## Usage

``` r
compute_time_to_onset(
  data,
  drugs = NULL,
  disease = NULL,
  drug_col = "drugname",
  event_col = "pt",
  start_col = "start_dt",
  event_date_col = "event_dt",
  drug_dictionary = NULL,
  max_days = 3650
)
```

## Arguments

- data:

  FAERS `data.frame` containing `start_dt` (from THER) and `event_dt`
  (from DEMO).

- drugs:

  Optional character vector of target drugs to restrict to.

- disease:

  Optional adverse event preferred term to restrict to.

- drug_col, event_col:

  Column names for drug and event.

- start_col, event_date_col:

  Column names for therapy start date and event onset date. Defaults to
  `"start_dt"` and `"event_dt"`.

- drug_dictionary:

  Optional drug dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md).

- max_days:

  Maximum plausible TTO in days (default 3650, i.e. 10 years).

## Value

A list with three `data.frame`s:

- cases:

  Case-level TTO records (`primaryid`, `drug`, `start_date`,
  `event_date`, `tto_days`, `onset_bucket`).

- summary:

  Per-drug summary (`drug`, `n`, `median_days`, `q25_days`, `q75_days`,
  `min_days`, `max_days`).

- buckets:

  Per-drug x `onset_bucket` counts and percentages.
