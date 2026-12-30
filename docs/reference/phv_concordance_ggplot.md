# Cross-database signal concordance tile plot

Visualizes per-database signal direction (`"Elevated"`, `"Reduced"`,
`"Null / NA"`) and overall concordance across registries from
[`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md).

## Usage

``` r
phv_concordance_ggplot(cross_signals, title = NULL)
```

## Arguments

- cross_signals:

  Output of
  [`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md).

- title:

  Optional plot title.

## Value

A `ggplot` object.
