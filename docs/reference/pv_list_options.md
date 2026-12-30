# List all selectable databases, adverse event domains, drug categories, and drugs

Convenience overview of every built-in option accepted by
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
and
[`generate_report`](https://vanhungtran.github.io/adrReport/reference/generate_report.md).

## Usage

``` r
pv_list_options()
```

## Value

A named list with elements `databases`, `ae_domains`, `ae_catalog`,
`drug_categories`, `drug_names`, and `drug_catalog`.

## Examples

``` r
opts <- pv_list_options()
names(opts)
#> [1] "databases"       "ae_domains"      "ae_catalog"      "drug_categories"
#> [5] "drug_names"      "drug_catalog"   
```
