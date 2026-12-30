# Dictionary-based drug-name matching --------------------------------------

#' Match free-text drug names to a canonical generic name
#'
#' Real FAERS \code{drugname} values are messy free text (brand names, dose
#' strings, manufacturer names, misspellings), so an exact string match after
#' \code{tolower(trimws())} - today's default - will under-count a drug
#' whenever it's reported under anything other than its bare generic name.
#' This optionally recodes \code{x} to a canonical generic name using a
#' user-supplied drug dictionary of brand/synonym variants, falling back to
#' today's plain normalization for anything the dictionary doesn't recognize
#' (never returns \code{NA}, so an unmatched name is left usable rather than
#' silently dropped).
#'
#' @param x Character vector of raw drug names to match (e.g. a FAERS
#'   \code{drugname} column, or a small vector of target drug names).
#' @param drug_dictionary \code{NULL} (default; returns
#'   \code{tolower(trimws(x))} unchanged, today's behavior), a data.frame, or
#'   a path to a \code{.csv}/\code{.tsv} file. Two shapes are recognized:
#'   \itemize{
#'     \item Long form: columns \code{generic}, \code{variant}, and
#'       optional \code{match_type} (\code{"exact"} or \code{"word"};
#'       defaults to \code{"word"}). See \code{\link{drug_dictionary_template}}.
#'     \item Wide form: a \code{generic} column plus \code{brand} and/or
#'       \code{synonym} columns (one row per generic).
#'   }
#'   Matching is first-match-wins in row order (earlier rows take priority),
#'   and a \code{match_type = "exact"} self-referential row is always added
#'   for every generic, so a name that's already the canonical generic
#'   matches even without an explicit dictionary row for it.
#' @param prod_ai Optional character vector (same length as \code{x}) of FAERS
#'   active ingredient names (\code{prod_ai}). When supplied, entries that do
#'   not match via \code{x} are also checked against \code{prod_ai}, mirroring
#'   \code{paper1_faers_r/R/matching.R}.
#'
#' @return A character vector the same length as \code{x}: the matched
#'   canonical generic name (lowercase, matching \code{\link{drug_catalog}}'s
#'   convention) where the dictionary recognized it, else
#'   \code{tolower(trimws(x))}.
#' @export
#'
#' @examples
#' dict <- data.frame(
#'   generic = c("dupilumab", "dupilumab"),
#'   variant = c("dupixent", "dupilumab"),
#'   stringsAsFactors = FALSE
#' )
#' match_drug_names(c("DUPIXENT 300MG/2ML SYRINGE", "aspirin"), dict)
match_drug_names <- function(x, drug_dictionary = NULL, prod_ai = NULL) {
  x <- as.character(x)
  fallback <- tolower(trimws(x))
  if (is.null(drug_dictionary)) return(fallback)

  dict <- .expand_drug_dictionary(drug_dictionary)
  x_norm <- .normalize_match_text(x)
  has_ai <- !is.null(prod_ai) && length(prod_ai) == length(x)
  ai_norm <- if (has_ai) .normalize_match_text(prod_ai) else NULL

  out <- rep(NA_character_, length(x))
  for (i in seq_len(nrow(dict))) {
    if (!any(is.na(out))) break
    tok <- dict$token[i]
    if (!nzchar(tok)) next
    unmatched <- is.na(out)
    hit <- if (identical(dict$match_type[i], "exact")) {
      if (has_ai) (x_norm == tok | ai_norm == tok) else (x_norm == tok)
    } else {
      pat <- paste0("\\b", tok, "\\b")
      if (has_ai) {
        stringr::str_detect(x_norm, pat) | stringr::str_detect(ai_norm, pat)
      } else {
        stringr::str_detect(x_norm, pat)
      }
    }
    out[unmatched & hit] <- dict$generic_label[i]
  }
  ifelse(is.na(out), fallback, out)
}

#' Empty skeleton for a long-form drug dictionary
#'
#' Returns a correctly-shaped, empty data.frame for the long-form dictionary
#' input accepted by \code{\link{match_drug_names}} - no drug content, just
#' the expected column names, ready to be filled in and written to a
#' \code{.csv}.
#'
#' @return A zero-row data.frame with columns \code{generic}, \code{variant},
#'   \code{match_type}.
#' @export
#'
#' @examples
#' drug_dictionary_template()
drug_dictionary_template <- function() {
  data.frame(generic = character(), variant = character(),
            match_type = character(), stringsAsFactors = FALSE)
}

# More aggressive than .norm_text() in R/utils.R (tolower+trimws only): used
# solely on the matching path, where stripping punctuation is what makes
# dose strings / manufacturer suffixes match their bare generic or a listed
# brand/synonym. Because only [A-Z0-9 ] survives, tokens built from this are
# always safe to embed in a \\b...\\b regex with no further escaping needed.
.normalize_match_text <- function(x) {
  x <- toupper(as.character(x))
  x <- gsub("[^A-Z0-9]+", " ", x)
  trimws(gsub("\\s+", " ", x))
}

.as_drug_dictionary_df <- function(drug_dictionary) {
  if (is.data.frame(drug_dictionary)) return(drug_dictionary)
  if (is.character(drug_dictionary) && length(drug_dictionary) == 1) {
    ext <- tolower(tools::file_ext(drug_dictionary))
    if (ext %in% c("tsv", "txt")) {
      return(utils::read.delim(drug_dictionary, stringsAsFactors = FALSE))
    }
    return(utils::read.csv(drug_dictionary, stringsAsFactors = FALSE))
  }
  stop("`drug_dictionary` must be a data.frame or a path to a .csv/.tsv file.")
}

# Normalize either accepted dictionary shape (long generic/variant/match_type,
# or wide generic + brand/synonym) into one long working table with columns
# generic, token (normalized), match_type, generic_label - plus one
# self-referential exact row per generic. Ported from the reference
# pipeline's match_target_drugs() (paper1_faers_r/R/matching.R), generalized
# to accept either dictionary shape and to never leave a name unmatched.
.expand_drug_dictionary <- function(drug_dictionary) {
  df <- .as_drug_dictionary_df(drug_dictionary)
  names(df) <- tolower(names(df))
  if (!"generic" %in% names(df)) {
    stop("`drug_dictionary` must have a `generic` column.")
  }

  if ("variant" %in% names(df)) {
    long <- data.frame(
      generic = df$generic, token = df$variant,
      match_type = if ("match_type" %in% names(df)) df$match_type else NA_character_,
      stringsAsFactors = FALSE
    )
  } else {
    variant_cols <- intersect(c("brand", "synonym"), names(df))
    if (length(variant_cols) == 0) {
      stop("`drug_dictionary` must have a `variant` column, ",
          "or at least one of `brand`/`synonym`.")
    }
    long <- do.call(rbind, lapply(variant_cols, function(cn) {
      data.frame(generic = df$generic, token = df[[cn]],
                match_type = NA_character_, stringsAsFactors = FALSE)
    }))
  }

  long$match_type[is.na(long$match_type) | !long$match_type %in% c("exact", "word")] <- "word"
  long <- long[!is.na(long$token) & nzchar(trimws(as.character(long$token))), , drop = FALSE]
  long$generic_label <- tolower(trimws(as.character(long$generic)))
  long$token <- .normalize_match_text(long$token)
  long <- long[nzchar(long$token), , drop = FALSE]

  generics <- unique(long$generic_label)
  self_rows <- data.frame(
    generic = generics, token = .normalize_match_text(generics),
    match_type = "exact", generic_label = generics,
    stringsAsFactors = FALSE
  )

  rbind(long[, c("generic", "token", "match_type", "generic_label")], self_rows)
}

# Shared canonicalization step for signal_detection()/phv_analysis(): recode
# both the case-level drug column and the small user-specified `drugs`
# vector through the same dictionary before any counting happens.
.apply_drug_dictionary <- function(data, drugs, drug_col, drug_dictionary) {
  ai_vec <- if ("prod_ai" %in% names(data)) data[["prod_ai"]] else NULL
  data[[drug_col]] <- match_drug_names(data[[drug_col]], drug_dictionary,
                                       prod_ai = ai_vec)
  drugs <- match_drug_names(drugs, drug_dictionary)
  list(data = data, drugs = drugs)
}
