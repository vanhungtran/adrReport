# Flow diagram of case selection

Flow diagram of case selection

## Usage

``` r
phv_flow_ggplot(
  flow,
  drugs = NULL,
  disease = NULL,
  title = "Case selection flow",
  ...
)
```

## Arguments

- flow:

  Output of
  [`phv_case_flow`](https://vanhungtran.github.io/faersReport/reference/phv_case_flow.md),
  or case-level data passed through to `phv_case_flow` when `drugs` is
  supplied.

- drugs, disease:

  Forwarded when `flow` is raw data.

- title:

  Plot title.

- ...:

  Extra arguments to
  [`phv_case_flow`](https://vanhungtran.github.io/faersReport/reference/phv_case_flow.md).

## Value

A `ggplot` object.
