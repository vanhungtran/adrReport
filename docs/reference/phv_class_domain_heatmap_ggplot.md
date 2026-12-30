# Drug x clinical event domain ROR heatmap

Diverging log2(ROR) heatmap across drugs (or therapeutic categories) and
clinical event domains from
[`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md),
with cell annotations showing `ROR` and case count `(a)`.

## Usage

``` r
phv_class_domain_heatmap_ggplot(
  group_signals,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL
)
```

## Arguments

- group_signals:

  Output of
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
