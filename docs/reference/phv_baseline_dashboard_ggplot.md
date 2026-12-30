# Multi-panel baseline characteristics dashboard (donuts, pyramid, year-sex, map)

Builds a manuscript-grade multi-panel baseline dashboard modeled on
`PROPOSAL_fig_baseline_v2.png`: (A) Age-sex pyramid, (B) Reports by year
& sex (bars + lines), (C) Administration route donut chart, (D) Reporter
occupation donut chart, (E) Seriousness outcome horizontal bars, and (F)
World choropleth map (when maps is installed).

## Usage

``` r
phv_baseline_dashboard_ggplot(
  data,
  drugs = NULL,
  drug_col = "drugname",
  title = NULL
)
```

## Arguments

- data:

  Case-level `data.frame`.

- drugs:

  Optional character vector of drugs to restrict to.

- drug_col:

  Column name holding drug names (default `"drugname"`).

- title:

  Optional overall dashboard title.

## Value

A patchwork `ggplot` composite.
