# Internal helpers ---------------------------------------------------------

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0 || (length(a) == 1 && is.na(a))) b else a

#' Pipe operator
#'
#' Re-export of the magrittr pipe for convenience.
#'
#' @name %>%
#' @rdname pipe
#' @keywords internal
#' @export
#' @importFrom magrittr %>%
#' @usage lhs \%>\% rhs
NULL

.faers_available <- function() {
  requireNamespace("faers", quietly = TRUE)
}

#' Resolve the first present column name from a list of candidates
#'
#' Real FAERS ASCII files drift across vintages (e.g. \code{sex} was
#' \code{gndr_cod} before 2014Q3). This picks whichever candidate name is
#' actually present in \code{df}, in priority order.
#' @noRd
.pick_col <- function(df, candidates, default = NA_character_) {
  hit <- candidates[candidates %in% names(df)]
  if (length(hit)) hit[1] else default
}

.faers_bg <- function(year) {
  if (!.faers_available()) return(FALSE)
  tryCatch(faers::faers_available(year), error = function(e) FALSE)
}

.norm_text <- function(x) {
  if (is.null(x)) return(x)
  x <- tolower(trimws(as.character(x)))
  x
}

#' Pretty-print a numeric vector with 2 decimals
#' @noRd
.fmt2 <- function(x) sprintf("%.2f", x)

#' Collapse a character vector into an English list ("a, b and c")
#' @noRd
.english_list <- function(x) {
  x <- unique(as.character(x))
  if (length(x) == 0) return("")
  if (length(x) == 1) return(x)
  if (length(x) == 2) return(paste(x, collapse = " and "))
  paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])
}
