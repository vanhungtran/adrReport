# Clean and harmonize a pharmacovigilance database into the faersReport schema

Unified cleaner across FDA FAERS
([`faers_clean_database`](https://vanhungtran.github.io/faersReport/reference/faers_clean_database.md)),
Canada Vigilance
([`canada_clean_database`](https://vanhungtran.github.io/faersReport/reference/canada_clean_database.md)),
Japan PMDA JADER
([`jader_clean_database`](https://vanhungtran.github.io/faersReport/reference/jader_clean_database.md)),
and EMA EudraVigilance
([`eudravigilance_clean_database`](https://vanhungtran.github.io/faersReport/reference/eudravigilance_clean_database.md)).

## Usage

``` r
pv_clean_database(db = c("faers", "canada", "jader", "eudravigilance"), ...)
```

## Arguments

- db:

  One of `"faers"`, `"canada"`, `"jader"`, `"eudravigilance"`.

- ...:

  Arguments forwarded to the database-specific cleaner.

## Value

Cleaned output from the database-specific cleaner.
