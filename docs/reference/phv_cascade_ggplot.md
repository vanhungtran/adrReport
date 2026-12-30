# Cohort filtering and ROR cascade plot

Visualizes how exposed case counts (`a`) and ROR (95 step-by-step across
progressive cohort restrictions (e.g. primary, indication-restricted,
serious-only, hospitalization/death, role-code sensitivity) from
[`phv_sensitivity_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md).

## Usage

``` r
phv_cascade_ggplot(sensitivity, title = NULL)
```

## Arguments

- sensitivity:

  Output of
  [`phv_sensitivity_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md).

- title:

  Optional plot title.

## Value

A `ggplot` object.
