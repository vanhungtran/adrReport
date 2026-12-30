# Publication-grade composite & specialized pharmacovigilance figures ------
# Styled with crisp navy titles (#103F6F), minimal/classic axes, clean
# palettes, and patchwork alignment.

.pub_navy <- "#103F6F"

#' Multi-metric forest plot with aligned ROR / PRR / EBGM / BCPNN tile strip
#'
#' Two-panel publication figure combining a horizontal ROR (95% CI) forest plot
#' on the left (with subtle drug-category background shading and inline
#' labels) and an aligned 4-column colored metric tile strip
#' (\code{ROR | PRR | EBGM | BCPNN}) on the right.
#'
#' @param signals Output of \code{\link{signal_detection}} or
#'   \code{\link{signal_detection_groups}} containing \code{drug}, \code{ror},
#'   \code{ror_lower}, \code{ror_upper}, and optionally \code{prr},
#'   \code{ebgm}, \code{ic}, \code{event}, \code{drug_category}.
#' @param title Optional plot title.
#' @param subtitle Optional plot subtitle.
#'
#' @return A \pkg{patchwork} \code{ggplot} composite.
#' @export
phv_multimetric_forest_ggplot <- function(signals, title = NULL, subtitle = NULL) {
  d <- signals
  d <- d[is.finite(d$ror) & d$ror > 0 & is.finite(d$ror_lower) & is.finite(d$ror_upper),
         , drop = FALSE]
  if (nrow(d) == 0) stop("No complete positive ROR rows for multimetric forest.", call. = FALSE)

  # If multiple events per drug, pick each drug's peak ROR row
  d <- d[order(d$drug, -d$ror), , drop = FALSE]
  d <- d[!duplicated(d$drug), , drop = FALSE]

  if (!"drug_category" %in% names(d) || all(is.na(d$drug_category))) {
    cmap <- .drug_category_map()
    d$drug_category <- unname(cmap[tolower(trimws(d$drug))])
    d$drug_category[is.na(d$drug_category)] <- "Other"
  }
  d <- d[order(d$drug_category, -d$ror), , drop = FALSE]
  d$row_id <- seq_len(nrow(d))
  d$drug_f <- factor(d$drug, levels = rev(d$drug))
  d$inline_lbl <- if ("event" %in% names(d)) {
    sprintf("%.1f (%s)", d$ror, d$event)
  } else {
    sprintf("%.1f", d$ror)
  }

  # Left panel: forest plot with category tinting
  cats <- unique(d$drug_category)
  tint_pal <- rep(c("#FDECEC", "#EBF5FB", "#EAF7F0", "#FEF9E7", "#F4ECF7"),
                  length.out = length(cats))
  names(tint_pal) <- cats
  d$y_num <- as.numeric(d$drug_f)
  band_df <- data.frame(
    ymin = d$y_num - 0.5, ymax = d$y_num + 0.5,
    cat = d$drug_category, stringsAsFactors = FALSE
  )

  x_max <- max(d$ror_upper, na.rm = TRUE) * 1.45
  p_left <- ggplot2::ggplot(d, ggplot2::aes(x = ror, y = drug_f)) +
    ggplot2::geom_rect(
      data = band_df,
      ggplot2::aes(ymin = ymin, ymax = ymax, fill = cat),
      xmin = -Inf, xmax = Inf, alpha = 0.55, inherit.aes = FALSE
    ) +
    ggplot2::scale_fill_manual(values = tint_pal, name = "Drug category") +
    ggplot2::geom_vline(xintercept = 1, linetype = 2, colour = "#C44536", linewidth = 0.6) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = ror_lower, xmax = ror_upper),
                           width = 0, orientation = "y", colour = "#374151", linewidth = 0.6) +
    ggplot2::geom_point(shape = 18, size = 3.6, colour = "#1F9D8B") +
    ggplot2::geom_text(ggplot2::aes(x = ror_upper, label = inline_lbl),
                       hjust = -0.1, size = 3.0, colour = "#1F2937") +
    ggplot2::coord_cartesian(xlim = c(0, x_max)) +
    ggplot2::labs(x = "Reporting odds ratio (95% CI)", y = NULL) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      legend.position = "bottom",
      axis.text.y = ggplot2::element_text(colour = "#1F2937", face = "bold")
    )

  # Right panel: 4-column colored metric tile strip (ROR | PRR | EBGM | BCPNN)
  metrics <- c("ROR" = "ror", "PRR" = "prr", "EBGM" = "ebgm", "BCPNN" = "ic")
  tile_rows <- lapply(names(metrics), function(mlab) {
    col <- metrics[[mlab]]
    vals <- if (col %in% names(d)) as.numeric(d[[col]]) else rep(NA_real_, nrow(d))
    norm_v <- if (mlab == "BCPNN") {
      pmax(pmin(vals / 4, 1), -1)
    } else {
      pmax(pmin(log2(pmax(vals, 0.05)) / 4, 1), -1)
    }
    fmt_v <- if (mlab == "BCPNN") sprintf("%.2f", vals) else sprintf("%.1f", vals)
    data.frame(
      drug_f = d$drug_f,
      metric = mlab,
      val = vals,
      norm_v = norm_v,
      lbl = ifelse(is.na(vals), "n/a", fmt_v),
      stringsAsFactors = FALSE
    )
  })
  tdf <- do.call(rbind, tile_rows)
  tdf$metric <- factor(tdf$metric, levels = names(metrics))

  p_right <- ggplot2::ggplot(tdf, ggplot2::aes(x = metric, y = drug_f, fill = norm_v)) +
    ggplot2::geom_tile(colour = "white", linewidth = 1.1) +
    ggplot2::geom_text(ggplot2::aes(label = lbl), size = 3.0, colour = "#1F2937") +
    ggplot2::scale_x_discrete(position = "top") +
    ggplot2::scale_fill_gradient2(
      low = "#3B6FB6", mid = "#F5F5F5", high = "#C44536",
      midpoint = 0, limits = c(-1, 1), na.value = "#E5E7EB", guide = "none"
    ) +
    ggplot2::labs(x = NULL, y = NULL) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_blank(),
      axis.text.x.top = ggplot2::element_text(face = "bold", colour = .pub_navy)
    )

  patchwork::wrap_plots(p_left, p_right, widths = c(2.2, 1.3)) +
    patchwork::plot_annotation(
      title = title %||% "Disproportionality across ROR, PRR, EBGM, and BCPNN",
      subtitle = subtitle %||% "Left: peak ROR (95% CI) grouped by therapeutic category. Right: multi-method summary tiles.",
      theme = ggplot2::theme(
        plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 13),
        plot.subtitle = ggplot2::element_text(colour = "#4B5563", size = 9.5)
      )
    )
}

#' Publication-style reporting-flag bubble matrix grouped by drug category
#'
#' Bubble matrix where bubble size encodes exposed case count (\code{a}),
#' bubble colour encodes percentage share of each drug's flagged volume
#' (\code{100 * a / sum(a)}), inline labels show percentages, rows are grouped
#' by \code{drug_category}, and the right margin displays total cases per drug.
#'
#' @param group_signals Output of \code{\link{signal_detection_groups}} or
#'   \code{\link{signal_detection}}.
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_bubble_matrix_ggplot <- function(group_signals, title = NULL) {
  d <- group_signals
  d <- d[!is.na(d$a) & d$a > 0, , drop = FALSE]
  if (nrow(d) == 0) stop("No positive counts for bubble matrix.", call. = FALSE)

  if (!"drug_category" %in% names(d) || all(is.na(d$drug_category))) {
    cmap <- .drug_category_map()
    d$drug_category <- unname(cmap[tolower(trimws(d$drug))])
    d$drug_category[is.na(d$drug_category)] <- "Other"
  }
  tots <- stats::aggregate(a ~ drug, data = d, FUN = sum)
  names(tots)[2] <- "drug_tot"
  d <- merge(d, tots, by = "drug", all.x = TRUE)
  d$pct_vol <- 100 * d$a / pmax(d$drug_tot, 1)
  d$pct_lbl <- ifelse(d$pct_vol >= 10, sprintf("%.0f%%", d$pct_vol),
               ifelse(d$pct_vol >= 2, sprintf("%.1f%%", d$pct_vol), ""))
  d$txt_col <- ifelse(d$pct_vol >= 30, "white", "#1F2937")
  d$drug_lbl <- paste0(d$drug, "  (n=", format(d$drug_tot, big.mark = ","), ")")
  d <- d[order(d$drug_category, -d$drug_tot), , drop = FALSE]
  d$drug_lbl <- factor(d$drug_lbl, levels = rev(unique(d$drug_lbl)))

  ggplot2::ggplot(d, ggplot2::aes(x = event, y = drug_lbl, size = a, fill = pct_vol)) +
    ggplot2::geom_point(shape = 21, colour = "#08306B", stroke = 0.5, alpha = 0.92) +
    ggplot2::geom_text(ggplot2::aes(label = pct_lbl, colour = txt_col),
                       size = 2.7, fontface = "bold", show.legend = FALSE) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_fill_gradient(
      low = "#DEEBF7", high = "#08306B", name = "% of drug\nvolume"
    ) +
    ggplot2::scale_size_area(max_size = 14, name = "Cases (a)") +
    ggplot2::facet_grid(drug_category ~ ., scales = "free_y", space = "free_y", switch = "y") +
    ggplot2::labs(
      x = NULL, y = NULL,
      title = title %||% "Reporting-flag bubble matrix by drug category",
      subtitle = "Bubble size = exposed cases (a); colour & label = % of each drug's flagged volume"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 30, hjust = 1, colour = "#1F2937"),
      strip.placement = "outside",
      strip.text.y.left = ggplot2::element_text(angle = 0, face = "bold", colour = .pub_navy),
      strip.background = ggplot2::element_rect(fill = "#EDF2F7", colour = NA),
      panel.background = ggplot2::element_rect(fill = "#F8FAFC", colour = NA),
      panel.grid.major.x = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 13),
      plot.subtitle = ggplot2::element_text(colour = "#4B5563", size = 9.5)
    )
}

#' Circular bipartite reporting-flag atlas (drugs <-> adverse events)
#'
#' Arranges drugs along the bottom semicircle (sized by total flagged cases and
#' coloured by \code{drug_category}) and adverse event domains/terms along the
#' top semicircle, connected by smooth curved arcs weighted by case count or
#' ROR. Pure \pkg{ggplot2} implementation requiring no external graph layout
#' dependencies.
#'
#' @param signals Output of \code{\link{signal_detection_groups}} or
#'   \code{\link{signal_detection}}.
#' @param title Center title inside the circle (default
#'   \code{"ADR\nReporting\nAtlas"}).
#' @param only_signals Logical; draw links only for flagged signals (default
#'   \code{FALSE} draws all pairs with \code{a > 0}, highlighting stronger
#'   links).
#'
#' @return A \code{ggplot} object.
#' @export
phv_circular_atlas_ggplot <- function(signals, title = "ADR\nReporting\nAtlas",
                                      only_signals = FALSE) {
  d <- signals
  d <- d[!is.na(d$a) & d$a > 0, , drop = FALSE]
  if (isTRUE(only_signals) && "signal" %in% names(d)) {
    sub <- d[isTRUE_vec(d$signal), , drop = FALSE]
    if (nrow(sub) > 0) d <- sub
  }
  if (nrow(d) == 0) stop("No positive links for circular atlas.", call. = FALSE)

  if (!"drug_category" %in% names(d) || all(is.na(d$drug_category))) {
    cmap <- .drug_category_map()
    d$drug_category <- unname(cmap[tolower(trimws(d$drug))])
    d$drug_category[is.na(d$drug_category)] <- "Other"
  }

  drugs_u <- unique(d$drug)
  events_u <- unique(d$event)
  nd <- length(drugs_u); ne <- length(events_u)

  # Place events along top arc (15°..165°), drugs along bottom arc (205°..335°)
  ev_ang <- if (ne == 1) pi / 2 else seq(160, 20, length.out = ne) * pi / 180
  dr_ang <- if (nd == 1) 1.5 * pi else seq(205, 335, length.out = nd) * pi / 180

  dr_tot <- stats::aggregate(a ~ drug, data = d, FUN = sum)
  ev_tot <- stats::aggregate(a ~ event, data = d, FUN = sum)
  dr_cat <- stats::setNames(d$drug_category[!duplicated(d$drug)], d$drug[!duplicated(d$drug)])

  nodes_dr <- data.frame(
    name = drugs_u, kind = "Drug",
    angle = dr_ang, x = cos(dr_ang), y = sin(dr_ang),
    tot = dr_tot$a[match(drugs_u, dr_tot$drug)],
    cat = unname(dr_cat[drugs_u]),
    stringsAsFactors = FALSE
  )
  nodes_ev <- data.frame(
    name = events_u, kind = "Event",
    angle = ev_ang, x = cos(ev_ang), y = sin(ev_ang),
    tot = ev_tot$a[match(events_u, ev_tot$event)],
    cat = "Adverse event",
    stringsAsFactors = FALSE
  )
  nodes <- rbind(nodes_dr, nodes_ev)
  nodes$lx <- 1.15 * nodes$x
  nodes$ly <- 1.15 * nodes$y
  nodes$lbl <- paste0(nodes$name, "\n", format(nodes$tot, big.mark = ","))

  # Build smooth quadratic Bezier curves through origin-pulled control points
  t_seq <- seq(0, 1, length.out = 25)
  edge_list <- lapply(seq_len(nrow(d)), function(i) {
    di <- match(d$drug[i], nodes_dr$name)
    ei <- match(d$event[i], nodes_ev$name)
    x0 <- nodes_dr$x[di]; y0 <- nodes_dr$y[di]
    x2 <- nodes_ev$x[ei]; y2 <- nodes_ev$y[ei]
    # Control point pulled toward center (0, 0) for chord-like curvature
    xc <- 0.15 * (x0 + x2); yc <- 0.15 * (y0 + y2)
    bx <- (1 - t_seq)^2 * x0 + 2 * (1 - t_seq) * t_seq * xc + t_seq^2 * x2
    by <- (1 - t_seq)^2 * y0 + 2 * (1 - t_seq) * t_seq * yc + t_seq^2 * y2
    data.frame(
      edge_id = i, x = bx, y = by,
      cat = nodes_dr$cat[di], weight = d$a[i],
      stringsAsFactors = FALSE
    )
  })
  edges <- do.call(rbind, edge_list)

  # Subtle outer guide ring
  ring_t <- seq(0, 2 * pi, length.out = 200)
  ring <- data.frame(x = cos(ring_t), y = sin(ring_t))

  sub_txt <- sprintf("%d drugs · %d events · %d links · %s cases",
                     nd, ne, nrow(d), format(sum(d$a), big.mark = ","))

  ggplot2::ggplot() +
    ggplot2::geom_path(data = ring, ggplot2::aes(x = x, y = y),
                       colour = "#E2E8F0", linewidth = 0.5) +
    ggplot2::geom_path(
      data = edges,
      ggplot2::aes(x = x, y = y, group = edge_id, colour = cat, linewidth = weight),
      alpha = 0.35, show.legend = c(colour = TRUE, linewidth = FALSE)
    ) +
    ggplot2::scale_linewidth_continuous(range = c(0.4, 2.8)) +
    ggplot2::geom_point(
      data = nodes_dr,
      ggplot2::aes(x = x, y = y, size = tot, fill = cat),
      shape = 21, colour = "#1F2937", stroke = 0.7
    ) +
    ggplot2::geom_point(
      data = nodes_ev,
      ggplot2::aes(x = x, y = y, size = tot),
      shape = 21, fill = "#94A3B8", colour = "#1F2937", stroke = 0.6,
      show.legend = FALSE
    ) +
    ggplot2::scale_size_area(max_size = 10, guide = "none") +
    ggplot2::geom_text(
      data = nodes,
      ggplot2::aes(x = lx, y = ly, label = lbl),
      size = 2.8, lineheight = 0.9, colour = "#1F2937"
    ) +
    ggplot2::annotate("text", x = 0, y = 0.06, label = title,
                      fontface = "bold", size = 4.6, colour = .pub_navy, lineheight = 0.95) +
    ggplot2::annotate("text", x = 0, y = -0.22, label = sub_txt,
                      size = 2.7, colour = "#64748B") +
    ggplot2::coord_equal(xlim = c(-1.45, 1.45), ylim = c(-1.45, 1.45), clip = "off") +
    ggplot2::labs(colour = "Drug category", fill = "Drug category") +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.background = ggplot2::element_rect(fill = "#F8FAFC", colour = NA)
    )
}

#' Before-vs-after overlaid resolution bar chart
#'
#' Publication-style overlaid horizontal bar chart comparing a "before"
#' percentage/count (light grey bar behind) against an "after" percentage/count
#' (deep forest green bar in front), sorted descending by the "before" value —
#' ideal for showing reduction in unresolved drug names, routes, or duplicate
#' cases after cleaning.
#'
#' @param df A \code{data.frame} with columns \code{label}, \code{before}, and
#'   \code{after}.
#' @param before_label Legend label for the grey background bar.
#' @param after_label Legend label for the green foreground bar.
#' @param xlab X-axis label (default \code{"Unresolved cases (\%)"}).
#' @param title Optional plot title.
#'
#' @return A \code{ggplot} object.
#' @export
phv_resolution_bar_ggplot <- function(df,
                                      before_label = "Before standardization",
                                      after_label = "After dictionary / cleaning",
                                      xlab = "Unresolved cases (%)",
                                      title = NULL) {
  if (!all(c("label", "before", "after") %in% names(df))) {
    stop("`df` must have columns `label`, `before`, and `after`.", call. = FALSE)
  }
  d <- df[order(df$before), , drop = FALSE]
  d$label <- factor(d$label, levels = d$label)
  long <- rbind(
    data.frame(label = d$label, value = d$before, stage = before_label, stringsAsFactors = FALSE),
    data.frame(label = d$label, value = d$after, stage = after_label, stringsAsFactors = FALSE)
  )
  long$stage <- factor(long$stage, levels = c(before_label, after_label))

  ggplot2::ggplot(long, ggplot2::aes(x = value, y = label, fill = stage)) +
    ggplot2::geom_col(position = "identity", width = 0.72) +
    ggplot2::scale_fill_manual(values = stats::setNames(c("#CBD2D9", "#14613A"),
                                                        c(before_label, after_label)),
                               name = NULL) +
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0, 0.05))) +
    ggplot2::labs(
      x = xlab, y = NULL,
      title = title %||% "Deterministic resolution shrinks the unresolved pool"
    ) +
    ggplot2::theme_classic(base_size = 11) +
    ggplot2::theme(
      legend.position = c(0.75, 0.12),
      legend.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, hjust = 0.5)
    )
}

#' Multi-panel baseline characteristics dashboard (donuts, pyramid, year-sex, map)
#'
#' Builds a manuscript-grade multi-panel baseline dashboard modeled on
#' \code{PROPOSAL_fig_baseline_v2.png}:
#' (A) Age-sex pyramid, (B) Reports by year & sex (bars + lines),
#' (C) Administration route donut chart, (D) Reporter occupation donut chart,
#' (E) Seriousness outcome horizontal bars, and (F) World choropleth map (when
#' \pkg{maps} is installed).
#'
#' @param data Case-level \code{data.frame}.
#' @param drugs Optional character vector of drugs to restrict to.
#' @param drug_col Column name holding drug names (default \code{"drugname"}).
#' @param title Optional overall dashboard title.
#'
#' @return A \pkg{patchwork} \code{ggplot} composite.
#' @export
phv_baseline_dashboard_ggplot <- function(data, drugs = NULL,
                                          drug_col = "drugname",
                                          title = NULL) {
  d <- data
  if (!is.null(drugs) && drug_col %in% names(d)) {
    drugs_l <- unique(tolower(trimws(drugs)))
    d <- d[tolower(trimws(as.character(d[[drug_col]]))) %in% drugs_l, , drop = FALSE]
  }
  if ("primaryid" %in% names(d)) {
    d <- d[!duplicated(as.character(d$primaryid)), , drop = FALSE]
  }
  if (nrow(d) == 0) stop("No cases available for baseline dashboard.", call. = FALSE)

  make_donut <- function(vec, panel_title) {
    v <- as.character(vec)
    v[is.na(v) | !nzchar(trimws(v))] <- "Unknown"
    tab <- as.data.frame(sort(table(v), decreasing = TRUE), stringsAsFactors = FALSE)
    names(tab) <- c("cat", "n")
    if (nrow(tab) > 7) {
      top6 <- tab[1:6, , drop = FALSE]
      other <- data.frame(cat = "Other", n = sum(tab$n[7:nrow(tab)]), stringsAsFactors = FALSE)
      tab <- rbind(top6, other)
    }
    tab$pct <- 100 * tab$n / sum(tab$n)
    tab$cat <- factor(tab$cat, levels = tab$cat)
    ggplot2::ggplot(tab, ggplot2::aes(x = 2, y = pct, fill = cat)) +
      ggplot2::geom_col(width = 0.85, colour = "white", linewidth = 0.4) +
      ggplot2::coord_polar(theta = "y") +
      ggplot2::xlim(0.5, 2.5) +
      ggplot2::labs(title = panel_title, fill = NULL) +
      ggplot2::theme_void(base_size = 10) +
      ggplot2::theme(
        legend.position = "right",
        plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 10.5)
      )
  }

  # Panel A: Age-sex pyramid (pooled across selected drugs)
  p_a <- tryCatch({
    sub_a <- d[d$sex %in% c("Female", "Male") & !is.na(d$age_group), , drop = FALSE]
    agg <- as.data.frame(table(age_group = sub_a$age_group, sex = sub_a$sex),
                         stringsAsFactors = FALSE)
    names(agg)[3] <- "n"
    agg$signed_n <- ifelse(agg$sex == "Male", -agg$n, agg$n)
    age_ord <- intersect(c("0-17", "18-44", "45-64", "65-74", "75+"), unique(agg$age_group))
    agg$age_group <- factor(agg$age_group, levels = c(age_ord, setdiff(unique(agg$age_group), age_ord)))
    ggplot2::ggplot(agg, ggplot2::aes(x = signed_n, y = age_group, fill = sex)) +
      ggplot2::geom_col(width = 0.72) +
      ggplot2::scale_x_continuous(labels = function(x) abs(x)) +
      ggplot2::scale_x_continuous(breaks = sort(unique(agg$year))) +
      ggplot2::scale_fill_manual(values = c("Female" = "#1F9D8B", "Male" = "#A62639"), name = NULL) +
      ggplot2::labs(title = "A. Age and sex distribution", x = "Unique cases", y = NULL) +
      ggplot2::theme_minimal(base_size = 10) +
      ggplot2::theme(legend.position = "top",
                     plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 10.5))
  }, error = function(e) NULL)

  # Panel B: Reports by year and sex (bars + lines)
  p_b <- tryCatch({
    sub_b <- d[d$sex %in% c("Female", "Male") & !is.na(d$year), , drop = FALSE]
    agg <- as.data.frame(table(year = sub_b$year, sex = sub_b$sex), stringsAsFactors = FALSE)
    names(agg)[3] <- "n"
    agg$year <- as.integer(agg$year)
    ggplot2::ggplot(agg, ggplot2::aes(x = year, y = n, fill = sex, colour = sex)) +
      ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.7), width = 0.6, alpha = 0.85) +
      ggplot2::geom_line(linewidth = 0.7) +
      ggplot2::geom_point(size = 1.8) +
      ggplot2::scale_x_continuous(breaks = sort(unique(agg$year))) +
      ggplot2::scale_fill_manual(values = c("Female" = "#1F9D8B", "Male" = "#A62639"), name = NULL) +
      ggplot2::scale_colour_manual(values = c("Female" = "#146B5E", "Male" = "#7A1B2A"), name = NULL) +
      ggplot2::labs(title = "B. Reports by year and sex", x = "Year", y = "Unique cases") +
      ggplot2::theme_minimal(base_size = 10) +
      ggplot2::theme(legend.position = "top",
                     plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 10.5))
  }, error = function(e) NULL)

  # Panel C: Route donut
  p_c <- if ("route" %in% names(d)) {
    tryCatch(make_donut(faers_route_bucket(d$route), "C. Administration route"),
             error = function(e) NULL)
  } else NULL

  # Panel D: Reporter occupation donut
  p_d <- if ("reporter_type" %in% names(d)) {
    tryCatch(make_donut(d$reporter_type, "D. Reporter occupation"),
             error = function(e) NULL)
  } else NULL

  # Panel E: Seriousness outcome horizontal bars
  p_e <- if ("outcome" %in% names(d)) {
    tryCatch({
      tab <- as.data.frame(sort(table(d$outcome)), stringsAsFactors = FALSE)
      names(tab) <- c("outcome", "n")
      tab$outcome <- factor(tab$outcome, levels = tab$outcome)
      ggplot2::ggplot(tab, ggplot2::aes(x = n, y = outcome)) +
        ggplot2::geom_col(fill = "#756BB1", width = 0.65) +
        ggplot2::geom_text(ggplot2::aes(label = format(n, big.mark = ",")),
                           hjust = -0.12, size = 2.9, colour = "#374151") +
        ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0, 0.18))) +
        ggplot2::labs(title = "E. Seriousness / outcome categories",
                      x = "Unique cases", y = NULL) +
        ggplot2::theme_minimal(base_size = 10) +
        ggplot2::theme(panel.grid.major.y = ggplot2::element_blank(),
                       plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 10.5))
    }, error = function(e) NULL)
  } else NULL

  # Panel F: Geographic distribution (full-width bottom row)
  p_f <- tryCatch({
    if (requireNamespace("maps", quietly = TRUE)) {
      phv_geo_map_ggplot(d, title = "F. Geographic distribution of reports") +
        ggplot2::labs(subtitle = NULL)
    } else {
      phv_region_ggplot(d, title = "F. Geographic reporting regions")
    }
  }, error = function(e) NULL)

  top_panels <- Filter(Negate(is.null), list(p_a, p_b, p_c, p_d))
  if (length(top_panels) == 0 && is.null(p_e) && is.null(p_f)) {
    stop("No baseline panels could be constructed.", call. = FALSE)
  }

  rows <- list()
  if (length(top_panels) >= 2) {
    rows[[length(rows) + 1]] <- patchwork::wrap_plots(top_panels, ncol = 2)
  } else if (length(top_panels) == 1) {
    rows[[length(rows) + 1]] <- top_panels[[1]]
  }
  if (!is.null(p_e)) rows[[length(rows) + 1]] <- p_e
  if (!is.null(p_f)) rows[[length(rows) + 1]] <- p_f

  hts <- c(if (length(top_panels) > 0) 2.2 else NULL,
           if (!is.null(p_e)) 0.9 else NULL,
           if (!is.null(p_f)) 1.5 else NULL)

  patchwork::wrap_plots(rows, ncol = 1, heights = hts) +
    patchwork::plot_annotation(
      title = title %||% "Baseline characteristics of unique cases reporting adverse events",
      theme = ggplot2::theme(
        plot.title = ggplot2::element_text(face = "bold", colour = .pub_navy, size = 13)
      )
    )
}
