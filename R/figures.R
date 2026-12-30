# Manuscript-style figure helpers for HTML reports -------------------------

.case_id_col <- function(data, case_col = NULL) {
  if (!is.null(case_col) && case_col %in% names(data)) return(case_col)
  if ("caseid" %in% names(data)) return("caseid")
  if ("primaryid" %in% names(data)) return("primaryid")
  stop("No case id column found (expected primaryid or caseid).")
}

.drug_subset <- function(data, drugs, drug_col = "drugname",
                         role_col = "role_cod", roles = c("PS", "SS")) {
  targets <- unique(tolower(trimws(drugs)))
  drugv <- tolower(trimws(as.character(data[[drug_col]])))
  keep <- drugv %in% targets
  if (role_col %in% names(data) && !is.null(roles)) {
    rolev <- toupper(trimws(as.character(data[[role_col]])))
    keep <- keep & (is.na(data[[role_col]]) | rolev %in% toupper(roles))
  }
  out <- data[keep, , drop = FALSE]
  out$.drug <- tolower(trimws(as.character(out[[drug_col]])))
  out
}

.title_drugs <- function(drugs) {
  paste0(toupper(substr(drugs, 1L, 1L)), substr(drugs, 2L, nchar(drugs)))
}

#' Top preferred terms among screened drugs
#'
#' @param data Case-level FAERS data.
#' @param drugs Target drugs.
#' @param n Maximum number of events to return.
#' @param drug_col,event_col,case_col Column names.
#' @return Character vector of preferred terms (original casing from data).
#' @export
phv_top_events <- function(data, drugs, n = 12,
                           drug_col = "drugname", event_col = "pt",
                           case_col = NULL) {
  case_col <- .case_id_col(data, case_col)
  sub <- .drug_subset(data, drugs, drug_col)
  if (nrow(sub) == 0) return(character(0))
  pt <- as.character(sub[[event_col]])
  id <- as.character(sub[[case_col]])
  key <- paste(id, tolower(trimws(pt)), sep = "\r")
  uniq <- !duplicated(key) & !is.na(pt) & nzchar(pt)
  tab <- sort(table(pt[uniq]), decreasing = TRUE)
  names(tab)[seq_len(min(n, length(tab)))]
}

#' Study-selection flow counts for screened drugs
#'
#' Generic stand-in for the manuscript CONSORT-style flow: all rows -> role
#' filter -> unique cases on screened drugs -> cases with the disease PT ->
#' cases with known systemic route (when route is available).
#'
#' @inheritParams phv_route_counts
#' @param disease Optional disease / PT for the disease-case box.
#' @param event_col Event column name.
#' @return A \code{data.frame} with \code{step}, \code{label}, \code{n}.
#' @export
phv_case_flow <- function(data, drugs, disease = NULL,
                          drug_col = "drugname", event_col = "pt",
                          route_col = "route", case_col = NULL,
                          role_col = "role_cod",
                          roles = c("PS", "SS")) {
  case_col <- .case_id_col(data, case_col)
  targets <- unique(tolower(trimws(drugs)))
  n_rows <- nrow(data)
  has_role <- role_col %in% names(data)
  if (has_role && !is.null(roles)) {
    rolev <- toupper(trimws(as.character(data[[role_col]])))
    role_keep <- is.na(data[[role_col]]) | rolev %in% toupper(roles)
  } else {
    role_keep <- rep(TRUE, nrow(data))
  }
  n_role <- sum(role_keep)

  d1 <- data[role_keep, , drop = FALSE]
  drugv <- tolower(trimws(as.character(d1[[drug_col]])))
  on_drug <- drugv %in% targets
  d2 <- d1[on_drug, , drop = FALSE]
  n_drug_rows <- nrow(d2)
  n_drug_cases <- length(unique(as.character(d2[[case_col]])))

  n_disease <- NA_integer_
  if (!is.null(disease) && event_col %in% names(d2)) {
    ev <- tolower(trimws(as.character(d2[[event_col]])))
    hit <- ev %in% tolower(trimws(disease))
    n_disease <- length(unique(as.character(d2[[case_col]][hit])))
  }

  n_known_sys <- NA_integer_
  if (route_col %in% names(d2)) {
    buck <- faers_route_bucket(d2[[route_col]])
    sys <- buck %in% c("Oral", "Subcutaneous", "IV/IM")
    # case-level: any systemic row for case x drug
    key <- paste(d2[[case_col]], d2[[drug_col]], sep = "\r")
    best <- !duplicated(paste(key, as.integer(!sys), sep = "\r"))
    # prefer systemic: sort sys TRUE first
    ord <- order(key, !sys)
    tmp <- d2[ord, , drop = FALSE]
    tb <- faers_route_bucket(tmp[[route_col]])
    tk <- paste(tmp[[case_col]], tolower(tmp[[drug_col]]), sep = "\r")
    keep <- !duplicated(tk)
    n_known_sys <- sum(tb[keep] %in% c("Oral", "Subcutaneous", "IV/IM"))
  }

  steps <- data.frame(
    step = seq_len(5),
    label = c(
      "All loaded rows",
      paste0("Role filter (", paste(roles %||% "all", collapse = "/"), ")"),
      "Rows for screened drugs",
      "Unique cases on screened drugs",
      if (!is.null(disease)) paste0("Unique cases with PT: ", disease)
      else "Unique cases with disease PT"
    ),
    n = c(n_rows, n_role, n_drug_rows, n_drug_cases,
          if (is.na(n_disease)) n_drug_cases else n_disease),
    stringsAsFactors = FALSE
  )
  if (!is.na(n_known_sys)) {
    steps <- rbind(
      steps,
      data.frame(
        step = 6L,
        label = "Case-drug pairs with known systemic route",
        n = n_known_sys,
        stringsAsFactors = FALSE
      )
    )
  }
  steps
}

#' Flow diagram of case selection
#'
#' @param flow Output of \code{\link{phv_case_flow}}, or case-level data passed
#'   through to \code{phv_case_flow} when \code{drugs} is supplied.
#' @param drugs,disease Forwarded when \code{flow} is raw data.
#' @param title Plot title.
#' @param ... Extra arguments to \code{\link{phv_case_flow}}.
#' @return A \code{ggplot} object.
#' @export
phv_flow_ggplot <- function(flow, drugs = NULL, disease = NULL,
                            title = "Case selection flow", ...) {
  if (!is.data.frame(flow) || !all(c("step", "label", "n") %in% names(flow))) {
    if (is.null(drugs)) stop("Provide `drugs` when `flow` is raw case data.")
    flow <- phv_case_flow(flow, drugs = drugs, disease = disease, ...)
  }
  d <- flow
  d$y <- rev(seq_len(nrow(d)))
  d$lab <- sprintf("%s\nn = %s", d$label, format(d$n, big.mark = ","))
  ggplot2::ggplot(d, ggplot2::aes(x = 1, y = y)) +
    ggplot2::geom_tile(width = 0.92, height = 0.72,
                       fill = "#D6E6F5", colour = "#163F6F", linewidth = 0.6) +
    ggplot2::geom_text(ggplot2::aes(label = lab), size = 3.2,
                       lineheight = 0.95, colour = "#163F6F") +
    ggplot2::scale_y_continuous(NULL, breaks = NULL) +
    ggplot2::scale_x_continuous(NULL, breaks = NULL, limits = c(0.4, 1.6)) +
    ggplot2::labs(title = title,
                  subtitle = "Generic FAERS selection steps for the screened drugs") +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", colour = "#163F6F"),
      plot.subtitle = ggplot2::element_text(colour = "#555555"),
      plot.margin = ggplot2::margin(8, 12, 8, 12)
    )
}

#' 100% stacked composition of a covariate by drug
#'
#' @param data Case-level data.
#' @param drugs Target drugs.
#' @param covariate Column to stack (e.g. \code{"sex"}, \code{"age_group"}).
#' @param drug_col,case_col Column names.
#' @param title Optional title.
#' @param palette Optional named colours.
#' @return A \code{ggplot}, or \code{NULL} if the covariate is absent.
#' @export
phv_composition_ggplot <- function(data, drugs, covariate,
                                   drug_col = "drugname", case_col = NULL,
                                   title = NULL, palette = NULL) {
  if (!covariate %in% names(data)) return(NULL)
  case_col <- .case_id_col(data, case_col)
  sub2 <- .drug_subset(data, drugs, drug_col)
  if (nrow(sub2) == 0) return(NULL)
  sub2$level <- as.character(sub2[[covariate]])
  sub2$level[is.na(sub2$level) | !nzchar(sub2$level)] <- "Unknown"
  ord <- order(sub2$.drug, sub2[[case_col]])
  sub2 <- sub2[ord, , drop = FALSE]
  keep <- !duplicated(paste(sub2$.drug, sub2[[case_col]], sep = "\r"))
  sub2 <- sub2[keep, , drop = FALSE]

  tab <- as.data.frame(table(drug = sub2$.drug, level = sub2$level),
                       stringsAsFactors = FALSE)
  names(tab)[3] <- "n"
  tab$n <- as.integer(tab$n)
  tab$n_drug <- ave(tab$n, tab$drug, FUN = sum)
  tab$pct <- ifelse(tab$n_drug > 0, 100 * tab$n / tab$n_drug, 0)
  drug_levels <- rev(.title_drugs(intersect(tolower(drugs), unique(tab$drug))))
  tab$drug_f <- factor(.title_drugs(tab$drug), levels = drug_levels)

  p <- ggplot2::ggplot(tab, ggplot2::aes(x = pct, y = drug_f, fill = level)) +
    ggplot2::geom_col(width = 0.72, colour = "white", linewidth = 0.25) +
    ggplot2::scale_x_continuous(breaks = seq(0, 100, 20),
                                expand = ggplot2::expansion(mult = c(0, 0.02))) +
    ggplot2::coord_cartesian(xlim = c(0, 100)) +
    ggplot2::labs(
      title = title %||% paste("Composition by", covariate),
      x = "% of unique cases", y = NULL, fill = NULL
    ) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.major.y = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", size = 11)
    )
  if (!is.null(palette)) {
    p <- p + ggplot2::scale_fill_manual(values = palette)
  }
  p
}

#' Baseline characteristic panels for screened drugs
#'
#' Builds the generic stand-ins for the manuscript baseline figure: sex, age
#' group, severity, reporter type, region, and route (when present).
#'
#' @param data Case-level data.
#' @param drugs Target drugs.
#' @param covariates Character vector of covariate columns to plot.
#' @param ... Passed to \code{\link{phv_composition_ggplot}}.
#' @return A named list of \code{ggplot} objects (absent covariates omitted).
#' @export
phv_baseline_gglist <- function(data, drugs,
                                covariates = c("sex", "age_group", "severity",
                                               "reporter_type", "region"),
                                ...) {
  out <- list()
  for (cv in covariates) {
    p <- phv_composition_ggplot(
      data, drugs, cv,
      title = paste0("Baseline: ", cv, " mix"),
      ...
    )
    if (!is.null(p)) out[[cv]] <- p
  }
  if ("route" %in% names(data)) {
    out[["route"]] <- tryCatch(
      phv_route_ggplot(data, drugs = drugs,
                       title = "Baseline: route mix",
                       subtitle = "Case-level % stacked"),
      error = function(e) NULL
    )
  }
  Filter(Negate(is.null), out)
}

#' Cumulative unique cases by year for screened drugs
#'
#' @param data Case-level data with a \code{year} column.
#' @param drugs Target drugs.
#' @param drug_col,case_col Column names.
#' @param title Plot title.
#' @return A \code{ggplot}, or \code{NULL} if \code{year} is missing.
#' @export
phv_cumulative_ggplot <- function(data, drugs,
                                  drug_col = "drugname", case_col = NULL,
                                  title = "Cumulative unique cases by year") {
  if (!"year" %in% names(data)) return(NULL)
  case_col <- .case_id_col(data, case_col)
  sub <- .drug_subset(data, drugs, drug_col)
  if (nrow(sub) == 0) return(NULL)
  sub$year <- as.integer(sub$year)
  sub <- sub[!is.na(sub$year), , drop = FALSE]
  ord <- order(sub$.drug, sub[[case_col]], sub$year)
  sub <- sub[ord, , drop = FALSE]
  # first year observed for each case x drug
  keep <- !duplicated(paste(sub$.drug, sub[[case_col]], sep = "\r"))
  first <- sub[keep, , drop = FALSE]
  tab <- as.data.frame(table(drug = first$.drug, year = first$year),
                       stringsAsFactors = FALSE)
  names(tab)[3] <- "n_new"
  tab$n_new <- as.integer(tab$n_new)
  tab$year <- as.integer(as.character(tab$year))
  tab <- tab[order(tab$drug, tab$year), , drop = FALSE]
  tab$n_cum <- ave(tab$n_new, tab$drug, FUN = cumsum)
  tab$drug_f <- factor(.title_drugs(tab$drug),
                       levels = .title_drugs(intersect(tolower(drugs), unique(tab$drug))))

  ggplot2::ggplot(tab, ggplot2::aes(x = year, y = n_cum, colour = drug_f)) +
    ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::geom_point(size = 1.8) +
    ggplot2::labs(title = title, x = "Year", y = "Cumulative unique cases",
                  colour = NULL) +
    ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold")
    ) +
    ggplot2::guides(colour = ggplot2::guide_legend(nrow = 2))
}

#' Drug x event case-count bubble chart
#'
#' Generic stand-in for the manuscript drug x domain bubble atlas, using the
#' top preferred terms (or a user-supplied event list).
#'
#' @param data Case-level data.
#' @param drugs Target drugs.
#' @param events Optional event list; default \code{\link{phv_top_events}}.
#' @param n_events Used when \code{events} is \code{NULL}.
#' @param drug_col,event_col,case_col Column names.
#' @param title Plot title.
#' @return A \code{ggplot}.
#' @export
phv_bubble_ggplot <- function(data, drugs, events = NULL, n_events = 12,
                              drug_col = "drugname", event_col = "pt",
                              case_col = NULL,
                              title = "Drug x event reporting bubble") {
  case_col <- .case_id_col(data, case_col)
  if (is.null(events)) {
    events <- phv_top_events(data, drugs, n = n_events,
                             drug_col = drug_col, event_col = event_col,
                             case_col = case_col)
  }
  if (length(events) == 0) stop("No events available for bubble plot.")
  sub <- .drug_subset(data, drugs, drug_col)
  ev_l <- tolower(trimws(events))
  pt <- tolower(trimws(as.character(sub[[event_col]])))
  sub <- sub[pt %in% ev_l, , drop = FALSE]
  # map back to display labels
  lab_map <- stats::setNames(events, tolower(trimws(events)))
  sub$event <- unname(lab_map[tolower(trimws(as.character(sub[[event_col]])))])
  key <- paste(sub$.drug, sub[[case_col]], sub$event, sep = "\r")
  sub <- sub[!duplicated(key), , drop = FALSE]
  tab <- as.data.frame(table(drug = sub$.drug, event = sub$event),
                       stringsAsFactors = FALSE)
  names(tab)[3] <- "n"
  tab$n <- as.integer(tab$n)
  tab <- tab[tab$n > 0, , drop = FALSE]
  tab$drug_f <- factor(.title_drugs(tab$drug),
                       levels = .title_drugs(intersect(tolower(drugs), unique(tab$drug))))
  tab$event_f <- factor(tab$event, levels = rev(events[events %in% tab$event]))

  ggplot2::ggplot(tab, ggplot2::aes(x = drug_f, y = event_f, size = n, colour = n)) +
    ggplot2::geom_point(alpha = 0.85) +
    ggplot2::scale_size_area(max_size = 14) +
    ggplot2::scale_colour_gradient(low = "#DEEBF7", high = "#08519C") +
    ggplot2::labs(title = title, x = NULL, y = NULL, size = "Cases", colour = "Cases") +
    ggplot2::theme_bw(base_size = 10) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 35, hjust = 1),
      plot.title = ggplot2::element_text(face = "bold"),
      legend.position = "right"
    )
}

#' 100% stacked mix of top events by drug
#'
#' @inheritParams phv_bubble_ggplot
#' @return A \code{ggplot}.
#' @export
phv_event_mix_ggplot <- function(data, drugs, events = NULL, n_events = 8,
                                 drug_col = "drugname", event_col = "pt",
                                 case_col = NULL,
                                 title = "Top-event mix by drug") {
  case_col <- .case_id_col(data, case_col)
  if (is.null(events)) {
    events <- phv_top_events(data, drugs, n = n_events,
                             drug_col = drug_col, event_col = event_col,
                             case_col = case_col)
  }
  sub <- .drug_subset(data, drugs, drug_col)
  ev_l <- tolower(trimws(events))
  pt <- tolower(trimws(as.character(sub[[event_col]])))
  sub$event <- ifelse(pt %in% ev_l,
                      unname(stats::setNames(events, ev_l)[pt]),
                      "Other")
  key <- paste(sub$.drug, sub[[case_col]], sub$event, sep = "\r")
  # one row per case x drug x event bucket: collapse to primary event per case?
  # Use all event rows but unique case-drug-event
  sub <- sub[!duplicated(key), , drop = FALSE]
  tab <- as.data.frame(table(drug = sub$.drug, event = sub$event),
                       stringsAsFactors = FALSE)
  names(tab)[3] <- "n"
  tab$n <- as.integer(tab$n)
  tab$n_drug <- ave(tab$n, tab$drug, FUN = sum)
  tab$pct <- ifelse(tab$n_drug > 0, 100 * tab$n / tab$n_drug, 0)
  levels_ev <- c(events, "Other")
  tab$event <- factor(tab$event, levels = levels_ev)
  tab$drug_f <- factor(.title_drugs(tab$drug),
                       levels = rev(.title_drugs(intersect(tolower(drugs), unique(tab$drug)))))

  ggplot2::ggplot(tab, ggplot2::aes(x = pct, y = drug_f, fill = event)) +
    ggplot2::geom_col(width = 0.72, colour = "white", linewidth = 0.25) +
    ggplot2::scale_x_continuous(breaks = seq(0, 100, 20),
                                expand = ggplot2::expansion(mult = c(0, 0.02))) +
    ggplot2::coord_cartesian(xlim = c(0, 100)) +
    ggplot2::labs(title = title, x = "% of drug-event rows (unique case x PT)",
                  y = NULL, fill = NULL) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      legend.position = "bottom",
      panel.grid.major.y = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold")
    ) +
    ggplot2::guides(fill = ggplot2::guide_legend(nrow = 2))
}

#' Drug x event ROR heatmap
#'
#' @param signals Output of \code{\link{signal_detection}} spanning multiple
#'   events, or case-level \code{data} with \code{drugs}/\code{events}.
#' @param drugs,events,data Used when \code{signals} is raw data.
#' @param metric Colour metric: \code{"ror"}, \code{"prr"}, \code{"ebgm"}, \code{"ic"}.
#' @param min_cases Forwarded to \code{signal_detection}.
#' @param title Plot title.
#' @param ... Extra arguments to \code{signal_detection}.
#' @return A \code{ggplot}.
#' @export
phv_ror_heatmap_ggplot <- function(signals,
                                   metric = c("ror", "prr", "ebgm", "ic"),
                                   title = NULL) {
  metric <- match.arg(metric)
  if (!is.data.frame(signals) || !all(c("drug", "event") %in% names(signals))) {
    stop("`signals` must be a data.frame from signal_detection().")
  }
  if (!metric %in% names(signals)) {
    stop("Metric '", metric, "' not present in signals table.")
  }
  d <- signals
  d$val <- d[[metric]]
  d <- d[is.finite(d$val), , drop = FALSE]
  if (nrow(d) == 0) stop("No finite values for metric '", metric, "'.")
  d$drug_f <- factor(.title_drugs(d$drug),
                     levels = unique(.title_drugs(d$drug)))
  d$event_f <- factor(d$event, levels = rev(unique(as.character(d$event))))
  nullv <- if (metric == "ic") 0 else 1
  ggplot2::ggplot(d, ggplot2::aes(x = drug_f, y = event_f, fill = val)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.3) +
    ggplot2::scale_fill_gradient2(
      low = "#2166AC", mid = "#F7F7F7", high = "#B2182B",
      midpoint = nullv, name = toupper(metric)
    ) +
    ggplot2::labs(
      title = title %||% paste0("Drug x event ", toupper(metric), " heatmap"),
      x = NULL, y = NULL
    ) +
    ggplot2::theme_minimal(base_size = 10) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 35, hjust = 1),
      plot.title = ggplot2::element_text(face = "bold"),
      panel.grid = ggplot2::element_blank()
    )
}

#' Forest plot of stratified signals
#'
#' @param strat_signals Output of \code{\link{stratified_signal}}.
#' @param metric One of \code{"ror"}, \code{"prr"}, \code{"ic"}, \code{"ebgm"}.
#' @param title Plot title.
#' @return A \code{ggplot}.
#' @export
phv_stratum_forest_ggplot <- function(strat_signals,
                                      metric = c("ror", "prr", "ic", "ebgm"),
                                      title = NULL) {
  metric <- match.arg(metric)
  cols <- switch(metric,
                 ror  = c(pt = "ror", lower = "ror_lower", upper = "ror_upper"),
                 prr  = c(pt = "prr", lower = "prr_lower", upper = "prr_upper"),
                 ic   = c(pt = "ic",  lower = "ic025",     upper = "ic975"),
                 ebgm = c(pt = "ebgm", lower = "eb05",     upper = "eb95"))
  need <- c("drug", "level", unname(cols))
  if (!all(need %in% names(strat_signals))) {
    stop("strat_signals is missing columns for metric '", metric, "'.")
  }
  d <- strat_signals[, need, drop = FALSE]
  names(d) <- c("drug", "level", "pt", "lower", "upper")
  d <- d[stats::complete.cases(d), , drop = FALSE]
  if (metric != "ic") {
    d <- d[d$pt > 0 & d$lower > 0 & d$upper > 0, , drop = FALSE]
  }
  if (nrow(d) == 0) stop("No complete stratified rows for metric '", metric, "'.")
  d$label <- paste0(.title_drugs(d$drug), " | ", d$level)
  d$label <- factor(d$label, levels = rev(unique(d$label)))
  nullv <- if (metric == "ic") 0 else 1

  p <- ggplot2::ggplot(d, ggplot2::aes(x = pt, y = label, colour = level)) +
    ggplot2::geom_vline(xintercept = nullv, linetype = 2, colour = "grey50") +
    ggplot2::geom_point(size = 2.2) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lower, xmax = upper),
                           orientation = "y", width = 0.2)
  if (metric != "ic") p <- p + ggplot2::scale_x_log10()
  p +
    ggplot2::labs(
      x = toupper(metric), y = NULL, colour = "Stratum",
      title = title %||% paste("Stratified", toupper(metric), "forest")
    ) +
    ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(
      legend.position = "bottom",
      plot.title = ggplot2::element_text(face = "bold")
    )
}
