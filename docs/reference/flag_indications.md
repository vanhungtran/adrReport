# Flag cases matching strict and expanded indication definitions

Adds case-level logical columns `strict_indication` (and
`expanded_indication` when `expanded_terms` is supplied) to a FAERS
data.frame, generalized from `paper1_faers_r/R/matching.R`. Handles
MedDRA word-order variation (e.g. `"Dermatitis atopic"` vs
`"Atopic dermatitis"`) when `word_order_free = TRUE`, applies optional
exclusion terms (e.g. psoriasis, contact dermatitis), and propagates
flags to the case level (`primaryid`) when present.

## Usage

``` r
flag_indications(
  data,
  strict_terms,
  expanded_terms = NULL,
  exclude_terms = NULL,
  indi_col = "indi_pt",
  word_order_free = TRUE
)
```

## Arguments

- data:

  A FAERS case-level `data.frame`.

- strict_terms:

  Character vector of strict indication terms (e.g.
  `"Atopic dermatitis"`).

- expanded_terms:

  Optional character vector of broader indication terms for sensitivity
  analysis (e.g. `c("Atopic dermatitis", "Eczema", "Dermatitis")`).

- exclude_terms:

  Optional character vector of confounding indication terms to exclude
  (e.g. `c("Contact dermatitis", "Psoriasis")`).

- indi_col:

  Column name holding indication preferred terms. Default `"indi_pt"`.

- word_order_free:

  Logical; if `TRUE` (default), a multi-word `strict_terms` entry
  matches whenever all of its words appear in the indication string in
  any order (so `"Atopic dermatitis"` matches `"Dermatitis atopic"`).

## Value

`data` with logical column `strict_indication` (and
`expanded_indication` when `expanded_terms` is non-`NULL`) added or
updated.

## Examples

``` r
d <- data.frame(
  primaryid = c("1", "2", "3"),
  indi_pt = c("Dermatitis atopic", "Contact dermatitis", "Eczema"),
  stringsAsFactors = FALSE
)
flag_indications(d, strict_terms = "Atopic dermatitis",
                 expanded_terms = c("Atopic dermatitis", "Eczema"),
                 exclude_terms = "Contact dermatitis")
#>   primaryid            indi_pt strict_indication expanded_indication
#> 1         1  Dermatitis atopic              TRUE                TRUE
#> 2         2 Contact dermatitis             FALSE               FALSE
#> 3         3             Eczema             FALSE                TRUE
```
