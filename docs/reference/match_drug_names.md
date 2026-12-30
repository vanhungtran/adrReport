# Match free-text drug names to a canonical generic name

Real FAERS `drugname` values are messy free text (brand names, dose
strings, manufacturer names, misspellings), so an exact string match
after `tolower(trimws())` - today's default - will under-count a drug
whenever it's reported under anything other than its bare generic name.
This optionally recodes `x` to a canonical generic name using a
user-supplied drug dictionary of brand/synonym variants, falling back to
today's plain normalization for anything the dictionary doesn't
recognize (never returns `NA`, so an unmatched name is left usable
rather than silently dropped).

## Usage

``` r
match_drug_names(x, drug_dictionary = NULL, prod_ai = NULL)
```

## Arguments

- x:

  Character vector of raw drug names to match (e.g. a FAERS `drugname`
  column, or a small vector of target drug names).

- drug_dictionary:

  `NULL` (default; returns `tolower(trimws(x))` unchanged, today's
  behavior), a data.frame, or a path to a `.csv`/`.tsv` file. Two shapes
  are recognized:

  - Long form: columns `generic`, `variant`, and optional `match_type`
    (`"exact"` or `"word"`; defaults to `"word"`). See
    [`drug_dictionary_template`](https://vanhungtran.github.io/faersReport/reference/drug_dictionary_template.md).

  - Wide form: a `generic` column plus `brand` and/or `synonym` columns
    (one row per generic).

  Matching is first-match-wins in row order (earlier rows take
  priority), and a `match_type = "exact"` self-referential row is always
  added for every generic, so a name that's already the canonical
  generic matches even without an explicit dictionary row for it.

- prod_ai:

  Optional character vector (same length as `x`) of FAERS active
  ingredient names (`prod_ai`). When supplied, entries that do not match
  via `x` are also checked against `prod_ai`, mirroring
  `paper1_faers_r/R/matching.R`.

## Value

A character vector the same length as `x`: the matched canonical generic
name (lowercase, matching
[`drug_catalog`](https://vanhungtran.github.io/faersReport/reference/drug_catalog.md)'s
convention) where the dictionary recognized it, else
`tolower(trimws(x))`.

## Examples

``` r
dict <- data.frame(
  generic = c("dupilumab", "dupilumab"),
  variant = c("dupixent", "dupilumab"),
  stringsAsFactors = FALSE
)
match_drug_names(c("DUPIXENT 300MG/2ML SYRINGE", "aspirin"), dict)
#> [1] "dupilumab" "aspirin"  
```
