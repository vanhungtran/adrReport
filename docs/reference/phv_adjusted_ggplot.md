# Forest plot comparing crude and covariate-adjusted ROR

Visualizes output from
[`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md)
as a dodged horizontal forest plot comparing crude ROR versus
covariate-adjusted ROR (95

## Usage

``` r
phv_adjusted_ggplot(adj_signals, title = NULL)
```

## Arguments

- adj_signals:

  Output of
  [`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md).

- title:

  Optional plot title.

## Value

A `ggplot` object.
