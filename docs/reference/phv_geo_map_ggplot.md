# World geographic choropleth map of reported cases

Renders a world map shaded by unique case count (`log10(cases + 1)`
scale) using `ggplot2::map_data("world")` (requires the maps package).
Automatically uses country-level counts when a country column
(`reporter_country`, `occr_country`, or `country`) is present, or shades
countries by macro-region (`Americas`, `Europe`, `Asia`, `Other`) when
only a `region` column is available.

## Usage

``` r
phv_geo_map_ggplot(
  data,
  drugs = NULL,
  country_col = NULL,
  region_col = "region",
  drug_col = "drugname",
  title = NULL
)
```

## Arguments

- data:

  Case-level `data.frame`.

- drugs:

  Optional character vector of drugs to restrict to.

- country_col:

  Optional column name holding country codes/names (auto-detected from
  `reporter_country`, `occr_country`, `country` when `NULL`).

- region_col:

  Column name holding macro-region labels (default `"region"`).

- drug_col:

  Column name holding drug names (default `"drugname"`).

- title:

  Optional plot title.

## Value

A `ggplot` object.

## Examples

``` r
if (requireNamespace("maps", quietly = TRUE)) {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  phv_geo_map_ggplot(d, drugs = c("aspirin", "ibuprofen"))
}
```
