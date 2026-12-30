test_that("new manuscript-style figures return ggplots on demo data", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  drugs <- c("dupilumab", "upadacitinib", "methotrexate")

  flow <- phv_case_flow(d, drugs, disease = "Atopic dermatitis")
  expect_true(all(c("step", "label", "n") %in% names(flow)))
  expect_s3_class(phv_flow_ggplot(flow), "ggplot")

  expect_s3_class(phv_composition_ggplot(d, drugs, "sex"), "ggplot")
  expect_true(length(phv_baseline_gglist(d, drugs)) >= 3)

  expect_s3_class(phv_cumulative_ggplot(d, drugs), "ggplot")

  ev <- phv_top_events(d, drugs, n = 6)
  expect_true(length(ev) > 0)
  expect_s3_class(phv_bubble_ggplot(d, drugs, events = ev), "ggplot")
  expect_s3_class(phv_event_mix_ggplot(d, drugs, events = ev), "ggplot")

  sig <- signal_detection(d, drugs = drugs, events = ev, min_cases = 1)
  expect_s3_class(phv_ror_heatmap_ggplot(sig), "ggplot")

  ss <- stratified_signal(d, drugs, "Atopic dermatitis", "severity", min_cases = 1)
  expect_s3_class(phv_stratum_forest_ggplot(ss, "ror"), "ggplot")
})

test_that("extended paper-style plot gallery builds all 8 figure families cleanly", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)

  res <- phv_analysis(
    ae_domain = c("gastrointestinal", "cardiovascular"),
    drugs = c("aspirin", "ibuprofen", "warfarin"),
    databases = "all",
    year = 2021,
    comparator = c("atorvastatin", "metformin"),
    ror_mode = "both",
    describe_by = "drug",
    adjust_by = c("sex", "age_group"),
    run_sensitivity = TRUE
  )

  expect_s3_class(phv_crossdb_heatmap_ggplot(res$cross_database, "ror"), "ggplot")
  expect_s3_class(phv_concordance_ggplot(res$cross_database), "ggplot")
  expect_s3_class(phv_adjustment_shift_ggplot(res$adjusted_signals), "ggplot")
  expect_s3_class(phv_volcano_ggplot(res$signals, "ror"), "ggplot")
  expect_s3_class(phv_class_domain_heatmap_ggplot(res$group_signals, "ror"), "ggplot")
  expect_s3_class(phv_sex_age_ggplot(d, drugs = c("aspirin", "ibuprofen")), "ggplot")
  expect_s3_class(phv_seriousness_ggplot(d, drugs = c("aspirin", "ibuprofen")), "ggplot")
  expect_s3_class(phv_top_events_bar_ggplot(d, drugs = c("aspirin", "ibuprofen")), "ggplot")
  expect_s3_class(phv_region_ggplot(d, drugs = c("aspirin", "ibuprofen")), "ggplot")
  if (requireNamespace("maps", quietly = TRUE)) {
    expect_s3_class(phv_geo_map_ggplot(d, drugs = c("aspirin", "ibuprofen")), "ggplot")
  }
  expect_s3_class(phv_cascade_ggplot(res$sensitivity), "ggplot")
  expect_s3_class(phv_paired_heatmap_ggplot(res$ror_comparison, "ror"), "ggplot")
  expect_s3_class(phv_summary_composite_ggplot(res), "ggplot")
  expect_s3_class(phv_multimetric_forest_ggplot(res$group_signals), "ggplot")
  expect_s3_class(phv_bubble_matrix_ggplot(res$group_signals), "ggplot")
  expect_s3_class(phv_circular_atlas_ggplot(res$group_signals), "ggplot")
  expect_s3_class(phv_baseline_dashboard_ggplot(d, drugs = c("aspirin", "ibuprofen")), "ggplot")
  expect_s3_class(phv_resolution_bar_ggplot(data.frame(
    label = c("aspirin", "ibuprofen"), before = c(60, 45), after = c(20, 15)
  )), "ggplot")

  expect_s3_class(phv_fourdb_design_ggplot(data = res$data), "ggplot")
  expect_s3_class(phv_fourdb_heatmap_grid_ggplot(res$cross_database), "ggplot")
  expect_s3_class(phv_fourdb_agreement_ggplot(res$cross_database, ref_db = "FAERS"), "ggplot")
  expect_s3_class(phv_two_contrasts_heatmap_ggplot(res$ror_comparison), "ggplot")
  expect_s3_class(phv_domain_forest_grid_ggplot(res$group_signals), "ggplot")
  expect_s3_class(phv_route_contamination_ggplot(data.frame(
    drug = c("pimecrolimus", "tacrolimus", "dupilumab"),
    local_fraction = c(0.95, 0.30, 0.01),
    ror_ratio = c(0.45, 0.90, 1.01),
    group = c("Local-only", "Dual", "Systemic-only"),
    stringsAsFactors = FALSE
  )), "ggplot")
  d_rt <- d
  d_rt$route <- rep(c("ORAL", "TOPICAL", "SUBCUTANEOUS"), length.out = nrow(d_rt))
  expect_s3_class(phv_local_fraction_heatmap_ggplot(
    d_rt,
    drugs = c("aspirin", "ibuprofen"),
    event_groups = ae_domain_terms(c("gastrointestinal", "cardiovascular"))
  ), "ggplot")

  gal <- phv_plot_gallery(res)
  expect_true(length(gal) >= 20)
  expect_true(all(vapply(gal, inherits, logical(1), "ggplot")))
})
