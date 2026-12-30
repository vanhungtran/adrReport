# Before-vs-after overlaid resolution bar chart

Publication-style overlaid horizontal bar chart comparing a "before"
percentage/count (light grey bar behind) against an "after"
percentage/count (deep forest green bar in front), sorted descending by
the "before" value — ideal for showing reduction in unresolved drug
names, routes, or duplicate cases after cleaning.

## Usage

``` r
phv_resolution_bar_ggplot(
  df,
  before_label = "Before standardization",
  after_label = "After dictionary / cleaning",
  xlab = "Unresolved cases (%)",
  title = NULL
)
```

## Arguments

- df:

  A `data.frame` with columns `label`, `before`, and `after`.

- before_label:

  Legend label for the grey background bar.

- after_label:

  Legend label for the green foreground bar.

- xlab:

  X-axis label (default `"Unresolved cases (%)"`).

- title:

  Optional plot title.

## Value

A `ggplot` object.
