# Paired heatmap comparing two ROR backgrounds or registries side-by-side

Faceted diverging `log2(ROR)` heatmap from
[`compare_ror_modes`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)
showing Classical (all-drugs) alongside Active-comparator ROR tiles with
numeric annotations and `*` flags.

## Usage

``` r
phv_paired_heatmap_ggplot(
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
