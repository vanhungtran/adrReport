# Regenerate BILAN manuscript figures and tables

Reads precomputed outputs under `bilan_root` (`results/revision`, domain
TSVs, optional intermediate parquets) and writes PNG/PDF figures (and
the drug-level table) with the same filenames used by the manuscript.

## Usage

``` r
generate_bilan_figures(
  bilan_root,
  which = "all",
  out_dir = NULL,
  table_dir = NULL,
  quiet = FALSE
)
```

## Arguments

- bilan_root:

  Path to the ideaB analysis repository.

- which:

  Character vector of keys from
  [`bilan_figure_keys`](https://vanhungtran.github.io/faersReport/reference/bilan_figure_keys.md),
  or `"all"`.

- out_dir:

  Optional override for figure output directory (default
  `<bilan_root>/review/figures`).

- table_dir:

  Optional override for table output directory.

- quiet:

  Suppress progress messages.

## Value

A named list of output path vectors.

## Examples

``` r
if (FALSE) { # \dontrun{
generate_bilan_figures(
  "C:/Users/tranh/OneDrive/ideaB_network_pharmacovigilance"
)
} # }
```
