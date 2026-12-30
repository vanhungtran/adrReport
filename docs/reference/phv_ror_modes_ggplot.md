# Forest plot comparing classical (all-drugs) vs. active-comparator ROR

Visualizes output from
[`compare_ror_modes`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)
as a dodged horizontal forest plot contrasting whole-database classical
ROR against active-comparator ROR (with 95

## Usage

``` r
phv_ror_modes_ggplot(
  ror_modes,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL
)
```

## Arguments

- ror_modes:

  Output of
  [`compare_ror_modes`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
