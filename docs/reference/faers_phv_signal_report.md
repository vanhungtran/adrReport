# Produce a formatted signal table for a report

Wraps
[`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
and returns a clean, rounded data.frame ready to be printed by
[`knitr::kable`](https://rdrr.io/pkg/knitr/man/kable.html) /
[`DT::datatable`](https://rdrr.io/pkg/DT/man/datatable.html).

## Usage

``` r
faers_phv_signal_report(
  disease,
  drugs,
  year = 2021,
  quarters = NULL,
  data = NULL,
  dir = tempdir(),
  min_cases = 3,
  drug_dictionary = NULL,
  comparator = NULL
)
```

## Arguments

- disease:

  Character; adverse event / MedDRA preferred term of interest. Optional
  when `ae_domain` is supplied.

- drugs:

  Character vector of drugs to screen. Optional when `drug_category` is
  supplied.

- year, quarters:

  Period of interest (see
  [`faers_load_data`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)).

- data:

  Optional pre-loaded case-level data.frame; if given, `year` and
  `quarters` are ignored.

- dir:

  Directory with FAERS files / download location.

- min_cases:

  Minimum count for reporting a pair.

- drug_dictionary:

  Optional drug-name dictionary passed to
  [`match_drug_names`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)
  to canonicalize both `data` and `drugs` before analysis (see
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)).
  `NULL` (default) preserves today's exact-string-match behavior.

- comparator:

  Background/comparator for signal detection. `NULL` (default)
  reproduces today's behavior of comparing each drug against the whole
  loaded database. A character vector names comparator drug(s) - the
  background becomes that comparator group's reports plus the target
  drugs' own reports (an active-comparator design; the exposure must be
  inside its own background). A logical vector the length of `data`'s
  rows is used as-is as the background flag, for arbitrary restrictions
  (e.g. an indication-restricted population). See the package vignette.

## Value

A `data.frame` of signals with rounded statistics.
