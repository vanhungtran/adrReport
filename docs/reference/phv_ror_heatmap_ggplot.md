# Drug x event ROR heatmap

Drug x event ROR heatmap

## Usage

``` r
phv_ror_heatmap_ggplot(
  signals,
  metric = c("ror", "prr", "ebgm", "ic"),
  title = NULL
)
```

## Arguments

- signals:

  Output of
  [`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md)
  spanning multiple events, or case-level `data` with `drugs`/`events`.

- metric:

  Colour metric: `"ror"`, `"prr"`, `"ebgm"`, `"ic"`.

- title:

  Plot title.

- drugs, events, data:

  Used when `signals` is raw data.

- min_cases:

  Forwarded to `signal_detection`.

- ...:

  Extra arguments to `signal_detection`.

## Value

A `ggplot`.
