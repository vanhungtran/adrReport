# Stratified signal detection by a covariate

Runs
[`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md)
separately within each level of a covariate, so signals can be compared
across subgroups (e.g. serious vs non-serious, male vs female).

## Usage

``` r
stratified_signal(
  data,
  drugs,
  events,
  covariate,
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

- covariate:

  Character; column name to stratify by.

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

A `data.frame` like
[`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md)
with an additional `level` column naming the stratum. `ror_q`/ `prr_q`
are computed *per stratum* (one `signal_detection` call per level = one
FDR family per level), not pooled across strata.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)
s <- stratified_signal(d, c("aspirin", "warfarin"),
                       "Gastrointestinal haemorrhage", "severity")
```
