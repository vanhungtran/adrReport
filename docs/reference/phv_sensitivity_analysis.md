# Structured pharmacovigilance sensitivity analyses

Evaluates whether primary signals persist across standard
pharmacovigilance sensitivity definitions modeled on
`paper1_faers_r/R/sensitivity.R`:

- `"primary"`: primary dataset / comparator background.

- `"indication_strict"` and `"indication_expanded"`: when indication
  terms are supplied and `indi_pt` is present.

- `"serious_only"`: restricted to serious reports
  (`severity == "Serious"`).

- `"hospitalization_or_death"`: restricted to fatal or hospitalization
  outcomes.

- `"role_ps_only"` and `"role_ps_or_ss"`: when `role_cod` contains both
  `PS` and `SS` rows.

## Usage

``` r
phv_sensitivity_analysis(
  data,
  drugs,
  disease,
  drug_col = "drugname",
  event_col = "pt",
  min_cases = 3,
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  drug_dictionary = NULL,
  comparator = NULL,
  strict_indication = NULL,
  expanded_indication = NULL,
  exclude_indication = NULL
)
```

## Arguments

- data:

  Optional pre-loaded case-level data.frame; if given, `year` and
  `quarters` are ignored.

- drugs:

  Character vector of drugs to screen. Optional when `drug_category` is
  supplied.

- disease:

  Character; adverse event / MedDRA preferred term of interest. Optional
  when `ae_domain` is supplied.

- drug_col, event_col:

  Column names for drug and event.

- min_cases:

  Minimum count for reporting a pair.

- methods:

  Signal detection methods (see
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)).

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

- strict_indication:

  Optional character vector of strict indication terms (passed to
  [`flag_indications`](https://vanhungtran.github.io/adrReport/reference/flag_indications.md)).

- expanded_indication:

  Optional character vector of expanded indication terms.

- exclude_indication:

  Optional character vector of exclusion indication terms.

## Value

A `data.frame` combining
[`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
results across all applicable sensitivity definitions, with a
`sensitivity` column identifying each run.
