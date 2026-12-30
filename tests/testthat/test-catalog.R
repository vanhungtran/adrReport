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
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  expect_true("drug_category" %in% names(d))
  expect_true(all(nzchar(d$drug_category)))
})

test_that("phv_analysis annotates signals with drug_category", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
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

test_that("ae_domain_catalog, ae_domains, ae_domain_terms, drug_names, and pv_list_options work", {
  opts <- pv_list_options()
  expect_true(all(c("databases", "ae_domains", "ae_catalog",
                    "drug_categories", "drug_names", "drug_catalog") %in% names(opts)))
  expect_true(all(c("herpesvirus", "ocular", "gastrointestinal", "cardiovascular") %in% ae_domains()))
  expect_true("upadacitinib" %in% drug_names("JAK inhibitors"))
  expect_error(drug_names("NotARealCategory"), "Unknown drug category")
  expect_error(ae_domain_terms("not_a_domain"), "Unknown adverse event domain")

  dom_list <- ae_domain_terms(c("ocular", "herpesvirus"))
  expect_named(dom_list, c("ocular", "herpesvirus"))
  expect_true("Conjunctivitis" %in% dom_list$ocular)
})

test_that("phv_analysis accepts drug_category and ae_domain directly", {
  demo <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)

  res <- phv_analysis(
    ae_domain = c("gastrointestinal", "cardiovascular"),
    drug_category = "NSAIDs",
    data = d
  )
  expect_true("aspirin" %in% res$drugs)
  expect_true("ibuprofen" %in% res$drugs)
  expect_true(!is.null(res$group_signals))
  expect_setequal(unique(res$group_signals$event), c("gastrointestinal", "cardiovascular"))
})
