# Structured active-comparator disproportionality analysis

Runs active-comparator contrasts modeled on
`compute_active_comparator_signals()` in `paper1_faers_r/R/signals.R`:

1.  Class vs class (when `drug_classes` has two or more named classes,
    e.g. `jak_inhibitor` vs `biologic`).

2.  Each target drug vs `reference_drug` (e.g. each JAK inhibitor vs
    `"dupilumab"`).

3.  Leave-one-out: each target drug vs the remaining target drugs.

## Usage

``` r
active_comparator_signals(
  data,
  drugs = NULL,
  events = NULL,
  event_groups = NULL,
  drug_classes = NULL,
  reference_drug = NULL,
  background = NULL,
  exclude_multi_target = TRUE,
  min_cases = 3,
  drug_col = "drugname",
  event_col = "pt",
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  drug_dictionary = NULL
)
```

## Arguments

- data:

  FAERS `data.frame`.

- drugs:

  Character vector of target drugs. If `NULL`, inferred from
  `unlist(drug_classes)`.

- events:

  Character vector of preferred terms (mutually exclusive with
  `event_groups`).

- event_groups:

  Optional clinical event group dictionary accepted by
  [`read_event_dictionary`](https://vanhungtran.github.io/faersReport/reference/read_event_dictionary.md).

- drug_classes:

  Optional named list mapping class names to character vectors of drugs
  (e.g.
  `list(jak = c("upadacitinib", "abrocitinib"), biologic = c("dupilumab", "tralokinumab"))`).

- reference_drug:

  Optional single reference drug for pairwise active-comparator
  contrasts.

- background:

  Optional logical vector of length `nrow(data)` restricting the cohort
  (e.g. `data$strict_indication`).

- exclude_multi_target:

  Logical; exclude cases reporting more than one target drug so
  exposures are single-agent (default `TRUE`).

- min_cases:

  Minimum count `a` required to compute metrics.

- drug_col, event_col:

  Column names for drug and event.

- methods:

  Signal detection methods.

- drug_dictionary:

  Optional drug dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md).

## Value

A `data.frame` with columns `comparison`, `comparison_type`
(`"class_vs_class"`, `"drug_vs_reference"`, or `"drug_vs_remaining"`),
`event`, counts (`a`, `b`, `c`, `d`, `n`), `reporting_proportion`,
requested signal metrics, `ror_q`, `signal`, and `robust`.
