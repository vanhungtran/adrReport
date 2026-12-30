# Case-level route mix counts for selected drugs

For each drug x case, collapses multiple drug rows to a single preferred
route bucket (systemic routes preferred over Local; otherwise
Missing/unknown), then returns percent-stacked composition suitable for
[`phv_route_ggplot`](https://vanhungtran.github.io/faersReport/reference/phv_route_ggplot.md).

## Usage

``` r
phv_route_counts(
  data,
  drugs = NULL,
  category = NULL,
  drug_col = "drugname",
  route_col = "route",
  case_col = NULL,
  role_col = "role_cod",
  roles = c("PS", "SS"),
  drug_labels = NULL
)
```

## Arguments

- data:

  Case-level data.frame with at least a drug column and a route column
  (or blank routes, treated as Missing/unknown). Prefer also a case id
  column (`primaryid` or `caseid`).

- drugs:

  Character vector of target generics. Optional if `category` is set.

- category:

  Character; drug class / catalog category to expand.

- drug_col, route_col, case_col, role_col:

  Column names.

- roles:

  Character; `role_cod` values to keep. Default `c("PS", "SS")`. Set to
  `NULL` to keep all roles.

- drug_labels:

  Optional named character vector mapping generic -\> axis label.
  Defaults to title case.

## Value

A `data.frame` with columns `drug`, `drug_label`, `drug_category`,
`bucket`, `n`, `n_drug`, `pct`.

## Details

Target drugs can be supplied as a vector (`drugs`), a therapeutic
`category` from
[`drug_catalog`](https://vanhungtran.github.io/faersReport/reference/drug_catalog.md),
or both (intersection).

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
mix <- phv_route_counts(d, category = "JAK inhibitors")
head(mix)
#>           drug   drug_label  drug_category          bucket  n n_drug      pct
#> 1 upadacitinib Upadacitinib JAK inhibitors            Oral 32     55 58.18182
#> 2 upadacitinib Upadacitinib JAK inhibitors    Subcutaneous  0     55  0.00000
#> 3 upadacitinib Upadacitinib JAK inhibitors           IV/IM  0     55  0.00000
#> 4 upadacitinib Upadacitinib JAK inhibitors           Local  0     55  0.00000
#> 5 upadacitinib Upadacitinib JAK inhibitors Missing/unknown 23     55 41.81818
#> 6  abrocitinib  Abrocitinib JAK inhibitors            Oral 24     44 54.54545
```
