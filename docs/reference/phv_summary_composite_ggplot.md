# Multi-panel executive summary composite figure

Combines four complementary views from a
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
result into one publication-ready 2x2 patchwork composite: (A) ROR
forest plot, (B) Case counts by drug, (C) Seriousness & outcome mix, and
(D) Route-of-administration mix (or geographic region mix when route is
absent).

## Usage

``` r
phv_summary_composite_ggplot(res, title = NULL)
```

## Arguments

- res:

  Output list returned by
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- title:

  Optional composite title.

## Value

A patchwork `ggplot` composite.
