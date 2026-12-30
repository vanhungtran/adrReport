# Build official FDA FAERS ASCII quarterly download URLs

Returns the FDA FAERS Quarterly Data Extract ASCII zip URLs
(`faers_ascii_YYYYqN.zip`) for the requested years and quarters.

## Usage

``` r
faers_ascii_urls(
  year,
  quarters = c("q1", "q2", "q3", "q4"),
  base_url = "https://fis.fda.gov/content/Exports"
)
```

## Arguments

- year:

  Integer vector of years (e.g. `2020:2024`).

- quarters:

  Character vector of quarters (`"q1"`..`"q4"`).

- base_url:

  Base URL for FDA FAERS ASCII exports. Defaults to
  `"https://fis.fda.gov/content/Exports"`.

## Value

A `data.frame` with columns `year`, `quarter`, `filename`, and `url`.

## Examples

``` r
faers_ascii_urls(2024, c("q1", "q2"))
#>   year quarter               filename
#> 1 2024      q1 faers_ascii_2024q1.zip
#> 2 2024      q2 faers_ascii_2024q2.zip
#>                                                          url
#> 1 https://fis.fda.gov/content/Exports/faers_ascii_2024q1.zip
#> 2 https://fis.fda.gov/content/Exports/faers_ascii_2024q2.zip
```
