# Study-selection flow counts for screened drugs

Generic stand-in for the manuscript CONSORT-style flow: all rows -\>
role filter -\> unique cases on screened drugs -\> cases with the
disease PT -\> cases with known systemic route (when route is
available).

## Usage

``` r
phv_case_flow(
  data,
  drugs,
  disease = NULL,
  drug_col = "drugname",
  event_col = "pt",
  route_col = "route",
  case_col = NULL,
  role_col = "role_cod",
  roles = c("PS", "SS")
)
```

## Arguments

- data:

  Case-level data.frame with at least a drug column and a route column
  (or blank routes, treated as Missing/unknown). Prefer also a case id
  column (`primaryid` or `caseid`).

- drugs:

  Character vector of target generics. Optional if `category` is set.

- disease:

  Optional disease / PT for the disease-case box.

- drug_col, route_col, case_col, role_col:

  Column names.

- event_col:

  Event column name.

- roles:

  Character; `role_cod` values to keep. Default `c("PS", "SS")`. Set to
  `NULL` to keep all roles.

## Value

A `data.frame` with `step`, `label`, `n`.
