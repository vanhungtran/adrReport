test_that("match_drug_names with no dictionary reproduces plain normalization", {
  x <- c(" Aspirin ", "IBUPROFEN", "Warfarin")
  expect_equal(match_drug_names(x), tolower(trimws(x)))
})

test_that("long-form dictionary matches brand/synonym variants", {
  dict <- data.frame(
    generic = c("dupilumab", "tralokinumab"),
    variant = c("dupixent", "adbry"),
    stringsAsFactors = FALSE
  )
  r <- match_drug_names(c("DUPIXENT 300MG/2ML SYRINGE", "Adbry",
                         "dupilumab", "unlisted drug"), dict)
  expect_equal(r, c("dupilumab", "tralokinumab", "dupilumab", "unlisted drug"))
})

test_that("wide-form (generic/brand/synonym) dictionary is auto-detected", {
  dict <- data.frame(
    generic = c("DUPILUMAB", "TRALOKINUMAB"),
    brand = c("DUPIXENT", "ADBRY"),
    synonym = c("DUPILUMAB", "TRALOKINUMAB"),
    stringsAsFactors = FALSE
  )
  r <- match_drug_names(c("Dupixent inj", "some other drug"), dict)
  expect_equal(r, c("dupilumab", "some other drug"))
})

test_that("match_type exact vs word behave differently", {
  dict_exact <- data.frame(generic = "abc", variant = "AB",
                           match_type = "exact", stringsAsFactors = FALSE)
  r_exact <- match_drug_names(c("AB", "AB TABLET", "ABX"), dict_exact)
  expect_equal(r_exact, c("abc", "ab tablet", "abx"))

  dict_word <- data.frame(generic = "abc", variant = "AB",
                          match_type = "word", stringsAsFactors = FALSE)
  r_word <- match_drug_names(c("AB", "AB TABLET", "ABX"), dict_word)
  expect_equal(r_word, c("abc", "abc", "abx"))
})

test_that("a generic name matches its own self-referential row with no explicit entry", {
  dict <- data.frame(generic = "dupilumab", variant = "dupixent",
                     stringsAsFactors = FALSE)
  expect_equal(match_drug_names("Dupilumab", dict), "dupilumab")
})

test_that("dictionary row order determines match priority (first wins)", {
  dict <- data.frame(
    generic = c("drug_a", "drug_b"),
    variant = c("shared token", "shared token"),
    stringsAsFactors = FALSE
  )
  expect_equal(match_drug_names("shared token", dict), "drug_a")
})

test_that("a file-path dictionary is read and matched", {
  dict <- data.frame(generic = "dupilumab", variant = "dupixent",
                     stringsAsFactors = FALSE)
  tmp_csv <- tempfile(fileext = ".csv")
  write.csv(dict, tmp_csv, row.names = FALSE)
  expect_equal(match_drug_names("Dupixent", tmp_csv), "dupilumab")

  tmp_tsv <- tempfile(fileext = ".tsv")
  write.table(dict, tmp_tsv, sep = "\t", row.names = FALSE, quote = FALSE)
  expect_equal(match_drug_names("Dupixent", tmp_tsv), "dupilumab")
})

test_that("an invalid dictionary shape errors clearly", {
  expect_error(match_drug_names("x", data.frame(foo = 1)), "generic")
  expect_error(match_drug_names("x", data.frame(generic = "a")), "variant")
  expect_error(match_drug_names("x", 42), "data.frame")
})

test_that("drug_dictionary_template returns the documented empty skeleton", {
  tpl <- drug_dictionary_template()
  expect_equal(names(tpl), c("generic", "variant", "match_type"))
  expect_equal(nrow(tpl), 0)
})
