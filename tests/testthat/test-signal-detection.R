test_that("contingency_table computes correct 2x2 counts", {
  d <- data.frame(
    primaryid = 1:6,
    drugname = c("aspirin", "aspirin", "aspirin", "ibuprofen", "ibuprofen", "ibuprofen"),
    pt = c("GI bleed", "GI bleed", "Nausea", "Nausea", "Headache", "Headache"),
    stringsAsFactors = FALSE
  )
  ct <- contingency_table(d, "aspirin", "GI bleed")
  expect_equal(unname(ct["a"]), 2)  # aspirin + GI bleed
  expect_equal(unname(ct["b"]), 1)  # aspirin without GI bleed
  expect_equal(unname(ct["c"]), 0)  # no aspirin with GI bleed
  expect_equal(unname(ct["d"]), 3)  # neither
})

test_that("ror_signal computes ROR and CI", {
  # a=30, b=70, c=10, d=890 -> strong positive signal
  r <- ror_signal(30, 70, 10, 890)
  expect_true(r$ror > 1)
  expect_true(r$lower > 1)  # signal criterion
  expect_true(r$signal)
})

test_that("prr_signal flags classical signal", {
  # a=120, b=880, c=40, d=8960 -> classical PRR signal with adequate counts
  r <- prr_signal(120, 880, 40, 8960)
  expect_true(r$prr >= 2)
  expect_true(r$signal)
})

test_that("ebgm_signal returns posterior bounds", {
  r <- ebgm_signal(a = 50, e = 10)
  expect_true(r$ebgm > 1)
  expect_true(r$eb05 <= r$ebgm)
  expect_true(r$ebgm <= r$eb95)
})

test_that("bcpnn_signal computes IC bounds", {
  r <- bcpnn_signal(50, 150, 400, 7400)
  expect_true(is.finite(r$ic))
  expect_true(r$ic025 <= r$ic)
  expect_true(r$ic <= r$ic975)
})

test_that("signal_detection returns one row per drug-event pair", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res <- signal_detection(d, c("aspirin", "ibuprofen"), "Atopic dermatitis")
  expect_equal(nrow(res), 2)
  expect_true(all(c("drug", "event", "a", "ror", "prr", "ic", "ebgm", "signal") %in% names(res)))
})

test_that("signal_detection adds BH q-values that never gate `signal`", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res <- signal_detection(d, c("aspirin", "ibuprofen", "dupilumab"), "Atopic dermatitis")
  expect_true(all(c("ror_q", "prr_q") %in% names(res)))
  ok <- !is.na(res$ror_p) & !is.na(res$ror_q)
  expect_true(all(res$ror_q[ok] >= res$ror_p[ok] - 1e-9))
  # q-values are purely additive - signal is still driven by nominal
  # thresholds (any() with na.rm, since below-min_cases rows are NA not FALSE)
  sig_cols <- res[, c("ror_signal", "prr_signal", "bcpnn_signal", "ebgm_signal")]
  expected <- unname(apply(sig_cols, 1, function(x) any(x, na.rm = TRUE)))
  expect_equal(res$signal, expected)
})

test_that("contingency_table background restricts all four cells", {
  d <- data.frame(
    drugname = c("a", "a", "a", "b", "b"),
    pt = c("x", "x", "y", "x", "y"),
    stringsAsFactors = FALSE
  )
  ct_all <- contingency_table(d, "a", "x")
  expect_equal(unname(ct_all), c(2, 1, 1, 1))

  bg <- c(TRUE, TRUE, TRUE, FALSE, FALSE)  # drop both "b" rows
  ct_bg <- contingency_table(d, "a", "x", background = bg)
  expect_equal(unname(ct_bg), c(2, 1, 0, 0))
})

test_that("signal_detection comparator narrows the background consistently", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  res_all <- signal_detection(d, "dupilumab", "Atopic dermatitis")
  res_cmp <- signal_detection(d, "dupilumab", "Atopic dermatitis",
                              comparator = c("upadacitinib", "abrocitinib"))
  expect_equal(res_all$a, res_cmp$a)   # exposure counts are unaffected
  expect_lt(sum(res_cmp[, c("a", "b", "c", "d")]),
           sum(res_all[, c("a", "b", "c", "d")]))
})

test_that("a logical comparator that excludes the target drug warns", {
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  d <- read.csv(demo, stringsAsFactors = FALSE)
  all_false <- rep(FALSE, nrow(d))
  expect_warning(
    signal_detection(d, "dupilumab", "Atopic dermatitis", comparator = all_false),
    "excludes all rows"
  )
})
