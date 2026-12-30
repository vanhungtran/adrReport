# Circular bipartite reporting-flag atlas (drugs \<-\> adverse events)

Arranges drugs along the bottom semicircle (sized by total flagged cases
and coloured by `drug_category`) and adverse event domains/terms along
the top semicircle, connected by smooth curved arcs weighted by case
count or ROR. Pure ggplot2 implementation requiring no external graph
layout dependencies.

## Usage

``` r
phv_circular_atlas_ggplot(
  signals,
  title = "ADR\nReporting\nAtlas",
  only_signals = FALSE
)
```

## Arguments

- signals:

  Output of
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)
  or
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md).

- title:

  Center title inside the circle (default `"ADR\nReporting\nAtlas"`).

- only_signals:

  Logical; draw links only for flagged signals (default `FALSE` draws
  all pairs with `a > 0`, highlighting stronger links).

## Value

A `ggplot` object.
