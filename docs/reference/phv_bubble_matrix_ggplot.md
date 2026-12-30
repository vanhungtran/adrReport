# Publication-style reporting-flag bubble matrix grouped by drug category

Bubble matrix where bubble size encodes exposed case count (`a`), bubble
colour encodes percentage share of each drug's flagged volume
(`100 * a / sum(a)`), inline labels show percentages, rows are grouped
by `drug_category`, and the right margin displays total cases per drug.

## Usage

``` r
phv_bubble_matrix_ggplot(group_signals, title = NULL)
```

## Arguments

- group_signals:

  Output of
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)
  or
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md).

- title:

  Optional plot title.

## Value

A `ggplot` object.
