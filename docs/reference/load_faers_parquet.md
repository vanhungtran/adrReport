# Load pre-parsed FAERS Parquet tables into a tidy data.frame

Fast Parquet ingestion modeled on the reference analysis pipeline
(`paper1_faers_r/R/ingest_parquet.R`). Reads `faers_demo_dedup.parquet`
(falling back to `faers_demo.parquet`), `faers_drug.parquet`,
`faers_reac.parquet`, and optional `faers_indi.parquet`,
`faers_outc.parquet`, and `faers_ther.parquet` from `parquet_dir` using
arrow and data.table.

## Usage

``` r
load_faers_parquet(parquet_dir, role_codes = "PS", derive_covariates = TRUE)
```

## Arguments

- parquet_dir:

  Directory containing the FAERS `.parquet` files.

- role_codes:

  Optional character vector of FAERS drug role codes to keep (default
  `"PS"`). Pass `c("PS", "SS")` for secondary-suspect sensitivity or
  `NULL` to retain all roles.

- derive_covariates:

  Logical; derive standard covariates from DEMO/OUTC. Default `TRUE`.

## Value

A `data.frame` with the same schema as
[`load_faers_ascii`](https://vanhungtran.github.io/faersReport/reference/load_faers_ascii.md).

## Examples

``` r
if (FALSE) { # \dontrun{
d <- load_faers_parquet("path/to/intermediate")
} # }
```
