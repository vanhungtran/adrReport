# Bayesian Confidence Propagation Neural Network (BCPNN) signal

Information component (IC) approach:
`IC = log2(p(drug,event) / (p(drug)*p(event)))` with a Beta(1,1) prior
on the joint cell.

## Usage

``` r
bcpnn_signal(a, b, c, d)
```

## Arguments

- a, b, c, d:

  Cells of the 2x2 table.

## Value

Named list with `ic`, `ic025` and `ic975`.
