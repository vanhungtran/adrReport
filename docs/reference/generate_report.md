# Generate an automatic pharmacovigilance report

Renders a parameterised HTML report for a given disease and set of drugs
using the bundled R Markdown template. The report contains a summary of
the data, per-drug case counts, a signal detection table (ROR / PRR /
BCPNN / EBGM) and forest plots.

## Usage

``` r
generate_report(
  disease = NULL,
  drugs = NULL,
  year = 2021,
  quarters = NULL,
  data = NULL,
  dir = tempdir(),
  output_file = NULL,
  output_dir = ".",
  methods = c("ROR", "PRR", "BCPNN", "EBGM"),
  min_cases = 3,
  author = "adrReport",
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
  run_sensitivity = TRUE,
  databases = "faers",
  db_dirs = NULL,
  drug_category = NULL,
  ae_domain = NULL,
  describe_by = "drug",
  adjust_by = NULL,
  adjust_method = "logistic",
  ror_mode = NULL,
  bilan_root = NULL,
  quiet = TRUE,
  ...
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

- output_file:

  Output file name (without path). If `NULL`, a timestamped name is
  generated.

- output_dir:

  Directory for the output HTML. Defaults to the current working
  directory.

- methods:

  Signal detection methods.

- min_cases:

  Minimum count for reporting a pair.

- author:

  Author name shown in the report.

- drug_dictionary:

  Optional drug-name dictionary passed to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
  (see
  [`match_drug_names`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)).

- comparator:

  Optional comparator/background passed to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
  (see its documentation for the accepted `NULL`/character/logical
  forms).

- indication_terms, expanded_indication, exclude_indication:

  Optional indication restriction arguments forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- event_groups:

  Optional clinical event group dictionary forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- drug_classes, reference_drug:

  Optional active-comparator class/reference arguments forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- warning_date:

  Optional regulatory warning date (`"YYYY-MM-DD"`) forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- role_codes, download:

  Optional data-loading arguments forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- run_sensitivity:

  Logical; include sensitivity, calendar-year, and time-to-onset
  sections when supported by the loaded data. Default `TRUE`.

- databases:

  Character vector of databases to include: any subset of
  `c("faers", "canada", "jader", "eudravigilance")` or `"all"`. Default
  `"faers"`.

- db_dirs:

  Optional named list of per-database directories or archive paths
  forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- drug_category:

  Optional character vector of drug categories from
  [`drug_categories`](https://vanhungtran.github.io/adrReport/reference/drug_categories.md)
  (or `"all"`).

- ae_domain:

  Optional character vector of adverse event domain keys from
  [`ae_domains`](https://vanhungtran.github.io/adrReport/reference/ae_domains.md)
  (or `"all"`).

- describe_by:

  Optional grouping variable for baseline Table 1
  ([`phv_describe_covariates`](https://vanhungtran.github.io/adrReport/reference/phv_describe_covariates.md)).
  Default `"drug"`.

- adjust_by:

  Optional character vector of covariates to adjust ROR for
  ([`adjusted_signal_detection`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md)).

- adjust_method:

  Adjustment method (`"logistic"` or `"mh"`).

- ror_mode:

  Optional ROR background mode (`"classical"`, `"comparator"`, or
  `"both"`) forwarded to
  [`phv_analysis`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md).

- bilan_root:

  Optional path to an ideaB/BILAN analysis repository. When provided,
  manuscript-style figures are regenerated via
  [`generate_bilan_figures`](https://vanhungtran.github.io/adrReport/reference/generate_bilan_figures.md)
  and embedded in the HTML report.

- quiet:

  Suppress console output from
  [`rmarkdown::render`](https://pkgs.rstudio.com/rmarkdown/reference/render.html).

- ...:

  Extra arguments passed to
  [`rmarkdown::render`](https://pkgs.rstudio.com/rmarkdown/reference/render.html).

## Value

The path to the rendered HTML report (invisibly).

## Examples

``` r
if (FALSE) { # \dontrun{
generate_report(
  disease = "Gastrointestinal haemorrhage",
  drugs = c("aspirin", "ibuprofen"),
  year = 2021, quarter = "q1",
  output_dir = "reports"
)
} # }
```
