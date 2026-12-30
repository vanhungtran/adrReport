# Build and clean a persistent FAERS database from raw ASCII quarterly zips

Processes raw FDA FAERS ASCII quarterly zips across one or more years:

1.  Optionally downloads missing quarterly zips via
    [`faers_download_ascii`](https://vanhungtran.github.io/faersReport/reference/faers_download_ascii.md)
    when `download = TRUE`.

2.  Reads `DEMO`, `DRUG`, `REAC`, `INDI`, `OUTC`, and `THER` across all
    requested quarters.

3.  Reads FDA deleted-case lists (`*dele*.txt`, present from 2019Q1
    onward) and removes all deleted `caseid`s when
    `remove_deleted = TRUE`.

4.  Deduplicates `DEMO` once across the full period (keeping the latest
    `caseversion`/`fda_dt`/`init_fda_dt`/`primaryid`) and filters all
    child tables to the retained `primaryid`s.

5.  Writes clean Parquet tables (`faers_demo_dedup.parquet`,
    `faers_drug.parquet`, `faers_reac.parquet`, `faers_indi.parquet`,
    `faers_outc.parquet`, `faers_ther.parquet`) and `clean_summary.tsv`
    to `out_dir` when `write_parquet = TRUE`.

## Usage

``` r
faers_clean_database(
  year,
  quarters = c("q1", "q2", "q3", "q4"),
  raw_dir = ".",
  out_dir = NULL,
  remove_deleted = TRUE,
  write_parquet = TRUE,
  download = FALSE
)
```

## Arguments

- year:

  Integer vector of years.

- quarters:

  Character vector of quarters (`"q1"`..`"q4"`).

- raw_dir:

  Directory containing (or to download) raw FDA ASCII zips.

- out_dir:

  Output directory for cleaned Parquet tables and summary.

- remove_deleted:

  Logical; exclude case IDs listed in FDA `*dele*.txt` files inside
  quarterly zips. Default `TRUE`.

- write_parquet:

  Logical; write cleaned Parquet files via arrow. Default `TRUE`. Set
  `FALSE` to return cleaned tables in memory.

- download:

  Logical; download missing quarterly zips before cleaning. Default
  `FALSE`.

## Value

A list with `summary` (one-row data.frame of cleaning counts),
`deleted_caseids` (character vector of removed case IDs), `files` (named
character vector of written Parquet paths when `write_parquet = TRUE`),
and `tables` (cleaned data.frames when `write_parquet = FALSE`).
