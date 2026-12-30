# Cross-database signal comparison forest plot

Visualizes per-database signal estimates with 95
[`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md)
across FAERS, Canada Vigilance (CVARD), JADER, and EudraVigilance.

## Usage

``` r
phv_crossdb_ggplot(
  cross_signals,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL
)
```

## Arguments

- cross_signals:

  Output of
  [`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md)
  (either the full list or its `$signals` data.frame).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
