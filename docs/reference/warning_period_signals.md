# Pre- versus post-regulatory-warning period signal detection

Splits reports around a regulatory safety communication date (e.g.
`"2021-09-01"` for the FDA JAK-inhibitor boxed warning) into
`"pre_warning"` and `"post_warning"` periods and evaluates
disproportionality in each period to assess stimulated reporting /
Weber-like effects. Mirrors `compute_warning_period_signals()` in
`paper1_faers_r/R/sensitivity.R`.

## Usage

``` r
warning_period_signals(
  data,
  drugs,
  events,
  warning_date,
  min_cases = 3,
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

- warning_date:

  Date or ISO date string (`"YYYY-MM-DD"`) marking the boundary between
  `"pre_warning"` (`< warning_date`) and `"post_warning"`
  (`>= warning_date`).

- min_cases:

  Minimum count `a` required to report a pair (default 3).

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

A `data.frame` with column `warning_period` and all columns from
[`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md).
