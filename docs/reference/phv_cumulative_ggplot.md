# Cumulative unique cases by year for screened drugs

Cumulative unique cases by year for screened drugs

## Usage

``` r
phv_cumulative_ggplot(
  data,
  drugs,
  drug_col = "drugname",
  case_col = NULL,
  title = "Cumulative unique cases by year"
)
```

## Arguments

- data:

  Case-level data with a `year` column.

- drugs:

  Target drugs.

- drug_col, case_col:

  Column names.

- title:

  Plot title.

## Value

A `ggplot`, or `NULL` if `year` is missing.
