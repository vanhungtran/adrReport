# Multi-column domain-faceted horizontal log10 forest grid

Modeled on `bilan_fig_comparator_three_row.png`: displays one forest
column per adverse event domain/event on a shared log10 scale, coloured
by `drug_category`, with filled circles where 95 circles where 95

## Usage

``` r
phv_domain_forest_grid_ggplot(group_signals, title = NULL)
```

## Arguments

- group_signals:

  Output of
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)
  or
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
  with multiple events.

- title:

  Optional plot title.

## Value

A `ggplot` object.
