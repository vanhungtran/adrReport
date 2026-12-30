# Stratified case counts by drug and covariate level

Counts, for each target drug, the number of case reports overall and the
number reporting the disease of interest, broken down by the levels of a
covariate (e.g. `sex`, `severity`). Useful for stacked-bar plots and for
checking whether a signal is driven by a particular subgroup.

## Usage

``` r
phv_stratified_counts(
  data,
  drugs,
  disease,
  covariate,
  drug_col = "drugname",
  event_col = "pt"
)
```

## Arguments

- data:

  Case-level data.frame with drug, event and covariate columns.

- drugs:

  Character vector of target drugs.

- disease:

  Character; adverse event / preferred term of interest.

- covariate:

  Character; column name to stratify by (one of
  [`faers_covariates`](https://vanhungtran.github.io/faersReport/reference/faers_covariates.md)).

- drug_col, event_col:

  Column names for drug and event.

## Value

A `data.frame` with one row per drug x covariate level, and columns
`drug`, `drug_category`, `covariate`, `level`, `n_total_reports`,
`n_disease_reports`.

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo)
strat <- phv_stratified_counts(d, c("aspirin", "warfarin"),
                               "Gastrointestinal haemorrhage", "severity")
```
