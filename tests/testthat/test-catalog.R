test_that("drug_catalog returns unique drugs with categories", {
  cat <- drug_catalog()
  expect_true(all(c("drug", "category") %in% names(cat)))
  expect_true(nrow(cat) > 50)
  # every drug should appear exactly once
  expect_equal(length(unique(cat$drug)), nrow(cat))
  # categories are non-empty
  expect_true(all(nzchar(cat$category)))
})

test_that("drug_categories returns sorted unique categories", {
  cats <- drug_categories()
  expect_true(length(cats) >= 20)
  expect_equal(cats, sort(unique(cats)))
  expect_true("Interleukin inhibitors" %in% cats)
  expect_true("JAK inhibitors" %in% cats)
  expect_true("NSAIDs" %in% cats)
})

test_that("demo data is annotated with drug_category", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  expect_true("drug_category" %in% names(d))
  expect_true(all(nzchar(d$drug_category)))
})

test_that("phv_analysis annotates signals with drug_category", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res <- phv_analysis("Atopic dermatitis",
                      c("dupilumab", "upadacitinib"),
                      data = d)
  expect_true("drug_category" %in% names(res$signals))
  expect_true("drug_category" %in% names(res$summary))
  expect_equal(
    res$signals$drug_category[res$signals$drug == "dupilumab"],
    "Interleukin inhibitors"
  )
})
