# Clean and harmonize a Canada Vigilance (CVARD) extract

Parses Health Canada's `extract_extrait.zip` (supporting both flat
extracts and nested zip-inside-zip releases) or an extracted directory
of `$`-delimited CVARD text tables (`reports.txt`, `report_links.txt`,
`report_drug.txt`, `drug_product_ingredients.txt`, `reactions.txt`,
`report_drug_indication.txt`). Merges Health Canada-linked duplicate
reports via union-find, filters to suspect drugs when requested, and
returns a tidy `data.frame` in the standard `faersReport` schema.

## Usage

``` r
canada_clean_database(
  path,
  suspect_only = TRUE,
  merge_duplicates = TRUE,
  out_dir = NULL
)
```

## Arguments

- path:

  Path to `extract_extrait.zip` or an extracted directory.

- suspect_only:

  Logical; retain only suspect drug entries (default `TRUE`).

- merge_duplicates:

  Logical; merge reports linked as `"Duplicate"` in `report_links.txt`
  into one canonical `primaryid` (default `TRUE`).

- out_dir:

  Optional directory to write `cvard_clean.parquet` (if arrow is
  installed) and `clean_summary.tsv`.

## Value

A harmonized `data.frame` with columns `primaryid`, `year`, `quarter`,
`fda_dt`, `drugname`, `prod_ai`, `role_cod`, `route`, `pt`, `indi_pt`,
`sex`, `severity`, `outcome`, and `source_db = "CVARD"`, plus attribute
`"clean_summary"`.
