# Download (or print portal instructions for) a pharmacovigilance database

Unified entry point across all four spontaneous-reporting databases:

- `"faers"`: automated FDA FAERS ASCII download
  ([`faers_download_ascii`](https://vanhungtran.github.io/faersReport/reference/faers_download_ascii.md)).

- `"canada"`: automated Health Canada CVARD download
  ([`canada_download`](https://vanhungtran.github.io/faersReport/reference/canada_download.md)).

- `"jader"`: PMDA JADER manual download checklist and URLs
  ([`jader_download_instructions`](https://vanhungtran.github.io/faersReport/reference/jader_download_instructions.md)).

- `"eudravigilance"`: EMA EudraVigilance Level 1 export checklist and
  URLs
  ([`eudravigilance_download_instructions`](https://vanhungtran.github.io/faersReport/reference/eudravigilance_download_instructions.md)).

## Usage

``` r
pv_download_database(
  db = c("faers", "canada", "jader", "eudravigilance"),
  dir = ".",
  ...
)
```

## Arguments

- db:

  One of `"faers"`, `"canada"`, `"jader"`, `"eudravigilance"`.

- dir:

  Destination directory.

- ...:

  Additional arguments forwarded to the database-specific helper.

## Value

The return value of the underlying download/instruction helper.
