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
  # Country-level example (matching real FAERS reporter_country)
  ctry_demo <- data.frame(
    primaryid = as.character(seq_len(1200)),
    drugname = rep("dupilumab", 1200),
    reporter_country = c(
      rep("US", 520), rep("CA", 130), rep("JP", 110), rep("DE", 85),
      rep("GB", 75), rep("FR", 65), rep("CN", 55), rep("AU", 40),
      rep("IT", 35), rep("ES", 28), rep("BR", 22), rep("KR", 15),
      rep("NL", 8), rep("CH", 6), rep("MX", 4), rep("IN", 2)
    ),
    stringsAsFactors = FALSE
  )
  phv_geo_map_ggplot(ctry_demo)
}
```
