# Bar chart of case counts by drug for the disease of interest

Bar chart of case counts by drug for the disease of interest

## Usage

``` r
phv_count_ggplot(summary, disease = "disease")
```

## Arguments

- summary:

  Per-drug summary data.frame with columns `drug`, `n_total_reports`,
  `n_disease_reports`.

- disease:

  Disease label for the axis title.

## Value

A `ggplot` object.
