# Describe baseline covariates by group (Table 1)

Summarizes categorical covariates (`sex`, `age_group`, `severity`,
`outcome`, `region`, `reporter_type`, `route`, `source_db`, or any
user-specified column) and continuous covariates (e.g. `age`) stratified
by a grouping variable such as `"drug"`, `"drug_category"`,
`"source_db"`, `"severity"`, or any covariate column. Deduplicates to
one row per unique `primaryid` within each group so multi-reaction cases
are not double-counted.

## Usage

``` r
phv_describe_covariates(
  data,
  group_by = "drug",
  covariates = NULL,
  drugs = NULL,
  drug_col = "drugname",
  drug_dictionary = NULL,
  include_missing = TRUE
)
```

## Arguments

- data:

  Case-level FAERS / multi-database `data.frame`.

- group_by:

  Character; column name to group by (default `"drug"`, which maps to
  `drug_col`). Also accepts `"drug_category"`, `"source_db"`, or any
  covariate column present in `data`.

- covariates:

  Optional character vector of covariate column names to describe.
  Defaults to all columns from
  [`faers_covariates`](https://vanhungtran.github.io/adrReport/reference/faers_covariates.md)
  plus `"age"` and `"route"` that are present in `data` (excluding
  `group_by`).

- drugs:

  Optional character vector of drugs to restrict to before describing.

- drug_col:

  Column name holding drug names (default `"drugname"`).

- drug_dictionary:

  Optional drug dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md).

- include_missing:

  Logical; display missing categorical values as `"Unknown"` (default
  `TRUE`).

## Value

A list with three `data.frame`s:

- categorical:

  Long-format counts and percentages (`group`, `covariate`, `level`,
  `n`, `group_n`, `pct`, `n_pct`).

- continuous:

  Per-group continuous summaries (`group`, `covariate`, `n_nonmissing`,
  `mean`, `sd`, `median`, `q25`, `q75`, `mean_sd`, `median_iqr`).

- table1:

  Wide publication-style Table 1 (`covariate`, `level`, and one
  formatted column per group).

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
tab <- phv_describe_covariates(d, group_by = "drug",
                               drugs = c("aspirin", "ibuprofen"))
tab$table1
#>        covariate            level          aspirin        ibuprofen
#> 1      Cases (N)            Total               47               36
#> 2            age     Median (IQR) 41.0 (26.5-64.5) 62.0 (36.0-77.5)
#> 3            sex           Female       27 (57.4%)       20 (55.6%)
#> 4            sex             Male       20 (42.6%)       16 (44.4%)
#> 5      age_group             0-17        9 (19.1%)        5 (13.9%)
#> 6      age_group            18-44       15 (31.9%)        8 (22.2%)
#> 7      age_group            45-64       11 (23.4%)        7 (19.4%)
#> 8      age_group            65-74        5 (10.6%)        4 (11.1%)
#> 9      age_group              75+        7 (14.9%)       12 (33.3%)
#> 10      severity      Non-serious       16 (34.0%)       14 (38.9%)
#> 11      severity          Serious       31 (66.0%)       22 (61.1%)
#> 12       outcome            Death        6 (12.8%)        4 (11.1%)
#> 13       outcome       Disability         1 (2.1%)         1 (2.8%)
#> 14       outcome  Hospitalization       19 (40.4%)       16 (44.4%)
#> 15       outcome Life-threatening        9 (19.1%)         2 (5.6%)
#> 16       outcome            Other       12 (25.5%)       13 (36.1%)
#> 17        region         Americas       14 (29.8%)       13 (36.1%)
#> 18        region             Asia       10 (21.3%)        6 (16.7%)
#> 19        region           Europe       15 (31.9%)       14 (38.9%)
#> 20        region            Other        8 (17.0%)         3 (8.3%)
#> 21 reporter_type         Consumer        8 (17.0%)        9 (25.0%)
#> 22 reporter_type        Other HCP         2 (4.3%)         1 (2.8%)
#> 23 reporter_type       Pharmacist       10 (21.3%)       14 (38.9%)
#> 24 reporter_type        Physician       27 (57.4%)       12 (33.3%)
#> 25         route             Oral       29 (61.7%)       16 (44.4%)
#> 26         route          Unknown       18 (38.3%)       20 (55.6%)
```
