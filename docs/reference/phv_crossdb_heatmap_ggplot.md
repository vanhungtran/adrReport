# Cross-database ROR heatmap

Diverging log2-metric tile heatmap across databases (`FAERS`, `CVARD`,
`JADER`, `EudraVigilance`) and drugs (faceted by event when multiple
events are present), with numeric labels and significance markers (`*`).

## Usage

``` r
phv_crossdb_heatmap_ggplot(
  cross_signals,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL
)
```

## Arguments

- cross_signals:

  Output of
  [`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md)
  (full list or `$signals` data.frame).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
