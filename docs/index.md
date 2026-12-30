# adrReport

Self-contained multi-database pharmacovigilance toolkit for **FDA
FAERS**, **Canada Vigilance (CVARD)**, **Japan PMDA JADER**, and
**Europe EMA EudraVigilance**.

`adrReport` turns pharmacovigilance analysis into a reproducible
pipeline: download and clean raw databases, canonicalize drug names,
restrict by indication or clinical event groups, run disproportionality
signal detection (ROR, PRR, BCPNN, EBGM), sensitivity analyses,
temporal/warning-period trends, and time-to-onset, and render an
automatic HTML report or launch the Shiny dashboard.

## Key features

- **Multi-database download & cleaning** — direct downloaders and
  harmonized cleaners for **FDA FAERS**
  ([`faers_download_ascii()`](https://vanhungtran.github.io/adrReport/reference/faers_download_ascii.md),
  [`faers_clean_database()`](https://vanhungtran.github.io/adrReport/reference/faers_clean_database.md),
  [`load_faers_parquet()`](https://vanhungtran.github.io/adrReport/reference/load_faers_parquet.md)),
  **Canada Vigilance**
  ([`canada_download()`](https://vanhungtran.github.io/adrReport/reference/canada_download.md),
  [`canada_clean_database()`](https://vanhungtran.github.io/adrReport/reference/canada_clean_database.md)),
  **Japan PMDA JADER**
  ([`jader_download_instructions()`](https://vanhungtran.github.io/adrReport/reference/jader_download_instructions.md),
  [`jader_clean_database()`](https://vanhungtran.github.io/adrReport/reference/jader_clean_database.md)),
  and **EMA EudraVigilance**
  ([`eudravigilance_download_instructions()`](https://vanhungtran.github.io/adrReport/reference/eudravigilance_download_instructions.md),
  [`eudravigilance_clean_database()`](https://vanhungtran.github.io/adrReport/reference/eudravigilance_clean_database.md)),
  plus unified dispatchers
  [`pv_download_database()`](https://vanhungtran.github.io/adrReport/reference/pv_download_database.md)
  and
  [`pv_clean_database()`](https://vanhungtran.github.io/adrReport/reference/pv_clean_database.md).
- **Flexible data loading** — loads pre-parsed Parquet tables, local FDA
  FAERS ASCII zips (with optional `download = TRUE`), or the bundled
  demo dataset so everything always runs.
- **Real-data covariates & deduplication** —
  [`faers_clean_database()`](https://vanhungtran.github.io/adrReport/reference/faers_clean_database.md)
  removes FDA-deleted case IDs (`*dele*.txt`), deduplicates case
  versions (`caseid` -\> latest
  `caseversion`/`fda_dt`/`init_fda_dt`/`primaryid`), and
  [`faers_derive_covariates()`](https://vanhungtran.github.io/adrReport/reference/faers_derive_covariates.md)
  derives `sex`/`age_group`/`region`/
  `reporter_type`/`severity`/`outcome` from raw DEMO/OUTC tables.
- **Drug-name & active-ingredient matching** —
  [`match_drug_names()`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)
  recodes messy free-text `drugname` (and optional `prod_ai`) to
  canonical generics via a brand/synonym dictionary.
- **Indication restriction & clinical event groups** —
  [`flag_indications()`](https://vanhungtran.github.io/adrReport/reference/flag_indications.md)
  supports strict/expanded indications with word-order-free matching and
  exclusions;
  [`read_event_dictionary()`](https://vanhungtran.github.io/adrReport/reference/read_event_dictionary.md)
  and
  [`flag_event_groups()`](https://vanhungtran.github.io/adrReport/reference/flag_event_groups.md)
  group MedDRA preferred terms into clinical safety domains;
  [`exclude_multi_target_cases()`](https://vanhungtran.github.io/adrReport/reference/exclude_multi_target_cases.md)
  enforces clean single-agent exposures.
- **Drug catalogue with therapeutic categories** — 130+ drugs grouped
  into 25 categories (NSAIDs, statins, anticoagulants, biologics, JAK
  inhibitors, checkpoint inhibitors, …).
- **Disproportionality & paper-grade analyses** — ROR, PRR (+
  chi-square), BCPNN (IC), and EBGM with 95% CIs and BH FDR q-values
  ([`signal_detection()`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md),
  [`signal_detection_groups()`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)),
  structured active-comparator contrasts
  ([`active_comparator_signals()`](https://vanhungtran.github.io/adrReport/reference/active_comparator_signals.md)),
  sensitivity analyses
  ([`phv_sensitivity_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md)),
  calendar-year and pre/post regulatory warning-period trends
  ([`calendar_year_signals()`](https://vanhungtran.github.io/adrReport/reference/calendar_year_signals.md),
  [`warning_period_signals()`](https://vanhungtran.github.io/adrReport/reference/warning_period_signals.md)),
  and exact calendar-day time-to-onset
  ([`compute_time_to_onset()`](https://vanhungtran.github.io/adrReport/reference/compute_time_to_onset.md)).
- **Stratification & route-of-administration mix** —
  covariate-stratified counts and signals
  ([`phv_stratified_counts()`](https://vanhungtran.github.io/adrReport/reference/phv_stratified_counts.md),
  [`stratified_signal()`](https://vanhungtran.github.io/adrReport/reference/stratified_signal.md))
  and case-level route composition
  ([`phv_route_counts()`](https://vanhungtran.github.io/adrReport/reference/phv_route_counts.md),
  [`phv_route_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_route_ggplot.md)).
- **BILAN manuscript figures** — `generate_bilan_figures(bilan_root)`
  regenerates manuscript figures and tables from an ideaB results pack.
- **Interactive dashboard & automatic HTML reports** —
  [`run_dashboard()`](https://vanhungtran.github.io/adrReport/reference/run_dashboard.md)
  Shiny app and
  [`generate_report()`](https://vanhungtran.github.io/adrReport/reference/generate_report.md)
  parameterised R Markdown report covering primary signals, event
  groups, active comparators, sensitivity analyses, calendar/warning
  trends, and time-to-onset.

## Installation

``` r

# install from GitHub
install.packages("devtools")
devtools::install_github("vanhungtran/adrReport")
```

## Quick start

``` r

library(adrReport)

# 1) Inspect all selectable options (databases, 18 AE domains, 25 drug categories,
#    130+ drugs, covariates, methods, role codes, routes, ROR modes, adjustment)
opts <- pv_list_options()
opts$databases
opts$ae_domains
opts$drug_categories
drug_names("JAK inhibitors")

# 2) Launch the interactive multi-database dashboard
run_dashboard()

# 3) Run a full cross-database analysis (auto-detects local database folders)
res <- phv_analysis(
  ae_domain      = c("herpesvirus", "ocular", "thromboembolism"),
  drug_category  = "JAK inhibitors",
  databases      = "all",                  # any subset or "all"
  reference_drug = "dupilumab",            # active comparator
  ror_mode       = "both",                 # "classical", "comparator", or "both"
  describe_by    = "drug",                 # baseline Table 1 by group/covariate
  adjust_by      = c("sex", "age_group"),  # multivariable adjusted ROR
  adjust_method  = "logistic"              # "logistic" or "mh" (Mantel-Haenszel)
)

# 4) Or generate a complete HTML report directly
generate_report(
  disease        = "Gastrointestinal haemorrhage",
  drugs          = c("aspirin", "ibuprofen", "warfarin", "clopidogrel"),
  databases      = "all",
  comparator     = c("atorvastatin", "metformin"),
  ror_mode       = "both",
  describe_by    = "drug",
  adjust_by      = c("sex", "age_group"),
  output_dir     = "reports",
  author         = "Your Name"
)
```

## Two complementary ROR backgrounds (`ror_mode`)

Spontaneous-reporting disproportionality depends on the choice of
background denominator. `adrReport` supports both standard approaches —
separately or side-by-side (`ror_mode = "both"`,
[`compare_ror_modes()`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)):

1.  **Classical ROR (`ror_mode = "classical"`)**: compares each target
    drug against **all other drugs in each database**. This maximizes
    sample size and detects broad safety signals, but can be influenced
    by confounding by indication or differences in reporting volume
    across therapeutic areas.
2.  **Active-comparator ROR (`ror_mode = "comparator"`)**: compares each
    target drug (or drug class) against a **clinically relevant
    comparator** (e.g. `reference_drug = "dupilumab"`, a comparator drug
    vector, or class-vs-class such as JAK inhibitors vs. biologics),
    optionally restricted to a shared indication (`indication_terms`).
    This reduces confounding by indication.
3.  **Side-by-side (`ror_mode = "both"`)**: computes both backgrounds in
    one call (`res$ror_comparison`) and plots them together with
    [`phv_ror_modes_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_ror_modes_ggplot.md)
    so you can see immediately whether a signal persists after
    restricting to an active comparator.

## Baseline covariates (Table 1) and covariate adjustment

- **Baseline description
  ([`phv_describe_covariates()`](https://vanhungtran.github.io/adrReport/reference/phv_describe_covariates.md),
  `describe_by =`)**: deduplicates to one row per unique case
  (`primaryid`) within each group (`"drug"`, `"drug_category"`,
  `"source_db"`, `"severity"`, `"sex"`, or any column) and reports
  `n (%)` for categorical covariates and `median (IQR)` / `mean (SD)`
  for continuous covariates (`age`).
- **Covariate-adjusted ROR
  ([`adjusted_signal_detection()`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md),
  `adjust_by =`)**: adjusts crude ROR for measured reporting covariates
  (e.g. `sex`, `age_group`, `region`, `reporter_type`) using either
  case-level multivariable logistic regression
  (`adjust_method = "logistic"`) or Mantel-Haenszel stratified pooling
  (`adjust_method = "mh"`), and plots crude vs. adjusted ROR with
  [`phv_adjusted_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_adjusted_ggplot.md).

## Downloading and cleaning databases

Local database folders are auto-detected by
[`pv_detect_dirs()`](https://vanhungtran.github.io/adrReport/reference/pv_detect_dirs.md)
when `db_dirs = NULL` (checking the working directory, `dir`,
`options(adrReport.data_dir = ...)`, or `ADRREPORT_DATA_DIR`).

``` r

# 1) FDA FAERS: download quarterly ASCII zips, remove FDA deleted cases,
#    deduplicate across quarters, and write clean Parquet tables
faers_download_ascii(2023:2024, quarters = c("q1", "q2", "q3", "q4"), dir = "./faers_raw")
faers_clean_database(2023:2024, raw_dir = "./faers_raw", out_dir = "./faers_clean")
d_faers <- load_faers_parquet("./faers_clean")

# 2) Canada Vigilance (Health Canada CVARD)
canada_download(dir = "./canada_raw")
d_canada <- canada_clean_database("./canada_raw/extract_extrait.zip")

# 3) Japan PMDA JADER (manual terms/CAPTCHA portal -> local clean)
jader_download_instructions(dir = "./jader_raw")
d_jader <- jader_clean_database("./jader_raw")

# 4) Europe EMA EudraVigilance (Level 1 CSV exports -> local clean)
eudravigilance_download_instructions(dir = "./ev_raw")
d_ev <- eudravigilance_clean_database("./ev_raw")
```

## Route mix plots

Case-level route composition for one drug, a catalog class, or a custom
subset:

``` r

demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo)

# one drug
phv_route_ggplot(d, drugs = "dupilumab")

# a therapeutic class
phv_route_ggplot(d, category = "JAK inhibitors")

# arbitrary subset
phv_route_ggplot(d, drugs = c("dupilumab", "upadacitinib", "methotrexate"))

# counts table (same rule as the plot)
phv_route_counts(d, category = "DMARDs/Immunosuppressants")
```

## Using real FAERS data

Point
[`faers_load_data()`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
/
[`generate_report()`](https://vanhungtran.github.io/adrReport/reference/generate_report.md)
at a directory containing FDA ASCII quarterly zips
(`faers_ascii_YYYYqN.zip`) or cleaned Parquet tables:

``` r

generate_report(
  disease    = "Interstitial lung disease",
  drugs      = c("pembrolizumab", "nivolumab"),
  year       = 2020:2023,
  quarters   = c("q1", "q2", "q3", "q4"),
  dir        = "./faers_data",
  download   = TRUE,
  output_dir = "reports"
)
```

You can also upload a case-level CSV directly in the dashboard (columns
`primaryid`, `drugname`, `pt`).

## Signal detection methods

| Method | Metric                         | Signal criterion                     |
|:-------|:-------------------------------|:-------------------------------------|
| ROR    | Reporting odds ratio           | lower 95% CI \> 1                    |
| PRR    | Proportional reporting ratio   | PRR \>= 2, chi-square \>= 4, a \>= 3 |
| BCPNN  | Information component (IC)     | IC lower bound \> 0                  |
| EBGM   | Empirical Bayes geometric mean | EB05 \> 1                            |

## Package layout

    adrReport/
    ├── DESCRIPTION / NAMESPACE       # package metadata
    ├── R/                             # core functions
    │   ├── data-loading.R             # faers_download_ascii, faers_clean_database, load_faers_ascii/parquet
    │   ├── multidb.R                  # Canada Vigilance, JADER, EudraVigilance + pv_* dispatchers
    │   ├── covariates.R               # faers_derive_covariates (dedup + DEMO/OUTC derivation)
    │   ├── matching.R                 # match_drug_names (drugname + prod_ai dictionary matching)
    │   ├── indication-events.R        # flag_indications, read_event_dictionary, flag_event_groups
    │   ├── signal-detection.R         # ROR / PRR / BCPNN / EBGM + FDR q-values + comparator
    │   ├── paper-analyses.R           # event groups, active comparators, sensitivity, calendar, TTO
    │   ├── analysis.R                 # phv_analysis, faers_phv_signal_report
    │   ├── stratify.R                 # stratified counts, stacked bars, stratified signals
    │   ├── plots.R / figures.R        # forest, sensitivity, calendar, TTO, flow, atlas plots
    │   ├── route.R                    # route-of-administration bucketing and stacked bars
    │   ├── bilan_*.R                  # BILAN manuscript figure/table builders
    │   ├── report.R                   # generate_report()
    │   └── dashboard.R                # run_dashboard()
    ├── inst/
    │   ├── shiny/app.R                # the Shiny dashboard
    │   ├── rmd/faers_report.Rmd       # report template
    │   └── extdata/faers_demo.csv     # bundled demo dataset
    ├── man/                           # Rd documentation
    ├── vignettes/                     # usage guide
    ├── tests/                         # unit tests
    └── docs/                          # pkgdown GitHub Pages site

## Notes

- Reports are screening-level signals from spontaneous reports; they
  indicate disproportionality, not causation. Every generated report
  also states, in its own “Limitations and interpretation caveats”
  section:
  - Confidence intervals are **nominal** — model-based, not adjusted for
    report clustering or the non-independence of FAERS reports.
  - This is a **reported-case contrast, not a new-user cohort study** —
    it supports no claim about comparative risk, incidence, or a
    protective effect between the drugs screened.
  - Case-version deduplication does **not** detect the same real-world
    event filed under two different case IDs by independent reporters.
  - `ror_q`/`prr_q` (Benjamini-Hochberg FDR) are a **within-run ranking
    aid**, not a family-wise guarantee across a report’s multiple runs
    (strata, comparators, etc.).
- If you see a `pandoc not found` error, run from RStudio (which bundles
  pandoc) or install pandoc separately.
