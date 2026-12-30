# Read or normalize a clinical event group (safety domain) dictionary

Accepts a named list of MedDRA preferred-term character vectors, a
`data.frame` with columns `group` and `pt` (or `term`), or a path to a
`.csv`/`.tsv`/`.yml`/`.yaml` dictionary file (including the nested
`confirmed_terms`/`proposed_terms` YAML format used in
`paper1_faers_r/dictionaries/clinical_event_groups.yml`).

## Usage

``` r
read_event_dictionary(event_groups)
```

## Arguments

- event_groups:

  Named list, `data.frame`, or file path.

## Value

A deduplicated `data.frame` with columns `group`, `pt` (lowercase
normalized preferred term), and `status`.

## Examples

``` r
eg <- read_event_dictionary(list(
  ocular = c("Conjunctivitis", "Dry eye"),
  herpesvirus = c("Herpes zoster", "Herpes simplex")
))
eg
#>         group             pt    status
#> 1      ocular conjunctivitis confirmed
#> 2      ocular        dry eye confirmed
#> 3 herpesvirus  herpes zoster confirmed
#> 4 herpesvirus herpes simplex confirmed
```
