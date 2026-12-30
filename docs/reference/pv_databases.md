# Available spontaneous-reporting pharmacovigilance databases

Returns the supported database identifiers with human-readable labels
for use in
[`pv_load_databases`](https://vanhungtran.github.io/adrReport/reference/pv_load_databases.md),
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md),
[`generate_report`](https://vanhungtran.github.io/adrReport/reference/generate_report.md),
and the Shiny dashboard.

## Usage

``` r
pv_databases()
```

## Value

A named character vector (`label = key`).

## Examples

``` r
pv_databases()
#>                 FDA FAERS  Canada Vigilance (CVARD)          Japan PMDA JADER 
#>                   "faers"                  "canada"                   "jader" 
#> Europe EMA EudraVigilance 
#>          "eudravigilance" 
```
