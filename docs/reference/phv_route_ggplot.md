# Stacked bar chart of FAERS route mix by drug

100% horizontal stacked bars of case-level route composition for one
drug, a drug class (`category`), or an arbitrary subset. Segment labels
show percent and `n` for chunks at or above `label_min_pct`.

## Usage

``` r
phv_route_ggplot(
  mix,
  drugs = NULL,
  category = NULL,
  title = NULL,
  subtitle = NULL,
  label_min_pct = 5.5,
  palette = NULL,
  ...
)
```

## Arguments

- mix:

  Output of
  [`phv_route_counts`](https://vanhungtran.github.io/faersReport/reference/phv_route_counts.md),
  or a case-level `data.frame` passed through to `phv_route_counts` when
  `drugs`/`category` are supplied.

- drugs, category:

  Forwarded to
  [`phv_route_counts`](https://vanhungtran.github.io/faersReport/reference/phv_route_counts.md)
  when `mix` is raw case data.

- title, subtitle:

  Optional plot title / subtitle.

- label_min_pct:

  Minimum segment percent to label (default 5.5).

- palette:

  Optional named colours for buckets; defaults to
  [`faers_route_buckets`](https://vanhungtran.github.io/faersReport/reference/faers_route_buckets.md)`()$colours`.

- ...:

  Extra arguments forwarded to
  [`phv_route_counts`](https://vanhungtran.github.io/faersReport/reference/phv_route_counts.md)
  when building counts from raw data.

## Value

A `ggplot` object.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
phv_route_ggplot(d, category = "JAK inhibitors")

phv_route_ggplot(d, drugs = c("dupilumab", "tralokinumab", "upadacitinib"))
```
