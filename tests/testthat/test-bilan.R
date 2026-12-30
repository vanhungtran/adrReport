test_that("bilan_paths and flow builder work on mini fixture", {
  root <- tempfile("bilan_mini_")
  rev <- file.path(root, "results", "revision")
  fig <- file.path(root, "review", "figures")
  dir.create(rev, recursive = TRUE)
  dir.create(fig, recursive = TRUE)
  utils::write.csv(
    data.frame(
      step = 1:7,
      label = paste("step", 1:7),
      n = c(1000, 900, 800, 700, 50, 30, 20),
      detail = "",
      stringsAsFactors = FALSE
    ),
    file.path(rev, "consort_flow.csv"),
    row.names = FALSE
  )
  paths <- bilan_fig_flow(rev, fig)
  expect_true(file.exists(paths[["png"]]))
  expect_true(file.exists(paths[["pdf"]]))
  expect_true("flow" %in% bilan_figure_keys())
  expect_error(bilan_paths(file.path(tempdir(), "no_such_bilan_root_xyz")))
})

test_that("bilan_config exposes AD11 and domains", {
  cfg <- bilan_config()
  expect_equal(length(cfg$ad11), 11)
  expect_equal(length(cfg$domain8), 8)
  expect_true("dupilumab" %in% cfg$ad11)
})
