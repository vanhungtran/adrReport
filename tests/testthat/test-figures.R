test_that("new manuscript-style figures return ggplots on demo data", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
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
