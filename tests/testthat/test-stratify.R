test_that("faers_covariates lists standard covariates", {
  covs <- faers_covariates()
  expect_true("sex" %in% covs)
  expect_true("age_group" %in% covs)
  expect_true("severity" %in% covs)
  expect_true("outcome" %in% covs)
})

test_that("phv_stratified_counts returns per-drug x level counts", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  strat <- phv_stratified_counts(d, c("aspirin", "warfarin"),
                                 "Gastrointestinal haemorrhage", "severity")
  expect_true(all(c("drug", "drug_category", "covariate", "level",
                    "n_total_reports", "n_disease_reports") %in% names(strat)))
  # one row per drug x severity level
  expect_equal(nrow(strat), 2 * length(unique(d$severity)))
  # counts must be non-negative and sum to the drug's totals
  tot_asp <- sum(strat$n_total_reports[strat$drug == "aspirin"])
  expect_equal(tot_asp, sum(d$drugname == "aspirin"))
})

test_that("phv_stacked_ggplot returns a ggplot", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  strat <- phv_stratified_counts(d, c("aspirin", "warfarin"),
                                 "Gastrointestinal haemorrhage", "severity")
  p <- phv_stacked_ggplot(strat, "Gastrointestinal haemorrhage", "disease")
  expect_s3_class(p, "ggplot")
  p2 <- phv_stacked_ggplot(strat, "Gastrointestinal haemorrhage", "total")
  expect_s3_class(p2, "ggplot")
})

test_that("stratified_signal returns a level column and runs per stratum", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  s <- stratified_signal(d, c("aspirin", "warfarin"),
                         "Gastrointestinal haemorrhage", "severity")
  expect_true("level" %in% names(s))
  expect_true(all(s$level %in% unique(d$severity)))
  # each drug should appear once per level
  expect_equal(nrow(s), 2 * length(unique(d$severity)))
})

test_that("stratified_signal re-indexes a logical comparator per stratum", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  # a data-wide logical flag (e.g. an indication restriction) must not error
  # out with a length mismatch once subset to each stratum's rows
  is_pain <- tolower(trimws(d$indi_pt)) == "pain"
  s <- stratified_signal(d, c("aspirin", "warfarin"),
                         "Gastrointestinal haemorrhage", "severity",
                         comparator = is_pain)
  expect_true("level" %in% names(s))
  expect_true(nrow(s) > 0)
})

test_that("stratified_signal accepts a character comparator per stratum", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  s <- stratified_signal(d, "dupilumab", "Atopic dermatitis", "severity",
                         comparator = c("upadacitinib", "abrocitinib"))
  expect_true(all(s$drug == "dupilumab"))
  expect_true(nrow(s) > 0)
})

test_that("phv_analysis exposes stratified counts and covariates", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res <- phv_analysis("Atopic dermatitis",
                      c("dupilumab", "upadacitinib"),
                      data = d)
  expect_true("stratified" %in% names(res))
  expect_true("covariates" %in% names(res))
  expect_true("severity" %in% res$covariates)
  expect_true("sex" %in% res$covariates)
  expect_true(all(c("severity", "sex") %in% unique(res$stratified$covariate)))
})
