# Build a complete gallery of all applicable plots for a phv_analysis() result

Automatically constructs every applicable `ggplot2` figure from the
output of
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
(forest, volcano, case counts, seriousness mix, age-sex pyramid, route
mix, domain heatmap, sensitivity, calendar trend, time-to-onset,
adjustment shift, classical vs. comparator, cross-database forest,
cross-database heatmap, and concordance) and returns them as a named
list.

## Usage

``` r
phv_plot_gallery(res, metric = "ror")
```

## Arguments

- res:

  Output list returned by
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- metric:

  Metric for ratio-based plots (default `"ror"`).

## Value

A named list of `ggplot` objects (skipping any plot whose required
inputs are absent from `res`).

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
res <- phv_analysis("Gastrointestinal haemorrhage", c("aspirin", "ibuprofen"), data = d)
gal <- phv_plot_gallery(res)
names(gal)
#> [1] "counts"      "forest"      "volcano"     "flow"        "seriousness"
#> [6] "sex_age"     "route"      
```
