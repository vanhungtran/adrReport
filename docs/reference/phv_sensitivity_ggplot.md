# Forest plot comparing signal estimates across sensitivity analyses

Visualizes output from
[`phv_sensitivity_analysis`](https://vanhungtran.github.io/faersReport/reference/phv_sensitivity_analysis.md)
as a dodged horizontal forest plot across sensitivity definitions (e.g.
primary, strict vs expanded indication, serious-only,
hospitalization/death, PS vs PS+SS).

## Usage

``` r
phv_sensitivity_ggplot(
  sensitivity,
  metric = c("ror", "prr", "ic", "ebgm"),
  title = NULL
)
```

## Arguments

- sensitivity:

  Output of
  [`phv_sensitivity_analysis`](https://vanhungtran.github.io/faersReport/reference/phv_sensitivity_analysis.md).

- metric:

  One of `"ror"`, `"prr"`, `"ic"`, `"ebgm"`.

- title:

  Optional plot title.

## Value

A `ggplot` object.
