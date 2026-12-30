# Four-database 2x2 paneled drug x domain ROR heatmap grid

Faceted 2x2 panel heatmap (`FAERS`, `EudraVigilance`, `CVARD`, `JADER`)
modeled on `dupiref_ev_fig2_vs_dupilumab.png`, with a shared log-scale
colorbar, grey `"NE"` tiles for non-estimable cells, and bold labels
where the 95

## Usage

``` r
phv_fourdb_heatmap_grid_ggplot(cross_signals, title = NULL)
```

## Arguments

- cross_signals:

  Output of
  [`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md).

- title:

  Optional plot title.

## Value

A `ggplot` object.
