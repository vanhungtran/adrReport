# Cross-database agreement composite (vs. reference database)

Modeled on `dupiref_ev_fig3_agreement.png`: pairs per-database
direction-agreement ratio heatmaps (showing `xRatio` vs. `ref_db`, blue
= same side of 1, pink = opposite side of 1, grey = NE) with an
agreement-summary dot panel showing the percentage of cells agreeing
with `ref_db` versus chance expectation.

## Usage

``` r
phv_fourdb_agreement_ggplot(cross_signals, ref_db = "FAERS", title = NULL)
```

## Arguments

- cross_signals:

  Output of
  [`cross_database_signals`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md).

- ref_db:

  Name of the reference database (default `"FAERS"`).

- title:

  Optional composite title.

## Value

A patchwork `ggplot` composite.
