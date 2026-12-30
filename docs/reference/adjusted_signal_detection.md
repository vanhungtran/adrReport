# Covariate-adjusted disproportionality signal detection (adjusted ROR)

Estimates crude and covariate-adjusted reporting odds ratios (aROR) for
each drug-event pair using either:

- `"logistic"` (default): case-level multivariable logistic regression
  (`stats::glm(..., family = binomial())`) adjusting for `adjust_by`
  covariates (e.g. `c("sex", "age_group", "region")`).

- `"mh"`: Mantel-Haenszel pooled ROR across the joint strata of
  `adjust_by`
  ([`stats::mantelhaen.test()`](https://rdrr.io/r/stats/mantelhaen.test.html)).

## Usage

``` r
adjusted_signal_detection(
  data,
  drugs,
  events,
  adjust_by = c("sex", "age_group"),
  method = c("logistic", "mh"),
  min_cases = 3,
  drug_col = "drugname",
  event_col = "pt",
  drug_dictionary = NULL,
  comparator = NULL
)
```

## Arguments

- data:

  Case-level data.frame with `drugname` and `pt`.

- drugs:

  Character vector of drugs of interest.

- events:

  Character vector of adverse events / preferred terms of interest.

- adjust_by:

  Character vector of covariate column names to adjust for (e.g.
  `c("sex", "age_group")` or
  `c("sex", "age_group", "region", "reporter_type")`). Columns missing
  from `data` or having fewer than 2 non-missing levels are dropped
  automatically and noted in `adjusted_for`.

- method:

  `"logistic"` (default) or `"mh"` (Mantel-Haenszel).

- min_cases:

  Minimum count `a` required to report a pair (default 3).

- drug_col, event_col:

  Column names for drug and event.

- drug_dictionary:

  Optional drug-name dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)
  to canonicalize `data[[drug_col]]` and `drugs` before counting (e.g.
  so `"Dupixent"` rows count toward `"dupilumab"`). `NULL` (default)
  preserves today's exact-string-match behavior.

- comparator:

  Background/comparator passed to
  [`contingency_table`](https://vanhungtran.github.io/adrReport/reference/contingency_table.md).
  `NULL` (default) uses the whole of `data` as background, reproducing
  today's behavior. A character vector names comparator drug(s) - the
  background becomes that group's reports unioned with the target
  `drugs`' own reports (an active-comparator design). A logical vector
  the length of `data`'s rows is used as-is (e.g. for an
  indication-restricted background).

## Value

A `data.frame` with one row per drug-event pair containing counts (`a`,
`b`, `c`, `d`), crude ROR (`crude_ror`, `crude_lower`, `crude_upper`),
adjusted ROR (`adj_ror`, `adj_lower`, `adj_upper`, `adj_p`, `adj_q`,
`adj_signal`), `method`, `n_cases_model`, and `adjusted_for`.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
adjusted_signal_detection(d, c("aspirin", "ibuprofen"),
                          "Gastrointestinal haemorrhage",
                          adjust_by = c("sex", "age_group"))
#>        drug                        event  a  b   c    d crude_ror crude_lower
#> 1   aspirin gastrointestinal haemorrhage 13 34 147 3806   9.89956    5.116451
#> 2 ibuprofen gastrointestinal haemorrhage 11 25 149 3815  11.26577    5.441045
#>   crude_upper   adj_ror adj_lower adj_upper        adj_p adj_signal   method
#> 1    19.15415  9.988458  5.146773  19.38482 1.024578e-11       TRUE logistic
#> 2    23.32596 11.575753  5.559857  24.10099 5.941061e-11       TRUE logistic
#>   n_cases_model   adjusted_for        adj_q
#> 1          4000 sex, age_group 2.049156e-11
#> 2          4000 sex, age_group 5.941061e-11
```
