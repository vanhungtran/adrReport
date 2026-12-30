# Domain-conditional local-route fraction heatmap

Modeled on `method_v2_fig_pidomain.png`: computes for each drug x
adverse event domain the fraction of route-resolved cases attributed to
local (topical / ophthalmic / nasal) administration, and plots a
0.0-to-1.0 RdYlBu-reversed heatmap with 2-decimal annotations.

## Usage

``` r
phv_local_fraction_heatmap_ggplot(
  data,
  drugs,
  event_groups,
  drug_col = "drugname",
  event_col = "pt",
  title = NULL
)
```

## Arguments

- data:

  Case-level `data.frame` with `route`, `drug_col`, and `event_col`.

- drugs:

  Character vector of target drugs.

- event_groups:

  Clinical event group dictionary accepted by
  [`read_event_dictionary`](https://vanhungtran.github.io/adrReport/reference/read_event_dictionary.md).

- drug_col, event_col:

  Column names for drug and event.

- title:

  Optional plot title.

## Value

A `ggplot` object.
