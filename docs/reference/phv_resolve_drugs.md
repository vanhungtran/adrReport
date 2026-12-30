# Resolve target drugs from names and/or a therapeutic category

Convenience helper for route-mix (and other) plots: pick a single drug,
a subset of drugs, and/or an entire
[`drug_catalog`](https://vanhungtran.github.io/faersReport/reference/drug_catalog.md)
category.

## Usage

``` r
phv_resolve_drugs(drugs = NULL, category = NULL, catalog = drug_catalog())
```

## Arguments

- drugs:

  Character vector of generic drug names (case-insensitive). Optional
  when `category` is supplied.

- category:

  Character; one or more categories from
  [`drug_categories`](https://vanhungtran.github.io/faersReport/reference/drug_categories.md).
  When both `drugs` and `category` are given, the intersection is
  returned.

- catalog:

  Optional catalog `data.frame` with columns `drug` and `category`
  (defaults to
  [`drug_catalog`](https://vanhungtran.github.io/faersReport/reference/drug_catalog.md)).

## Value

A character vector of lowercase generic names, unique and sorted in
catalog order when possible.

## Examples

``` r
phv_resolve_drugs(category = "JAK inhibitors")
#> [1] "upadacitinib" "abrocitinib"  "tofacitinib"  "baricitinib"  "ruxolitinib" 
#> [6] "filgotinib"  
phv_resolve_drugs(drugs = c("Dupilumab", "UPADACITINIB"))
#> [1] "dupilumab"    "upadacitinib"
phv_resolve_drugs(drugs = c("dupilumab", "aspirin"),
                  category = "Interleukin inhibitors")
#> [1] "dupilumab"
```
