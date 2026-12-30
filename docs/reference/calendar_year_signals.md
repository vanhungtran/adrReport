# Calendar-year disproportionality trend analysis

Computes signal detection separately for each calendar year present in
`data` (derived from `fda_dt`, `event_dt`, or `year`), mirroring
`compute_calendar_year_signals()` in `paper1_faers_r/R/sensitivity.R`.

## Usage

``` r
calendar_year_signals(
  data,
  drugs,
  events,
  min_cases = 3,
  min_year_rows = 10,
  drug_col = "drugname",
  event_col = "pt",
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  drug_dictionary = NULL,
  comparator = NULL
)
```

## Arguments

- data:

  Case-level data.frame with `drugname` and `pt`.

- drugs:

  Character vector of drugs of interest.

- events:

  Character vector of adverse events / preferred terms of interest.

- min_cases:

  Minimum count `a` required to report a pair (default 3).

- min_year_rows:

  Minimum number of rows required in a year to evaluate signals (default
  10).

- drug_col, event_col:

  Column names for drug and event.

- methods:

  Character vector of methods to compute. Any subset of
  `c("ROR","PRR","BCPNN","EBGM")`.

- drug_dictionary:

  Optional drug-name dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md)
  to canonicalize `data[[drug_col]]` and `drugs` before counting (e.g.
  so `"Dupixent"` rows count toward `"dupilumab"`). `NULL` (default)
  preserves today's exact-string-match behavior.

- comparator:

  Background/comparator passed to
  [`contingency_table`](https://vanhungtran.github.io/faersReport/reference/contingency_table.md).
  `NULL` (default) uses the whole of `data` as background, reproducing
  today's behavior. A character vector names comparator drug(s) - the
  background becomes that group's reports unioned with the target
  `drugs`' own reports (an active-comparator design). A logical vector
  the length of `data`'s rows is used as-is (e.g. for an
  indication-restricted background).

## Value

A `data.frame` with `report_year` and all columns from
[`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md).
