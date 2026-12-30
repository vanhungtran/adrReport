# Indication restriction, clinical event groups, and single-target filters ----

#' Flag cases matching strict and expanded indication definitions
#'
#' Adds case-level logical columns \code{strict_indication} (and
#' \code{expanded_indication} when \code{expanded_terms} is supplied) to a
#' FAERS data.frame, generalized from \code{paper1_faers_r/R/matching.R}.
#' Handles MedDRA word-order variation (e.g. \code{"Dermatitis atopic"} vs
#' \code{"Atopic dermatitis"}) when \code{word_order_free = TRUE}, applies
#' optional exclusion terms (e.g. psoriasis, contact dermatitis), and
#' propagates flags to the case level (\code{primaryid}) when present.
#'
#' @param data A FAERS case-level \code{data.frame}.
#' @param strict_terms Character vector of strict indication terms
#'   (e.g. \code{"Atopic dermatitis"}).
#' @param expanded_terms Optional character vector of broader indication terms
#'   for sensitivity analysis (e.g. \code{c("Atopic dermatitis", "Eczema",
#'   "Dermatitis")}).
#' @param exclude_terms Optional character vector of confounding indication
#'   terms to exclude (e.g. \code{c("Contact dermatitis", "Psoriasis")}).
#' @param indi_col Column name holding indication preferred terms. Default
#'   \code{"indi_pt"}.
#' @param word_order_free Logical; if \code{TRUE} (default), a multi-word
#'   \code{strict_terms} entry matches whenever all of its words appear in the
#'   indication string in any order (so \code{"Atopic dermatitis"} matches
#'   \code{"Dermatitis atopic"}).
#'
#' @return \code{data} with logical column \code{strict_indication} (and
#'   \code{expanded_indication} when \code{expanded_terms} is non-\code{NULL})
#'   added or updated.
#' @export
#'
#' @examples
#' d <- data.frame(
#'   primaryid = c("1", "2", "3"),
#'   indi_pt = c("Dermatitis atopic", "Contact dermatitis", "Eczema"),
#'   stringsAsFactors = FALSE
#' )
#' flag_indications(d, strict_terms = "Atopic dermatitis",
#'                  expanded_terms = c("Atopic dermatitis", "Eczema"),
#'                  exclude_terms = "Contact dermatitis")
flag_indications <- function(data, strict_terms, expanded_terms = NULL,
                             exclude_terms = NULL, indi_col = "indi_pt",
                             word_order_free = TRUE) {
  if (!indi_col %in% names(data)) {
    stop("Indication column '", indi_col, "' not found in data.", call. = FALSE)
  }
  indi_norm <- .normalize_match_text(data[[indi_col]])
  excl_norm <- if (!is.null(exclude_terms)) {
    x <- .normalize_match_text(exclude_terms)
    x[nzchar(x)]
  } else {
    character(0)
  }

  match_any_term <- function(vec, terms, order_free) {
    terms <- .normalize_match_text(terms)
    terms <- terms[nzchar(terms)]
    hit <- rep(FALSE, length(vec))
    for (t in terms) {
      if (isTRUE(order_free) && grepl(" ", t, fixed = TRUE)) {
        words <- strsplit(t, " ", fixed = TRUE)[[1]]
        words <- words[nzchar(words)]
        w_hit <- rep(TRUE, length(vec))
        for (w in words) {
          w_hit <- w_hit & stringr::str_detect(vec, paste0("\\b", w, "\\b"))
        }
        hit <- hit | w_hit
      } else {
        hit <- hit | stringr::str_detect(vec, stringr::fixed(t))
      }
    }
    hit[is.na(hit)] <- FALSE
    hit
  }

  is_excluded <- if (length(excl_norm) > 0) {
    match_any_term(indi_norm, excl_norm, order_free = FALSE)
  } else {
    rep(FALSE, nrow(data))
  }

  strict_row <- match_any_term(indi_norm, strict_terms,
                               order_free = word_order_free) & !is_excluded

  if ("primaryid" %in% names(data) && nrow(data) > 0) {
    pid <- as.character(data$primaryid)
    strict_ids <- unique(pid[strict_row])
    data$strict_indication <- pid %in% strict_ids
  } else {
    data$strict_indication <- strict_row
  }

  if (!is.null(expanded_terms)) {
    exp_row <- match_any_term(indi_norm, expanded_terms,
                              order_free = FALSE) & !is_excluded
    if ("primaryid" %in% names(data) && nrow(data) > 0) {
      pid <- as.character(data$primaryid)
      exp_ids <- unique(pid[exp_row])
      data$expanded_indication <- (pid %in% exp_ids) | data$strict_indication
    } else {
      data$expanded_indication <- exp_row | data$strict_indication
    }
  }

  data
}

#' Read or normalize a clinical event group (safety domain) dictionary
#'
#' Accepts a named list of MedDRA preferred-term character vectors, a
#' \code{data.frame} with columns \code{group} and \code{pt} (or \code{term}),
#' or a path to a \code{.csv}/\code{.tsv}/\code{.yml}/\code{.yaml} dictionary
#' file (including the nested \code{confirmed_terms}/\code{proposed_terms} YAML
#' format used in \code{paper1_faers_r/dictionaries/clinical_event_groups.yml}).
#'
#' @param event_groups Named list, \code{data.frame}, or file path.
#'
#' @return A deduplicated \code{data.frame} with columns \code{group},
#'   \code{pt} (lowercase normalized preferred term), and \code{status}.
#' @export
#'
#' @examples
#' eg <- read_event_dictionary(list(
#'   ocular = c("Conjunctivitis", "Dry eye"),
#'   herpesvirus = c("Herpes zoster", "Herpes simplex")
#' ))
#' eg
read_event_dictionary <- function(event_groups) {
  if (is.data.frame(event_groups)) {
    df <- event_groups
    names(df) <- tolower(names(df))
    pt_col <- .pick_col(df, c("pt", "term", "pt_norm"))
    if (!"group" %in% names(df) || is.na(pt_col)) {
      stop("`event_groups` data.frame must have `group` and `pt`/`term` columns.",
           call. = FALSE)
    }
    out <- data.frame(
      group = as.character(df$group),
      pt = tolower(trimws(as.character(df[[pt_col]]))),
      status = if ("status" %in% names(df)) as.character(df$status) else "confirmed",
      stringsAsFactors = FALSE
    )
    out <- out[!is.na(out$group) & nzchar(out$group) & !is.na(out$pt) & nzchar(out$pt), , drop = FALSE]
    return(unique(out))
  }

  if (is.character(event_groups) && length(event_groups) == 1 && file.exists(event_groups)) {
    ext <- tolower(tools::file_ext(event_groups))
    if (ext %in% c("yml", "yaml")) {
      if (!requireNamespace("yaml", quietly = TRUE)) {
        stop("The 'yaml' package is required to read YAML event dictionaries.",
             call. = FALSE)
      }
      event_groups <- yaml::read_yaml(event_groups)
    } else if (ext %in% c("tsv", "txt")) {
      return(read_event_dictionary(utils::read.delim(event_groups, stringsAsFactors = FALSE)))
    } else {
      return(read_event_dictionary(utils::read.csv(event_groups, stringsAsFactors = FALSE)))
    }
  }

  if (is.list(event_groups) && !is.null(names(event_groups))) {
    rows <- list()
    for (g in names(event_groups)) {
      val <- event_groups[[g]]
      if (is.list(val)) {
        for (k in names(val)) {
          terms <- as.character(unlist(val[[k]]))
          if (length(terms) > 0) {
            rows[[length(rows) + 1]] <- data.frame(
              group = g, pt = tolower(trimws(terms)), status = k,
              stringsAsFactors = FALSE
            )
          }
        }
      } else {
        terms <- as.character(val)
        if (length(terms) > 0) {
          rows[[length(rows) + 1]] <- data.frame(
            group = g, pt = tolower(trimws(terms)), status = "confirmed",
            stringsAsFactors = FALSE
          )
        }
      }
    }
    if (length(rows) == 0) {
      return(data.frame(group = character(), pt = character(),
                        status = character(), stringsAsFactors = FALSE))
    }
    out <- do.call(rbind, rows)
    out <- out[!is.na(out$pt) & nzchar(out$pt), , drop = FALSE]
    rownames(out) <- NULL
    return(unique(out))
  }

  stop("`event_groups` must be a named list, data.frame, or path to a CSV/TSV/YAML file.",
       call. = FALSE)
}

#' Flag clinical event groups (safety domains) on a FAERS dataset
#'
#' Adds one logical column per clinical event group to \code{data}, indicating
#' whether each case (\code{primaryid}, or row if \code{primaryid} is absent)
#' reported any preferred term belonging to that group.
#'
#' @param data FAERS \code{data.frame} with an event column.
#' @param event_groups Named list, \code{data.frame}, or dictionary path
#'   accepted by \code{\link{read_event_dictionary}}.
#' @param event_col Column name holding preferred terms. Default \code{"pt"}.
#' @param prefix Optional prefix for added group columns (default \code{""}).
#'
#' @return \code{data} with one logical column per event group added.
#' @export
#'
#' @examples
#' d <- data.frame(
#'   primaryid = c("1", "1", "2"),
#'   pt = c("Conjunctivitis", "Headache", "Herpes zoster"),
#'   stringsAsFactors = FALSE
#' )
#' flag_event_groups(d, list(ocular = c("Conjunctivitis", "Dry eye"),
#'                           herpes = "Herpes zoster"))
flag_event_groups <- function(data, event_groups, event_col = "pt", prefix = "") {
  if (!event_col %in% names(data)) {
    stop("Event column '", event_col, "' not found in data.", call. = FALSE)
  }
  dict <- read_event_dictionary(event_groups)
  pt_l <- tolower(trimws(as.character(data[[event_col]])))
  has_id <- "primaryid" %in% names(data) && nrow(data) > 0
  pid <- if (has_id) as.character(data$primaryid) else NULL

  for (g in unique(dict$group)) {
    terms <- dict$pt[dict$group == g]
    row_hit <- pt_l %in% terms
    col_nm <- paste0(prefix, g)
    if (has_id) {
      hit_ids <- unique(pid[row_hit])
      data[[col_nm]] <- pid %in% hit_ids
    } else {
      data[[col_nm]] <- row_hit
    }
  }
  data
}

#' Exclude multi-target exposed cases for clean single-agent comparisons
#'
#' In active-comparator analyses (such as JAK inhibitors vs biologics in
#' \code{paper1_faers_r}), a single FAERS case may list more than one target
#' drug. This helper identifies cases reporting more than one distinct target
#' drug and removes those cases (or returns a logical retention flag).
#'
#' @param data FAERS \code{data.frame} with \code{primaryid} and
#'   \code{drug_col}.
#' @param drugs Character vector of target drugs.
#' @param drug_col Column name holding drug names. Default \code{"drugname"}.
#' @param drug_dictionary Optional drug dictionary passed to
#'   \code{\link{match_drug_names}}.
#' @param keep_flag Logical; if \code{TRUE}, return a logical vector indicating
#'   retained rows instead of subsetting \code{data}. Default \code{FALSE}.
#'
#' @return Filtered \code{data.frame} (with attribute
#'   \code{"n_multi_target_cases_removed"}), or a logical vector when
#'   \code{keep_flag = TRUE}.
#' @export
exclude_multi_target_cases <- function(data, drugs, drug_col = "drugname",
                                       drug_dictionary = NULL,
                                       keep_flag = FALSE) {
  if (!"primaryid" %in% names(data)) {
    return(if (keep_flag) rep(TRUE, nrow(data)) else data)
  }
  ai_vec <- if ("prod_ai" %in% names(data)) data[["prod_ai"]] else NULL
  d_norm <- match_drug_names(data[[drug_col]], drug_dictionary, prod_ai = ai_vec)
  t_norm <- unique(match_drug_names(drugs, drug_dictionary))

  is_target <- d_norm %in% t_norm
  multi_ids <- if (any(is_target)) {
    pairs <- unique(data.frame(
      primaryid = as.character(data$primaryid)[is_target],
      drug = d_norm[is_target],
      stringsAsFactors = FALSE
    ))
    tab <- table(pairs$primaryid)
    names(tab)[tab > 1L]
  } else {
    character(0)
  }

  keep <- !(as.character(data$primaryid) %in% multi_ids)
  if (isTRUE(keep_flag)) return(keep)

  out <- data[keep, , drop = FALSE]
  attr(out, "n_multi_target_cases_removed") <- length(multi_ids)
  out
}
