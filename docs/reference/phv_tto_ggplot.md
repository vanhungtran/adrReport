# Time-to-onset (TTO) distribution plot

Visualizes output from
[`compute_time_to_onset`](https://vanhungtran.github.io/faersReport/reference/compute_time_to_onset.md)
either as stacked percentage bars across onset buckets (`"0-30"`,
`"31-90"`, `"91-365"`, `">365"` days) or as boxplots of days to onset.

## Usage

``` r
phv_tto_ggplot(tto, type = c("buckets", "boxplot"), title = NULL)
```

## Arguments

- tto:

  Output of
  [`compute_time_to_onset`](https://vanhungtran.github.io/faersReport/reference/compute_time_to_onset.md).

- type:

  `"buckets"` (default) or `"boxplot"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
