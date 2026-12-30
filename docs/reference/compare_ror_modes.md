# Compare classical (all-drugs) and active-comparator ROR analyses

Runs disproportionality signal detection under two complementary
backgrounds:

1.  `"classical"`: each target drug compared against all other drugs in
    the database (whole-database background).

2.  `"comparator"`: each target drug compared against a selected active
    comparator (named comparator drug(s), a `reference_drug` such as
    `"dupilumab"`, a `drug_classes` list, or a custom logical background
    restriction).

Set `mode = "both"` (default) to compute and return both side-by-side in
one table for direct comparison via
[`phv_ror_modes_ggplot`](https://vanhungtran.github.io/adrReport/reference/phv_ror_modes_ggplot.md).

## Usage

``` r
compare_ror_modes(
  data,
  drugs,
  events = NULL,
  event_groups = NULL,
  comparator = NULL,
  reference_drug = NULL,
  mode = c("both", "classical", "comparator"),
  min_cases = 3,
  drug_col = "drugname",
  event_col = "pt",
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  drug_dictionary = NULL,
  adjust_by = NULL,
  adjust_method = "logistic"
)
```

## Arguments

- data:

  Case-level data.frame with `drugname` and `pt`.

- drugs:

  Character vector of drugs of interest.

- events:

  Character vector of preferred terms (used when `event_groups` is
  `NULL`).

- event_groups:

  Optional clinical event group dictionary passed to
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md).

- comparator:

  Optional comparator specification (`character` vector of comparator
  drugs or `logical` background vector).

- reference_drug:

  Optional single reference drug (e.g. `"dupilumab"`) used when
  `comparator` is `NULL` to compare each target drug against that
  reference drug.

- mode:

  One of `"both"` (default), `"classical"`, or `"comparator"`.

- min_cases:

  Minimum count `a` required to report a pair (default 3).

- drug_col, event_col:

  Column names for drug and event.

- methods:

  Character vector of methods to compute. Any subset of
  `c("ROR","PRR","BCPNN","EBGM")`.

- drug_dictionary:

  Optional drug-name dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)
  to canonicalize `data[[drug_col]]` and `drugs` before counting (e.g.
  so `"Dupixent"` rows count toward `"dupilumab"`). `NULL` (default)
  preserves today's exact-string-match behavior.

- adjust_by:

  Optional character vector of covariate columns for covariate-adjusted
  ROR
  ([`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md))
  within each mode.

- adjust_method:

  `"logistic"` (default) or `"mh"`.

## Value

A `data.frame` with leading columns `ror_mode`
(`"Classical (all drugs)"` or `"Active comparator"`),
`comparator_label`, `drug`, `event`, counts, and signal metrics (plus
`adj_ror`, `adj_lower`, `adj_upper`, `adj_p` when `adjust_by` is
supplied).

## Examples

``` r
demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
cmp <- compare_ror_modes(
  d, drugs = c("aspirin", "ibuprofen"),
  events = "Gastrointestinal haemorrhage",
  comparator = c("atorvastatin", "metformin"),
  mode = "both"
)
cmp[, c("ror_mode", "drug", "a", "ror", "ror_lower", "ror_upper", "signal")]
#>                ror_mode      drug  a      ror ror_lower ror_upper signal
#> 1 Classical (all drugs)   aspirin 13 9.393704  5.001122 17.644373   TRUE
#> 2 Classical (all drugs) ibuprofen 11 9.864899  4.961619 19.613804   TRUE
#> 3     Active comparator   aspirin 13 3.446032  1.512321  7.852257   TRUE
#> 4     Active comparator ibuprofen 11 3.361111  1.440509  7.842412   TRUE
```
