# Adjustment-shift dumbbell plot (Crude ROR -\> Covariate-adjusted ROR)

Displays the directional shift from crude ROR to covariate-adjusted ROR
on a log10 scale for each drug-event pair from
[`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md),
highlighting whether covariate adjustment attenuated or amplified the
reporting odds ratio.

## Usage

``` r
phv_adjustment_shift_ggplot(adj_signals, title = NULL)
```

## Arguments

- adj_signals:

  Output of
  [`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md).

- title:

  Optional plot title.

## Value

A `ggplot` object.
