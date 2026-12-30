# Baseline characteristic panels for screened drugs

Builds the generic stand-ins for the manuscript baseline figure: sex,
age group, severity, reporter type, region, and route (when present).

## Usage

``` r
phv_baseline_gglist(
  data,
  drugs,
  covariates = c("sex", "age_group", "severity", "reporter_type", "region"),
  ...
)
```

## Arguments

- data:

  Case-level data.

- drugs:

  Target drugs.

- covariates:

  Character vector of covariate columns to plot.

- ...:

  Passed to
  [`phv_composition_ggplot`](https://vanhungtran.github.io/faersReport/reference/phv_composition_ggplot.md).

## Value

A named list of `ggplot` objects (absent covariates omitted).
