# Clean and harmonize a Japan PMDA JADER release

Reads JADER `demo*.csv`, `drug*.csv`, and `reac*.csv` (from a folder or
directly from a downloaded PMDA ZIP archive), decodes CP932/Shift-JIS
(with UTF-8 fallback), maps Japanese role, sex, and fiscal quarter
fields, and returns a tidy `data.frame` in the standard `faersReport`
schema.

## Usage

``` r
jader_clean_database(
  path,
  suspect_only = TRUE,
  encoding = "CP932",
  out_dir = NULL
)
```

## Arguments

- path:

  Path to a directory containing JADER CSVs or a JADER release `.zip`.

- suspect_only:

  Logical; keep only suspected drugs (`"被疑薬"` / `"PS"`). Default
  `TRUE`.

- encoding:

  Character encoding of JADER CSVs (default `"CP932"`; automatically
  falls back to UTF-8 if needed).

- out_dir:

  Optional directory to write `jader_clean.parquet` and
  `clean_summary.tsv`.

## Value

A harmonized `data.frame` with `primaryid`, `year`, `quarter`,
`drugname`, `prod_ai`, `role_cod`, `route`, `pt`, `indi_pt`, `sex`,
`age_group`, `outcome`, `region = "Asia"`, and `source_db = "JADER"`,
plus attribute `"clean_summary"`.
