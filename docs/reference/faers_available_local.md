# Check whether a year is available in local FAERS ASCII data

The FDA publishes FAERS ASCII quarterly zips named like
`faers_ascii_2018q1.zip`. This helper scans a local directory for zips
covering a given year (optionally limited to specific quarters).

## Usage

``` r
faers_available_local(year, quarters = NULL, dir = ".")
```

## Arguments

- year:

  Integer year(s) to check (e.g. `2020` or `c(2020, 2021)`).

- quarters:

  Character vector of quarters, one of `"q1"`..`"q4"`. If `NULL`
  (default) all four quarters are considered available when any file for
  the year exists.

- dir:

  Directory containing the `faers_ascii_YYYYqN.zip` files.

## Value

A named logical vector: `TRUE` when every requested quarter of the year
is present locally, otherwise `FALSE`.

## Examples

``` r
if (FALSE) { # \dontrun{
faers_available_local(2020, dir = "~/faers_data")
} # }
```
