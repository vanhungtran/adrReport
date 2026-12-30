# End-to-end tests for paper-derived pipeline upgrades ----------------------

test_that("faers_ascii_urls constructs official FDA URLs and validates quarters", {
  u <- faers_ascii_urls(2023:2024, c("q1", "q4"))
  expect_equal(nrow(u), 4)
  expect_equal(u$filename[1], "faers_ascii_2023q1.zip")
  expect_equal(u$url[4], "https://fis.fda.gov/content/Exports/faers_ascii_2024q4.zip")
  expect_error(faers_ascii_urls(2024, "q5"), "Invalid quarter")
})

test_that("faers_download_ascii respects cached files and writes manifest", {
  d <- tempfile("faers_dl_")
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE), add = TRUE)

  zf <- file.path(d, "faers_ascii_2024q1.zip")
  writeBin(charToRaw("PK\x03\x04dummy"), zf)

  m <- faers_download_ascii(2024, "q1", dir = d, overwrite = FALSE, quiet = TRUE)
  expect_equal(m$status, "cached")
  expect_gt(m$size_bytes, 0)
  expect_true(file.exists(file.path(d, "source_manifest.tsv")))
})

test_that("load_faers_ascii preserves prod_ai, dates, THER start_dt, and role_codes", {
  work <- tempfile("faers_ascii_full_")
  dir.create(work)
  src <- file.path(work, "src")
  dir.create(src)
  on.exit(unlink(work, recursive = TRUE), add = TRUE)

  writeLines(c(
    "primaryid$caseid$caseversion$fda_dt$init_fda_dt$event_dt$sex$age$age_cod$reporter_country$occp_cod",
    "201$10$1$20210210$20210210$20210201$F$35$YR$UNITED STATES$MD",
    "202$11$1$20220315$20220315$20220301$M$50$YR$GERMANY$MD"
  ), file.path(src, "DEMO21Q1.txt"))
  writeLines(c(
    "primaryid$drug_seq$role_cod$drugname$prod_ai$route",
    "201$1$PS$DUPIXENT$DUPILUMAB$Subcutaneous",
    "201$2$SS$RINVOQ$UPADACITINIB$Oral",
    "202$1$PS$RINVOQ$UPADACITINIB$Oral"
  ), file.path(src, "DRUG21Q1.txt"))
  writeLines(c(
    "primaryid$pt",
    "201$Conjunctivitis",
    "202$Herpes zoster"
  ), file.path(src, "REAC21Q1.txt"))
  writeLines(c(
    "primaryid$indi_pt",
    "201$Dermatitis atopic",
    "202$Atopic dermatitis"
  ), file.path(src, "INDI21Q1.txt"))
  writeLines(c(
    "primaryid$dsg_drug_seq$start_dt$end_dt",
    "201$1$20210128$20210205",
    "202$1$20220101$20220301"
  ), file.path(src, "THER21Q1.txt"))

  zipfile <- file.path(work, "faers_ascii_2021q1.zip")
  old_wd <- getwd()
  setwd(src)
  utils::zip(zipfile, files = list.files("."), flags = "-q")
  setwd(old_wd)

  ps_only <- load_faers_ascii(2021, "q1", dir = work, role_codes = "PS")
  expect_equal(nrow(ps_only), 2)
  expect_true(all(c("prod_ai", "fda_dt", "event_dt", "start_dt") %in% names(ps_only)))
  expect_equal(ps_only$start_dt[ps_only$primaryid == "201"], "20210128")

  ps_ss <- load_faers_ascii(2021, "q1", dir = work, role_codes = c("PS", "SS"))
  expect_equal(nrow(ps_ss), 3)
  expect_true("SS" %in% ps_ss$role_cod)
})

test_that("load_faers_parquet loads pre-parsed parquet tables consistently", {
  skip_if_not_installed("arrow")
  pq_dir <- tempfile("faers_pq_")
  dir.create(pq_dir)
  on.exit(unlink(pq_dir, recursive = TRUE), add = TRUE)

  arrow::write_parquet(data.frame(
    primaryid = c("1", "2"), caseid = c("1", "2"), caseversion = c("1", "1"),
    fda_dt = c("20220501", "20220601"), event_dt = c("20220420", "20220515"),
    sex = c("F", "M"), age = c("40", "55"), age_cod = c("YR", "YR"),
    reporter_country = c("US", "JAPAN"), occp_cod = c("MD", "PH"),
    stringsAsFactors = FALSE
  ), file.path(pq_dir, "faers_demo_dedup.parquet"))
  arrow::write_parquet(data.frame(
    primaryid = c("1", "2"), drug_seq = c("1", "1"), role_cod = c("PS", "PS"),
    drugname = c("DUPIXENT", "RINVOQ"), prod_ai = c("DUPILUMAB", "UPADACITINIB"),
    route = c("Subcutaneous", "Oral"), stringsAsFactors = FALSE
  ), file.path(pq_dir, "faers_drug.parquet"))
  arrow::write_parquet(data.frame(
    primaryid = c("1", "2"), pt = c("Conjunctivitis", "Herpes zoster"),
    stringsAsFactors = FALSE
  ), file.path(pq_dir, "faers_reac.parquet"))
  arrow::write_parquet(data.frame(
    primaryid = c("1", "2"), indi_pt = c("Dermatitis atopic", "Atopic dermatitis"),
    stringsAsFactors = FALSE
  ), file.path(pq_dir, "faers_indi.parquet"))
  arrow::write_parquet(data.frame(
    primaryid = c("1", "2"), start_dt = c("20220401", "20220301"),
    stringsAsFactors = FALSE
  ), file.path(pq_dir, "faers_ther.parquet"))

  res <- load_faers_parquet(pq_dir)
  expect_equal(nrow(res), 2)
  expect_true(all(c("prod_ai", "fda_dt", "event_dt", "start_dt", "sex", "severity") %in% names(res)))
  expect_equal(res$year[res$primaryid == "1"], 2022L)
})

test_that("match_drug_names falls back to prod_ai when drugname is unbranded", {
  dict <- data.frame(generic = "dupilumab", variant = "dupixent",
                     stringsAsFactors = FALSE)
  res <- match_drug_names(c("UNKNOWN PRODUCT", "DUPIXENT 300MG"),
                          drug_dictionary = dict,
                          prod_ai = c("DUPILUMAB", NA))
  expect_equal(res, c("dupilumab", "dupilumab"))
})

test_that("flag_indications handles word-order variation, expanded terms, and exclusions", {
  d <- data.frame(
    primaryid = c("1", "2", "3", "4"),
    indi_pt = c("Dermatitis atopic", "Eczema", "Contact dermatitis", "Psoriasis"),
    stringsAsFactors = FALSE
  )
  out <- flag_indications(
    d,
    strict_terms = "Atopic dermatitis",
    expanded_terms = c("Atopic dermatitis", "Eczema", "Dermatitis"),
    exclude_terms = c("Contact dermatitis", "Psoriasis")
  )
  expect_equal(out$strict_indication, c(TRUE, FALSE, FALSE, FALSE))
  expect_equal(out$expanded_indication, c(TRUE, TRUE, FALSE, FALSE))
})

test_that("event group dictionary, flagging, and signal_detection_groups work end-to-end", {
  eg <- list(
    ocular = list(confirmed_terms = c("Conjunctivitis", "Dry eye")),
    herpesvirus = c("Herpes zoster", "Herpes simplex")
  )
  dict <- read_event_dictionary(eg)
  expect_equal(nrow(dict), 4)
  expect_setequal(unique(dict$group), c("ocular", "herpesvirus"))

  # Build synthetic case-level dataset with clear ocular vs herpes contrast
  d <- data.frame(
    primaryid = as.character(1:80),
    drugname = c(rep("dupilumab", 40), rep("upadacitinib", 40)),
    pt = c(
      rep("Conjunctivitis", 18), rep("Dry eye", 6), rep("Headache", 16),
      rep("Herpes zoster", 20), rep("Conjunctivitis", 2), rep("Headache", 18)
    ),
    indi_pt = rep("Atopic dermatitis", 80),
    severity = rep(c("Serious", "Non-serious"), 40),
    outcome = rep(c("Hospitalization", "Other"), 40),
    role_cod = rep(c("PS", "PS", "PS", "SS"), 20),
    fda_dt = c(rep("20200601", 40), rep("20220601", 40)),
    event_dt = c(rep("20200520", 40), rep("20220520", 40)),
    start_dt = c(rep("20200501", 40), rep("20220201", 40)),
    stringsAsFactors = FALSE
  )

  gs <- signal_detection_groups(d, c("dupilumab", "upadacitinib"), eg, min_cases = 3)
  expect_equal(nrow(gs), 4)
  dupi_oc <- gs[gs$drug == "dupilumab" & gs$event == "ocular", ]
  expect_equal(dupi_oc$a, 24)
  expect_gt(dupi_oc$ror, 5)
  expect_true(dupi_oc$robust)

  # Active comparator: class vs class & drug vs reference
  ac <- active_comparator_signals(
    d,
    event_groups = eg,
    drug_classes = list(jak = "upadacitinib", biologic = "dupilumab"),
    reference_drug = "dupilumab",
    min_cases = 3
  )
  expect_true("jak_vs_biologic" %in% ac$comparison)
  expect_true("upadacitinib_vs_dupilumab" %in% ac$comparison)
  jak_h <- ac[ac$comparison == "jak_vs_biologic" & ac$event == "herpesvirus", ]
  expect_gt(jak_h$ror, 10)

  # Sensitivity analysis
  sens <- phv_sensitivity_analysis(
    d, c("dupilumab", "upadacitinib"), "Conjunctivitis",
    strict_indication = "Atopic dermatitis",
    expanded_indication = c("Atopic dermatitis", "Eczema"),
    min_cases = 1
  )
  expect_true(all(c("primary", "indication_strict", "serious_only",
                    "hospitalization_or_death", "role_ps_only", "role_ps_or_ss") %in%
                    sens$sensitivity))
  expect_s3_class(phv_sensitivity_ggplot(sens, "ror"), "ggplot")

  # Calendar year & warning period
  cal <- calendar_year_signals(d, c("dupilumab", "upadacitinib"), "Conjunctivitis",
                               min_cases = 1, min_year_rows = 5)
  expect_setequal(unique(cal$report_year), c(2020L, 2022L))
  expect_s3_class(phv_calendar_ggplot(cal, "ror", warning_date = "2021-09-01"), "ggplot")

  wp <- warning_period_signals(d, c("dupilumab", "upadacitinib"), "Conjunctivitis",
                               warning_date = "2021-09-01", min_cases = 1)
  expect_setequal(unique(wp$warning_period), c("pre_warning", "post_warning"))

  # Time-to-onset exact calendar-day check
  tto <- compute_time_to_onset(d, drugs = c("dupilumab", "upadacitinib"))
  expect_equal(nrow(tto$summary), 2)
  expect_equal(tto$summary$median_days[tto$summary$drug == "dupilumab"], 19)
  expect_s3_class(phv_tto_ggplot(tto, "buckets"), "ggplot")
  expect_s3_class(phv_tto_ggplot(tto, "boxplot"), "ggplot")
})

test_that("compute_time_to_onset uses exact calendar dates across month boundaries", {
  d <- data.frame(
    primaryid = "1", drugname = "dupilumab", pt = "Conjunctivitis",
    start_dt = "20210128", event_dt = "20210201",
    stringsAsFactors = FALSE
  )
  tto <- compute_time_to_onset(d)
  expect_equal(tto$cases$tto_days, 4)
  expect_equal(as.character(tto$cases$onset_bucket), "0-30")
})

test_that("exclude_multi_target_cases removes cases exposed to multiple target drugs", {
  d <- data.frame(
    primaryid = c("1", "1", "2", "3"),
    drugname = c("dupilumab", "upadacitinib", "dupilumab", "upadacitinib"),
    pt = c("Conjunctivitis", "Conjunctivitis", "Conjunctivitis", "Herpes zoster"),
    stringsAsFactors = FALSE
  )
  clean <- exclude_multi_target_cases(d, c("dupilumab", "upadacitinib"))
  expect_equal(attr(clean, "n_multi_target_cases_removed"), 1L)
  expect_setequal(clean$primaryid, c("2", "3"))
})

test_that("compare_ror_modes runs classical (all drugs) vs active comparator side-by-side", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)

  cmp <- compare_ror_modes(
    d, drugs = c("aspirin", "ibuprofen"),
    events = "Gastrointestinal haemorrhage",
    comparator = c("atorvastatin", "metformin"),
    mode = "both", adjust_by = c("sex", "age_group")
  )
  expect_setequal(unique(cmp$ror_mode), c("Classical (all drugs)", "Active comparator"))
  expect_equal(nrow(cmp), 4)
  expect_true("adj_ror" %in% names(cmp))
  expect_s3_class(phv_ror_modes_ggplot(cmp, "ror"), "ggplot")

  res <- phv_analysis(
    "Gastrointestinal haemorrhage", c("aspirin", "ibuprofen"),
    data = d, comparator = c("atorvastatin", "metformin"),
    ror_mode = "both"
  )
  expect_true(!is.null(res$ror_comparison))
  expect_setequal(unique(res$ror_comparison$ror_mode),
                  c("Classical (all drugs)", "Active comparator"))
})
