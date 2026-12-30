# Dual-value two-contrast tile heatmap (active comparator vs. classical)

Modeled on `dupiref_ev_figS9_two_contrasts.png`: each drug x event cell
displays the active-comparator ROR on top and the classical (all-drugs)
ROR on bottom, shaded light blue when both are on the same side of 1 and
pink when they fall on opposite sides of 1.

## Usage

``` r
phv_two_contrasts_heatmap_ggplot(ror_modes, title = NULL)
```

## Arguments

- ror_modes:

  Output of
  [`compare_ror_modes`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)
  run with `mode = "both"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
