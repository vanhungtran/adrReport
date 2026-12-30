test_that("faers_derive_covariates deduplicates to the latest case version", {
  demo <- data.frame(
    primaryid = c(101, 102, 103), caseid = c(1, 1, 2),
    caseversion = c(1, 2, 1), fda_dt = c(20200101, 20200601, 20200101),
    init_fda_dt = c(20200101, 20200101, 20200101),
    sex = c("F", "F", "M"), age = c(45, 45, 8), age_cod = c("YR", "YR", "YR"),
    reporter_country = c("UNITED STATES", "UNITED STATES", "JAPAN"),
    occp_cod = c("MD", "MD", "CN"), stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo)
  expect_equal(cov$dedup_summary$raw_rows, 3)
  expect_equal(cov$dedup_summary$unique_caseid, 2)
  expect_equal(cov$dedup_summary$retained_rows, 2)
  expect_equal(cov$dedup_summary$removed_rows, 1)
  expect_setequal(cov$data$primaryid, c("102", "103"))
})

test_that("dedup = FALSE keeps every case version", {
  demo <- data.frame(
    primaryid = c(101, 102), caseid = c(1, 1), caseversion = c(1, 2),
    fda_dt = c(20200101, 20200601), init_fda_dt = c(20200101, 20200101),
    sex = c("F", "F"), age = c(45, 45), age_cod = c("YR", "YR"),
    reporter_country = c("US", "US"), occp_cod = c("MD", "MD"),
    stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo, dedup = FALSE)
  expect_null(cov$dedup_summary)
  expect_equal(nrow(cov$data), 2)
})

test_that("age_cod units are converted to years before binning", {
  demo <- data.frame(
    primaryid = 1:4, caseid = 1:4, caseversion = rep(1, 4),
    fda_dt = rep(20200101, 4), init_fda_dt = rep(20200101, 4),
    sex = rep("M", 4),
    age = c(10, 120, 2, 800), age_cod = c("YR", "MON", "DEC", "MON"),
    stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo)
  d <- cov$data[match(as.character(1:4), cov$data$primaryid), ]
  expect_equal(d$age, c(10, 10, 20, 800 / 12), tolerance = 1e-6)
  expect_equal(d$age_group[1], "0-17")
  expect_equal(d$age_group[3], "18-44")
})

test_that("implausible ages become NA rather than a bogus bucket", {
  demo <- data.frame(
    primaryid = 1, caseid = 1, caseversion = 1, fda_dt = 20200101,
    init_fda_dt = 20200101, sex = "M", age = 200, age_cod = "YR",
    stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo)
  expect_true(is.na(cov$data$age))
  expect_true(is.na(cov$data$age_group))
})

test_that("region and reporter_type map known codes and fall back sanely", {
  demo <- data.frame(
    primaryid = 1:3, caseid = 1:3, caseversion = rep(1, 3),
    fda_dt = rep(20200101, 3), init_fda_dt = rep(20200101, 3),
    sex = rep("F", 3), age = rep(30, 3), age_cod = rep("YR", 3),
    reporter_country = c("UNITED STATES", "NARNIA", NA),
    occp_cod = c("MD", "ZZ", NA),
    stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo)
  d <- cov$data[match(as.character(1:3), cov$data$primaryid), ]
  expect_equal(d$region[1], "Americas")
  expect_equal(d$region[2], "Other")     # unmapped but present -> Other
  expect_true(is.na(d$region[3]))        # missing -> unknown/NA
  expect_equal(d$reporter_type[1], "Physician")
  expect_equal(d$reporter_type[2], "Unknown")
  expect_true(is.na(d$reporter_type[3]))
})

test_that("severity/outcome default sensibly when OUTC is absent or has no row for a case", {
  demo <- data.frame(
    primaryid = c(1, 2), caseid = c(1, 2), caseversion = c(1, 1),
    fda_dt = c(20200101, 20200101), init_fda_dt = c(20200101, 20200101),
    sex = c("F", "M"), age = c(30, 40), age_cod = c("YR", "YR"),
    stringsAsFactors = FALSE
  )
  outc <- data.frame(primaryid = 1, outc_cod = "DE", stringsAsFactors = FALSE)

  cov <- faers_derive_covariates(demo, outc)
  d <- cov$data[match(as.character(1:2), cov$data$primaryid), ]
  expect_equal(d$severity[1], "Serious")
  expect_equal(d$outcome[1], "Death")
  expect_equal(d$severity[2], "Non-serious")  # no OUTC row at all -> non-serious
  expect_equal(d$outcome[2], "Other")

  cov_no_outc <- faers_derive_covariates(demo, outc = NULL)
  expect_true(all(cov_no_outc$data$severity == "Non-serious"))
})

test_that("worst-outcome precedence picks the most severe code", {
  outc <- data.frame(primaryid = c(1, 1, 1), outc_cod = c("HO", "OT", "DE"),
                     stringsAsFactors = FALSE)
  demo <- data.frame(
    primaryid = 1, caseid = 1, caseversion = 1, fda_dt = 20200101,
    init_fda_dt = 20200101, sex = "F", age = 30, age_cod = "YR",
    stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo, outc)
  expect_equal(cov$data$outcome, "Death")
  expect_equal(cov$data$severity, "Serious")
})

test_that("missing caseid falls back to primaryid-as-caseid rather than collapsing everything", {
  demo <- data.frame(
    primaryid = c(1, 2, 3), fda_dt = rep(20200101, 3),
    init_fda_dt = rep(20200101, 3), sex = rep("F", 3),
    age = rep(30, 3), age_cod = rep("YR", 3), stringsAsFactors = FALSE
  )
  cov <- faers_derive_covariates(demo)
  expect_equal(nrow(cov$data), 3)
  expect_equal(cov$dedup_summary$unique_caseid, 3)
})

test_that("empty demo input returns an empty, correctly-shaped result", {
  cov <- faers_derive_covariates(data.frame())
  expect_equal(nrow(cov$data), 0)
  expect_null(cov$dedup_summary)
  expect_setequal(names(cov$data), c("primaryid", "sex", "age", "age_group",
                                     "region", "reporter_type", "severity",
                                     "outcome"))
})

test_that("phv_describe_covariates summarizes categorical and continuous covariates by group", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)

  tab_drug <- phv_describe_covariates(d, group_by = "drug",
                                      drugs = c("aspirin", "ibuprofen"))
  expect_true(all(c("categorical", "continuous", "table1") %in% names(tab_drug)))
  expect_true(all(c("aspirin", "ibuprofen") %in% names(tab_drug$table1)))
  expect_equal(tab_drug$table1$covariate[1], "Cases (N)")

  tab_sev <- phv_describe_covariates(d, group_by = "severity",
                                     drugs = c("aspirin", "ibuprofen"))
  expect_true(all(c("Non-serious", "Serious") %in% names(tab_sev$table1)))
})

test_that("adjusted_signal_detection computes logistic and Mantel-Haenszel adjusted ROR", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)

  adj_log <- adjusted_signal_detection(
    d, c("aspirin", "ibuprofen"), "Gastrointestinal haemorrhage",
    adjust_by = c("sex", "age_group"), method = "logistic"
  )
  expect_equal(nrow(adj_log), 2)
  expect_true(all(is.finite(adj_log$adj_ror)))
  expect_true(all(adj_log$adj_ror > 1))
  expect_equal(unique(adj_log$adjusted_for), "sex, age_group")
  expect_s3_class(phv_adjusted_ggplot(adj_log), "ggplot")

  adj_mh <- adjusted_signal_detection(
    d, c("aspirin", "ibuprofen"), "Gastrointestinal haemorrhage",
    adjust_by = c("sex", "age_group"), method = "mh"
  )
  expect_equal(nrow(adj_mh), 2)
  expect_true(all(is.finite(adj_mh$adj_ror)))

  res <- phv_analysis(
    "Gastrointestinal haemorrhage", c("aspirin", "ibuprofen"), data = d,
    describe_by = "drug", adjust_by = c("sex", "age_group")
  )
  expect_true(!is.null(res$covariate_table))
  expect_true(!is.null(res$adjusted_signals))
})
