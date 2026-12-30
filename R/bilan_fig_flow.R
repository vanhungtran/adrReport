# BILAN Figure 1: CONSORT-style case-selection flow -------------------------

#' Build the BILAN case-selection flow figure
#'
#' Ports \code{build_bilan_fig_flow.py}. Reads \code{consort_flow.csv}.
#'
#' @param revision_dir Path to \code{results/revision}.
#' @param fig_dir Output directory for PNG/PDF.
#' @return Named character vector of output paths.
#' @export
bilan_fig_flow <- function(revision_dir, fig_dir) {
  cfg <- bilan_config()
  csv <- .bilan_require(file.path(revision_dir, "consort_flow.csv"))
  rows <- .bilan_read_csv(csv)
  if (!all(c("step", "n") %in% names(rows))) {
    stop("consort_flow.csv must have columns step and n")
  }
  getn <- function(s) {
    hit <- rows$n[as.integer(rows$step) == as.integer(s)]
    if (!length(hit)) stop("Missing consort_flow step ", s)
    as.numeric(hit[1])
  }
  fmt <- function(n) format(as.integer(n), big.mark = ",", scientific = FALSE)

  older_removed <- fmt(getn(1) - getn(2))
  mc <- fmt(getn(7))
  headline_detail <- paste0(
    "IL-4/IL-13  481,547   ·   Immunosuppressants  434,393   ·   JAK  89,009\n",
    mc, " cases sit in two or more classes"
  )

  boxes <- data.frame(
    id = c("demo", "unique", "primary", "headline", "nemo"),
    x = c(50, 50, 50, 32, 78),
    y = c(90, 70, 50, 26, 26),
    w = c(88, 88, 88, 52, 32),
    h = c(13.5, 13.5, 13.5, 17.5, 17.5),
    fill = c(cfg$navy, cfg$blue, cfg$blue, cfg$orange, cfg$yellow),
    colour = c("white", "white", "white", "white", cfg$navy),
    title = c(
      "DEMO rows",
      "Unique cases",
      "Primary analysis · 11 AD therapies",
      "Headline-class union",
      "Nemolizumab only"
    ),
    nlab = c(fmt(getn(1)), fmt(getn(2)), fmt(getn(3)), fmt(getn(4)), fmt(getn(5))),
    detail = c(
      "2012Q4–2026Q2  ·  55 quarterly ASCII files",
      paste0("Latest caseversion kept  ·  ", older_removed, " older versions removed"),
      "Systemic PS+SS  ·  topical-like routes excluded",
      headline_detail,
      "In the 11-drug union;\nnot a headline class"
    ),
    stringsAsFactors = FALSE
  )

  arrows <- data.frame(
    x = c(50, 50, 32, 78),
    y = c(83.25, 63.25, 43.25, 43.25),
    yend = c(76.75, 56.75, 34.75, 34.75),
    stringsAsFactors = FALSE
  )

  p <- ggplot2::ggplot() +
    ggplot2::geom_segment(
      data = arrows,
      ggplot2::aes(x = x, xend = x, y = y, yend = yend),
      arrow = ggplot2::arrow(length = grid::unit(0.18, "cm"), type = "closed"),
      colour = "#2B3A4A", linewidth = 0.7
    ) +
    ggplot2::geom_tile(
      data = boxes,
      ggplot2::aes(x = x, y = y, width = w, height = h, fill = fill),
      colour = NA
    ) +
    ggplot2::geom_text(
      data = boxes,
      ggplot2::aes(x = x, y = y + h * 0.22, label = title, colour = colour),
      fontface = "bold", size = 3.6
    ) +
    ggplot2::geom_text(
      data = boxes,
      ggplot2::aes(x = x, y = y + h * 0.02, label = nlab, colour = colour),
      fontface = "bold", size = 3.6
    ) +
    ggplot2::geom_text(
      data = boxes,
      ggplot2::aes(x = x, y = y - h * 0.28, label = detail, colour = colour),
      size = 2.6, lineheight = 0.95
    ) +
    ggplot2::scale_fill_identity() +
    ggplot2::scale_colour_identity() +
    ggplot2::coord_cartesian(xlim = c(0, 100), ylim = c(14, 106), expand = FALSE) +
    ggplot2::labs(title = "A. Case-selection flow") +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(
        face = "bold", colour = cfg$navy, size = 13, hjust = 0,
        margin = ggplot2::margin(b = 6)
      ),
      plot.margin = ggplot2::margin(8, 8, 8, 8)
    )

  .bilan_save(p, "bilan_fig_flow", fig_dir, width = 13.75, height = 8.7, dpi = 200)
}
