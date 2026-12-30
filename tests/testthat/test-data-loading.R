# Builds a minimal faers_ascii_YYYYqN.zip with DEMO/DRUG/REAC/INDI/OUTC text
# files, including one duplicate case-version, so load_faers_ascii() can be
# exercised end-to-end against real FAERS-shaped raw tables.
.make_ascii_fixture <- function(year, quarter) {
  work <- tempfile("faers_ascii_test_")
  dir.create(work)
  src <- file.path(work, "src")
  dir.create(src)

  writeLines(c(
    "primaryid$caseid$caseversion$fda_dt$init_fda_dt$sex$age$age_cod$reporter_country$occp_cod",
    "101$1$1$20210101$20210101$F$45$YR$UNITED STATES$MD",
    "102$1$2$20210601$20210101$F$45$YR$UNITED STATES$MD",
    "103$2$1$20210315$20210315$M$8$YR$JAPAN$CN"
  ), file.path(src, "DEMO21Q1.txt"))
  writeLines(c(
    "primaryid$seq$role_cod$drugname$route",
    "101$1$PS$aspirin$Oral", "102$1$PS$aspirin$Oral", "103$1$PS$ibuprofen$Oral"
  ), file.path(src, "DRUG21Q1.txt"))
  writeLines(c(
    "primaryid$pt",
    "101$Nausea", "102$Gastrointestinal haemorrhage", "103$Headache"
  ), file.path(src, "REAC21Q1.txt"))
  writeLines(c(
    "primaryid$indi_pt",
    "101$Pain", "102$Pain", "103$Fever"
  ), file.path(src, "INDI21Q1.txt"))
  writeLines(c("primaryid$outc_cod", "102$HO"), file.path(src, "OUTC21Q1.txt"))

  zipfile <- file.path(work, sprintf("faers_ascii_%04d%s.zip", year, quarter))
  old_wd <- getwd()
  setwd(src)
  on.exit(setwd(old_wd), add = TRUE)
  utils::zip(zipfile, files = list.files("."), flags = "-q")
  work
}

test_that("load_faers_ascii deduplicates case versions and derives covariates", {
  work <- .make_ascii_fixture(2021, "q1")
  res <- load_faers_ascii(2021, "q1", dir = work)

  # primaryid 101 is the older, superseded version of caseid 1 - dropped
  ids <- as.character(res$primaryid)
  expect_setequal(ids, c("102", "103"))
  expect_true(all(c("sex", "age", "age_group", "region", "reporter_type",
                    "severity", "outcome", "route") %in% names(res)))
  expect_equal(unique(res$route[ids == "102"]), "Oral")

  ds <- attr(res, "dedup_summary")
  expect_equal(c(ds$raw_rows, ds$retained_rows, ds$removed_rows), c(3, 2, 1))

  r102 <- res[ids == "102", ]
  expect_equal(r102$severity, "Serious")
  expect_equal(r102$outcome, "Hospitalization")
  expect_equal(r102$sex, "Female")

  r103 <- res[ids == "103", ]
  expect_equal(r103$severity, "Non-serious")  # no OUTC row for this case
  expect_equal(r103$region, "Asia")
})

test_that("derive_covariates = FALSE reproduces the pre-derivation shape", {
  work <- .make_ascii_fixture(2021, "q1")
  res <- load_faers_ascii(2021, "q1", dir = work, derive_covariates = FALSE)

  expect_equal(nrow(res), 3)  # no dedup: both versions of caseid 1 kept
  expect_false("sex" %in% names(res))
  expect_null(attr(res, "dedup_summary"))
})

test_that("demo fallback filters by year and quarter", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  full <- utils::read.csv(demo, stringsAsFactors = FALSE)

  expect_true(all(c("year", "quarter") %in% names(full)))

  # single year, all quarters
  d <- faers_load_data(year = 2021, quarters = paste0("q", 1:4),
                       dir = tempdir())
  expect_true(all(d$year == 2021))
  expect_true(all(tolower(d$quarter) %in% paste0("q", 1:4)))
  expect_lt(nrow(d), nrow(full))

  # single year, one quarter only
  d1 <- faers_load_data(year = 2021, quarters = "q1", dir = tempdir())
  expect_true(all(d1$year == 2021))
  expect_true(all(tolower(d1$quarter) == "q1"))
  expect_lt(nrow(d1), nrow(d))

  # multiple years
  d2 <- faers_load_data(year = c(2020, 2022), quarters = paste0("q", 1:4),
                        dir = tempdir())
  expect_true(all(d2$year %in% c(2020, 2022)))

  # the subset union equals the direct filter
  direct <- full[full$year %in% c(2020, 2022) &
                   tolower(full$quarter) %in% paste0("q", 1:4), , drop = FALSE]
  expect_equal(nrow(d2), nrow(direct))
})
