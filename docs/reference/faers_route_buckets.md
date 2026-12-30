# Standard FAERS route buckets used by route-mix plots

Ordered factor levels and default colours for Oral / Subcutaneous /
IV-IM / Local / Missing-unknown, matching the case-level rule used in
the AD FAERS manuscript figures.

## Usage

``` r
faers_route_buckets()
```

## Value

A list with `levels` (character) and `colours` (named character vector).

## Examples

``` r
faers_route_buckets()$levels
#> [1] "Oral"            "Subcutaneous"    "IV/IM"           "Local"          
#> [5] "Missing/unknown"
```
