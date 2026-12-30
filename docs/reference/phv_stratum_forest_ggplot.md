# Forest plot of stratified signals

Forest plot of stratified signals

## Usage

``` r
phv_stratum_forest_ggplot(
  strat_signals,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL
)
```

## Arguments

- strat_signals:

  Output of
  [`stratified_signal`](https://vanhungtran.github.io/faersReport/reference/stratified_signal.md).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Plot title.

## Value

A `ggplot`.
