# Multi-metric forest plot with aligned ROR / PRR / EBGM / BCPNN tile strip

Two-panel publication figure combining a horizontal ROR (95 on the left
(with subtle drug-category background shading and inline labels) and an
aligned 4-column colored metric tile strip (`ROR | PRR | EBGM | BCPNN`)
on the right.

## Usage

``` r
phv_multimetric_forest_ggplot(signals, title = NULL, subtitle = NULL)
```

## Arguments

- signals:

  Output of
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
  or
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)
  containing `drug`, `ror`, `ror_lower`, `ror_upper`, and optionally
  `prr`, `ebgm`, `ic`, `event`, `drug_category`.

- title:

  Optional plot title.

- subtitle:

  Optional plot subtitle.

## Value

A patchwork `ggplot` composite.
