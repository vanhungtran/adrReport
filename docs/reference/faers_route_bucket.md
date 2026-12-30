# Map a raw FAERS route string to a coarse administration bucket

Collapses free-text `route` values into Oral, Subcutaneous, IV/IM, Local
(topical / ophthalmic / transdermal / cutaneous), or Missing/unknown.

## Usage

``` r
faers_route_bucket(route)
```

## Arguments

- route:

  Character vector of raw FAERS route values.

## Value

A character vector the same length as `route`, with values in
[`faers_route_buckets`](https://vanhungtran.github.io/faersReport/reference/faers_route_buckets.md)`()$levels`.

## Examples

``` r
faers_route_bucket(c("Oral", "Subcutaneous", "TOPICAL", "", "Intravenous"))
#> [1] "Oral"            "Subcutaneous"    "Local"           "Missing/unknown"
#> [5] "IV/IM"          
```
