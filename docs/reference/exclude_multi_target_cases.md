# Exclude multi-target exposed cases for clean single-agent comparisons

In active-comparator analyses (such as JAK inhibitors vs biologics in
`paper1_faers_r`), a single FAERS case may list more than one target
drug. This helper identifies cases reporting more than one distinct
target drug and removes those cases (or returns a logical retention
flag).

## Usage

``` r
exclude_multi_target_cases(
  data,
  drugs,
  drug_col = "drugname",
  drug_dictionary = NULL,
  keep_flag = FALSE
)
```

## Arguments

- data:

  FAERS `data.frame` with `primaryid` and `drug_col`.

- drugs:

  Character vector of target drugs.

- drug_col:

  Column name holding drug names. Default `"drugname"`.

- drug_dictionary:

  Optional drug dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md).

- keep_flag:

  Logical; if `TRUE`, return a logical vector indicating retained rows
  instead of subsetting `data`. Default `FALSE`.

## Value

Filtered `data.frame` (with attribute `"n_multi_target_cases_removed"`),
or a logical vector when `keep_flag = TRUE`.
