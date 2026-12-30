# Tests for multi-database download & cleaning (FAERS, Canada, JADER, EV) --

test_that("faers_clean_database removes FDA deleted cases, deduplicates, and writes Parquet", {
  raw_dir <- tempfile("faers_raw_")
  out_dir <- tempfile("faers_out_")
  src <- file.path(raw_dir, "src")
  dir.create(file.path(src, "ASCII"), recursive = TRUE)
  dir.create(file.path(src, "Deleted"), recursive = TRUE)
  on.exit(unlink(c(raw_dir, out_dir), recursive = TRUE), add = TRUE)

  # caseid 1 has 2 versions (keep 102); caseid 2 is on FDA Deleted list -> removed
  writeLines(c(
    "primaryid$caseid$caseversion$fda_dt$init_fda_dt$event_dt$sex$age$age_cod$reporter_country$occp_cod",
    "101$1$1$20210101$20210101$20201220$F$40$YR$US$MD",
    "102$1$2$20210201$20210101$20201220$F$40$YR$US$MD",
    "103$2$1$20210301$20210301$20210220$M$50$YR$US$MD",
    "104$3$1$20210401$20210401$20210320$F$30$YR$US$MD"
  ), file.path(src, "ASCII", "DEMO21Q1.txt"))
  writeLines(c(
    "primaryid$drug_seq$role_cod$drugname$prod_ai$route",
    "101$1$PS$DUPIXENT$DUPILUMAB$Subcutaneous",
    "102$1$PS$DUPIXENT$DUPILUMAB$Subcutaneous",
    "103$1$PS$RINVOQ$UPADACITINIB$Oral",
    "104$1$PS$RINVOQ$UPADACITINIB$Oral"
  ), file.path(src, "ASCII", "DRUG21Q1.txt"))
  writeLines(c(
    "primaryid$pt",
    "101$Conjunctivitis", "102$Conjunctivitis",
    "103$Herpes zoster", "104$Herpes zoster"
  ), file.path(src, "ASCII", "REAC21Q1.txt"))
  writeLines(c("primaryid$indi_pt", "102$Atopic dermatitis", "104$Atopic dermatitis"),
             file.path(src, "ASCII", "INDI21Q1.txt"))
  writeLines(c("primaryid$outc_cod", "102$HO"), file.path(src, "ASCII", "OUTC21Q1.txt"))
  writeLines(c("primaryid$dsg_drug_seq$start_dt", "102$1$20201201"),
             file.path(src, "ASCII", "THER21Q1.txt"))
  writeLines(c("2"), file.path(src, "Deleted", "DELETE21Q1.txt"))

  zipfile <- file.path(raw_dir, "faers_ascii_2021q1.zip")
  old_wd <- getwd()
  setwd(src)
  utils::zip(zipfile, files = list.files(".", recursive = TRUE), flags = "-q")
  setwd(old_wd)

  has_arrow <- requireNamespace("arrow", quietly = TRUE)
  res <- faers_clean_database(2021, "q1", raw_dir = raw_dir, out_dir = out_dir,
                              write_parquet = has_arrow)
  expect_equal(res$summary$raw_demo_rows, 4)
  expect_equal(res$summary$deleted_rows_removed, 1)
  expect_equal(res$summary$duplicate_versions_removed, 1)
  expect_equal(res$summary$retained_cases, 2)
  expect_equal(res$deleted_caseids, "2")

  if (has_arrow) {
    loaded <- load_faers_parquet(out_dir)
    expect_setequal(unique(loaded$primaryid), c("102", "104"))
  }
})

test_that("canada_download caches existing zip and canada_clean_database merges duplicates", {
  cv_dir <- tempfile("cvard_test_")
  dir.create(cv_dir)
  on.exit(unlink(cv_dir, recursive = TRUE), add = TRUE)

  # Cached download test
  writeBin(charToRaw("PK\x03\x04dummy"), file.path(cv_dir, "extract_extrait.zip"))
  m <- canada_download(dir = cv_dir, overwrite = FALSE, quiet = TRUE)
  expect_equal(m$status, "cached")
  expect_true(file.exists(file.path(cv_dir, "source_manifest.tsv")))

  # Extracted directory cleaning test with linked duplicate (1002 -> 1001)
  ext_dir <- file.path(cv_dir, "extracted")
  dir.create(ext_dir)
  make_rep <- function(id, rno, dt, sex, ser) {
    cols <- rep("", 28)
    cols[1] <- id; cols[2] <- rno; cols[4] <- dt; cols[5] <- dt
    cols[13] <- sex; cols[17] <- "Recovered"; cols[27] <- ser
    paste(paste0('"', cols, '"'), collapse = "$")
  }
  writeLines(c(
    make_rep("1001", "0001001", "15-JUN-21", "Female", "Serious"),
    make_rep("1002", "0001002", "20-JUN-21", "Female", "Non-serious"),
    make_rep("1003", "0001003", "10-JAN-22", "Male", "Non-serious")
  ), file.path(ext_dir, "reports.txt"))
  writeLines(c(
    '"1"$"1002"$"Duplicate"$"Doublon"$"0001001"'
  ), file.path(ext_dir, "report_links.txt"))
  writeLines(c(
    '"1"$"1001"$"501"$"DUPIXENT"$"Suspect"$"Suspect"$"Subcutaneous"',
    '"2"$"1002"$"501"$"DUPIXENT"$"Suspect"$"Suspect"$"Subcutaneous"',
    '"3"$"1003"$"502"$"RINVOQ"$"Suspect"$"Suspect"$"Oral"',
    '"4"$"1003"$"503"$"ASPIRIN"$"Concomitant"$"Concomitant"$"Oral"'
  ), file.path(ext_dir, "report_drug.txt"))
  writeLines(c(
    '"1"$"501"$"DUPIXENT"$"10"$"DUPILUMAB"',
    '"2"$"502"$"RINVOQ"$"11"$"UPADACITINIB"'
  ), file.path(ext_dir, "drug_product_ingredients.txt"))
  writeLines(c(
    '"1"$"1001"$"5"$"Days"$"Jours"$"Conjunctivitis"',
    '"2"$"1002"$"5"$"Days"$"Jours"$"Dry eye"',
    '"3"$"1003"$"3"$"Days"$"Jours"$"Herpes zoster"'
  ), file.path(ext_dir, "reactions.txt"))
  writeLines(c(
    '"1"$"1001"$"501"$"DUPIXENT"$"Atopic dermatitis"$"Dermatite atopique"'
  ), file.path(ext_dir, "report_drug_indication.txt"))

  clean <- pv_clean_database("canada", path = ext_dir)
  expect_equal(unique(clean$source_db), "CVARD")
  expect_setequal(unique(clean$primaryid), c("1001", "1003"))
  expect_false("ASPIRIN" %in% clean$drugname)
  expect_equal(unique(clean$prod_ai[clean$primaryid == "1001"]), "DUPILUMAB")
  expect_equal(unique(clean$severity[clean$primaryid == "1001"]), "Serious")
  expect_equal(attr(clean, "clean_summary")$duplicates_merged, 1)
})

test_that("jader_download_instructions and jader_clean_database harmonize JADER CSVs", {
  jd_dir <- tempfile("jader_test_")
  dir.create(jd_dir)
  on.exit(unlink(jd_dir, recursive = TRUE), add = TRUE)

  info <- pv_download_database("jader", dir = jd_dir, quiet = TRUE)
  expect_false(info$present)
  expect_true(grepl("pmda.go.jp", info$terms_url))

  demo <- data.frame(
    id = c("J-1", "J-2"), v2 = c("", ""), sex = c("\u5973\u6027", "\u7537\u6027"),
    age = c("30\u6b73\u4ee3", "40\u6b73\u4ee3"), v5 = c("", ""), v6 = c("", ""),
    yq = c("2021\u30fb\u7b2c\u4e00", "2022\u30fb\u7b2c\u4e09"),
    stringsAsFactors = FALSE
  )
  drug <- data.frame(
    id = c("J-1", "J-2", "J-2"), v2 = c("1", "1", "2"), v3 = c("", "", ""),
    role = c("\u88ab\u7591\u85ac", "\u88ab\u7591\u85ac", "\u4f75\u7528\u85ac"),
    gen = c("dupilumab", "upadacitinib", "aspirin"),
    brd = c("DUPIXENT", "RINVOQ", "ASPIRIN"),
    route = c("Subcutaneous", "Oral", "Oral"),
    v8 = "", v9 = "", v10 = "", v11 = "", v12 = "",
    indi = c("Atopic dermatitis", "Atopic dermatitis", "Pain"),
    stringsAsFactors = FALSE
  )
  reac <- data.frame(
    id = c("J-1", "J-2"), v2 = c("1", "1"), v3 = c("", ""),
    pt = c("Conjunctivitis", "Herpes zoster"),
    outc = c("Recovered", "Recovering"),
    stringsAsFactors = FALSE
  )
  utils::write.csv(demo, file.path(jd_dir, "demo202608.csv"), row.names = FALSE, fileEncoding = "UTF-8")
  utils::write.csv(drug, file.path(jd_dir, "drug202608.csv"), row.names = FALSE, fileEncoding = "UTF-8")
  utils::write.csv(reac, file.path(jd_dir, "reac202608.csv"), row.names = FALSE, fileEncoding = "UTF-8")

  info2 <- jader_download_instructions(jd_dir, quiet = TRUE)
  expect_true(info2$present)

  clean <- pv_clean_database("jader", path = jd_dir, encoding = "UTF-8")
  expect_equal(nrow(clean), 2)
  expect_equal(unique(clean$source_db), "JADER")
  expect_equal(clean$sex[clean$primaryid == "J-1"], "Female")
  expect_equal(clean$year[clean$primaryid == "J-1"], 2021L)
  expect_equal(clean$quarter[clean$primaryid == "J-2"], "q3")
  expect_false("aspirin" %in% clean$drugname)
})

test_that("eudravigilance_clean_database parses Level 1 CSVs and deduplicates across files", {
  ev_dir <- tempfile("ev_test_")
  dir.create(file.path(ev_dir, "dupilumab"), recursive = TRUE)
  dir.create(file.path(ev_dir, "upadacitinib"), recursive = TRUE)
  on.exit(unlink(ev_dir, recursive = TRUE), add = TRUE)

  info <- pv_download_database("eudravigilance", dir = ev_dir, quiet = TRUE)
  expect_true(grepl("adrreports.eu", info$portal_url))

  ev1 <- data.frame(
    `EU Local Number` = c("EU-EC-1001", "EU-EC-1002"),
    `Primary Source Country for Regulatory Purposes` = c("European Economic Area", "Non European Economic Area"),
    `Report Type` = c("Spontaneous", "Spontaneous"),
    `EV Gateway Receipt Date` = c("2022-05-10", "2022-05-11"),
    `Patient Sex` = c("Female", "Male"),
    `Patient Age Group` = c("18-64 Years", "18-64 Years"),
    `Reaction List PT (Duration - Outcome - Seriousness Criteria)` = c(
      "Conjunctivitis (n/a - Recovered - Other Medically Important Condition)<BR><BR>Dry eye (n/a - Unknown - )",
      "Conjunctivitis (n/a - Unknown - )"
    ),
    `Suspect/interacting Drug List (Drug Char - Indication PT - Action taken - [Duration - Dose - Route])` = c(
      "DUPIXENT [DUPILUMAB] (S - Dermatitis atopic - Dose not changed - [n/a - 300 mg - Subcutaneous use])",
      "DUPIXENT [DUPILUMAB] (S - Dermatitis atopic - n/a - [n/a - n/a - Subcutaneous use])"
    ),
    check.names = FALSE, stringsAsFactors = FALSE
  )
  # Duplicate EU-EC-1001 in second substance folder should be deduplicated
  ev2 <- ev1[1, , drop = FALSE]
  utils::write.csv(ev1, file.path(ev_dir, "dupilumab", "dupilumab_gateway2022.csv"), row.names = FALSE)
  utils::write.csv(ev2, file.path(ev_dir, "upadacitinib", "upadacitinib_gateway2022.csv"), row.names = FALSE)

  clean <- pv_clean_database("eudravigilance", path = ev_dir)
  expect_equal(unique(clean$source_db), "EudraVigilance")
  expect_equal(unique(clean$primaryid), "EU-EC-1001")
  expect_equal(nrow(clean), 2)
  expect_setequal(clean$pt, c("Conjunctivitis", "Dry eye"))
  expect_equal(unique(clean$indi_pt), "Dermatitis atopic")
  expect_equal(unique(clean$route), "Subcutaneous use")
  expect_equal(unique(clean$severity), "Serious")
  expect_equal(unique(clean$year), 2022L)
})

test_that("pv_load_databases selects single, subset, or all databases and compares signals", {
  dbs <- pv_databases()
  expect_setequal(unname(dbs), c("faers", "canada", "jader", "eudravigilance"))

  d_sub <- pv_load_databases(c("faers", "canada"), year = 2021)
  expect_setequal(unique(d_sub$source_db), c("FAERS", "CVARD"))

  d_all <- pv_load_databases("all", year = 2021)
  expect_setequal(unique(d_all$source_db), c("FAERS", "CVARD", "JADER", "EudraVigilance"))

  xdb <- cross_database_signals(d_all, c("aspirin", "warfarin"),
                                "Gastrointestinal haemorrhage", min_cases = 3)
  expect_equal(nrow(xdb$concordance), 2)
  expect_true(all(c("FAERS", "CVARD", "JADER", "EudraVigilance") %in% xdb$signals$database))
  expect_s3_class(phv_crossdb_ggplot(xdb, "ror"), "ggplot")

  res_all <- phv_analysis("Gastrointestinal haemorrhage", c("aspirin", "warfarin"),
                          databases = "all", year = 2021)
  expect_setequal(res_all$databases, c("FAERS", "CVARD", "JADER", "EudraVigilance"))
  expect_true(!is.null(res_all$cross_database))
  expect_equal(nrow(res_all$cross_database$concordance), 2)
})

test_that("pv_detect_dirs automatically locates FAERS, Canada, JADER, and EV under a root folder", {
  root <- tempfile("pv_auto_")
  dir.create(file.path(root, "faers_ascii"), recursive = TRUE)
  dir.create(file.path(root, "canada_vigilance"), recursive = TRUE)
  dir.create(file.path(root, "jader"), recursive = TRUE)
  dir.create(file.path(root, "eudravigilance_level1", "dupilumab"), recursive = TRUE)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  writeBin(charToRaw("PK\x03\x04"), file.path(root, "faers_ascii", "faers_ascii_2024q1.zip"))
  writeBin(charToRaw("PK\x03\x04"), file.path(root, "canada_vigilance", "extract_extrait.zip"))
  writeLines("id,v2,sex", file.path(root, "jader", "demo202608.csv"))
  writeLines("id,v2,v3,role", file.path(root, "jader", "drug202608.csv"))
  writeLines("id,v2,v3,pt", file.path(root, "jader", "reac202608.csv"))
  writeLines("EU Local Number", file.path(root, "eudravigilance_level1", "dupilumab", "dupilumab_gateway2024.csv"))

  det <- pv_detect_dirs(root, databases = "all")
  expect_true(grepl("faers_ascii$", det$faers))
  expect_true(grepl("extract_extrait\\.zip$", det$canada))
  expect_true(grepl("jader$", det$jader))
  expect_true(grepl("eudravigilance_level1", det$eudravigilance))
})
