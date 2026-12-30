# Download FDA FAERS ASCII quarterly zip archives

Downloads raw FDA FAERS ASCII quarterly zip files directly from FDA's
public archive into `dir`, skipping already-downloaded non-empty
archives unless `overwrite = TRUE`. Optionally writes a
`source_manifest.tsv` log recording download status, file sizes, and
timestamps for reproducibility.

## Usage

``` r
faers_download_ascii(
  year,
  quarters = c("q1", "q2", "q3", "q4"),
  dir = ".",
  overwrite = FALSE,
  write_manifest = TRUE,
  quiet = FALSE,
  timeout = 300,
  base_url = "https://fis.fda.gov/content/Exports"
)
```

## Arguments

- year:

  Integer vector of years (e.g. `2021:2024`).

- quarters:

  Character vector of quarters (`"q1"`..`"q4"`).

- dir:

  Destination directory for zip archives (created if missing).

- overwrite:

  Logical; re-download files that already exist locally. Default
  `FALSE`.

- write_manifest:

  Logical; write `source_manifest.tsv` in `dir`. Default `TRUE`.

- quiet:

  Logical; suppress download progress messages. Default `FALSE`.

- timeout:

  Numeric; download timeout in seconds (temporarily overrides
  `options(timeout = ...)`). Default `300`.

- base_url:

  Base URL for FDA FAERS ASCII exports.

## Value

A `data.frame` manifest with columns `year`, `quarter`, `filename`,
`url`, `destfile`, `status` (`"downloaded"`, `"cached"`, or `"failed"`),
`size_bytes`, `timestamp`, and `error`.

## Examples

``` r
if (FALSE) { # \dontrun{
faers_download_ascii(2024, c("q1", "q2"), dir = "./faers_raw")
} # }
```
