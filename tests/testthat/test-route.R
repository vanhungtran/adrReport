# Route mix (case-level stacked bars) --------------------------------------

test_that("faers_route_bucket classifies common routes", {
  got <- faers_route_bucket(c(
    "Oral", "Subcutaneous", "Intravenous", "TOPICAL", "",
    "Ophthalmic", "Unknown", "Intramuscular"
  ))
  expect_equal(got, c(
    "Oral", "Subcutaneous", "IV/IM", "Local", "Missing/unknown",
    "Local", "Missing/unknown", "IV/IM"
  ))
})

test_that("phv_resolve_drugs handles drug, class, and intersection", {
  jak <- phv_resolve_drugs(category = "JAK inhibitors")
  expect_true(all(c("upadacitinib", "abrocitinib", "baricitinib") %in% jak))

  one <- phv_resolve_drugs(drugs = "Dupilumab")
  expect_equal(one, "dupilumab")

  inter <- phv_resolve_drugs(
    drugs = c("dupilumab", "aspirin"),
    category = "Interleukin inhibitors"
  )
  expect_equal(inter, "dupilumab")

  expect_error(phv_resolve_drugs(), "Provide")
  expect_error(phv_resolve_drugs(category = "Not a real class"), "Unknown")
})

test_that("phv_route_counts and ggplot work for class and subset", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  expect_true("route" %in% names(d))

  mix_class <- phv_route_counts(d, category = "JAK inhibitors")
  expect_true(all(c("drug", "drug_label", "bucket", "n", "n_drug", "pct") %in%
                    names(mix_class)))
  expect_true(all(mix_class$drug %in% phv_resolve_drugs(category = "JAK inhibitors")))
  # percents per drug sum to ~100 when n_drug > 0
  for (dr in unique(as.character(mix_class$drug[mix_class$n_drug > 0]))) {
    expect_equal(sum(mix_class$pct[mix_class$drug == dr]), 100, tolerance = 1e-6)
  }

  mix_sub <- phv_route_counts(
    d, drugs = c("dupilumab", "upadacitinib", "methotrexate")
  )
  expect_equal(sort(unique(as.character(mix_sub$drug))),
               c("dupilumab", "methotrexate", "upadacitinib"))

  p1 <- phv_route_ggplot(mix_class, category = "JAK inhibitors")
  expect_s3_class(p1, "ggplot")
  p2 <- phv_route_ggplot(d, drugs = "dupilumab")
  expect_s3_class(p2, "ggplot")
})

test_that("phv_route_counts collapses drug x case preferring systemic", {
  d <- data.frame(
    primaryid = c(1, 1, 2, 2),
    drugname = c("dupilumab", "dupilumab", "dupilumab", "dupilumab"),
    role_cod = "PS",
    route = c("Topical", "Subcutaneous", "Oral", ""),
    pt = "Eczema",
    stringsAsFactors = FALSE
  )
  mix <- phv_route_counts(d, drugs = "dupilumab")
  # case 1 -> Subcutaneous (beats Local); case 2 -> Oral (beats Missing)
  sc <- mix$n[mix$bucket == "Subcutaneous"]
  or <- mix$n[mix$bucket == "Oral"]
  expect_equal(sc, 1L)
  expect_equal(or, 1L)
  expect_equal(sum(mix$n), 2L)
})
