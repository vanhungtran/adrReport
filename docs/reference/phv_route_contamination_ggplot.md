# Route-contamination gradient scatter plot

Modeled on `exemplar_fig_gradient.png`: plots cell-conditional
local-route fraction (`local_fraction`, 0 to 1) on the x-axis against
the all-route / systemic-only ROR ratio (`ror_ratio`, log scale, null
line at 1) on the y-axis, coloured by formulation group with drug
labels.

## Usage

``` r
phv_route_contamination_ggplot(df, title = NULL)
```

## Arguments

- df:

  A `data.frame` with columns `drug`, `local_fraction`, `ror_ratio`, and
  optional `group`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
