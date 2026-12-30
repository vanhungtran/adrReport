# Combined BCPNN Information Component (IC) and Time-to-Onset paired panel

Side-by-side two-panel composite combining BCPNN `IC` (95 plot on the
left and time-to-onset bucket distribution on the right using patchwork.

## Usage

``` r
phv_bcpnn_tto_ggplot(signals, tto, title = NULL)
```

## Arguments

- signals:

  Output of
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
  containing `ic`, `ic025`, `ic975`.

- tto:

  Output of
  [`compute_time_to_onset`](https://vanhungtran.github.io/adrReport/reference/compute_time_to_onset.md).

- title:

  Optional overall composite title.

## Value

A patchwork `ggplot` composite.
