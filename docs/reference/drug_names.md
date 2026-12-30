# Available drug names, optionally filtered by therapeutic category

Lists generic drug names from
[`drug_catalog`](https://vanhungtran.github.io/adrReport/reference/drug_catalog.md).
Pass one or more category names (or `"all"`) to retrieve the drugs
belonging to those categories.

## Usage

``` r
drug_names(category = NULL)
```

## Arguments

- category:

  Optional character vector of therapeutic categories (from
  [`drug_categories`](https://vanhungtran.github.io/adrReport/reference/drug_categories.md)),
  or `"all"`/`NULL` to return all drugs. Matching is case-insensitive.

## Value

A character vector of lowercase generic drug names.

## Examples

``` r
drug_names("JAK inhibitors")
#> [1] "upadacitinib" "abrocitinib"  "tofacitinib"  "baricitinib"  "ruxolitinib" 
#> [6] "filgotinib"  
length(drug_names())
#> [1] 135
```
