# Case-level signal detection across clinical event groups (safety domains)

Flags each case for presence of any preferred term in each clinical
event group (via
[`flag_event_groups`](https://vanhungtran.github.io/faersReport/reference/flag_event_groups.md))
and computes ROR, PRR, BCPNN, and EBGM at the case level (one unit per
unique `primaryid` when present). Mirrors
`compute_primary_drug_signals()` in `paper1_faers_r/R/signals.R`.

## Usage

``` r
signal_detection_groups(
  data,
  drugs,
  event_groups,
  min_cases = 3,
  drug_col = "drugname",
  event_col = "pt",
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  drug_dictionary = NULL,
  comparator = NULL
)
```

## Arguments

- data:

  FAERS `data.frame`.

- drugs:

  Character vector of target drugs.

- event_groups:

  Named list, `data.frame`, or dictionary path accepted by
  [`read_event_dictionary`](https://vanhungtran.github.io/faersReport/reference/read_event_dictionary.md).

- min_cases:

  Minimum count `a` required to compute metrics (default 3).

- drug_col, event_col:

  Column names for drug and event.

- methods:

  Signal detection methods.

- drug_dictionary:

  Optional drug dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md).

- comparator:

  Optional comparator/background (`NULL`, character vector of comparator
  drugs, or logical vector of length `nrow(data)`).

## Value

A `data.frame` with one row per drug x event group, including
`reporting_proportion`, `ror_q`/`prr_q`, `signal`, and `robust`.
