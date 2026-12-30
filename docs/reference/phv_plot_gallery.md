# Build a complete gallery of all applicable plots for a phv_analysis() result

Automatically constructs every applicable `ggplot2` figure from the
output of
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
(forest, volcano, case counts, top-AE bars, cohort flow, seriousness
mix, age-sex pyramid, region distribution, route mix, domain heatmap,
sensitivity forest, filtering cascade, calendar trend, time-to-onset,
BCPNN+TTO paired panel, adjustment forest & shift, classical vs.
comparator forest & paired heatmap, cross-database forest,
cross-database heatmap, concordance, and 2x2 executive composite) and
returns them as a named list.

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
#> Scale for x is already present.
#> Adding another scale for x, which will replace the existing scale.
names(gal)
#>  [1] "summary_composite"  "baseline_dashboard" "multimetric_forest"
#>  [4] "counts"             "top_events_bar"     "forest"            
#>  [7] "volcano"            "flow"               "seriousness"       
#> [10] "sex_age"            "region"             "geo_map"           
#> [13] "route"             
```
