# Run a full pharmacovigilance analysis for a disease and set of drugs

Loads FAERS data (see
[`faers_load_data`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)),
filters to the target disease (preferred term) and drugs, and runs
disproportionality signal detection. This is the main analysis function
used by both the dashboard and the automatic report.

## Usage

``` r
phv_analysis(
  disease = NULL,
  drugs = NULL,
  year = 2021,
  quarters = NULL,
  data = NULL,
  dir = tempdir(),
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  min_cases = 3,
  drug_col = "drugname",
  event_col = "pt",
  drug_dictionary = NULL,
  comparator = NULL,
  indication_terms = NULL,
  expanded_indication = NULL,
  exclude_indication = NULL,
  event_groups = NULL,
  drug_classes = NULL,
  reference_drug = NULL,
  warning_date = NULL,
  role_codes = "PS",
  download = FALSE,
  run_sensitivity = FALSE,
  databases = "faers",
  db_dirs = NULL,
  drug_category = NULL,
  ae_domain = NULL,
  describe_by = NULL,
  adjust_by = NULL,
  adjust_method = "logistic",
  ror_mode = NULL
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

- methods:

  Signal detection methods (see
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)).

- min_cases:

  Minimum count for reporting a pair.

- drug_col, event_col:

  Column names for drug and event.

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

- indication_terms:

  Optional character vector of strict indication terms for
  indication-restricted analysis (see
  [`flag_indications`](https://vanhungtran.github.io/adrReport/reference/flag_indications.md)).

- expanded_indication:

  Optional character vector of expanded indication terms for sensitivity
  analysis.

- exclude_indication:

  Optional character vector of indication terms to exclude.

- event_groups:

  Optional clinical event group dictionary (named list, data.frame, or
  file path; see
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)).

- drug_classes:

  Optional named list mapping drug classes to drug vectors for
  class-vs-class active-comparator contrasts (see
  [`active_comparator_signals`](https://vanhungtran.github.io/adrReport/reference/active_comparator_signals.md)).

- reference_drug:

  Optional reference drug for pairwise active-comparator contrasts.

- warning_date:

  Optional regulatory warning date (`"YYYY-MM-DD"`) for pre/post-warning
  analysis
  ([`warning_period_signals`](https://vanhungtran.github.io/adrReport/reference/warning_period_signals.md)).

- role_codes:

  Optional FAERS role codes passed to
  [`faers_load_data`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
  (e.g. `"PS"` or `c("PS", "SS")`).

- download:

  Logical; passed to
  [`faers_load_data`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
  to download missing FDA ASCII zips automatically. Default `FALSE`.

- run_sensitivity:

  Logical; if `TRUE`, also runs
  [`phv_sensitivity_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md),
  [`calendar_year_signals`](https://vanhungtran.github.io/adrReport/reference/calendar_year_signals.md),
  [`warning_period_signals`](https://vanhungtran.github.io/adrReport/reference/warning_period_signals.md)
  (when `warning_date` is set), and
  [`compute_time_to_onset`](https://vanhungtran.github.io/adrReport/reference/compute_time_to_onset.md)
  (when date columns are present). Default `FALSE`.

- databases:

  Character vector of databases to load when `data` is `NULL`: any
  subset of `c("faers", "canada", "jader", "eudravigilance")` or
  `"all"`. Default `"faers"` preserves single-database behavior.

- db_dirs:

  Optional named list of per-database directories or archive paths
  passed to
  [`pv_load_databases`](https://vanhungtran.github.io/adrReport/reference/pv_load_databases.md).

- drug_category:

  Optional character vector of therapeutic categories from
  [`drug_categories`](https://vanhungtran.github.io/adrReport/reference/drug_categories.md)
  (or `"all"`). Automatically expands to matching drugs via
  [`drug_names`](https://vanhungtran.github.io/adrReport/reference/drug_names.md)
  and unions with any explicitly named `drugs`.

- ae_domain:

  Optional character vector of adverse event domain keys from
  [`ae_domains`](https://vanhungtran.github.io/adrReport/reference/ae_domains.md)
  (or `"all"`). Automatically populates `event_groups` via
  [`ae_domain_terms`](https://vanhungtran.github.io/adrReport/reference/ae_domain_terms.md)
  so domain-level disproportionality signals are computed in
  `res$group_signals`.

- describe_by:

  Optional grouping variable passed to
  [`phv_describe_covariates`](https://vanhungtran.github.io/adrReport/reference/phv_describe_covariates.md)
  (e.g. `"drug"`, `"drug_category"`, `"source_db"`, or any covariate
  column) to build a baseline Table 1 in `res$covariate_table`.

- adjust_by:

  Optional character vector of covariate column names passed to
  [`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md)
  (e.g. `c("sex", "age_group", "region")`) to compute covariate-adjusted
  RORs in `res$adjusted_signals`.

- adjust_method:

  Adjustment method (`"logistic"` or `"mh"`) passed to
  [`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md).
  Default `"logistic"`.

- ror_mode:

  One of `"classical"` (whole-database all-drugs background),
  `"comparator"` (active-comparator background), or `"both"` (runs both
  side-by-side via
  [`compare_ror_modes`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)
  and stores the unified comparison in `res$ror_comparison`). Defaults
  to `"classical"` when `comparator` is `NULL`, or `"comparator"` when
  `comparator` is supplied.

## Value

A list with components:

- data:

  the loaded case-level data

- disease:

  the target disease

- drugs:

  the drugs screened

- n_cases_total:

  total number of cases (unique primaryids)

- n_cases_disease:

  cases reporting the disease

- n_cases_comparator:

  cases within the comparator background (equals `n_cases_total` when
  `comparator = NULL`)

- signals:

  data.frame from
  [`signal_detection`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)

- summary:

  per-drug case counts (within the comparator background)

- stratified:

  covariate-stratified counts, within the comparator background

- covariates:

  covariate columns found in `data`

- comparator:

  the `comparator` argument as passed, echoed back for display

- sensitivity:

  optional data.frame from
  [`phv_sensitivity_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md)

- calendar_signals:

  optional data.frame from
  [`calendar_year_signals`](https://vanhungtran.github.io/adrReport/reference/calendar_year_signals.md)

- warning_signals:

  optional data.frame from
  [`warning_period_signals`](https://vanhungtran.github.io/adrReport/reference/warning_period_signals.md)

- group_signals:

  optional data.frame from
  [`signal_detection_groups`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)

- active_comparator:

  optional data.frame from
  [`active_comparator_signals`](https://vanhungtran.github.io/adrReport/reference/active_comparator_signals.md)

- time_to_onset:

  optional list from
  [`compute_time_to_onset`](https://vanhungtran.github.io/adrReport/reference/compute_time_to_onset.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phv_analysis("Gastrointestinal haemorrhage", c("aspirin", "ibuprofen"),
             year = 2021, quarter = "q1")
} # }
```
