# BILAN AD manuscript figure/table configuration ---------------------------

#' Default BILAN AD analysis constants
#'
#' Shared drug / class / domain labels and colours used by the manuscript
#' figure builders (\code{\link{generate_bilan_figures}}).
#'
#' @return A named list of character vectors and palettes.
#' @export
bilan_config <- function() {
  ad11 <- c(
    "dupilumab", "tralokinumab", "lebrikizumab", "nemolizumab",
    "upadacitinib", "abrocitinib", "baricitinib",
    "methotrexate", "cyclosporine", "azathioprine", "mycophenolate"
  )
  drug_label <- c(
    dupilumab = "Dupilumab", tralokinumab = "Tralokinumab",
    lebrikizumab = "Lebrikizumab", nemolizumab = "Nemolizumab",
    upadacitinib = "Upadacitinib", abrocitinib = "Abrocitinib",
    baricitinib = "Baricitinib", methotrexate = "Methotrexate",
    cyclosporine = "Cyclosporine", azathioprine = "Azathioprine",
    mycophenolate = "Mycophenolate"
  )
  drug_class <- c(
    dupilumab = "il4_il13_biologic", tralokinumab = "il4_il13_biologic",
    lebrikizumab = "il4_il13_biologic", nemolizumab = "il31_biologic",
    upadacitinib = "jak_inhibitor", abrocitinib = "jak_inhibitor",
    baricitinib = "jak_inhibitor",
    methotrexate = "conventional_immunosuppressant",
    cyclosporine = "conventional_immunosuppressant",
    azathioprine = "conventional_immunosuppressant",
    mycophenolate = "conventional_immunosuppressant"
  )
  class_label <- c(
    il4_il13_biologic = "IL-4/IL-13 biologics",
    il31_biologic = "IL-31 biologic",
    jak_inhibitor = "JAK inhibitors",
    conventional_immunosuppressant = "Immunosuppressants"
  )
  class_color <- c(
    "IL-4/IL-13 biologics" = "#0072B2",
    "IL-31 biologic" = "#56B4E9",
    "Immunosuppressants" = "#D95F02",
    "JAK inhibitors" = "#009E73"
  )
  domain8 <- c(
    ocular_inflammation = "Ocular inflammation",
    herpesvirus_viral_infection = "Herpesvirus / viral",
    serious_infection = "Serious infection",
    cardiovascular_thrombotic = "Cardiovascular / thrombotic",
    metabolic_lipid = "Metabolic / lipid",
    hepatic_laboratory = "Hepatic laboratory",
    hematologic = "Hematologic",
    malignancy = "Malignancy"
  )
  domain_color <- c(
    "Serious infection" = "#c44536",
    "Herpesvirus / viral" = "#7b3294",
    "Ocular inflammation" = "#2b8cbe",
    "Cardiovascular / thrombotic" = "#b2182b",
    "Malignancy" = "#6c757d",
    "Hematologic" = "#5f6f95",
    "Hepatic laboratory" = "#e09f3e",
    "Metabolic / lipid" = "#009688"
  )
  list(
    ad11 = ad11,
    drug_label = drug_label,
    drug_class = drug_class,
    class_label = class_label,
    class_color = class_color,
    domain8 = domain8,
    domain8_order = unname(domain8),
    domain_color = domain_color,
    navy = "#103F6F",
    blue = "#2969B0",
    orange = "#C8631E",
    yellow = "#F2C230",
    accent = "#B63737",
    grey = "#B4BFCC"
  )
}

#' Resolve standard BILAN analysis paths under a repo root
#'
#' @param bilan_root Path to the ideaB / BILAN analysis repository root
#'   (contains \code{results/}, \code{intermediate/}, \code{review/}).
#' @return A named list of directory paths.
#' @export
bilan_paths <- function(bilan_root) {
  root <- normalizePath(bilan_root, winslash = "/", mustWork = TRUE)
  list(
    root = root,
    results = file.path(root, "results"),
    revision = file.path(root, "results", "revision"),
    intermediate = file.path(root, "intermediate"),
    figures = file.path(root, "review", "figures"),
    tables = file.path(root, "review", "tables")
  )
}

.bilan_require <- function(path, what = "file") {
  if (!file.exists(path)) {
    stop("Missing BILAN ", what, ": ", path, call. = FALSE)
  }
  path
}

.bilan_save <- function(plot, stem, fig_dir, width, height, dpi = 180) {
  dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)
  png <- file.path(fig_dir, paste0(stem, ".png"))
  pdf <- file.path(fig_dir, paste0(stem, ".pdf"))
  ggplot2::ggsave(png, plot, width = width, height = height, dpi = dpi, bg = "white")
  ggplot2::ggsave(pdf, plot, width = width, height = height, bg = "white")
  c(png = png, pdf = pdf)
}

.bilan_read_csv <- function(path, ...) {
  .bilan_require(path)
  utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE, ...)
}

.bilan_read_tsv <- function(path, ...) {
  .bilan_require(path)
  utils::read.delim(path, stringsAsFactors = FALSE, check.names = FALSE, ...)
}

#' Available BILAN manuscript figure builders
#' @return Character vector of builder keys for \code{\link{generate_bilan_figures}}.
#' @export
bilan_figure_keys <- function() {
  c(
    "flow", "atlas", "comparator", "comparator_drugs", "comparator_forest",
    "baseline", "combined_context", "bubble", "classbg", "primary_summary",
    "route", "drug_level_table"
  )
}

#' Regenerate BILAN manuscript figures and tables
#'
#' Reads precomputed outputs under \code{bilan_root} (\code{results/revision},
#' domain TSVs, optional intermediate parquets) and writes PNG/PDF figures
#' (and the drug-level table) with the same filenames used by the manuscript.
#'
#' @param bilan_root Path to the ideaB analysis repository.
#' @param which Character vector of keys from \code{\link{bilan_figure_keys}},
#'   or \code{"all"}.
#' @param out_dir Optional override for figure output directory (default
#'   \code{<bilan_root>/review/figures}).
#' @param table_dir Optional override for table output directory.
#' @param quiet Suppress progress messages.
#'
#' @return A named list of output path vectors.
#' @export
#'
#' @examples
#' \dontrun{
#' generate_bilan_figures(
#'   "C:/Users/tranh/OneDrive/ideaB_network_pharmacovigilance"
#' )
#' }
generate_bilan_figures <- function(bilan_root,
                                   which = "all",
                                   out_dir = NULL,
                                   table_dir = NULL,
                                   quiet = FALSE) {
  paths <- bilan_paths(bilan_root)
  fig_dir <- out_dir %||% paths$figures
  tab_dir <- table_dir %||% paths$tables
  dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)
  dir.create(tab_dir, showWarnings = FALSE, recursive = TRUE)

  keys <- if (identical(which, "all")) bilan_figure_keys() else which
  unknown <- setdiff(keys, bilan_figure_keys())
  if (length(unknown)) {
    stop("Unknown figure key(s): ", paste(unknown, collapse = ", "))
  }

  out <- list()
  run1 <- function(key, expr) {
    if (!quiet) message("bilan: building ", key, " ...")
    out[[key]] <<- force(expr)
  }

  if ("flow" %in% keys) {
    run1("flow", bilan_fig_flow(paths$revision, fig_dir))
  }
  if ("atlas" %in% keys) {
    run1("atlas", bilan_fig_atlas(paths$results, fig_dir))
  }
  if ("comparator" %in% keys) {
    run1("comparator", bilan_fig_comparator(paths$revision, fig_dir))
  }
  if ("comparator_drugs" %in% keys) {
    run1("comparator_drugs", bilan_fig_comparator_drugs(paths$revision, fig_dir))
  }
  if ("comparator_forest" %in% keys) {
    run1("comparator_forest",
         bilan_fig_comparator_forest(paths$revision, fig_dir))
  }
  if ("baseline" %in% keys) {
    run1("baseline",
         bilan_fig_baseline(paths$revision, paths$intermediate, fig_dir))
  }
  if ("combined_context" %in% keys) {
    run1("combined_context",
         bilan_fig_combined_context(paths$results, paths$revision,
                                    paths$intermediate, fig_dir))
  }
  if ("bubble" %in% keys) {
    run1("bubble", bilan_fig_bubble_combined(paths$results, fig_dir))
  }
  if ("classbg" %in% keys) {
    run1("classbg", bilan_fig_classbg(paths$results, paths$revision, fig_dir))
  }
  if ("primary_summary" %in% keys) {
    run1("primary_summary",
         bilan_fig_primary_summary(paths$revision, fig_dir))
  }
  if ("route" %in% keys) {
    run1("route",
         bilan_fig_route(paths$intermediate, fig_dir, tab_dir))
  }
  if ("drug_level_table" %in% keys) {
    run1("drug_level_table",
         bilan_table_drug_level(paths$revision, tab_dir))
  }

  if (!quiet) message("bilan: wrote ", length(out), " figure/table group(s)")
  out
}
