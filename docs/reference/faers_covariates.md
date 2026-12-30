# Available covariate columns for stratification

Covariates that FAERS case data can be stratified by. If a column with
that name exists in the loaded data it is used; otherwise stratification
is skipped gracefully.

## Usage

``` r
faers_covariates()
```

## Value

A named character vector: `value = column name`,
`name = human-readable label`.
