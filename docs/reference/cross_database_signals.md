# Cross-database disproportionality signal detection and concordance

Runs signal detection separately within each database present in
`data[[db_col]]` (e.g. `FAERS`, `CVARD`, `JADER`, `EudraVigilance`) and
summarizes cross-database concordance per drug-event pair.

## Usage

``` r
cross_database_signals(
  data,
  drugs,
  events = NULL,
  event_groups = NULL,
  db_col = "source_db",
  min_cases = 3,
  drug_col = "drugname",
  event_col = "pt",
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  drug_dictionary = NULL,
  comparator = NULL
)
```

## Arguments

- data:

  Combined multi-database `data.frame` (e.g. from
  [`pv_load_databases`](https://vanhungtran.github.io/adrReport/reference/pv_load_databases.md)).

- drugs:

  Character vector of target drugs.

- events:

  Character vector of preferred terms (used when `event_groups` is
  `NULL`).

- event_groups:

  Optional clinical event group dictionary passed to
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md).

- db_col:

  Column name identifying the source database (default `"source_db"`).

- min_cases:

  Minimum count `a` required to compute metrics.

- drug_col, event_col:

  Column names for drug and event.

- methods:

  Disproportionality methods.

- drug_dictionary:

  Optional drug dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md).

- comparator:

  Optional comparator/background.

## Value

A list with:

- signals:

  Per-database signal `data.frame` with leading `database` column.

- concordance:

  Cross-database summary `data.frame` with `drug`, `event`,
  `n_databases`, `n_signaling`, `databases_signaling`, `concordance`
  (`"All"`, `"Partial"`, `"None"`), and `median_ror`.

## Examples

``` r
d_all <- pv_load_databases("all", year = 2021)
#> adrReport: no live data found - using bundled demo dataset.
#> adrReport: no local Canada Vigilance archive provided - using demo CVARD slice.
#> adrReport: no local JADER files provided - using demo JADER slice.
#> adrReport: no local EudraVigilance CSVs provided - using demo EudraVigilance slice.
xdb <- cross_database_signals(d_all, c("aspirin", "warfarin"),
                              "Gastrointestinal haemorrhage")
xdb$concordance
#>       drug                        event n_databases n_signaling
#> 1  aspirin gastrointestinal haemorrhage           4           0
#> 2 warfarin gastrointestinal haemorrhage           4           3
#>   databases_signaling concordance median_ror
#> 1                None        None         NA
#> 2 FAERS, CVARD, JADER     Partial      25.81
```
