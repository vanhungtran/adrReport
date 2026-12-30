# Derive stratification covariates from raw FAERS DEMO/OUTC tables ---------

#' Derive case-level covariates and deduplicate FAERS case versions
#'
#' FAERS reissues a case under the same \code{caseid} every time it is
#' amended (a new \code{caseversion}), so raw DEMO rows must be deduplicated
#' to one row per case before use. Real DEMO/OUTC tables also don't carry
#' ready-to-use \code{sex}/\code{age_group}/\code{region}/\code{reporter_type}/
#' \code{severity}/\code{outcome} columns directly: they have to be derived
#' from raw fields (\code{sex}/\code{gndr_cod}, \code{age}+\code{age_cod},
#' \code{reporter_country}/\code{occr_country}, \code{occp_cod}) and from the
#' OUTC outcome-code table. This function does both steps and returns a table
#' with exactly the six column names expected by \code{\link{faers_covariates}}
#' (plus \code{primaryid} and the raw \code{age} in years), so its output can
#' be merged straight onto any case-level drug/event table by \code{primaryid}.
#'
#' Column names are resolved defensively from a short list of known aliases
#' (e.g. \code{sex} or the pre-2014Q3 \code{gndr_cod}; \code{reporter_country}
#' or the older \code{occr_country}) since real FAERS ASCII files drift across
#' vintages.
#'
#' @param demo Raw DEMO data.frame (one row per case *version*), as parsed
#'   from a FAERS ASCII quarterly file or returned by
#'   \code{faers::faers_get(obj, "demo")}.
#' @param outc Optional raw OUTC data.frame (one or more outcome-code rows per
#'   \code{primaryid}). If \code{NULL}, every case is treated as not having a
#'   recorded serious outcome (see Details).
#' @param age_breaks,age_labels Bin edges and labels used to derive
#'   \code{age_group} from age in years. Defaults match the bundled demo
#'   dataset's convention (\code{"0-17","18-44","45-64","65-74","75+"}).
#' @param region_map Optional named character vector of
#'   \code{COUNTRY NAME = "Region"} overrides/additions layered on top of a
#'   small built-in country-to-region lookup (Americas/Europe/Asia, else
#'   \code{"Other"}).
#' @param dedup Logical; keep only the latest version of each \code{caseid}
#'   (ordered by \code{caseversion}, then \code{fda_dt}, \code{init_fda_dt},
#'   \code{primaryid}). Default \code{TRUE}. Set \code{FALSE} to keep every
#'   case version as its own row (matches today's un-deduplicated behavior).
#'
#' @details
#' A case with no OUTC row at all is treated as \code{severity = "Non-serious"},
#' \code{outcome = "Other"} — absence from OUTC is itself informative in
#' FAERS (a case is only "serious" if at least one OUTC code was reported for
#' it). This is different from \code{sex}/\code{region}/\code{reporter_type}/
#' \code{age_group}, where a missing source field genuinely means "unknown"
#' and is left \code{NA} (downstream stratification already reports unknown
#' levels as \code{"Unknown"}).
#'
#' Case-version deduplication only collapses re-submitted versions of the
#' *same* \code{caseid}. It cannot detect - and does not attempt to detect -
#' the same real-world event independently filed under two different case
#' IDs by different reporters; that is a separate, well-known FAERS
#' limitation.
#'
#' @return A list with:
#'   \item{data}{One row per (deduplicated) \code{primaryid}, with columns
#'     \code{primaryid}, \code{sex}, \code{age}, \code{age_group},
#'     \code{region}, \code{reporter_type}, \code{severity}, \code{outcome}.}
#'   \item{dedup_summary}{A one-row data.frame with \code{raw_rows},
#'     \code{unique_caseid}, \code{retained_rows}, \code{removed_rows}, or
#'     \code{NULL} when \code{dedup = FALSE}.}
#' @export
#'
#' @examples
#' demo <- data.frame(
#'   primaryid = c(101, 102, 103), caseid = c(1, 1, 2),
#'   caseversion = c(1, 2, 1), fda_dt = c(20200101, 20200601, 20200101),
#'   init_fda_dt = c(20200101, 20200101, 20200101),
#'   sex = c("F", "F", "M"), age = c(45, 45, 8), age_cod = c("YR", "YR", "YR"),
#'   reporter_country = c("UNITED STATES", "UNITED STATES", "JAPAN"),
#'   occp_cod = c("MD", "MD", "CN"), stringsAsFactors = FALSE
#' )
#' outc <- data.frame(primaryid = c(102), outc_cod = c("HO"),
#'                    stringsAsFactors = FALSE)
#' cov <- faers_derive_covariates(demo, outc)
#' cov$data
#' cov$dedup_summary
faers_derive_covariates <- function(demo, outc = NULL,
                                    age_breaks = c(0, 17, 44, 64, 74, Inf),
                                    age_labels = c("0-17", "18-44", "45-64",
                                                  "65-74", "75+"),
                                    region_map = NULL,
                                    dedup = TRUE) {
  empty <- data.frame(
    primaryid = character(), sex = character(), age = numeric(),
    age_group = character(), region = character(), reporter_type = character(),
    severity = character(), outcome = character(), stringsAsFactors = FALSE
  )
  if (is.null(demo) || nrow(demo) == 0) {
    return(list(data = empty, dedup_summary = NULL))
  }

  names(demo) <- tolower(names(demo))
  if (!is.null(outc) && nrow(outc) > 0) names(outc) <- tolower(names(outc))

  pid_col <- .pick_col(demo, c("primaryid", "isr"))
  if (is.na(pid_col)) {
    stop("faers_derive_covariates(): `demo` has no primaryid/isr column.")
  }
  demo$primaryid <- as.character(demo[[pid_col]])

  dedup_summary <- NULL
  if (isTRUE(dedup)) {
    dd <- .dedup_demo(demo)
    demo <- dd$data
    dedup_summary <- dd$summary
  }

  sex_col <- .pick_col(demo, c("sex", "gndr_cod"))
  sex_raw <- toupper(trimws(as.character(.col_or_na(demo, sex_col))))
  sex <- ifelse(is.na(sex_raw), NA_character_,
               ifelse(sex_raw == "M", "Male",
               ifelse(sex_raw == "F", "Female", NA_character_)))

  age_col <- .pick_col(demo, c("age"))
  age_cod_col <- .pick_col(demo, c("age_cod"))
  age_raw <- suppressWarnings(as.numeric(.col_or_na(demo, age_col, NA_real_)))
  age_cod_raw <- toupper(trimws(as.character(.col_or_na(demo, age_cod_col))))
  age_years <- .years_from_age(age_raw, age_cod_raw)
  age_group <- .derive_age_group(age_years, age_breaks, age_labels)

  country_col <- .pick_col(demo, c("reporter_country", "occr_country", "country"))
  country_raw <- .col_or_na(demo, country_col)
  region <- .map_region(country_raw, region_map)

  occp_col <- .pick_col(demo, c("occp_cod"))
  occp_raw <- .col_or_na(demo, occp_col)
  reporter_type <- .derive_reporter_type(occp_raw)

  cov <- data.frame(
    primaryid = demo$primaryid,
    sex = sex,
    age = age_years,
    age_group = age_group,
    region = region,
    reporter_type = reporter_type,
    stringsAsFactors = FALSE
  )

  outc_fields <- .derive_outcome_fields(outc)
  cov <- as.data.frame(merge(
    data.table::as.data.table(cov), data.table::as.data.table(outc_fields),
    by = "primaryid", all.x = TRUE
  ))
  cov$severity[is.na(cov$severity)] <- "Non-serious"
  cov$outcome[is.na(cov$outcome)] <- "Other"

  list(data = cov, dedup_summary = dedup_summary)
}

# Return df[[col]] if col is a resolved (non-NA) column name, else a same-
# length vector of na_value - keeps callers safe from length-1 recycling bugs
# when an expected column is simply absent from a given FAERS vintage.
.col_or_na <- function(df, col, na_value = NA_character_) {
  if (is.na(col)) rep(na_value, nrow(df)) else df[[col]]
}

# Keep the latest version of each caseid: order by caseid, then descending
# caseversion/fda_dt/init_fda_dt/primaryid, and keep the first row per caseid.
# Mirrors deduplicate_demo() from the reference analysis pipeline
# (ideaB_network_pharmacovigilance/paper1_faers_r/R/preprocess.R).
.dedup_demo <- function(demo) {
  n_raw <- nrow(demo)
  caseid_col <- .pick_col(demo, c("caseid", "case"))
  case_id <- if (is.na(caseid_col)) demo$primaryid else as.character(demo[[caseid_col]])

  caseversion_col <- .pick_col(demo, c("caseversion", "case_version"))
  fda_dt_col <- .pick_col(demo, c("fda_dt"))
  init_fda_dt_col <- .pick_col(demo, c("init_fda_dt"))

  cv <- suppressWarnings(as.numeric(.col_or_na(demo, caseversion_col, NA_real_)))
  fdt <- suppressWarnings(as.numeric(.col_or_na(demo, fda_dt_col, NA_real_)))
  ifdt <- suppressWarnings(as.numeric(.col_or_na(demo, init_fda_dt_col, NA_real_)))
  pid <- suppressWarnings(as.numeric(demo$primaryid))

  ord <- order(case_id, -cv, -fdt, -ifdt, -pid, na.last = TRUE)
  sorted <- demo[ord, , drop = FALSE]
  keep <- !duplicated(case_id[ord])
  kept <- sorted[keep, , drop = FALSE]

  summary <- data.frame(
    raw_rows = n_raw,
    unique_caseid = length(unique(case_id)),
    retained_rows = nrow(kept),
    removed_rows = n_raw - nrow(kept)
  )
  list(data = kept, summary = summary)
}

# Convert FAERS age + age_cod (YR/MON/WK/DY/DEC; blank treated as YR) to
# years; implausible results (<0 or >122) become NA.
.years_from_age <- function(age, age_cod) {
  age_cod[is.na(age_cod) | age_cod == ""] <- "YR"
  units_per_year <- c(YR = 1, DEC = 1 / 10, MON = 12, WK = 52.1775, DY = 365.25)
  div <- unname(units_per_year[age_cod])
  years <- age / div
  years[!is.na(years) & (years < 0 | years > 122)] <- NA_real_
  years
}

.derive_age_group <- function(age_years, breaks, labels) {
  as.character(cut(age_years, breaks = breaks, labels = labels,
                   right = TRUE, include.lowest = TRUE))
}

.derive_reporter_type <- function(occp_cod) {
  occp_cod <- toupper(trimws(as.character(occp_cod)))
  label <- c(MD = "Physician", PH = "Pharmacist",
            OT = "Other health professional", LW = "Lawyer", CN = "Consumer")
  out <- unname(label[occp_cod])
  blank <- is.na(occp_cod) | occp_cod == ""
  out[!blank & is.na(out)] <- "Unknown"
  out
}

# Small country -> region lookup. Deliberately coarse (Americas/Europe/Asia,
# else "Other"); region_map lets a caller override or extend it.
.default_region_map <- function() {
  americas <- c("UNITED STATES", "US", "USA", "UNITED STATES OF AMERICA",
               "CANADA", "BRAZIL", "MEXICO", "ARGENTINA", "CHILE", "COLOMBIA",
               "PERU", "VENEZUELA", "ECUADOR", "URUGUAY", "PARAGUAY", "BOLIVIA",
               "CUBA", "DOMINICAN REPUBLIC", "GUATEMALA", "COSTA RICA",
               "PANAMA", "PUERTO RICO")
  europe <- c("UNITED KINGDOM", "UK", "GREAT BRITAIN", "ENGLAND", "GERMANY",
             "FRANCE", "ITALY", "SPAIN", "NETHERLANDS", "SWITZERLAND",
             "SWEDEN", "BELGIUM", "AUSTRIA", "DENMARK", "NORWAY", "FINLAND",
             "IRELAND", "PORTUGAL", "POLAND", "GREECE", "ROMANIA",
             "CZECH REPUBLIC", "HUNGARY", "BULGARIA", "CROATIA", "SLOVAKIA",
             "SLOVENIA", "SERBIA", "UKRAINE", "RUSSIA", "RUSSIAN FEDERATION",
             "ICELAND", "LUXEMBOURG", "ESTONIA", "LATVIA", "LITHUANIA")
  asia <- c("JAPAN", "CHINA", "INDIA", "SOUTH KOREA", "KOREA, REPUBLIC OF",
           "REPUBLIC OF KOREA", "TAIWAN", "SINGAPORE", "THAILAND",
           "PHILIPPINES", "INDONESIA", "MALAYSIA", "VIETNAM", "HONG KONG",
           "PAKISTAN", "BANGLADESH", "ISRAEL", "TURKEY", "SAUDI ARABIA",
           "UNITED ARAB EMIRATES")
  stats::setNames(
    c(rep("Americas", length(americas)), rep("Europe", length(europe)),
      rep("Asia", length(asia))),
    c(americas, europe, asia)
  )
}

.map_region <- function(country, region_map = NULL) {
  map <- .default_region_map()
  if (!is.null(region_map)) {
    for (nm in names(region_map)) map[[nm]] <- region_map[[nm]]
  }
  country_u <- toupper(trimws(as.character(country)))
  blank <- is.na(country_u) | country_u == ""
  region <- unname(map[country_u])
  region[!blank & is.na(region)] <- "Other"
  region
}

# Aggregate OUTC to one row per primaryid using FDA's serious-outcome codes
# (DE/LT/HO/DS/CA/RI/OT - a case is "serious" iff it has any OUTC row at all),
# taking the most severe code by precedence Death > Life-threatening >
# Hospitalization > Disability > Congenital anomaly > Required intervention >
# Other. Mirrors derive_serious_flags() from the reference pipeline
# (paper1_faers_r/R/preprocess.R), extended with the OT code it omits.
.derive_outcome_fields <- function(outc) {
  empty <- data.frame(primaryid = character(), severity = character(),
                      outcome = character(), stringsAsFactors = FALSE)
  if (is.null(outc) || nrow(outc) == 0) return(empty)

  pid_col <- .pick_col(outc, c("primaryid", "isr"))
  code_col <- .pick_col(outc, c("outc_cod", "outc_code"))
  if (is.na(pid_col) || is.na(code_col)) return(empty)

  rank <- c(DE = 1L, LT = 2L, HO = 3L, DS = 4L, CA = 5L, RI = 6L, OT = 7L)
  label <- c(DE = "Death", LT = "Life-threatening", HO = "Hospitalization",
            DS = "Disability", CA = "Congenital anomaly",
            RI = "Required intervention", OT = "Other")

  dt <- data.frame(
    primaryid = as.character(outc[[pid_col]]),
    code = toupper(trimws(as.character(outc[[code_col]]))),
    stringsAsFactors = FALSE
  )
  dt <- dt[dt$code %in% names(rank), , drop = FALSE]
  if (nrow(dt) == 0) return(empty)

  dt$rank <- unname(rank[dt$code])
  ord <- order(dt$primaryid, dt$rank)
  dt <- dt[ord, , drop = FALSE]
  dt <- dt[!duplicated(dt$primaryid), , drop = FALSE]

  data.frame(
    primaryid = dt$primaryid,
    severity = "Serious",
    outcome = unname(label[dt$code]),
    stringsAsFactors = FALSE
  )
}
