# Run disproportionality signal detection for a set of drug-event pairs

Computes a 2x2 contingency table for every requested drug-event
combination and applies ROR, PRR, BCPNN and EBGM, returning one row per
pair.

## Usage

``` r
signal_detection(
  data,
  drugs,
  events,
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

A `data.frame` with one row per drug-event pair and columns for counts,
each requested metric, confidence bounds, p-values, Benjamini- Hochberg
FDR q-values for ROR/PRR (`ror_q`, `prr_q` - a within-this-call ranking
aid, not a population-inference guarantee; see the package vignette) and
a `signal` flag (any method crossing its nominal threshold; q-values
never gate this flag).

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)
signal_detection(d, c("aspirin", "ibuprofen"), "Gastrointestinal haemorrhage")
#>         drug                        event  a  b   c    d    n      ror
#> a    aspirin gastrointestinal haemorrhage 13 45 240 7804 8102 9.393704
#> a1 ibuprofen gastrointestinal haemorrhage 11 36 242 7813 8102 9.864899
#>    ror_lower ror_upper        ror_p ror_signal      prr prr_lower prr_upper
#> a   5.001122  17.64437 3.287740e-12       TRUE 7.512356  4.580344  12.32123
#> a1  4.961619  19.61380 6.663182e-11       TRUE 7.790135  4.576694  13.25983
#>    prr_chisq        prr_p prr_signal       ic    ic025    ic975 bcpnn_signal
#> a   71.86412 2.305379e-17       TRUE 2.950087 2.088937 3.811236         TRUE
#> a1  64.28021 1.079242e-15       TRUE 3.031086 2.098868 3.963305         TRUE
#>        ebgm     eb05     eb95 ebgm_signal        ror_q        prr_q signal
#> a  4.625568 2.931372 7.298931        TRUE 6.575481e-12 4.610758e-17   TRUE
#> a1 4.459193 2.715978 7.321269        TRUE 6.663182e-11 1.079242e-15   TRUE
```
