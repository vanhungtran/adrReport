# List all selectable databases, adverse event domains, drug categories, drugs, covariates, methods, role codes, routes, sensitivity modes, and adjustment options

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
`drug_categories`, `drug_names`, `drug_catalog`, `methods`,
`covariates`, `role_codes`, `routes`, `sensitivity_modes`, and
`adjustment_methods`.

## Examples

``` r
opts <- pv_list_options()
names(opts)
#>  [1] "databases"          "ae_domains"         "ae_catalog"        
#>  [4] "drug_categories"    "drug_names"         "drug_catalog"      
#>  [7] "methods"            "covariates"         "role_codes"        
#> [10] "routes"             "sensitivity_modes"  "adjustment_methods"
#> [13] "ror_modes"         
```
