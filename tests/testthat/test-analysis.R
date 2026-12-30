test_that("phv_analysis returns expected structure on demo data", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res <- phv_analysis("Atopic dermatitis",
                      c("dupilumab", "tralokinumab", "upadacitinib"),
                      data = d)
  expect_named(res, c("data", "disease", "drugs", "n_cases_total",
                      "n_cases_disease", "n_cases_comparator", "signals",
                      "summary", "stratified", "covariates", "comparator"))
  expect_true(res$n_cases_total > 0)
  expect_true(res$n_cases_disease > 0)
  expect_equal(res$n_cases_comparator, res$n_cases_total)  # comparator = NULL
  expect_null(res$comparator)
  expect_equal(nrow(res$signals), 3)
  # dupilumab is a genuine AD signal in the demo
  dup <- res$signals[res$signals$drug == "dupilumab", ]
  expect_true(dup$signal[1])
})

test_that("comparator restricts the background and drops n_cases_comparator", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)

  res_all <- phv_analysis("Atopic dermatitis", "dupilumab", data = d)
  res_cmp <- phv_analysis("Atopic dermatitis", "dupilumab", data = d,
                          comparator = c("upadacitinib", "abrocitinib"))

  expect_equal(res_cmp$comparator, c("upadacitinib", "abrocitinib"))
  expect_lt(res_cmp$n_cases_comparator, res_all$n_cases_comparator)
  # exposure (dupilumab) is always inside its own background (auto-union)
  expect_gt(res_cmp$n_cases_comparator, 0)
  expect_true(all(res_cmp$summary$n_total_reports <= res_all$summary$n_total_reports))

  # a logical comparator is used as-is (e.g. indication restriction); "Pain"
  # is a real indication for some dupilumab rows in the demo data, so the
  # exposure group has actual overlap with this restriction
  is_pain <- tolower(trimws(d$indi_pt)) == "pain"
  res_logical <- phv_analysis("Atopic dermatitis", "dupilumab", data = d,
                              comparator = is_pain)
  expect_true(is.logical(res_logical$comparator))
})

test_that("case counts are at case level, not row level", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res <- phv_analysis("Atopic dermatitis", "dupilumab", data = d)

  # n_cases_total == number of distinct primaryids
  expect_equal(res$n_cases_total, length(unique(d$primaryid)))
  # n_cases_disease == distinct primaryids that mention the disease
  ad <- unique(d$primaryid[tolower(d$pt) == "atopic dermatitis"])
  expect_equal(res$n_cases_disease, length(ad))
  # never more disease cases than total cases
  expect_lte(res$n_cases_disease, res$n_cases_total)
  # and strictly fewer than the raw row count when cases repeat drugs
  expect_lt(res$n_cases_disease, sum(tolower(d$pt) == "atopic dermatitis"))
})

test_that("case counts fall back to rows when primaryid is absent", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  d$primaryid <- NULL
  res <- phv_analysis("Atopic dermatitis", "dupilumab", data = d)
  expect_equal(res$n_cases_total, nrow(d))
  expect_equal(res$n_cases_disease, sum(tolower(d$pt) == "atopic dermatitis"))
})

test_that("faers_phv_signal_report returns rounded data.frame", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  s <- faers_phv_signal_report("Atopic dermatitis", "dupilumab", data = d)
  expect_true("ror" %in% names(s))
  expect_true(is.numeric(s$ror))
})

test_that("phv_report_ggplot builds a ggplot for each metric", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  sig <- signal_detection(d, c("dupilumab", "tralokinumab"), "Atopic dermatitis")
  p <- phv_report_ggplot(sig, "ror")
  expect_s3_class(p, "ggplot")
  p2 <- phv_report_ggplot(sig, "ebgm")
  expect_s3_class(p2, "ggplot")
})

test_that("phv_report_ggplot handles negative/zero IC without erroring", {
  # IC is a log2 quantity and can legitimately be <= 0 (e.g. under a narrow
  # comparator background) - unlike ROR/PRR/EBGM it must not be filtered to
  # positive-only values or plotted on a log10 axis.
  sig <- data.frame(
    drug = c("a", "b"), ic = c(-0.5, 0), ic025 = c(-1.2, -0.8),
    ic975 = c(0.2, 0.8), stringsAsFactors = FALSE
  )
  p <- phv_report_ggplot(sig, "ic")
  expect_s3_class(p, "ggplot")
})
