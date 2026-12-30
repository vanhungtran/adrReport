# adrReport: Multi-Database Pharmacovigilance ETL, Signal Detection, and Reporting

## Introduction

`adrReport` is a self-contained multi-database pharmacovigilance package
for FDA FAERS, Canada Vigilance (CVARD), Japan PMDA JADER, and EMA
EudraVigilance, with an interactive Shiny dashboard and automatic HTML
report generation. Given a **disease** (MedDRA preferred term or
clinical event group), a set of **drugs**, and an analysis **period**,
it downloads or loads spontaneous-report data and runs
disproportionality signal detection (ROR, PRR, BCPNN, EBGM), optionally
stratified by covariates, screened against an active comparator, and
recoded through a drug-name dictionary so brand names and active
ingredients count toward their generic.

## Data

### Loading data

[`faers_load_data()`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
uses, in order:

1.  pre-parsed Parquet tables
    ([`load_faers_parquet()`](https://vanhungtran.github.io/adrReport/reference/load_faers_parquet.md)),
2.  local FDA FAERS ASCII zips (`faers_ascii_YYYYqN.zip`, with optional
    `download = TRUE`), or
3.  the bundled demo dataset.

For real-data strategies,
[`faers_derive_covariates()`](https://vanhungtran.github.io/adrReport/reference/faers_derive_covariates.md)
runs automatically: it deduplicates FAERS case versions (keeping the
latest `caseversion` per `caseid`) and derives
`sex`/`age_group`/`region`/`reporter_type`/`severity`/ `outcome` from
raw DEMO/OUTC tables. Set `derive_covariates = FALSE` on
[`faers_load_data()`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
/
[`load_faers_ascii()`](https://vanhungtran.github.io/adrReport/reference/load_faers_ascii.md)
to skip this.

``` r

demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
d <- read.csv(demo, stringsAsFactors = FALSE)
head(d)
##   primaryid seq role_cod      drugname             drug_category   route
## 1         1   1       PS    cetirizine            Antihistamines Unknown
## 2         1   1       PS    dabigatran            Anticoagulants    Oral
## 3         2   1       PS    vancomycin               Antibiotics    Oral
## 4         3   1       PS  lansoprazole    Proton pump inhibitors Unknown
## 5         3   1       PS mycophenolate DMARDs/Immunosuppressants Unknown
## 6         4   1       PS     bupropion           Antidepressants    Oral
##              pt      indi_pt age age_group    sex    severity         outcome
## 1   Neutropenia     Migraine   3      0-17 Female Non-serious Hospitalization
## 2   Neutropenia     Migraine   3      0-17 Female Non-serious Hospitalization
## 3 Renal failure    Infection   1      0-17 Female     Serious Hospitalization
## 4     Dizziness Hypertension  54     45-64 Female     Serious           Other
## 5     Dizziness Hypertension  54     45-64 Female     Serious           Other
## 6      Headache Hypertension  23     18-44   Male     Serious      Disability
##     region reporter_type year quarter
## 1   Europe     Physician 2021      q4
## 2   Europe     Physician 2020      q3
## 3 Americas     Physician 2020      q2
## 4     Asia     Physician 2021      q1
## 5     Asia     Physician 2020      q2
## 6     Asia    Pharmacist 2022      q2
```

### Live data

``` r

faers_load_data(year = 2020:2022, quarters = c("q1", "q2", "q3", "q4"),
                dir = "~/faers_data")
```

## Analysis

### Single call

``` r

res <- phv_analysis(
  disease = "Atopic dermatitis",
  drugs   = c("dupilumab", "tralokinumab", "upadacitinib", "abrocitinib"),
  data    = d
)
res$signals[, c("drug", "event", "a", "ror", "prr", "ebgm", "signal")]
##            drug             event  a       ror       prr     ebgm signal
## a     dupilumab atopic dermatitis 22 16.429823 12.239007 7.335172   TRUE
## a1 tralokinumab atopic dermatitis 10  6.655348  5.869883 3.602067   TRUE
## a2 upadacitinib atopic dermatitis 14  9.075103  7.644072 4.746552   TRUE
## a3  abrocitinib atopic dermatitis  8  6.290064  5.584722 3.226450   TRUE
```

### Plotting

``` r

phv_report_ggplot(res$signals, "ror", title = "Reporting Odds Ratio (ROR)")
```

![](adrReport_files/figure-html/plots-1.png)

### Dictionary-based drug-name matching

Real FAERS `drugname` values are messy free text - brand names, dose
strings, manufacturer names - so an exact-string match under-counts a
drug reported under anything but its bare generic name.
[`match_drug_names()`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)
optionally recodes names through a small dictionary of brand/synonym
variants;
[`drug_dictionary_template()`](https://vanhungtran.github.io/adrReport/reference/drug_dictionary_template.md)
returns an empty, correctly-shaped skeleton to fill in.

``` r

dict <- data.frame(
  generic = c("dupilumab", "tralokinumab"),
  variant = c("dupixent", "adbry"),
  stringsAsFactors = FALSE
)
match_drug_names(c("DUPIXENT 300MG/2ML SYRINGE", "aspirin"), dict)
## [1] "dupilumab" "aspirin"
```

Pass it to
[`phv_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)/[`signal_detection()`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
via `drug_dictionary = dict`. With no dictionary supplied (the default),
matching is unchanged from a plain `tolower(trimws())` comparison.

### Active comparator

By default, every drug is screened against the whole loaded database.
Naming a `comparator` instead compares it against a specific
background - here, the JAK inhibitors already present in the demo data
are used as the comparator for the interleukin inhibitor dupilumab (an
active-comparator design; the target drug is always folded into its own
background):

``` r

res_cmp <- phv_analysis(
  disease = "Atopic dermatitis",
  drugs = "dupilumab",
  data = d,
  comparator = c("upadacitinib", "abrocitinib")
)
res_cmp$n_cases_comparator
## [1] 154
res_cmp$signals[, c("drug", "event", "a", "ror", "ror_lower", "ror_upper", "ror_q", "signal")]
##        drug             event  a      ror ror_lower ror_upper     ror_q signal
## a dupilumab atopic dermatitis 22 1.983051  1.016047  3.870383 0.0447859   TRUE
```

`comparator` also accepts an arbitrary logical vector the length of the
data - for example, restricting to reports with a specific indication -
covering anything the character-vector form above doesn’t:

``` r

is_pain <- tolower(trimws(d$indi_pt)) == "pain"
res_ind <- phv_analysis("Atopic dermatitis", "dupilumab", data = d,
                        comparator = is_pain)
res_ind$n_cases_comparator
## [1] 380
```

### Route-of-administration mix

[`phv_route_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_route_ggplot.md)
draws 100% stacked bars of case-level route composition (Oral /
Subcutaneous / IV–IM / Local / Missing). Choose a single drug, a
[`drug_catalog()`](https://vanhungtran.github.io/adrReport/reference/drug_catalog.md)
category, or any subset:

``` r

phv_route_ggplot(d, category = "JAK inhibitors")
```

![](adrReport_files/figure-html/route-mix-1.png)

``` r

phv_route_counts(d, drugs = c("dupilumab", "methotrexate"))[,
  c("drug", "bucket", "n", "pct")]
##            drug          bucket  n      pct
## 1  methotrexate            Oral 13 37.14286
## 2  methotrexate    Subcutaneous  6 17.14286
## 3  methotrexate           IV/IM  5 14.28571
## 4  methotrexate           Local  0  0.00000
## 5  methotrexate Missing/unknown 11 31.42857
## 6     dupilumab            Oral  0  0.00000
## 7     dupilumab    Subcutaneous 42 75.00000
## 8     dupilumab           IV/IM  0  0.00000
## 9     dupilumab           Local  0  0.00000
## 10    dupilumab Missing/unknown 14 25.00000
```

### Multiplicity: `ror_q` / `prr_q`

[`signal_detection()`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
(and everything built on it) adds Benjamini-Hochberg q-values across the
drug-event pairs screened in a single call. These rank pairs for
follow-up; they do not turn the nominal, non-independent-report
confidence intervals into a population-inference guarantee, and one
call’s q-values do not bound the error rate across a report’s *other*
runs (other strata, other comparators). Every report from
[`generate_report()`](https://vanhungtran.github.io/adrReport/reference/generate_report.md)
states this, along with three other caveats, in its own “Limitations and
interpretation caveats” section.

### Exploring all built-in options

Use
[`pv_list_options()`](https://vanhungtran.github.io/adrReport/reference/pv_list_options.md)
to inspect every database, adverse event domain, drug category, generic
drug name, covariate, role code, route bucket, sensitivity mode, ROR
background mode, and adjustment method supported by `adrReport`:

``` r

opts <- pv_list_options()
names(opts)
##  [1] "databases"          "ae_domains"         "ae_catalog"        
##  [4] "drug_categories"    "drug_names"         "drug_catalog"      
##  [7] "methods"            "covariates"         "role_codes"        
## [10] "routes"             "sensitivity_modes"  "adjustment_methods"
## [13] "ror_modes"
opts$databases
##                 FDA FAERS  Canada Vigilance (CVARD)          Japan PMDA JADER 
##                   "faers"                  "canada"                   "jader" 
## Europe EMA EudraVigilance 
##          "eudravigilance"
head(opts$ae_domains, 8)
##            Acne / folliculitis                 Cardiovascular 
##                         "acne"               "cardiovascular" 
##                   Dermatologic               Gastrointestinal 
##                 "dermatologic"             "gastrointestinal" 
##                    Hematologic                 Hepatic injury 
##                  "hematologic"                      "hepatic" 
##  Herpesvirus / viral infection Hypersensitivity / anaphylaxis 
##                  "herpesvirus"             "hypersensitivity"
head(opts$drug_categories, 8)
## [1] "Analgesics"         "Anti-TNF biologics" "Antibiotics"       
## [4] "Anticoagulants"     "Anticonvulsants"    "Antidepressants"   
## [7] "Antidiabetics"      "Antihistamines"
drug_names("JAK inhibitors")
## [1] "upadacitinib" "abrocitinib"  "tofacitinib"  "baricitinib"  "ruxolitinib" 
## [6] "filgotinib"
```

### Classical (all-drugs) vs. active-comparator ROR

`adrReport` analyzes disproportionality under two complementary
backgrounds:

1.  **Classical ROR (`ror_mode = "classical"`)**: compares each target
    drug against all other drugs in each database.
2.  **Active-comparator ROR (`ror_mode = "comparator"`)**: compares each
    target drug against a selected comparator drug or therapeutic class,
    reducing confounding by indication.
3.  **Both (`ror_mode = "both"`)**: computes both side-by-side via
    [`compare_ror_modes()`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)
    so you can check whether a signal holds under an active comparator.

``` r

cmp_modes <- compare_ror_modes(
  d,
  drugs = c("aspirin", "ibuprofen", "warfarin"),
  events = "Gastrointestinal haemorrhage",
  comparator = c("atorvastatin", "metformin"),
  mode = "both"
)
cmp_modes[, c("ror_mode", "drug", "a", "ror", "ror_lower", "ror_upper", "signal")]
##                ror_mode      drug  a       ror  ror_lower ror_upper signal
## 1 Classical (all drugs)   aspirin 13  9.393704  5.0011224 17.644373   TRUE
## 2 Classical (all drugs) ibuprofen 11  9.864899  4.9616194 19.613804   TRUE
## 3 Classical (all drugs)  warfarin 17 19.424313 10.5273630 35.840309   TRUE
## 4     Active comparator   aspirin 13  1.826523  0.8853787  3.768091  FALSE
## 5     Active comparator ibuprofen 11  1.898148  0.8798965  4.094761  FALSE
## 6     Active comparator  warfarin 17  4.602810  2.2397318  9.459105   TRUE
phv_ror_modes_ggplot(cmp_modes, metric = "ror")
```

![](adrReport_files/figure-html/ror-modes-live-1.png)

### Baseline covariate description (Table 1) and covariate adjustment

[`phv_describe_covariates()`](https://vanhungtran.github.io/adrReport/reference/phv_describe_covariates.md)
builds a case-level baseline Table 1 grouped by drug, drug category,
database (`source_db`), or any covariate.
[`adjusted_signal_detection()`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md)
then estimates crude vs. covariate-adjusted ROR using either
multivariable logistic regression (`method = "logistic"`) or
Mantel-Haenszel stratification (`method = "mh"`):

``` r

t1 <- phv_describe_covariates(d, group_by = "drug",
                              drugs = c("aspirin", "ibuprofen"))
head(t1$table1, 10)
##    covariate        level          aspirin        ibuprofen
## 1  Cases (N)        Total               47               36
## 2        age Median (IQR) 41.0 (26.5-64.5) 62.0 (36.0-77.5)
## 3        sex       Female       27 (57.4%)       20 (55.6%)
## 4        sex         Male       20 (42.6%)       16 (44.4%)
## 5  age_group         0-17        9 (19.1%)        5 (13.9%)
## 6  age_group        18-44       15 (31.9%)        8 (22.2%)
## 7  age_group        45-64       11 (23.4%)        7 (19.4%)
## 8  age_group        65-74        5 (10.6%)        4 (11.1%)
## 9  age_group          75+        7 (14.9%)       12 (33.3%)
## 10  severity  Non-serious       16 (34.0%)       14 (38.9%)

adj <- adjusted_signal_detection(
  d,
  drugs = c("aspirin", "ibuprofen", "warfarin"),
  events = "Gastrointestinal haemorrhage",
  adjust_by = c("sex", "age_group"),
  method = "logistic"
)
adj[, c("drug", "a", "crude_ror", "adj_ror", "adj_lower", "adj_upper", "adj_p", "adjusted_for")]
##        drug  a crude_ror   adj_ror adj_lower adj_upper        adj_p
## 1   aspirin 13   9.89956  9.988458  5.146773  19.38482 1.024578e-11
## 2 ibuprofen 11  11.26577 11.575753  5.559857  24.10099 5.941061e-11
## 3  warfarin 17  21.61938 21.992211 11.270448  42.91376 1.284963e-19
##     adjusted_for
## 1 sex, age_group
## 2 sex, age_group
## 3 sex, age_group
phv_adjusted_ggplot(adj)
```

![](adrReport_files/figure-html/cov-desc-adj-1.png)

### Selecting one, several, or all databases

Use
[`pv_databases()`](https://vanhungtran.github.io/adrReport/reference/pv_databases.md)
and
[`pv_load_databases()`](https://vanhungtran.github.io/adrReport/reference/pv_load_databases.md)
(or `databases = "all"` in
[`phv_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
/
[`generate_report()`](https://vanhungtran.github.io/adrReport/reference/generate_report.md))
to run and compare signals across any subset of **FDA FAERS**, **Canada
Vigilance (CVARD)**, **Japan PMDA JADER**, and **EMA EudraVigilance**:

``` r

pv_databases()
##                 FDA FAERS  Canada Vigilance (CVARD)          Japan PMDA JADER 
##                   "faers"                  "canada"                   "jader" 
## Europe EMA EudraVigilance 
##          "eudravigilance"

res_all <- phv_analysis(
  disease = "Gastrointestinal haemorrhage",
  drugs = c("aspirin", "ibuprofen", "warfarin"),
  databases = "all",
  year = 2021
)
res_all$cross_database$concordance
##        drug                        event n_databases n_signaling
## 1   aspirin gastrointestinal haemorrhage           4           0
## 2 ibuprofen gastrointestinal haemorrhage           4           0
## 3  warfarin gastrointestinal haemorrhage           4           3
##   databases_signaling concordance median_ror
## 1                None        None         NA
## 2                None        None         NA
## 3 FAERS, CVARD, JADER     Partial      25.81
phv_crossdb_ggplot(res_all$cross_database, metric = "ror")
```

![](adrReport_files/figure-html/crossdb-live-1.png)

``` r

phv_crossdb_heatmap_ggplot(res_all$cross_database, metric = "ror")
```

![](adrReport_files/figure-html/crossdb-live-2.png)

``` r

phv_concordance_ggplot(res_all$cross_database)
```

![](adrReport_files/figure-html/crossdb-live-3.png)

### Full publication plot gallery (`phv_plot_gallery()`)

[`phv_plot_gallery()`](https://vanhungtran.github.io/adrReport/reference/phv_plot_gallery.md)
builds every applicable figure for a
[`phv_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
result in one call (up to 23 distinct plot types). Below is a complete
visual tour across every plot family in `adrReport`:

``` r

# 1. Cohort selection flow & cumulative reporting timeline
phv_flow_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"),
                disease = "Gastrointestinal haemorrhage")
```

![](adrReport_files/figure-html/gallery-demo-1.png)

``` r

phv_cumulative_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"))
```

![](adrReport_files/figure-html/gallery-demo-2.png)

``` r


# 2. Case counts & top reported adverse events
phv_count_ggplot(res_all$summary, disease = "Gastrointestinal haemorrhage")
```

![](adrReport_files/figure-html/gallery-demo-3.png)

``` r

phv_top_events_bar_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"), n = 10)
```

![](adrReport_files/figure-html/gallery-demo-4.png)

``` r

phv_event_mix_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"), n_events = 8)
```

![](adrReport_files/figure-html/gallery-demo-5.png)

``` r

phv_bubble_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"), n_events = 8)
```

![](adrReport_files/figure-html/gallery-demo-6.png)

``` r


# 3. Baseline demographics, seriousness, geographic region, world map & route mix
phv_sex_age_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"))
```

![](adrReport_files/figure-html/gallery-demo-7.png)

``` r

phv_seriousness_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"))
```

![](adrReport_files/figure-html/gallery-demo-8.png)

``` r

phv_region_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"))
```

![](adrReport_files/figure-html/gallery-demo-9.png)

``` r

if (requireNamespace("maps", quietly = TRUE)) {
  ctry_demo <- data.frame(
    primaryid = as.character(seq_len(2000)),
    drugname = rep("dupilumab", 2000),
    reporter_country = c(
      rep("US", 900), rep("CA", 220), rep("JP", 180), rep("DE", 140),
      rep("GB", 120), rep("FR", 100), rep("CN", 90), rep("AU", 60),
      rep("IT", 50), rep("ES", 40), rep("BR", 35), rep("KR", 25),
      rep("NL", 15), rep("CH", 10), rep("MX", 8), rep("IN", 5), rep("SE", 2)
    ),
    stringsAsFactors = FALSE
  )
  phv_geo_map_ggplot(ctry_demo)
}
```

![](adrReport_files/figure-html/gallery-demo-10.png)

``` r


# 4. Drug x adverse event domain atlas & volcano plot
res_dom <- phv_analysis(
  ae_domain = c("gastrointestinal", "cardiovascular", "hematologic", "neurologic"),
  drugs = c("aspirin", "ibuprofen", "warfarin", "clopidogrel"),
  data = d
)
phv_class_domain_heatmap_ggplot(res_dom$group_signals, metric = "ror")
```

![](adrReport_files/figure-html/gallery-demo-11.png)

``` r

phv_volcano_ggplot(res_dom$group_signals, metric = "ror")
```

![](adrReport_files/figure-html/gallery-demo-12.png)

``` r


# 5. Paired classical vs. active-comparator heatmap & adjustment-shift dumbbell
phv_paired_heatmap_ggplot(cmp_modes, metric = "ror")
```

![](adrReport_files/figure-html/gallery-demo-13.png)

``` r

phv_adjustment_shift_ggplot(adj)
```

![](adrReport_files/figure-html/gallery-demo-14.png)

``` r


# 6. Calendar-year trajectory
cal <- calendar_year_signals(d, c("aspirin", "ibuprofen", "warfarin"),
                             "Gastrointestinal haemorrhage", min_cases = 2)
if (nrow(cal) > 0 && length(unique(cal$report_year)) > 1) {
  phv_calendar_ggplot(cal, metric = "ror", warning_date = "2021-09-01")
}
```

![](adrReport_files/figure-html/gallery-demo-15.png)

``` r


# 7. Stratified ROR forest (by severity)
ss_sev <- stratified_signal(d, c("aspirin", "ibuprofen", "warfarin"),
                            "Gastrointestinal haemorrhage", "severity", min_cases = 2)
phv_stratum_forest_ggplot(ss_sev, "ror", title = "Stratified ROR by severity")
```

![](adrReport_files/figure-html/gallery-demo-16.png)

``` r


# 8. Time-to-onset (buckets, boxplot, and BCPNN IC + TTO paired composite)
d_tto <- d[d$drugname %in% c("aspirin", "ibuprofen", "warfarin"), , drop = FALSE]
d_tto$start_dt <- "20210101"
d_tto$event_dt <- rep(c("20210115", "20210220", "20210610", "20220315"),
                      length.out = nrow(d_tto))
tto_demo <- compute_time_to_onset(d_tto, drugs = c("aspirin", "ibuprofen", "warfarin"))
phv_tto_ggplot(tto_demo, type = "buckets")
```

![](adrReport_files/figure-html/gallery-demo-17.png)

``` r

phv_tto_ggplot(tto_demo, type = "boxplot")
```

![](adrReport_files/figure-html/gallery-demo-18.png)

``` r

phv_bcpnn_tto_ggplot(res_all$signals, tto_demo)
```

![](adrReport_files/figure-html/gallery-demo-19.png)

``` r


# 9. Publication-grade multi-metric forest, bubble matrix, circular atlas & resolution bars
phv_multimetric_forest_ggplot(res_dom$group_signals)
```

![](adrReport_files/figure-html/gallery-demo-20.png)

``` r

phv_bubble_matrix_ggplot(res_dom$group_signals)
```

![](adrReport_files/figure-html/gallery-demo-21.png)

``` r

phv_circular_atlas_ggplot(res_dom$group_signals)
```

![](adrReport_files/figure-html/gallery-demo-22.png)

``` r

res_df <- data.frame(
  label = c("aspirin", "ibuprofen", "warfarin", "clopidogrel", "dupilumab"),
  before = c(68, 61, 54, 49, 42),
  after  = c(18, 22, 15, 19, 9),
  stringsAsFactors = FALSE
)
phv_resolution_bar_ggplot(res_df)
```

![](adrReport_files/figure-html/gallery-demo-23.png)

``` r


# 10. 2x2 executive summary composite
phv_summary_composite_ggplot(res_all)
```

![](adrReport_files/figure-html/gallery-demo-24.png)

``` r

# Multi-panel baseline characteristics dashboard (6 panels)
phv_baseline_dashboard_ggplot(d, drugs = c("aspirin", "ibuprofen", "warfarin"))
```

![](adrReport_files/figure-html/baseline-dashboard-demo-1.png)

``` r

# 11. Four-database study design flow, 2x2 ROR grid & agreement composite
phv_fourdb_design_ggplot(data = res_all$data)
```

![](adrReport_files/figure-html/multidb-paper-figs-1.png)

``` r

phv_fourdb_heatmap_grid_ggplot(res_all$cross_database)
```

![](adrReport_files/figure-html/multidb-paper-figs-2.png)

``` r

phv_fourdb_agreement_ggplot(res_all$cross_database, ref_db = "FAERS")
```

![](adrReport_files/figure-html/multidb-paper-figs-3.png)

``` r


# 12. Dual-value two-contrast heatmap (active comparator vs. classical) & domain forest grid
phv_two_contrasts_heatmap_ggplot(cmp_modes)
```

![](adrReport_files/figure-html/multidb-paper-figs-4.png)

``` r

phv_domain_forest_grid_ggplot(res_dom$group_signals)
```

![](adrReport_files/figure-html/multidb-paper-figs-5.png)

``` r


# 13. Route-contamination gradient & domain-conditional local-route fraction heatmap
rc_df <- data.frame(
  drug = c("pimecrolimus", "tacrolimus", "cyclosporine", "dupilumab", "baricitinib", "upadacitinib"),
  local_fraction = c(0.95, 0.28, 0.14, 0.01, 0.02, 0.01),
  ror_ratio = c(0.45, 0.88, 1.04, 1.01, 0.99, 1.00),
  group = c("Local-only", "Dual-formulation", "Dual-formulation",
            "Systemic-only", "Systemic-only", "Systemic-only"),
  stringsAsFactors = FALSE
)
phv_route_contamination_ggplot(rc_df)
```

![](adrReport_files/figure-html/multidb-paper-figs-6.png)

``` r


d_route <- d
d_route$route <- rep(c("ORAL", "TOPICAL", "SUBCUTANEOUS", "OPHTHALMIC", "ORAL"),
                     length.out = nrow(d_route))
phv_local_fraction_heatmap_ggplot(
  d_route,
  drugs = c("aspirin", "ibuprofen", "warfarin", "clopidogrel"),
  event_groups = ae_domain_terms(c("gastrointestinal", "cardiovascular", "hematologic", "neurologic"))
)
```

![](adrReport_files/figure-html/multidb-paper-figs-7.png)

### Multi-database download and cleaning

`adrReport` supports downloading, cleaning, and harmonizing four major
spontaneous-reporting databases into the same case-level schema:

``` r

# FDA FAERS: download quarterly ASCII zips, remove FDA deleted cases,
# deduplicate across quarters, and write Parquet tables
pv_download_database("faers", dir = "./faers_raw", year = 2023:2024)
pv_clean_database("faers", year = 2023:2024,
                  raw_dir = "./faers_raw", out_dir = "./faers_clean")
d_faers <- load_faers_parquet("./faers_clean")

# Canada Vigilance (Health Canada CVARD)
pv_download_database("canada", dir = "./canada_raw")
d_canada <- pv_clean_database("canada", path = "./canada_raw/extract_extrait.zip")

# Japan PMDA JADER (manual terms/CAPTCHA gate -> clean local release)
pv_download_database("jader", dir = "./jader_raw")
d_jader <- pv_clean_database("jader", path = "./jader_raw")

# Europe EMA EudraVigilance (Level 1 CSV exports -> clean local directory)
pv_download_database("eudravigilance", dir = "./ev_raw")
d_ev <- pv_clean_database("eudravigilance", path = "./ev_raw")
```

### Clinical event groups, sensitivity, and temporal trends

Beyond single preferred terms,
[`signal_detection_groups()`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)
screens curated clinical event domains,
[`phv_sensitivity_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md)
checks signal stability across severity/outcome/indication/role
definitions, and
[`calendar_year_signals()`](https://vanhungtran.github.io/adrReport/reference/calendar_year_signals.md)
/
[`warning_period_signals()`](https://vanhungtran.github.io/adrReport/reference/warning_period_signals.md)
track reporting over time:

``` r

sens <- phv_sensitivity_analysis(
  d,
  drugs = c("dupilumab", "upadacitinib", "abrocitinib"),
  disease = "Atopic dermatitis",
  min_cases = 3
)
head(sens[, c("sensitivity", "drug", "a", "ror", "ror_lower", "ror_upper", "signal")])
##    sensitivity         drug  a       ror ror_lower ror_upper signal
## 1      primary    dupilumab 22 16.429823  9.849615  27.40605   TRUE
## 2      primary upadacitinib 14  9.075103  5.002879  16.46202   TRUE
## 3      primary  abrocitinib  8  6.290064  2.947520  13.42312   TRUE
## 4 serious_only    dupilumab 14 17.910296  9.388890  34.16577   TRUE
## 5 serious_only upadacitinib  8  8.509014  3.901411  18.55824   TRUE
## 6 serious_only  abrocitinib  4  4.964904  1.734157  14.21455   TRUE
phv_sensitivity_ggplot(sens, metric = "ror")
```

![](adrReport_files/figure-html/paper-modules-1.png)

``` r

phv_cascade_ggplot(sens)
```

![](adrReport_files/figure-html/paper-modules-2.png)

## Report generation

``` r

generate_report(
  disease = "Atopic dermatitis",
  drugs   = c("dupilumab", "tralokinumab"),
  data    = d,
  output_dir = "reports"
)
```

## Dashboard

Launch the interactive dashboard with:

``` r

run_dashboard()
```

## Session info

``` r

sessionInfo()
## R version 4.6.1 (2026-06-24 ucrt)
## Platform: x86_64-w64-mingw32/x64
## Running under: Windows 11 x64 (build 26300)
## 
## Matrix products: default
##   LAPACK version 3.12.1
## 
## locale:
## [1] LC_COLLATE=English_Switzerland.utf8  LC_CTYPE=English_Switzerland.utf8   
## [3] LC_MONETARY=English_Switzerland.utf8 LC_NUMERIC=C                        
## [5] LC_TIME=English_Switzerland.utf8    
## 
## time zone: Europe/Zurich
## tzcode source: internal
## 
## attached base packages:
## [1] stats     graphics  grDevices utils     datasets  methods   base     
## 
## other attached packages:
## [1] adrReport_0.2.0
## 
## loaded via a namespace (and not attached):
##  [1] gtable_0.3.6       jsonlite_2.0.0     dplyr_1.2.1        compiler_4.6.1    
##  [5] maps_3.4.3         tidyselect_1.2.1   stringr_1.6.0      tidyr_1.3.2       
##  [9] jquerylib_0.1.4    systemfonts_1.3.2  scales_1.4.0       textshaping_1.0.5 
## [13] yaml_2.3.12        fastmap_1.2.0      ggplot2_4.0.3      R6_2.6.1          
## [17] patchwork_1.3.2    labeling_0.4.3     generics_0.1.4     knitr_1.51        
## [21] htmlwidgets_1.6.4  tibble_3.3.1       desc_1.4.3         bslib_0.12.0      
## [25] pillar_1.11.1      RColorBrewer_1.1-3 rlang_1.3.0        stringi_1.8.9     
## [29] cachem_1.1.0       xfun_0.60          fs_2.1.0           sass_0.4.10       
## [33] S7_0.2.2           otel_0.2.0         cli_3.6.6          pkgdown_2.2.1     
## [37] withr_3.0.3        magrittr_2.0.5     digest_0.6.39      grid_4.6.1        
## [41] lifecycle_1.0.5    vctrs_0.7.3        evaluate_1.0.5     glue_1.8.1        
## [45] farver_2.1.2       ragg_1.5.2         purrr_1.2.2        rmarkdown_2.31    
## [49] tools_4.6.1        pkgconfig_2.0.3    htmltools_0.5.9
```
