# Launch the FAERS Pharmacovigilance Dashboard

Starts the interactive Shiny dashboard bundled with the package. Users
can pick a disease, select drugs, choose the analysis period, run signal
detection and download/generate reports.

## Usage

``` r
run_dashboard(...)
```

## Arguments

- ...:

  Arguments passed to
  [`runApp`](https://rdrr.io/pkg/shiny/man/runApp.html) (e.g.
  `launch.browser = TRUE`, `port = 7788`).

## Value

Invisibly, the value returned by
[`runApp`](https://rdrr.io/pkg/shiny/man/runApp.html).

## Examples

``` r
if (FALSE) { # \dontrun{
run_dashboard()
run_dashboard(port = 7788, launch.browser = TRUE)
} # }
```
