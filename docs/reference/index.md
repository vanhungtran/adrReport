# Package index

## Package overview

- [`adrReport-package`](https://vanhungtran.github.io/adrReport/reference/adrReport-package.md)
  [`adrReport`](https://vanhungtran.github.io/adrReport/reference/adrReport-package.md)
  : adrReport: Multi-Database Pharmacovigilance ETL, Signal Detection,
  and Reporting

## Report generation & dashboard

The main entry points - render an HTML report or launch the Shiny app.

- [`generate_report()`](https://vanhungtran.github.io/adrReport/reference/generate_report.md)
  : Generate an automatic pharmacovigilance report
- [`run_dashboard()`](https://vanhungtran.github.io/adrReport/reference/run_dashboard.md)
  : Launch the FAERS Pharmacovigilance Dashboard

## Analysis

High-level orchestration combining data loading, matching, and signal
detection.

- [`phv_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_analysis.md)
  : Run a full pharmacovigilance analysis for a disease and set of drugs
- [`faers_phv_signal_report()`](https://vanhungtran.github.io/adrReport/reference/faers_phv_signal_report.md)
  : Produce a formatted signal table for a report

## Signal detection

Disproportionality methods (ROR, PRR, BCPNN, EBGM), clinical event
groups, active comparators, sensitivity, temporal, and time-to-onset
analyses.

- [`signal_detection()`](https://vanhungtran.github.io/adrReport/reference/signal_detection.md)
  : Run disproportionality signal detection for a set of drug-event
  pairs
- [`signal_detection_groups()`](https://vanhungtran.github.io/adrReport/reference/signal_detection_groups.md)
  : Case-level signal detection across clinical event groups (safety
  domains)
- [`active_comparator_signals()`](https://vanhungtran.github.io/adrReport/reference/active_comparator_signals.md)
  : Structured active-comparator disproportionality analysis
- [`compare_ror_modes()`](https://vanhungtran.github.io/adrReport/reference/compare_ror_modes.md)
  : Compare classical (all-drugs) and active-comparator ROR analyses
- [`phv_sensitivity_analysis()`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_analysis.md)
  : Structured pharmacovigilance sensitivity analyses
- [`calendar_year_signals()`](https://vanhungtran.github.io/adrReport/reference/calendar_year_signals.md)
  : Calendar-year disproportionality trend analysis
- [`warning_period_signals()`](https://vanhungtran.github.io/adrReport/reference/warning_period_signals.md)
  : Pre- versus post-regulatory-warning period signal detection
- [`compute_time_to_onset()`](https://vanhungtran.github.io/adrReport/reference/compute_time_to_onset.md)
  : Compute time-to-onset (TTO) from therapy start and event dates
- [`contingency_table()`](https://vanhungtran.github.io/adrReport/reference/contingency_table.md)
  : Build a 2x2 contingency table for a drug-event pair
- [`ror_signal()`](https://vanhungtran.github.io/adrReport/reference/ror_signal.md)
  : Reporting odds ratio (ROR) signal
- [`prr_signal()`](https://vanhungtran.github.io/adrReport/reference/prr_signal.md)
  : Proportional reporting ratio (PRR) signal
- [`bcpnn_signal()`](https://vanhungtran.github.io/adrReport/reference/bcpnn_signal.md)
  : Bayesian Confidence Propagation Neural Network (BCPNN) signal
- [`ebgm_signal()`](https://vanhungtran.github.io/adrReport/reference/ebgm_signal.md)
  : Empirical Bayes Geometric Mean (EBGM) signal
- [`expected_count()`](https://vanhungtran.github.io/adrReport/reference/expected_count.md)
  : Expected count for a drug-event pair under independence

## Stratification by covariates

Describe baseline covariates by group (Table 1), stratify signals, and
compute covariate-adjusted ROR (logistic or Mantel-Haenszel).

- [`faers_covariates()`](https://vanhungtran.github.io/adrReport/reference/faers_covariates.md)
  : Available covariate columns for stratification
- [`phv_describe_covariates()`](https://vanhungtran.github.io/adrReport/reference/phv_describe_covariates.md)
  : Describe baseline covariates by group (Table 1)
- [`phv_stratified_counts()`](https://vanhungtran.github.io/adrReport/reference/phv_stratified_counts.md)
  : Stratified case counts by drug and covariate level
- [`stratified_signal()`](https://vanhungtran.github.io/adrReport/reference/stratified_signal.md)
  : Stratified signal detection by a covariate
- [`adjusted_signal_detection()`](https://vanhungtran.github.io/adrReport/reference/adjusted_signal_detection.md)
  : Covariate-adjusted disproportionality signal detection (adjusted
  ROR)
- [`phv_adjusted_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_adjusted_ggplot.md)
  : Forest plot comparing crude and covariate-adjusted ROR

## Data loading & multi-database ETL

Select, download, clean, and harmonize FDA FAERS, Canada Vigilance
(CVARD), Japan PMDA JADER, and EMA EudraVigilance.

- [`pv_databases()`](https://vanhungtran.github.io/adrReport/reference/pv_databases.md)
  : Available spontaneous-reporting pharmacovigilance databases
- [`pv_detect_dirs()`](https://vanhungtran.github.io/adrReport/reference/pv_detect_dirs.md)
  : Automatically detect local database directories or archives
- [`pv_load_databases()`](https://vanhungtran.github.io/adrReport/reference/pv_load_databases.md)
  : Load and harmonize one, several, or all pharmacovigilance databases
- [`pv_download_database()`](https://vanhungtran.github.io/adrReport/reference/pv_download_database.md)
  : Download (or print portal instructions for) a pharmacovigilance
  database
- [`pv_clean_database()`](https://vanhungtran.github.io/adrReport/reference/pv_clean_database.md)
  : Clean and harmonize a pharmacovigilance database into the adrReport
  schema
- [`cross_database_signals()`](https://vanhungtran.github.io/adrReport/reference/cross_database_signals.md)
  : Cross-database disproportionality signal detection and concordance
- [`faers_download_ascii()`](https://vanhungtran.github.io/adrReport/reference/faers_download_ascii.md)
  : Download FDA FAERS ASCII quarterly zip archives
- [`faers_ascii_urls()`](https://vanhungtran.github.io/adrReport/reference/faers_ascii_urls.md)
  : Build official FDA FAERS ASCII quarterly download URLs
- [`faers_clean_database()`](https://vanhungtran.github.io/adrReport/reference/faers_clean_database.md)
  : Build and clean a persistent FAERS database from raw ASCII quarterly
  zips
- [`faers_load_data()`](https://vanhungtran.github.io/adrReport/reference/faers_load_data.md)
  : Load and parse FAERS data
- [`load_faers_ascii()`](https://vanhungtran.github.io/adrReport/reference/load_faers_ascii.md)
  : Parse raw FDA FAERS ASCII quarterly zip files into a tidy data.frame
- [`load_faers_parquet()`](https://vanhungtran.github.io/adrReport/reference/load_faers_parquet.md)
  : Load pre-parsed FAERS Parquet tables into a tidy data.frame
- [`faers_available_local()`](https://vanhungtran.github.io/adrReport/reference/faers_available_local.md)
  : Check whether a year is available in local FAERS ASCII data
- [`faers_derive_covariates()`](https://vanhungtran.github.io/adrReport/reference/faers_derive_covariates.md)
  : Derive case-level covariates and deduplicate FAERS case versions
- [`canada_download()`](https://vanhungtran.github.io/adrReport/reference/canada_download.md)
  : Download the Canada Vigilance Adverse Reaction Online Database
  extract
- [`canada_clean_database()`](https://vanhungtran.github.io/adrReport/reference/canada_clean_database.md)
  : Clean and harmonize a Canada Vigilance (CVARD) extract
- [`jader_download_instructions()`](https://vanhungtran.github.io/adrReport/reference/jader_download_instructions.md)
  : Check local JADER files and print official PMDA download
  instructions
- [`jader_clean_database()`](https://vanhungtran.github.io/adrReport/reference/jader_clean_database.md)
  : Clean and harmonize a Japan PMDA JADER release
- [`eudravigilance_download_instructions()`](https://vanhungtran.github.io/adrReport/reference/eudravigilance_download_instructions.md)
  : Check local EudraVigilance CSVs and print EMA portal export
  instructions
- [`eudravigilance_clean_database()`](https://vanhungtran.github.io/adrReport/reference/eudravigilance_clean_database.md)
  : Clean and harmonize EudraVigilance Level 1 line-listing CSVs
- [`flag_indications()`](https://vanhungtran.github.io/adrReport/reference/flag_indications.md)
  : Flag cases matching strict and expanded indication definitions
- [`read_event_dictionary()`](https://vanhungtran.github.io/adrReport/reference/read_event_dictionary.md)
  : Read or normalize a clinical event group (safety domain) dictionary
- [`flag_event_groups()`](https://vanhungtran.github.io/adrReport/reference/flag_event_groups.md)
  : Flag clinical event groups (safety domains) on a FAERS dataset
- [`exclude_multi_target_cases()`](https://vanhungtran.github.io/adrReport/reference/exclude_multi_target_cases.md)
  : Exclude multi-target exposed cases for clean single-agent
  comparisons

## Catalogs & selectable options

List all databases, adverse event domains/categories, drug categories,
and drug names, and canonicalize free-text drug names.

- [`pv_list_options()`](https://vanhungtran.github.io/adrReport/reference/pv_list_options.md)
  : List all selectable databases, adverse event domains, drug
  categories, drugs, covariates, methods, role codes, routes,
  sensitivity modes, and adjustment options
- [`ae_domain_catalog()`](https://vanhungtran.github.io/adrReport/reference/ae_domain_catalog.md)
  : Curated adverse event domain / category catalog
- [`ae_domains()`](https://vanhungtran.github.io/adrReport/reference/ae_domains.md)
  : Available adverse event domains / categories
- [`ae_domain_terms()`](https://vanhungtran.github.io/adrReport/reference/ae_domain_terms.md)
  : Retrieve preferred terms for one, several, or all adverse event
  domains
- [`drug_catalog()`](https://vanhungtran.github.io/adrReport/reference/drug_catalog.md)
  : Drug catalog grouped by therapeutic category
- [`drug_categories()`](https://vanhungtran.github.io/adrReport/reference/drug_categories.md)
  : Available drug categories
- [`drug_names()`](https://vanhungtran.github.io/adrReport/reference/drug_names.md)
  : Available drug names, optionally filtered by therapeutic category
- [`match_drug_names()`](https://vanhungtran.github.io/adrReport/reference/match_drug_names.md)
  : Match free-text drug names to a canonical generic name
- [`drug_dictionary_template()`](https://vanhungtran.github.io/adrReport/reference/drug_dictionary_template.md)
  : Empty skeleton for a long-form drug dictionary

## Reference data

- [`standard_meddra_terms()`](https://vanhungtran.github.io/adrReport/reference/standard_meddra_terms.md)
  : Standard MedDRA preferred terms / reaction terms for the demo
  dataset

## BILAN manuscript figures

Regenerate AD manuscript figures/tables from an ideaB results pack.

- [`generate_bilan_figures()`](https://vanhungtran.github.io/adrReport/reference/generate_bilan_figures.md)
  : Regenerate BILAN manuscript figures and tables
- [`bilan_paths()`](https://vanhungtran.github.io/adrReport/reference/bilan_paths.md)
  : Resolve standard BILAN analysis paths under a repo root
- [`bilan_config()`](https://vanhungtran.github.io/adrReport/reference/bilan_config.md)
  : Default BILAN AD analysis constants
- [`bilan_figure_keys()`](https://vanhungtran.github.io/adrReport/reference/bilan_figure_keys.md)
  : Available BILAN manuscript figure builders
- [`bilan_fig_flow()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_flow.md)
  : Build the BILAN case-selection flow figure
- [`bilan_fig_atlas()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_atlas.md)
  : Route-aware reporting atlas (mix + clustered heatmap + top forest)
- [`bilan_fig_comparator()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_comparator.md)
  : Class-level dupilumab comparator forest (bilan_fig_comparator)
- [`bilan_fig_comparator_drugs()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_comparator_drugs.md)
  : Drug-level dupilumab comparator ROR heatmap
- [`bilan_fig_comparator_forest()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_comparator_forest.md)
  : Drug-level unadjusted ROR forest vs dupilumab
- [`bilan_fig_baseline()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_baseline.md)
  : Baseline and reporter characteristics (supp figure)
- [`bilan_fig_combined_context()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_combined_context.md)
  : Combined reporting context figure
- [`bilan_fig_bubble_combined()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_bubble_combined.md)
  : Bubble matrix + circular network combined figure
- [`bilan_fig_classbg()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_classbg.md)
  : Class-level domain maps and three-background forest
- [`bilan_fig_primary_summary()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_primary_summary.md)
  : Primary 24-cell / three-background summary figure
- [`bilan_fig_route()`](https://vanhungtran.github.io/adrReport/reference/bilan_fig_route.md)
  : Route stacked bars for AD11 (manuscript filename)
- [`bilan_table_drug_level()`](https://vanhungtran.github.io/adrReport/reference/bilan_table_drug_level.md)
  : Drug-level Table 1 (known-sys vs all-route + dupilumab contrasts)

## Plotting

- [`phv_plot_gallery()`](https://vanhungtran.github.io/adrReport/reference/phv_plot_gallery.md)
  : Build a complete gallery of all applicable plots for a
  phv_analysis() result

- [`phv_baseline_dashboard_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_baseline_dashboard_ggplot.md)
  : Multi-panel baseline characteristics dashboard (donuts, pyramid,
  year-sex, map)

- [`phv_summary_composite_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_summary_composite_ggplot.md)
  : Multi-panel executive summary composite figure

- [`phv_multimetric_forest_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_multimetric_forest_ggplot.md)
  : Multi-metric forest plot with aligned ROR / PRR / EBGM / BCPNN tile
  strip

- [`phv_bubble_matrix_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_bubble_matrix_ggplot.md)
  : Publication-style reporting-flag bubble matrix grouped by drug
  category

- [`phv_circular_atlas_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_circular_atlas_ggplot.md)
  : Circular bipartite reporting-flag atlas (drugs \<-\> adverse events)

- [`phv_resolution_bar_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_resolution_bar_ggplot.md)
  : Before-vs-after overlaid resolution bar chart

- [`phv_report_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_report_ggplot.md)
  :

  Forest plot of a signal metric from `signal_detection`

- [`phv_volcano_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_volcano_ggplot.md)
  : Pharmacovigilance volcano plot (log2 ROR vs -log10 p-value)

- [`phv_ror_modes_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_ror_modes_ggplot.md)
  : Forest plot comparing classical (all-drugs) vs. active-comparator
  ROR

- [`phv_paired_heatmap_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_paired_heatmap_ggplot.md)
  : Paired heatmap comparing two ROR backgrounds or registries
  side-by-side

- [`phv_crossdb_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_crossdb_ggplot.md)
  : Cross-database signal comparison forest plot

- [`phv_crossdb_heatmap_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_crossdb_heatmap_ggplot.md)
  : Cross-database ROR heatmap

- [`phv_concordance_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_concordance_ggplot.md)
  : Cross-database signal concordance tile plot

- [`phv_fourdb_design_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_fourdb_design_ggplot.md)
  : Four-database study design and harmonization flow diagram

- [`phv_fourdb_heatmap_grid_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_fourdb_heatmap_grid_ggplot.md)
  : Four-database 2x2 paneled drug x domain ROR heatmap grid

- [`phv_fourdb_agreement_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_fourdb_agreement_ggplot.md)
  : Cross-database agreement composite (vs. reference database)

- [`phv_two_contrasts_heatmap_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_two_contrasts_heatmap_ggplot.md)
  : Dual-value two-contrast tile heatmap (active comparator vs.
  classical)

- [`phv_domain_forest_grid_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_domain_forest_grid_ggplot.md)
  : Multi-column domain-faceted horizontal log10 forest grid

- [`phv_route_contamination_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_route_contamination_ggplot.md)
  : Route-contamination gradient scatter plot

- [`phv_local_fraction_heatmap_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_local_fraction_heatmap_ggplot.md)
  : Domain-conditional local-route fraction heatmap

- [`phv_class_domain_heatmap_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_class_domain_heatmap_ggplot.md)
  : Drug x clinical event domain ROR heatmap

- [`phv_adjustment_shift_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_adjustment_shift_ggplot.md)
  : Adjustment-shift dumbbell plot (Crude ROR -\> Covariate-adjusted
  ROR)

- [`phv_cascade_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_cascade_ggplot.md)
  : Cohort filtering and ROR cascade plot

- [`phv_bcpnn_tto_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_bcpnn_tto_ggplot.md)
  : Combined BCPNN Information Component (IC) and Time-to-Onset paired
  panel

- [`phv_sex_age_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_sex_age_ggplot.md)
  : Age-group x sex population pyramid by drug

- [`phv_seriousness_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_seriousness_ggplot.md)
  : Seriousness and clinical outcome composition stacked bar chart

- [`phv_region_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_region_ggplot.md)
  : Geographic / regional reporting distribution plot

- [`phv_geo_map_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_geo_map_ggplot.md)
  : World geographic choropleth map of reported cases

- [`phv_top_events_bar_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_top_events_bar_ggplot.md)
  : Top adverse events (preferred terms) horizontal bar chart

- [`phv_count_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_count_ggplot.md)
  : Bar chart of case counts by drug for the disease of interest

- [`phv_sensitivity_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_sensitivity_ggplot.md)
  : Forest plot comparing signal estimates across sensitivity analyses

- [`phv_calendar_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_calendar_ggplot.md)
  : Calendar-year disproportionality trajectory plot

- [`phv_tto_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_tto_ggplot.md)
  : Time-to-onset (TTO) distribution plot

- [`phv_stacked_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_stacked_ggplot.md)
  : Stacked bar chart of case counts stratified by a covariate

- [`phv_route_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_route_ggplot.md)
  : Stacked bar chart of FAERS route mix by drug

- [`phv_route_counts()`](https://vanhungtran.github.io/adrReport/reference/phv_route_counts.md)
  : Case-level route mix counts for selected drugs

- [`faers_route_bucket()`](https://vanhungtran.github.io/adrReport/reference/faers_route_bucket.md)
  : Map a raw FAERS route string to a coarse administration bucket

- [`faers_route_buckets()`](https://vanhungtran.github.io/adrReport/reference/faers_route_buckets.md)
  : Standard FAERS route buckets used by route-mix plots

- [`phv_resolve_drugs()`](https://vanhungtran.github.io/adrReport/reference/phv_resolve_drugs.md)
  : Resolve target drugs from names and/or a therapeutic category

- [`phv_flow_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_flow_ggplot.md)
  : Flow diagram of case selection

- [`phv_case_flow()`](https://vanhungtran.github.io/adrReport/reference/phv_case_flow.md)
  : Study-selection flow counts for screened drugs

- [`phv_baseline_gglist()`](https://vanhungtran.github.io/adrReport/reference/phv_baseline_gglist.md)
  : Baseline characteristic panels for screened drugs

- [`phv_composition_ggplot`](https://vanhungtran.github.io/adrReport/reference/phv_composition_ggplot.md)
  :

  100 phv_composition_ggplot( data, drugs, covariate, drug_col =
  "drugname", case_col = NULL, title = NULL, palette = NULL )
  dataCase-level data. drugsTarget drugs. covariateColumn to stack (e.g.
  `"sex"`, `"age_group"`). drug_col, case_colColumn names. titleOptional
  title. paletteOptional named colours. A `ggplot`, or `NULL` if the
  covariate is absent. 100

- [`phv_cumulative_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_cumulative_ggplot.md)
  : Cumulative unique cases by year for screened drugs

- [`phv_bubble_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_bubble_ggplot.md)
  : Drug x event case-count bubble chart

- [`phv_event_mix_ggplot`](https://vanhungtran.github.io/adrReport/reference/phv_event_mix_ggplot.md)
  :

  100 phv_event_mix_ggplot( data, drugs, events = NULL, n_events = 8,
  drug_col = "drugname", event_col = "pt", case_col = NULL, title =
  "Top-event mix by drug" ) dataCase-level data. drugsTarget drugs.
  eventsOptional event list; default `phv_top_events`. n_eventsUsed when
  `events` is `NULL`. drug_col, event_col, case_colColumn names.
  titlePlot title. A `ggplot`. 100

- [`phv_ror_heatmap_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_ror_heatmap_ggplot.md)
  : Drug x event ROR heatmap

- [`phv_stratum_forest_ggplot()`](https://vanhungtran.github.io/adrReport/reference/phv_stratum_forest_ggplot.md)
  : Forest plot of stratified signals

- [`phv_top_events()`](https://vanhungtran.github.io/adrReport/reference/phv_top_events.md)
  : Top preferred terms among screened drugs

## Utilities

- [`` `%>%` ``](https://vanhungtran.github.io/adrReport/reference/pipe.md)
  : Pipe operator
