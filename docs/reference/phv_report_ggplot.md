# Forest plot of a signal metric from [`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md)

Renders a horizontal forest plot with 95 metric (ROR, PRR, IC or EBGM).
A vertical reference line is drawn at the null value (1 for ratios, 0
for IC).

## Usage

``` r
phv_report_ggplot(
  signals,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL,
  drug_labels = NULL
)
```

## Arguments

- signals:

  Output of
  [`signal_detection`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Plot title.

- drug_labels:

  Named vector mapping drug keys to display labels.

## Value

A `ggplot` object.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)
sig <- signal_detection(d, c("aspirin", "ibuprofen"), "Gastrointestinal haemorrhage")
phv_report_ggplot(sig, "ror")
```
