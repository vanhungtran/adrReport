# Automatically detect local database directories or archives

Scans `root` (and optional `options("adrReport.data_dir")` or
environment variable `ADRREPORT_DATA_DIR`) to locate raw or pre-cleaned
data for FDA FAERS, Canada Vigilance (CVARD), Japan PMDA JADER, and EMA
EudraVigilance without manually specifying `db_dirs`.

## Usage

``` r
pv_detect_dirs(root = ".", databases = "all")
```

## Arguments

- root:

  Character vector of root directory path(s) to scan (defaults to
  `"."`). Also checks `getOption("adrReport.data_dir")` and
  `Sys.getenv("ADRREPORT_DATA_DIR")` when non-empty.

- databases:

  Character vector of database keys or `"all"`.

## Value

A named list mapping each requested database key to the detected
directory/file path, or `NULL` when not found locally.

## Details

Detection rules (checked in order per database):

- `faers`: directory containing `faers_demo_dedup.parquet` or
  `faers_demo.parquet` (with `faers_drug.parquet`), or
  `faers_ascii_YYYYqN.zip` files.

- `canada`: `extract_extrait.zip`, `cvard_clean.parquet`, or a directory
  containing `reports.txt` and `report_drug.txt`.

- `jader`: `jader_clean.parquet`, a directory containing `demo*.csv` and
  `drug*.csv`, or a `*jader*.zip` archive.

- `eudravigilance`: `ev_clean.parquet` or a directory containing
  EudraVigilance `*_gateway*.csv` files (or CSVs under a folder named
  `eudravigilance*` / `ev*`).

## Examples

``` r
pv_detect_dirs(".")
#> named list()
```
