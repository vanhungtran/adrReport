# Check local JADER files and print official PMDA download instructions

Japan PMDA's JADER CSV release (`demo`, `drug`, `reac`, `hist`) requires
accepting PMDA terms of use and completing a manual image verification
on the PMDA portal, so it cannot be bulk-downloaded unattended. This
helper prepares `dir`, checks whether JADER files are already present,
and prints the official PMDA URLs and steps.

## Usage

``` r
jader_download_instructions(dir = ".", quiet = FALSE)
```

## Arguments

- dir:

  Directory where JADER CSV or ZIP files will be placed.

- quiet:

  Logical; suppress printed instructions. Default `FALSE`.

## Value

A list with `dir`, `present`, `tables_found`, `zips`, `terms_url`, and
`download_url` (invisibly).
