# Pharmacovigilance volcano plot (log2 ROR vs -log10 p-value)

Plots effect size (`log2(ROR)` or `log2(PRR)`) against statistical
strength (`-log10(p)`), sized by case count `a` and coloured by signal
status, labelling top hits.

## Usage

``` r
phv_volcano_ggplot(
  signals,
  metric = c("ror", "prr"),
  p_thresh = 0.05,
  ror_thresh = 2,
  top_n = 10,
  title = NULL
)
```

## Arguments

- signals:

  Output of
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
  or
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md).

- metric:

  `"ror"` (default) or `"prr"`.

- p_thresh:

  Significance threshold drawn as a horizontal dashed line (default
  `0.05`).

- ror_thresh:

  Ratio threshold drawn as a vertical dashed line (default `2`).

- top_n:

  Number of top signals to label (default `10`).

- title:

  Optional plot title.

## Value

A `ggplot` object.
