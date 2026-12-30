# Check local EudraVigilance CSVs and print EMA portal export instructions

EMA's EudraVigilance public Level 1 line listings
(<https://www.adrreports.eu> -\> `dap.ema.europa.eu`) require an
interactive browser session and are exported per substance and gateway
year as CSV files. This helper prepares `dir`, lists any existing CSVs,
and prints the export steps.

## Usage

``` r
eudravigilance_download_instructions(dir = ".", quiet = FALSE)
```

## Arguments

- dir:

  Directory containing (or to hold) EudraVigilance Level 1 CSVs.

- quiet:

  Logical; suppress printed instructions. Default `FALSE`.

## Value

A list with `dir`, `csv_files`, `n_files`, and `portal_url` (invisibly).
