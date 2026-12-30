# Stacked bar chart of case counts stratified by a covariate

Horizontal stacked bars: for each drug, the total report count is shown
as a stack of its covariate-level segments. Two panels are shown when
`metric = "disease"` (disease reports vs total reports).

## Usage

``` r
phv_stacked_ggplot(
  strat,
  disease = "disease",
  metric = c("disease", "total"),
  palette = NULL
)
```

## Arguments

- strat:

  Output of
  [`phv_stratified_counts`](https://vanhungtran.github.io/faersReport/reference/phv_stratified_counts.md).

- disease:

  Disease label for the axis/legend.

- metric:

  `"total"` to show only total reports, or `"disease"` to show both
  disease and total reports as facets.

- palette:

  Optional named character vector of level -\> colour.

## Value

A `ggplot` object.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)
strat <- phv_stratified_counts(d, c("aspirin", "warfarin"),
                               "Gastrointestinal haemorrhage", "severity")
phv_stacked_ggplot(strat, "Gastrointestinal haemorrhage")
```
