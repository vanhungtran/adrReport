# Load and harmonize one, several, or all pharmacovigilance databases

Loads any subset of `c("faers", "canada", "jader", "eudravigilance")`
(or `"all"`) and harmonizes them into one case-level `data.frame` with a
`source_db` column (`"FAERS"`, `"CVARD"`, `"JADER"`,
`"EudraVigilance"`). When `dirs` is `NULL` (or a single root directory
path), local raw or cleaned database files are discovered automatically
via
[`pv_detect_dirs`](https://vanhungtran.github.io/adrReport/reference/pv_detect_dirs.md);
any database without local files falls back to a labeled multi-database
demo slice so cross-database workflows run out of the box.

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

  Optional: `NULL` (auto-detect via
  [`pv_detect_dirs`](https://vanhungtran.github.io/adrReport/reference/pv_detect_dirs.md)
  under `"."`), a single root directory path to scan automatically, or a
  named list mapping database keys (`faers`, `canada`, `jader`,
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
