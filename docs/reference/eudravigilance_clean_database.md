# Clean and harmonize EudraVigilance Level 1 line-listing CSVs

Reads one or more EMA EudraVigilance public Level 1 CSV exports (flat or
nested by substance folder, handling UTF-8 BOM), filters to European
Economic Area (`eea_only = TRUE`) and spontaneous reports
(`spontaneous_only = TRUE`), deduplicates across substance files by
`EU Local Number`, expands `<BR><BR>`-delimited suspect drug and
reaction lists, and returns a tidy `data.frame` in the standard
`faersReport` schema.

## Usage

``` r
eudravigilance_clean_database(
  path,
  eea_only = TRUE,
  spontaneous_only = TRUE,
  dedup_cases = TRUE,
  out_dir = NULL
)
```

## Arguments

- path:

  Path to a single EudraVigilance CSV file or a directory containing CSV
  files (searched recursively).

- eea_only:

  Logical; keep only `"European Economic Area"` cases. Default `TRUE`.

- spontaneous_only:

  Logical; keep only `"Spontaneous"` reports. Default `TRUE`.

- dedup_cases:

  Logical; deduplicate repeated `EU Local Number` cases across multiple
  substance CSVs. Default `TRUE`.

- out_dir:

  Optional directory to write `ev_clean.parquet` and
  `clean_summary.tsv`.

## Value

A harmonized `data.frame` with `primaryid`, `year`, `quarter`, `fda_dt`,
`drugname`, `role_cod`, `route`, `pt`, `indi_pt`, `sex`, `age_group`,
`severity`, `outcome`, `region = "Europe"`, and
`source_db = "EudraVigilance"`, plus attribute `"clean_summary"`.
