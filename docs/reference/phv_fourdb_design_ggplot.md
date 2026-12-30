# Four-database study design and harmonization flow diagram

Draws a publication-style study-design flow diagram modeled on
`dupiref_ev_fig1_design.png`: four colour-coded database cards across
the top (FAERS, EudraVigilance, Canada Vigilance, JADER), connected by
arrows to harmonized filtering rules, primary contrast definition, and
agreement/sensitivity boxes below.

## Usage

``` r
phv_fourdb_design_ggplot(db_stats = NULL, data = NULL, title = NULL)
```

## Arguments

- db_stats:

  Optional named list or `data.frame` with columns `database`, `period`,
  `n_cases`, `role`, `dedup`. When `NULL`, uses a clean generic template
  (or summarizes `data` if passed via `data`).

- data:

  Optional combined multi-database `data.frame` (with `source_db`) used
  to auto-populate case counts per database.

- title:

  Optional diagram title.

## Value

A `ggplot` object.
