# Load and harmonize one, several, or all pharmacovigilance databases

Loads any subset of `c("faers", "canada", "jader", "eudravigilance")`
(or `"all"`) and harmonizes them into one case-level `data.frame` with a
`source_db` column (`"FAERS"`, `"CVARD"`, `"JADER"`,
`"EudraVigilance"`). When local raw data for a requested database is
provided via `dirs`, it is cleaned and loaded via the corresponding
database cleaner; otherwise a labeled multi-database demo slice is
returned so cross-database workflows run out of the box.

## Usage

``` r
pv_load_databases(
  databases = "all",
  dirs = NULL,
  year = 2021,
  quarters = NULL,
  role_codes = "PS",
  download = FALSE,
  derive_covariates = TRUE
)
```

## Arguments

- databases:

  Character vector of database keys (any subset of
  [`pv_databases`](https://vanhungtran.github.io/adrReport/reference/pv_databases.md))
  or `"all"`.

- dirs:

  Optional named list mapping database keys (`faers`, `canada`, `jader`,
  `eudravigilance`) to local directories or archive paths.

- year, quarters:

  Period passed to
  [`faers_load_data`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
  (and optional year/quarter filter for demo fallback).

- role_codes:

  Role codes for FAERS ingestion (default `"PS"`).

- download:

  Logical; if `TRUE`, attempt automated download for databases that
  support it (`"faers"` and `"canada"`) when local files are absent.
  Default `FALSE`.

- derive_covariates:

  Logical; derive covariates for FAERS (default `TRUE`).

## Value

A harmonized `data.frame` with a `source_db` column. When more than one
database is combined, `primaryid` is prefixed with `source_db`
(`"FAERS:..."`, `"CVARD:..."`) so case identifiers never collide across
registries.

## Examples

``` r
d_all <- pv_load_databases("all", year = 2021)
#> adrReport: no live data found - using bundled demo dataset.
#> adrReport: no local Canada Vigilance archive provided - using demo CVARD slice.
#> adrReport: no local JADER files provided - using demo JADER slice.
#> adrReport: no local EudraVigilance CSVs provided - using demo EudraVigilance slice.
table(d_all$source_db)
#> 
#>          CVARD EudraVigilance          FAERS          JADER 
#>           1688           1439           2662           1007 
```
