# faersReport

Automated pharmacovigilance reports and dashboard for **FDA FAERS** and
multi-database spontaneous reporting (**Canada Vigilance**, **Japan PMDA
JADER**, and **Europe EMA EudraVigilance**), built on top of the
Bioconductor [`faers`](https://github.com/WangLabCSU/faers) framework.

`faersReport` turns pharmacovigilance analysis into a reproducible
pipeline: download and clean raw databases, canonicalize drug names,
restrict by indication or clinical event groups, run disproportionality
signal detection (ROR, PRR, BCPNN, EBGM), sensitivity analyses,
temporal/warning-period trends, and time-to-onset, and render an
automatic HTML report or launch the Shiny dashboard.

## Key features

- **Multi-database download & cleaning** — direct downloaders and
  harmonized cleaners for **FDA FAERS**
  ([`faers_download_ascii()`](https://vanhungtran.github.io/faersReport/reference/faers_download_ascii.md),
  [`faers_clean_database()`](https://vanhungtran.github.io/faersReport/reference/faers_clean_database.md),
  [`load_faers_parquet()`](https://vanhungtran.github.io/faersReport/reference/load_faers_parquet.md)),
  **Canada Vigilance**
  ([`canada_download()`](https://vanhungtran.github.io/faersReport/reference/canada_download.md),
  [`canada_clean_database()`](https://vanhungtran.github.io/faersReport/reference/canada_clean_database.md)),
  **Japan PMDA JADER**
  ([`jader_download_instructions()`](https://vanhungtran.github.io/faersReport/reference/jader_download_instructions.md),
  [`jader_clean_database()`](https://vanhungtran.github.io/faersReport/reference/jader_clean_database.md)),
  and **EMA EudraVigilance**
  ([`eudravigilance_download_instructions()`](https://vanhungtran.github.io/faersReport/reference/eudravigilance_download_instructions.md),
  [`eudravigilance_clean_database()`](https://vanhungtran.github.io/faersReport/reference/eudravigilance_clean_database.md)),
  plus unified dispatchers
  [`pv_download_database()`](https://vanhungtran.github.io/faersReport/reference/pv_download_database.md)
  and
  [`pv_clean_database()`](https://vanhungtran.github.io/faersReport/reference/pv_clean_database.md).
- **Flexible data loading** — loads pre-parsed Parquet tables,
  Bioconductor `faers`, local FDA FAERS ASCII zips (with optional
  `download = TRUE`), or the bundled demo dataset so everything always
  runs.
- **Real-data covariates & deduplication** —
  [`faers_clean_database()`](https://vanhungtran.github.io/faersReport/reference/faers_clean_database.md)
  removes FDA-deleted case IDs (`*dele*.txt`), deduplicates case
  versions (`caseid` -\> latest
  `caseversion`/`fda_dt`/`init_fda_dt`/`primaryid`), and
  [`faers_derive_covariates()`](https://vanhungtran.github.io/faersReport/reference/faers_derive_covariates.md)
  derives `sex`/`age_group`/`region`/
  `reporter_type`/`severity`/`outcome` from raw DEMO/OUTC tables.
- **Drug-name & active-ingredient matching** —
  [`match_drug_names()`](https://vanhungtran.github.io/faersReport/reference/match_drug_names.md)
  recodes messy free-text `drugname` (and optional `prod_ai`) to
  canonical generics via a brand/synonym dictionary.
- **Indication restriction & clinical event groups** —
  [`flag_indications()`](https://vanhungtran.github.io/faersReport/reference/flag_indications.md)
  supports strict/expanded indications with word-order-free matching and
  exclusions;
  [`read_event_dictionary()`](https://vanhungtran.github.io/faersReport/reference/read_event_dictionary.md)
  and
  [`flag_event_groups()`](https://vanhungtran.github.io/faersReport/reference/flag_event_groups.md)
  group MedDRA preferred terms into clinical safety domains;
  [`exclude_multi_target_cases()`](https://vanhungtran.github.io/faersReport/reference/exclude_multi_target_cases.md)
  enforces clean single-agent exposures.
- **Drug catalogue with therapeutic categories** — 130+ drugs grouped
  into 25 categories (NSAIDs, statins, anticoagulants, biologics, JAK
  inhibitors, checkpoint inhibitors, …).
- **Disproportionality & paper-grade analyses** — ROR, PRR (+
  chi-square), BCPNN (IC), and EBGM with 95% CIs and BH FDR q-values
  ([`signal_detection()`](https://vanhungtran.github.io/faersReport/reference/signal_detection.md),
  [`signal_detection_groups()`](https://vanhungtran.github.io/faersReport/reference/signal_detection_groups.md)),
  structured active-comparator contrasts
  ([`active_comparator_signals()`](https://vanhungtran.github.io/faersReport/reference/active_comparator_signals.md)),
  sensitivity analyses
  ([`phv_sensitivity_analysis()`](https://vanhungtran.github.io/faersReport/reference/phv_sensitivity_analysis.md)),
  calendar-year and pre/post regulatory warning-period trends
  ([`calendar_year_signals()`](https://vanhungtran.github.io/faersReport/reference/calendar_year_signals.md),
  [`warning_period_signals()`](https://vanhungtran.github.io/faersReport/reference/warning_period_signals.md)),
  and exact calendar-day time-to-onset
  ([`compute_time_to_onset()`](https://vanhungtran.github.io/faersReport/reference/compute_time_to_onset.md)).
- **Stratification & route-of-administration mix** —
  covariate-stratified counts and signals
  ([`phv_stratified_counts()`](https://vanhungtran.github.io/faersReport/reference/phv_stratified_counts.md),
  [`stratified_signal()`](https://vanhungtran.github.io/faersReport/reference/stratified_signal.md))
  and case-level route composition
  ([`phv_route_counts()`](https://vanhungtran.github.io/faersReport/reference/phv_route_counts.md),
  [`phv_route_ggplot()`](https://vanhungtran.github.io/faersReport/reference/phv_route_ggplot.md)).
- **BILAN manuscript figures** — `generate_bilan_figures(bilan_root)`
  regenerates manuscript figures and tables from an ideaB results pack.
- **Interactive dashboard & automatic HTML reports** —
  [`run_dashboard()`](https://vanhungtran.github.io/faersReport/reference/run_dashboard.md)
  Shiny app and
  [`generate_report()`](https://vanhungtran.github.io/faersReport/reference/generate_report.md)
  parameterised R Markdown report covering primary signals, event
  groups, active comparators, sensitivity analyses, calendar/warning
  trends, and time-to-onset.

## Installation

``` r

# install from GitHub
install.packages("devtools")
devtools::install_github("vanhungtran/faersReport")
```

Optionally install the underlying Bioconductor `faers` package:

``` r

if (!requireNamespace("BiocManager", quietly = TRUE))
  install.packages("BiocManager")
BiocManager::install("faers")
```

## Quick start

``` r

library(faersReport)

# 1) Launch the interactive dashboard
run_dashboard()

# 2) Or generate a report directly (uses the bundled demo data if no live data)
generate_report(
  disease = "Gastrointestinal haemorrhage",
  drugs   = c("aspirin", "ibuprofen", "warfarin", "clopidogrel"),
  output_dir = "reports",
  author     = "Your Name"
)
```

## Downloading and cleaning databases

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

demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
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
[`faers_load_data()`](https://vanhungtran.github.io/faersReport/reference/faers_load_data.md)
/
[`generate_report()`](https://vanhungtran.github.io/faersReport/reference/generate_report.md)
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

    faersReport/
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
