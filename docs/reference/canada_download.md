# Download the Canada Vigilance Adverse Reaction Online Database extract

Downloads the official bulk ZIP extract (`extract_extrait.zip`) from
Health Canada Open Data (no CAPTCHA required), verifies that the
response is a valid ZIP archive rather than an HTML error page, skips if
already cached, and logs `source_manifest.tsv`.

## Usage

``` r
canada_download(
  dir = ".",
  overwrite = FALSE,
  write_manifest = TRUE,
  quiet = FALSE,
  timeout = 600,
  url = paste0("https://open.canada.ca/data/dataset/",
    "9cbaef00-b52c-4a70-9fed-d9aa8263ab74/resource/",
    "2e736909-ef1f-4d60-bfb6-f15b3be3b1fa/download/extract_extrait.zip")
)
```

## Arguments

- dir:

  Destination directory (created if missing).

- overwrite:

  Logical; re-download if `extract_extrait.zip` already exists. Default
  `FALSE`.

- write_manifest:

  Logical; write `source_manifest.tsv` in `dir`. Default `TRUE`.

- quiet:

  Logical; suppress download progress output. Default `FALSE`.

- timeout:

  Numeric; download timeout in seconds. Default `600`.

- url:

  Official Health Canada Open Data ZIP URL.

## Value

A one-row `data.frame` manifest with `database`, `url`, `destfile`,
`status`, `size_bytes`, `timestamp`, and `error`.

## Examples

``` r
if (FALSE) { # \dontrun{
canada_download(dir = "./canada_vigilance")
} # }
```
