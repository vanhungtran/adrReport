# Route-of-administration mix (case-level stacked bars) --------------------

#' Standard FAERS route buckets used by route-mix plots
#'
#' Ordered factor levels and default colours for Oral / Subcutaneous / IV-IM /
#' Local / Missing-unknown, matching the case-level rule used in the AD FAERS
#' manuscript figures.
#'
#' @return A list with \code{levels} (character) and \code{colours} (named
#'   character vector).
#' @export
#'
#' @examples
#' faers_route_buckets()$levels
faers_route_buckets <- function() {
  levels <- c("Oral", "Subcutaneous", "IV/IM", "Local", "Missing/unknown")
  colours <- c(
    Oral = "#1B9E77",
    Subcutaneous = "#7570B3",
    `IV/IM` = "#E6AB02",
    Local = "#D95F02",
    `Missing/unknown` = "#B3B3B3"
  )
  list(levels = levels, colours = colours)
}

#' Map a raw FAERS route string to a coarse administration bucket
#'
#' Collapses free-text \code{route} values into Oral, Subcutaneous, IV/IM,
#' Local (topical / ophthalmic / transdermal / cutaneous), or Missing/unknown.
#'
#' @param route Character vector of raw FAERS route values.
#' @return A character vector the same length as \code{route}, with values in
#'   \code{\link{faers_route_buckets}()$levels}.
#' @export
#'
#' @examples
#' faers_route_bucket(c("Oral", "Subcutaneous", "TOPICAL", "", "Intravenous"))
faers_route_bucket <- function(route) {
  s <- trimws(as.character(route))
  s[is.na(route) | !nzchar(s)] <- ""
  out <- rep("Missing/unknown", length(s))
  low <- tolower(s)
  miss <- low %in% c("", "unknown", "unk", "other", "n/a", "na", "none",
                     "not specified", "unspecified")
  out[!miss & stringr::str_detect(
    low, "(^|[^a-z])oral(\\s+use)?([^a-z]|$)"
  )] <- "Oral"
  still <- out == "Missing/unknown" & !miss
  out[still & stringr::str_detect(
    low, "(^|[^a-z])(subcutaneous(\\s+use)?|under the skin)([^a-z]|$)"
  )] <- "Subcutaneous"
  still <- out == "Missing/unknown" & !miss
  out[still & stringr::str_detect(
    low, "(^|[^a-z])(intravenous|parenteral|intramuscular(\\s+use)?)([^a-z]|$)"
  )] <- "IV/IM"
  still <- out == "Missing/unknown" & !miss
  out[still & stringr::str_detect(
    low,
    "(^|[^a-z])(topical|ophthalmic|transdermal)([^a-z]|$)|(^|[^a-z])cutaneous([^a-z]|$)"
  )] <- "Local"
  out
}

#' Resolve target drugs from names and/or a therapeutic category
#'
#' Convenience helper for route-mix (and other) plots: pick a single drug, a
#' subset of drugs, and/or an entire \code{\link{drug_catalog}} category.
#'
#' @param drugs Character vector of generic drug names (case-insensitive).
#'   Optional when \code{category} is supplied.
#' @param category Character; one or more categories from
#'   \code{\link{drug_categories}}. When both \code{drugs} and
#'   \code{category} are given, the intersection is returned.
#' @param catalog Optional catalog \code{data.frame} with columns
#'   \code{drug} and \code{category} (defaults to \code{\link{drug_catalog}}).
#'
#' @return A character vector of lowercase generic names, unique and sorted in
#'   catalog order when possible.
#' @export
#'
#' @examples
#' phv_resolve_drugs(category = "JAK inhibitors")
#' phv_resolve_drugs(drugs = c("Dupilumab", "UPADACITINIB"))
#' phv_resolve_drugs(drugs = c("dupilumab", "aspirin"),
#'                   category = "Interleukin inhibitors")
phv_resolve_drugs <- function(drugs = NULL, category = NULL,
                              catalog = drug_catalog()) {
  if (is.null(drugs) && is.null(category)) {
    stop("Provide `drugs`, `category`, or both.")
  }
  stopifnot(all(c("drug", "category") %in% names(catalog)))
  cat_df <- catalog
  cat_df$drug <- tolower(trimws(as.character(cat_df$drug)))
  cat_df$category <- as.character(cat_df$category)

  from_cat <- NULL
  if (!is.null(category)) {
    cats <- unique(trimws(as.character(category)))
    unknown <- setdiff(cats, unique(cat_df$category))
    if (length(unknown)) {
      stop("Unknown categor", if (length(unknown) == 1) "y" else "ies",
           ": ", paste(unknown, collapse = ", "),
           ". See drug_categories().")
    }
    from_cat <- cat_df$drug[cat_df$category %in% cats]
  }

  from_drugs <- NULL
  if (!is.null(drugs)) {
    from_drugs <- unique(tolower(trimws(as.character(drugs))))
    from_drugs <- from_drugs[nzchar(from_drugs)]
    if (length(from_drugs) == 0) {
      stop("`drugs` is empty after normalisation.")
    }
  }

  if (!is.null(from_cat) && !is.null(from_drugs)) {
    out <- intersect(from_drugs, from_cat)
    if (length(out) == 0) {
      stop("No overlap between supplied drugs and categor",
           if (length(category) == 1) "y" else "ies", ".")
    }
  } else if (!is.null(from_cat)) {
    out <- from_cat
  } else {
    out <- from_drugs
  }

  # Prefer catalog order for known drugs; append any extras at the end.
  known <- unique(cat_df$drug)
  ordered <- c(known[known %in% out], setdiff(out, known))
  ordered
}

.route_priority <- function() {
  b <- faers_route_buckets()$levels
  stats::setNames(seq_along(b) - 1L, b)
}

.title_case_drug <- function(x) {
  x <- as.character(x)
  paste0(toupper(substr(x, 1L, 1L)), substr(x, 2L, nchar(x)))
}

#' Case-level route mix counts for selected drugs
#'
#' For each drug x case, collapses multiple drug rows to a single preferred
#' route bucket (systemic routes preferred over Local; otherwise
#' Missing/unknown), then returns percent-stacked composition suitable for
#' \code{\link{phv_route_ggplot}}.
#'
#' Target drugs can be supplied as a vector (\code{drugs}), a therapeutic
#' \code{category} from \code{\link{drug_catalog}}, or both (intersection).
#'
#' @param data Case-level data.frame with at least a drug column and a route
#'   column (or blank routes, treated as Missing/unknown). Prefer also a case
#'   id column (\code{primaryid} or \code{caseid}).
#' @param drugs Character vector of target generics. Optional if
#'   \code{category} is set.
#' @param category Character; drug class / catalog category to expand.
#' @param drug_col,route_col,case_col,role_col Column names.
#' @param roles Character; \code{role_cod} values to keep. Default
#'   \code{c("PS", "SS")}. Set to \code{NULL} to keep all roles.
#' @param drug_labels Optional named character vector mapping generic -> axis
#'   label. Defaults to title case.
#'
#' @return A \code{data.frame} with columns \code{drug}, \code{drug_label},
#'   \code{drug_category}, \code{bucket}, \code{n}, \code{n_drug}, \code{pct}.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo, stringsAsFactors = FALSE)
#' mix <- phv_route_counts(d, category = "JAK inhibitors")
#' head(mix)
phv_route_counts <- function(data, drugs = NULL, category = NULL,
                             drug_col = "drugname", route_col = "route",
                             case_col = NULL, role_col = "role_cod",
                             roles = c("PS", "SS"),
                             drug_labels = NULL) {
  if (!drug_col %in% names(data)) {
    stop("Drug column '", drug_col, "' not found in data.")
  }
  targets <- phv_resolve_drugs(drugs = drugs, category = category)
  if (is.null(case_col)) {
    case_col <- if ("caseid" %in% names(data)) "caseid" else "primaryid"
  }
  if (!case_col %in% names(data)) {
    stop("Case id column '", case_col,
         "' not found. Supply case_col= or add primaryid/caseid.")
  }

  has_route <- route_col %in% names(data)
  route_raw <- if (has_route) data[[route_col]] else rep(NA_character_, nrow(data))

  drugv <- tolower(trimws(as.character(data[[drug_col]])))
  keep <- drugv %in% targets
  if (role_col %in% names(data) && !is.null(roles)) {
    rolev <- toupper(trimws(as.character(data[[role_col]])))
    keep <- keep & (is.na(data[[role_col]]) | rolev %in% toupper(roles))
  }
  if (!any(keep)) {
    stop("No rows matched the requested drugs",
         if (!is.null(category)) " / category", ".")
  }

  sub <- data.frame(
    drug = drugv[keep],
    case_id = as.character(data[[case_col]][keep]),
    bucket = faers_route_bucket(route_raw[keep]),
    stringsAsFactors = FALSE
  )
  prio <- .route_priority()
  sub$prio <- unname(prio[sub$bucket])

  # Prefer systemic over local over missing within drug x case
  ord <- order(sub$prio, method = "radix")
  sub <- sub[ord, , drop = FALSE]
  key <- paste(sub$drug, sub$case_id, sep = "\r")
  best <- !duplicated(key)

  collapsed <- sub[best, c("drug", "bucket"), drop = FALSE]
  tab <- as.data.frame(table(drug = collapsed$drug, bucket = collapsed$bucket),
                       stringsAsFactors = FALSE)
  names(tab)[names(tab) == "Freq"] <- "n"
  tab$n <- as.integer(tab$n)

  # Complete drug x bucket grid
  grid <- expand.grid(
    drug = targets,
    bucket = faers_route_buckets()$levels,
    stringsAsFactors = FALSE
  )
  mix <- merge(grid, tab, by = c("drug", "bucket"), all.x = TRUE)
  mix$n[is.na(mix$n)] <- 0L
  mix$n_drug <- ave(mix$n, mix$drug, FUN = sum)
  mix$pct <- ifelse(mix$n_drug > 0, 100 * mix$n / mix$n_drug, 0)

  cat_map <- .drug_category_map()
  mix$drug_category <- unname(cat_map[mix$drug])
  mix$drug_category[is.na(mix$drug_category)] <- ""

  if (is.null(drug_labels)) {
    labs <- stats::setNames(.title_case_drug(targets), targets)
  } else {
    labs <- drug_labels
    missing <- setdiff(targets, names(labs))
    if (length(missing)) {
      labs <- c(labs, stats::setNames(.title_case_drug(missing), missing))
    }
  }
  mix$drug_label <- unname(labs[mix$drug])

  # Keep target order
  mix$drug <- factor(mix$drug, levels = targets)
  mix$bucket <- factor(mix$bucket, levels = faers_route_buckets()$levels)
  mix <- mix[order(mix$drug, mix$bucket), , drop = FALSE]
  rownames(mix) <- NULL
  mix[, c("drug", "drug_label", "drug_category", "bucket", "n", "n_drug", "pct")]
}

#' Stacked bar chart of FAERS route mix by drug
#'
#' 100\% horizontal stacked bars of case-level route composition for one drug,
#' a drug class (\code{category}), or an arbitrary subset. Segment labels show
#' percent and \code{n} for chunks at or above \code{label_min_pct}.
#'
#' @param mix Output of \code{\link{phv_route_counts}}, or a case-level
#'   \code{data.frame} passed through to \code{phv_route_counts} when
#'   \code{drugs}/\code{category} are supplied.
#' @param drugs,category Forwarded to \code{\link{phv_route_counts}} when
#'   \code{mix} is raw case data.
#' @param title,subtitle Optional plot title / subtitle.
#' @param label_min_pct Minimum segment percent to label (default 5.5).
#' @param palette Optional named colours for buckets; defaults to
#'   \code{\link{faers_route_buckets}()$colours}.
#' @param ... Extra arguments forwarded to \code{\link{phv_route_counts}} when
#'   building counts from raw data.
#'
#' @return A \code{ggplot} object.
#' @export
#'
#' @examples
#' demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
#' d <- read.csv(demo, stringsAsFactors = FALSE)
#' phv_route_ggplot(d, category = "JAK inhibitors")
#' phv_route_ggplot(d, drugs = c("dupilumab", "tralokinumab", "upadacitinib"))
phv_route_ggplot <- function(mix, drugs = NULL, category = NULL,
                             title = NULL, subtitle = NULL,
                             label_min_pct = 5.5,
                             palette = NULL, ...) {
  if (!is.data.frame(mix)) {
    stop("`mix` must be a data.frame (route counts or case-level FAERS data).")
  }
  needed <- c("drug", "bucket", "n", "pct")
  if (!all(needed %in% names(mix))) {
    mix <- phv_route_counts(mix, drugs = drugs, category = category, ...)
  }
  if (!"drug_label" %in% names(mix)) {
    mix$drug_label <- .title_case_drug(as.character(mix$drug))
  }

  # Drop drugs with zero cases (can appear when expanding a category)
  keep_drugs <- unique(as.character(mix$drug[mix$n_drug > 0]))
  if ("n_drug" %in% names(mix)) {
    mix <- mix[as.character(mix$drug) %in% keep_drugs, , drop = FALSE]
  }
  if (nrow(mix) == 0 || sum(mix$n) == 0) {
    stop("No route-coded cases to plot for the requested drugs.")
  }

  drug_order <- unique(as.character(mix$drug))
  label_map <- stats::setNames(
    as.character(mix$drug_label), as.character(mix$drug)
  )
  label_map <- label_map[!duplicated(names(label_map))]
  axis_levels <- rev(unname(label_map[drug_order]))

  plot_df <- mix
  plot_df$drug_f <- factor(plot_df$drug_label, levels = axis_levels)
  plot_df$bucket <- factor(
    as.character(plot_df$bucket),
    levels = faers_route_buckets()$levels
  )
  plot_df$lab <- ifelse(
    plot_df$pct >= label_min_pct & plot_df$n > 0,
    sprintf(
      "%.0f%%\nn = %s",
      plot_df$pct,
      format(plot_df$n, big.mark = ",", scientific = FALSE)
    ),
    ""
  )
  plot_df$lab_col <- ifelse(
    as.character(plot_df$bucket) %in% c("IV/IM", "Local"),
    "#222222", "white"
  )

  cols <- palette %||% faers_route_buckets()$colours
  n_drugs <- length(axis_levels)
  default_title <- if (!is.null(category) && length(category) == 1 &&
                       is.null(drugs)) {
    paste("FAERS route mix:", category)
  } else if (n_drugs == 1) {
    paste("FAERS route mix:", axis_levels)
  } else {
    paste0("FAERS route mix (", n_drugs, " drugs)")
  }

  ggplot2::ggplot(plot_df, ggplot2::aes(x = pct, y = drug_f, fill = bucket)) +
    ggplot2::geom_col(width = 0.72, colour = "white", linewidth = 0.3) +
    ggplot2::geom_text(
      ggplot2::aes(label = lab, colour = lab_col),
      position = ggplot2::position_stack(vjust = 0.5),
      size = 2.35, lineheight = 0.92, show.legend = FALSE
    ) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_fill_manual(
      values = cols, breaks = faers_route_buckets()$levels, name = NULL,
      drop = FALSE
    ) +
    ggplot2::scale_x_continuous(
      breaks = seq(0, 100, 20),
      expand = ggplot2::expansion(mult = c(0, 0.02))
    ) +
    ggplot2::coord_cartesian(xlim = c(0, 100)) +
    ggplot2::labs(
      title = title %||% default_title,
      subtitle = subtitle %||% "Case-level % stacked; each segment shows % and n",
      x = "% of unique cases",
      y = NULL,
      caption = paste(
        "Systemic routes preferred over local; blank/unknown if neither.",
        "Local = topical / ophthalmic / transdermal / cutaneous.",
        sprintf("Segments <%.1f%% unlabeled.", label_min_pct)
      )
    ) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      legend.position = "bottom",
      legend.direction = "horizontal",
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", size = 12, hjust = 0),
      plot.subtitle = ggplot2::element_text(size = 9.5, colour = "#444444"),
      plot.caption = ggplot2::element_text(size = 7.5, colour = "#555555",
                                           hjust = 0),
      axis.title.x = ggplot2::element_text(size = 9),
      axis.text = ggplot2::element_text(colour = "#243447"),
      plot.margin = ggplot2::margin(8, 12, 8, 8)
    ) +
    ggplot2::guides(fill = ggplot2::guide_legend(nrow = 1))
}
