# Reporting odds ratio (ROR) signal

Reporting odds ratio (ROR) signal

## Usage

``` r
ror_signal(a, b, c, d)
```

## Arguments

- a, b, c, d:

  Cells of the 2x2 table (see
  [`contingency_table`](https://vanhungtran.github.io/faersReport/reference/contingency_table.md)).

## Value

Named list with `ror`, `se` (log scale), `lower`, `upper` (95
