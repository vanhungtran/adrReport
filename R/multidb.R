# Multi-database pharmacovigilance downloaders & cleaners ------------------
# Supports Canada Vigilance (Health Canada CVARD), Japan PMDA JADER, and
# Europe EMA EudraVigilance (Level 1 public line listings), harmonized to
# the adrReport case-level schema so all downstream signal detection,
# sensitivity, and reporting functions work identically across databases.

# =========================================================================
# 1. Canada Vigilance (Health Canada CVARD)
# =========================================================================

#' Download the Canada Vigilance Adverse Reaction Online Database extract
#'
#' Downloads the official bulk ZIP extract (\code{extract_extrait.zip}) from
#' Health Canada Open Data (no CAPTCHA required), verifies that the response
#' is a valid ZIP archive rather than an HTML error page, skips if already
#' cached, and logs \code{source_manifest.tsv}.
#'
#' @param dir Destination directory (created if missing).
#' @param overwrite Logical; re-download if \code{extract_extrait.zip} already
#'   exists. Default \code{FALSE}.
#' @param write_manifest Logical; write \code{source_manifest.tsv} in
#'   \code{dir}. Default \code{TRUE}.
#' @param quiet Logical; suppress download progress output. Default
#'   \code{FALSE}.
#' @param timeout Numeric; download timeout in seconds. Default \code{600}.
#' @param url Official Health Canada Open Data ZIP URL.
#'
#' @return A one-row \code{data.frame} manifest with \code{database},
#'   \code{url}, \code{destfile}, \code{status}, \code{size_bytes},
#'   \code{timestamp}, and \code{error}.
#' @export
#'
#' @examples
#' \dontrun{
#' canada_download(dir = "./canada_vigilance")
#' }
canada_download <- function(
    dir = ".",
    overwrite = FALSE,
    write_manifest = TRUE,
    quiet = FALSE,
    timeout = 600,
    url = paste0(
      "https://open.canada.ca/data/dataset/",
      "9cbaef00-b52c-4a70-9fed-d9aa8263ab74/resource/",
      "2e736909-ef1f-4d60-bfb6-f15b3be3b1fa/download/extract_extrait.zip"
    )) {
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  dest <- file.path(dir, "extract_extrait.zip")

  old_timeout <- getOption("timeout")
  on.exit(options(timeout = old_timeout), add = TRUE)
  if (is.numeric(timeout) && timeout > 0) {
    options(timeout = max(as.numeric(old_timeout %||% 60), timeout))
  }

  status <- "failed"
  size_bytes <- 0
  err_msg <- ""
  ts <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")

  if (!isTRUE(overwrite) && file.exists(dest) && file.info(dest)$size > 0) {
    status <- "cached"
    size_bytes <- file.info(dest)$size
  } else {
    res <- tryCatch({
      code <- utils::download.file(url, destfile = dest, mode = "wb", quiet = quiet)
      if (!identical(as.integer(code), 0L) || !file.exists(dest) ||
          file.info(dest)$size <= 4) {
        if (file.exists(dest)) unlink(dest)
        stop("Download failed or produced an empty file.")
      }
      # Verify ZIP magic bytes ("PK") - open.canada.ca can return HTTP 200 HTML
      sig <- readBin(dest, what = "raw", n = 2L)
      if (!identical(sig, charToRaw("PK"))) {
        unlink(dest)
        stop("Downloaded file is not a valid ZIP archive (portal returned non-ZIP content).")
      }
      list(ok = TRUE, err = "")
    }, error = function(e) {
      if (file.exists(dest)) unlink(dest)
      list(ok = FALSE, err = conditionMessage(e))
    })
    if (res$ok) {
      status <- "downloaded"
      size_bytes <- file.info(dest)$size
    } else {
      err_msg <- res$err
      if (!quiet) warning("Canada Vigilance download failed: ", err_msg, call. = FALSE)
    }
  }

  manifest <- data.frame(
    database = "CVARD",
    url = url,
    destfile = dest,
    status = status,
    size_bytes = size_bytes,
    timestamp = ts,
    error = err_msg,
    stringsAsFactors = FALSE
  )
  if (isTRUE(write_manifest)) {
    utils::write.table(manifest, file = file.path(dir, "source_manifest.tsv"),
                       sep = "\t", row.names = FALSE, quote = FALSE)
  }
  manifest
}

# Parse Health Canada DD-MON-YY date strings (e.g. "05-JUN-21") ------------
.parse_canada_date <- function(x) {
  x <- toupper(trimws(as.character(x)))
  mons <- c(JAN = "01", FEB = "02", MAR = "03", APR = "04", MAY = "05", JUN = "06",
            JUL = "07", AUG = "08", SEP = "09", OCT = "10", NOV = "11", DEC = "12")
  out <- rep(as.Date(NA), length(x))
  ok <- grepl("^[0-9]{1,2}-[A-Z]{3}-[0-9]{2,4}$", x)
  if (!any(ok)) return(out)
  parts <- strsplit(x[ok], "-", fixed = TRUE)
  parsed <- vapply(parts, function(p) {
    dd <- sprintf("%02d", as.integer(p[1]))
    mm <- mons[p[2]]
    if (is.na(mm)) return(NA_character_)
    yy <- as.integer(p[3])
    yyyy <- if (yy < 100L) ifelse(yy < 65L, 2000L + yy, 1900L + yy) else yy
    sprintf("%04d-%s-%s", yyyy, mm, dd)
  }, character(1))
  out[ok] <- suppressWarnings(as.Date(parsed))
  out
}

# Union-find duplicate merger for Health Canada report_links.txt -----------
.merge_canada_duplicates <- function(report_ids, report_nos, links_df) {
  if (is.null(links_df) || nrow(links_df) == 0 || ncol(links_df) < 5) {
    return(stats::setNames(report_ids, report_ids))
  }
  dup_rows <- tolower(trimws(links_df[[3]])) == "duplicate" &
    nzchar(trimws(links_df[[5]]))
  if (!any(dup_rows)) return(stats::setNames(report_ids, report_ids))

  no_to_id <- stats::setNames(report_ids, trimws(report_nos))
  parent <- stats::setNames(report_ids, report_ids)
  find_root <- function(u) {
    while (parent[[u]] != u) {
      parent[[u]] <<- parent[[parent[[u]]]]
      u <- parent[[u]]
    }
    u
  }

  l_id <- trimws(as.character(links_df[[2]][dup_rows]))
  l_no <- trimws(as.character(links_df[[5]][dup_rows]))
  for (i in seq_along(l_id)) {
    u <- l_id[i]
    v <- unname(no_to_id[l_no[i]])
    if (is.na(v) || !(u %in% names(parent)) || !(v %in% names(parent))) next
    ru <- find_root(u)
    rv <- find_root(v)
    if (ru != rv) {
      if (ru < rv) parent[[rv]] <- ru else parent[[ru]] <- rv
    }
  }
  vapply(names(parent), find_root, character(1))
}

#' Clean and harmonize a Canada Vigilance (CVARD) extract
#'
#' Parses Health Canada's \code{extract_extrait.zip} (supporting both flat
#' extracts and nested zip-inside-zip releases) or an extracted directory of
#' \code{$}-delimited CVARD text tables (\code{reports.txt},
#' \code{report_links.txt}, \code{report_drug.txt},
#' \code{drug_product_ingredients.txt}, \code{reactions.txt},
#' \code{report_drug_indication.txt}). Merges Health Canada-linked duplicate
#' reports via union-find, filters to suspect drugs when requested, and
#' returns a tidy \code{data.frame} in the standard \code{adrReport} schema.
#'
#' @param path Path to \code{extract_extrait.zip} or an extracted directory.
#' @param suspect_only Logical; retain only suspect drug entries (default
#'   \code{TRUE}).
#' @param merge_duplicates Logical; merge reports linked as \code{"Duplicate"}
#'   in \code{report_links.txt} into one canonical \code{primaryid} (default
#'   \code{TRUE}).
#' @param out_dir Optional directory to write \code{cvard_clean.parquet} (if
#'   \pkg{arrow} is installed) and \code{clean_summary.tsv}.
#'
#' @return A harmonized \code{data.frame} with columns \code{primaryid},
#'   \code{year}, \code{quarter}, \code{fda_dt}, \code{drugname},
#'   \code{prod_ai}, \code{role_cod}, \code{route}, \code{pt}, \code{indi_pt},
#'   \code{sex}, \code{severity}, \code{outcome}, and
#'   \code{source_db = "CVARD"}, plus attribute \code{"clean_summary"}.
#' @export
canada_clean_database <- function(path, suspect_only = TRUE,
                                  merge_duplicates = TRUE, out_dir = NULL) {
  work_dir <- path
  if (file.exists(path) && !dir.exists(path) && grepl("\\.zip$", path, ignore.case = TRUE)) {
    tmp <- tempfile("cvard_")
    dir.create(tmp)
    on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
    utils::unzip(path, exdir = tmp)
    # Handle nested zip-inside-zip releases (e.g. 2026-08-31 extract)
    if (length(list.files(tmp, pattern = "report_drug\\.txt$", recursive = TRUE,
                          ignore.case = TRUE)) == 0) {
      inner <- list.files(tmp, pattern = "\\.zip$", full.names = TRUE,
                          recursive = TRUE, ignore.case = TRUE)
      if (length(inner) > 0) utils::unzip(inner[1], exdir = tmp)
    }
    work_dir <- tmp
  }

  find_tbl <- function(fname) {
    hits <- list.files(work_dir, pattern = paste0("^", fname, "$"),
                       full.names = TRUE, recursive = TRUE, ignore.case = TRUE)
    if (length(hits) > 0) hits[1] else NULL
  }

  read_cv <- function(fname, required = TRUE) {
    f <- find_tbl(fname)
    if (is.null(f)) {
      if (required) stop("Missing Canada Vigilance table: ", fname, call. = FALSE)
      return(NULL)
    }
    df <- tryCatch(
      as.data.frame(data.table::fread(
        f, sep = "$", header = FALSE, quote = "\"", fill = TRUE,
        colClasses = "character", showProgress = FALSE
      )),
      error = function(e) {
        as.data.frame(data.table::fread(
          f, sep = "$", header = FALSE, quote = "", fill = TRUE,
          encoding = "Latin-1", colClasses = "character", showProgress = FALSE
        ))
      }
    )
    for (j in seq_along(df)) {
      df[[j]] <- trimws(gsub('^"|"$', "", as.character(df[[j]])))
    }
    df
  }

  reports <- read_cv("reports.txt", required = TRUE)
  drugs   <- read_cv("report_drug.txt", required = TRUE)
  reacs   <- read_cv("reactions.txt", required = TRUE)
  links   <- read_cv("report_links.txt", required = FALSE)
  ingr    <- read_cv("drug_product_ingredients.txt", required = FALSE)
  indis   <- read_cv("report_drug_indication.txt", required = FALSE)

  reports <- reports[grepl("^[0-9]+$", reports[[1]]), , drop = FALSE]
  n_raw_reports <- nrow(reports)

  id_map <- if (isTRUE(merge_duplicates)) {
    .merge_canada_duplicates(reports[[1]], reports[[2]], links)
  } else {
    stats::setNames(reports[[1]], reports[[1]])
  }
  map_id <- function(x) {
    x <- trimws(as.character(x))
    m <- unname(id_map[x])
    ifelse(is.na(m), x, m)
  }

  # Report-level dates, sex, seriousness (CVARD reports.txt layout)
  raw_dt <- ifelse(ncol(reports) >= 5 & nzchar(reports[[5]]), reports[[5]], reports[[4]])
  rdate <- .parse_canada_date(raw_dt)
  sev_raw <- if (ncol(reports) >= 27) tolower(reports[[27]]) else rep("", nrow(reports))
  sex_raw <- if (ncol(reports) >= 13) tolower(reports[[13]]) else rep("", nrow(reports))
  outc_raw <- if (ncol(reports) >= 17) reports[[17]] else rep(NA_character_, nrow(reports))

  rep_df <- data.frame(
    primaryid = map_id(reports[[1]]),
    rdate = rdate,
    fda_dt = ifelse(is.na(rdate), NA_character_, format(rdate, "%Y%m%d")),
    year = suppressWarnings(as.integer(format(rdate, "%Y"))),
    quarter = ifelse(is.na(rdate), NA_character_,
                     paste0("q", ((as.integer(format(rdate, "%m")) - 1L) %/% 3L) + 1L)),
    sex = ifelse(grepl("^m", sex_raw), "Male",
          ifelse(grepl("^f", sex_raw), "Female", NA_character_)),
    severity = ifelse(sev_raw == "serious", "Serious", "Non-serious"),
    outcome = ifelse(nzchar(outc_raw), outc_raw, "Other"),
    stringsAsFactors = FALSE
  )
  # One row per merged canonical case (keep earliest date, Serious if any)
  rep_df <- rep_df[order(rep_df$primaryid, rep_df$rdate, na.last = TRUE), , drop = FALSE]
  ser_ids <- unique(rep_df$primaryid[rep_df$severity == "Serious"])
  rep_df <- rep_df[!duplicated(rep_df$primaryid), , drop = FALSE]
  rep_df$severity <- ifelse(rep_df$primaryid %in% ser_ids, "Serious", "Non-serious")
  rep_df$rdate <- NULL

  # Active ingredient lookup by drug_product_id
  prod_ai_map <- character(0)
  if (!is.null(ingr) && ncol(ingr) >= 5) {
    ing_agg <- stats::aggregate(ingr[[5]], by = list(pid = ingr[[2]]),
                                FUN = function(v) paste(unique(v[nzchar(v)]), collapse = "; "))
    prod_ai_map <- stats::setNames(ing_agg$x, ing_agg$pid)
  }

  # report_drug.txt: 1=report_drug_id, 2=report_id, 3=drug_product_id, 4=drugname, 5=role_en, 7=route_en
  role_en <- if (ncol(drugs) >= 5) tolower(drugs[[5]]) else rep("", nrow(drugs))
  if (isTRUE(suspect_only)) {
    drugs <- drugs[grepl("suspect", role_en), , drop = FALSE]
    role_en <- role_en[grepl("suspect", role_en)]
  }
  drug_df <- data.frame(
    primaryid = map_id(drugs[[2]]),
    drugname = if (ncol(drugs) >= 4) drugs[[4]] else NA_character_,
    prod_ai = if (length(prod_ai_map) > 0 && ncol(drugs) >= 3) unname(prod_ai_map[drugs[[3]]]) else NA_character_,
    role_cod = ifelse(grepl("suspect", role_en), "PS", "C"),
    route = if (ncol(drugs) >= 7) drugs[[7]] else NA_character_,
    stringsAsFactors = FALSE
  )

  # reactions.txt: 2=report_id, 6=pt_name_eng
  reac_df <- data.frame(
    primaryid = map_id(reacs[[2]]),
    pt = if (ncol(reacs) >= 6) reacs[[6]] else NA_character_,
    stringsAsFactors = FALSE
  )
  reac_df <- unique(reac_df[!is.na(reac_df$pt) & nzchar(reac_df$pt), , drop = FALSE])

  m <- as.data.frame(merge(
    data.table::as.data.table(drug_df), data.table::as.data.table(reac_df),
    by = "primaryid", all = FALSE, allow.cartesian = TRUE
  ))

  if (!is.null(indis) && ncol(indis) >= 5) {
    ind_df <- unique(data.frame(
      primaryid = map_id(indis[[2]]),
      indi_pt = indis[[5]],
      stringsAsFactors = FALSE
    ))
    ind_df <- ind_df[!is.na(ind_df$indi_pt) & nzchar(ind_df$indi_pt), , drop = FALSE]
    m <- as.data.frame(merge(
      data.table::as.data.table(m), data.table::as.data.table(ind_df),
      by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
    ))
  } else {
    m$indi_pt <- NA_character_
  }

  res <- as.data.frame(merge(
    data.table::as.data.table(m), data.table::as.data.table(rep_df),
    by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
  ))
  res$source_db <- "CVARD"
  res$region <- "Americas"

  summary_df <- data.frame(
    database = "CVARD",
    raw_reports = n_raw_reports,
    retained_cases = nrow(rep_df),
    duplicates_merged = n_raw_reports - nrow(rep_df),
    output_rows = nrow(res),
    stringsAsFactors = FALSE
  )
  attr(res, "clean_summary") <- summary_df

  if (!is.null(out_dir)) {
    if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
    utils::write.table(summary_df, file = file.path(out_dir, "clean_summary.tsv"),
                       sep = "\t", row.names = FALSE, quote = FALSE)
    if (requireNamespace("arrow", quietly = TRUE)) {
      arrow::write_parquet(res, file.path(out_dir, "cvard_clean.parquet"))
    }
  }
  res
}

# =========================================================================
# 2. Japan PMDA JADER
# =========================================================================

#' Check local JADER files and print official PMDA download instructions
#'
#' Japan PMDA's JADER CSV release (\code{demo}, \code{drug}, \code{reac},
#' \code{hist}) requires accepting PMDA terms of use and completing a manual
#' image verification on the PMDA portal, so it cannot be bulk-downloaded
#' unattended. This helper prepares \code{dir}, checks whether JADER files
#' are already present, and prints the official PMDA URLs and steps.
#'
#' @param dir Directory where JADER CSV or ZIP files will be placed.
#' @param quiet Logical; suppress printed instructions. Default \code{FALSE}.
#'
#' @return A list with \code{dir}, \code{present}, \code{tables_found},
#'   \code{zips}, \code{terms_url}, and \code{download_url} (invisibly).
#' @export
jader_download_instructions <- function(dir = ".", quiet = FALSE) {
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  csvs <- list.files(dir, pattern = "\\.csv$", full.names = TRUE, ignore.case = TRUE)
  zips <- list.files(dir, pattern = "\\.zip$", full.names = TRUE, ignore.case = TRUE)
  bn <- tolower(basename(csvs))
  found <- c(
    demo = any(grepl("^demo", bn)),
    drug = any(grepl("^drug", bn)),
    reac = any(grepl("^reac", bn)),
    hist = any(grepl("^hist", bn))
  )
  terms_url <- "https://www.pmda.go.jp/safety/info-services/drugs/adr-info/suspected-adr/0003.html"
  dl_url <- "https://www.info.pmda.go.jp/fukusayoudb/CsvDownload.jsp"

  if (!quiet) {
    message(
      "JADER (PMDA Japan) requires manual terms acceptance and image check:\n",
      "  1. Open terms of use: ", terms_url, "\n",
      "  2. Proceed to CSV download: ", dl_url, "\n",
      "  3. Save the release ZIP (or demo/drug/reac/hist CSVs) into: ",
      normalizePath(dir, winslash = "/", mustWork = FALSE), "\n",
      "  4. Clean and load with: jader_clean_database('", dir, "')"
    )
  }
  invisible(list(
    dir = dir,
    present = sum(found) >= 3 || length(zips) > 0,
    tables_found = found,
    zips = zips,
    terms_url = terms_url,
    download_url = dl_url
  ))
}

# Parse Japanese fiscal year + quarter string (e.g. "2021・第一") ----------
.parse_jader_quarter <- function(x) {
  s <- as.character(x)
  yr <- suppressWarnings(as.integer(substr(s, 1, 4)))
  q <- ifelse(grepl("\u7b2c\u4e00|Q1", s), "q1",
       ifelse(grepl("\u7b2c\u4e8c|Q2", s), "q2",
       ifelse(grepl("\u7b2c\u4e09|Q3", s), "q3",
       ifelse(grepl("\u7b2c\u56db|Q4", s), "q4", NA_character_))))
  list(year = yr, quarter = q)
}

#' Clean and harmonize a Japan PMDA JADER release
#'
#' Reads JADER \code{demo*.csv}, \code{drug*.csv}, and \code{reac*.csv} (from
#' a folder or directly from a downloaded PMDA ZIP archive), decodes
#' CP932/Shift-JIS (with UTF-8 fallback), maps Japanese role, sex, and fiscal
#' quarter fields, and returns a tidy \code{data.frame} in the standard
#' \code{adrReport} schema.
#'
#' @param path Path to a directory containing JADER CSVs or a JADER release
#'   \code{.zip}.
#' @param suspect_only Logical; keep only suspected drugs
#'   (\code{"被疑薬"} / \code{"PS"}). Default \code{TRUE}.
#' @param encoding Character encoding of JADER CSVs (default \code{"CP932"};
#'   automatically falls back to UTF-8 if needed).
#' @param out_dir Optional directory to write \code{jader_clean.parquet} and
#'   \code{clean_summary.tsv}.
#'
#' @return A harmonized \code{data.frame} with \code{primaryid}, \code{year},
#'   \code{quarter}, \code{drugname}, \code{prod_ai}, \code{role_cod},
#'   \code{route}, \code{pt}, \code{indi_pt}, \code{sex}, \code{age_group},
#'   \code{outcome}, \code{region = "Asia"}, and \code{source_db = "JADER"},
#'   plus attribute \code{"clean_summary"}.
#' @export
jader_clean_database <- function(path, suspect_only = TRUE,
                                 encoding = "CP932", out_dir = NULL) {
  work_dir <- path
  if (file.exists(path) && !dir.exists(path) && grepl("\\.zip$", path, ignore.case = TRUE)) {
    tmp <- tempfile("jader_")
    dir.create(tmp)
    on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
    utils::unzip(path, exdir = tmp)
    work_dir <- tmp
  }

  find_jader <- function(prefix) {
    hits <- list.files(work_dir, pattern = paste0("^", prefix, ".*\\.csv$"),
                       full.names = TRUE, recursive = TRUE, ignore.case = TRUE)
    if (length(hits) > 0) hits[1] else NULL
  }

  read_jader_csv <- function(prefix) {
    f <- find_jader(prefix)
    if (is.null(f)) stop("Missing JADER table: ", prefix, "*.csv in ", work_dir, call. = FALSE)
    con <- file(f, open = "r", encoding = encoding)
    on.exit(close(con), add = TRUE)
    tryCatch(
      utils::read.csv(con, stringsAsFactors = FALSE, colClasses = "character",
                      check.names = FALSE),
      error = function(e) {
        utils::read.csv(f, stringsAsFactors = FALSE, colClasses = "character",
                        fileEncoding = "UTF-8", check.names = FALSE)
      }
    )
  }

  demo <- read_jader_csv("demo")
  drug <- read_jader_csv("drug")
  reac <- read_jader_csv("reac")

  # Positional + name-tolerant extraction (JADER schema is fixed by PMDA)
  # demo: 1=id, 3=sex, 4=age, 7=fiscal_year_quarter
  pid_demo <- trimws(as.character(demo[[1]]))
  sex_raw <- if (ncol(demo) >= 3) trimws(demo[[3]]) else rep(NA_character_, nrow(demo))
  age_raw <- if (ncol(demo) >= 4) trimws(demo[[4]]) else rep(NA_character_, nrow(demo))
  yq_raw  <- if (ncol(demo) >= 7) trimws(demo[[7]]) else rep(NA_character_, nrow(demo))
  yq <- .parse_jader_quarter(yq_raw)

  demo_df <- data.frame(
    primaryid = pid_demo,
    sex = ifelse(sex_raw %in% c("\u7537\u6027", "M", "Male"), "Male",
          ifelse(sex_raw %in% c("\u5973\u6027", "F", "Female"), "Female", NA_character_)),
    age_group = ifelse(nzchar(age_raw), age_raw, NA_character_),
    year = yq$year,
    quarter = yq$quarter,
    stringsAsFactors = FALSE
  )
  demo_df <- demo_df[!duplicated(demo_df$primaryid), , drop = FALSE]

  # drug: 1=id, 4=role, 5=generic, 6=brand, 7=route, 13=indication
  role_raw <- if (ncol(drug) >= 4) trimws(drug[[4]]) else rep("", nrow(drug))
  role_cod <- ifelse(grepl("\u88ab\u7591|PS|suspect", role_raw, ignore.case = TRUE), "PS",
              ifelse(grepl("\u76f8\u4e92|I|interact", role_raw, ignore.case = TRUE), "I", "C"))
  if (isTRUE(suspect_only)) {
    keep_d <- role_cod == "PS"
    drug <- drug[keep_d, , drop = FALSE]
    role_cod <- role_cod[keep_d]
  }
  gen_col <- if (ncol(drug) >= 5) trimws(drug[[5]]) else rep(NA_character_, nrow(drug))
  brd_col <- if (ncol(drug) >= 6) trimws(drug[[6]]) else rep(NA_character_, nrow(drug))
  drug_df <- data.frame(
    primaryid = trimws(as.character(drug[[1]])),
    drugname = ifelse(nzchar(gen_col), gen_col, brd_col),
    prod_ai = ifelse(nzchar(gen_col), gen_col, NA_character_),
    role_cod = role_cod,
    route = if (ncol(drug) >= 7) trimws(drug[[7]]) else NA_character_,
    indi_pt = if (ncol(drug) >= 13) trimws(drug[[13]]) else NA_character_,
    stringsAsFactors = FALSE
  )

  # reac: 1=id, 4=pt, 5=outcome
  reac_df <- data.frame(
    primaryid = trimws(as.character(reac[[1]])),
    pt = if (ncol(reac) >= 4) trimws(reac[[4]]) else NA_character_,
    outcome = if (ncol(reac) >= 5) trimws(reac[[5]]) else NA_character_,
    stringsAsFactors = FALSE
  )
  reac_df <- unique(reac_df[!is.na(reac_df$pt) & nzchar(reac_df$pt), , drop = FALSE])

  m <- as.data.frame(merge(
    data.table::as.data.table(drug_df), data.table::as.data.table(reac_df),
    by = "primaryid", all = FALSE, allow.cartesian = TRUE
  ))
  res <- as.data.frame(merge(
    data.table::as.data.table(m), data.table::as.data.table(demo_df),
    by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
  ))
  res$severity <- NA_character_  # JADER does not record a serious/non-serious flag
  res$region <- "Asia"
  res$source_db <- "JADER"

  summary_df <- data.frame(
    database = "JADER",
    raw_demo_rows = nrow(demo),
    retained_cases = nrow(demo_df),
    output_rows = nrow(res),
    stringsAsFactors = FALSE
  )
  attr(res, "clean_summary") <- summary_df

  if (!is.null(out_dir)) {
    if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
    utils::write.table(summary_df, file = file.path(out_dir, "clean_summary.tsv"),
                       sep = "\t", row.names = FALSE, quote = FALSE)
    if (requireNamespace("arrow", quietly = TRUE)) {
      arrow::write_parquet(res, file.path(out_dir, "jader_clean.parquet"))
    }
  }
  res
}

# =========================================================================
# 3. Europe EudraVigilance (EMA Level 1 public line listings)
# =========================================================================

#' Check local EudraVigilance CSVs and print EMA portal export instructions
#'
#' EMA's EudraVigilance public Level 1 line listings
#' (\url{https://www.adrreports.eu} -> \code{dap.ema.europa.eu}) require an
#' interactive browser session and are exported per substance and gateway year
#' as CSV files. This helper prepares \code{dir}, lists any existing CSVs, and
#' prints the export steps.
#'
#' @param dir Directory containing (or to hold) EudraVigilance Level 1 CSVs.
#' @param quiet Logical; suppress printed instructions. Default \code{FALSE}.
#'
#' @return A list with \code{dir}, \code{csv_files}, \code{n_files}, and
#'   \code{portal_url} (invisibly).
#' @export
eudravigilance_download_instructions <- function(dir = ".", quiet = FALSE) {
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  csvs <- list.files(dir, pattern = "\\.csv$", full.names = TRUE,
                     recursive = TRUE, ignore.case = TRUE)
  portal_url <- "https://www.adrreports.eu/en/search_subst.html"
  if (!quiet) {
    message(
      "EudraVigilance (EMA) Level 1 line listings require an interactive browser export:\n",
      "  1. Open EMA ADR reports portal: ", portal_url, "\n",
      "  2. Select each substance -> 'Line Listing' -> filter Gateway Year -> Export CSV\n",
      "  3. Save CSV files under: ", normalizePath(dir, winslash = "/", mustWork = FALSE), "\n",
      "  4. Clean and harmonize with: eudravigilance_clean_database('", dir, "')"
    )
  }
  invisible(list(
    dir = dir,
    csv_files = csvs,
    n_files = length(csvs),
    portal_url = portal_url
  ))
}

#' Clean and harmonize EudraVigilance Level 1 line-listing CSVs
#'
#' Reads one or more EMA EudraVigilance public Level 1 CSV exports (flat or
#' nested by substance folder, handling UTF-8 BOM), filters to European
#' Economic Area (\code{eea_only = TRUE}) and spontaneous reports
#' (\code{spontaneous_only = TRUE}), deduplicates across substance files by
#' \code{EU Local Number}, expands \code{<BR><BR>}-delimited suspect drug and
#' reaction lists, and returns a tidy \code{data.frame} in the standard
#' \code{adrReport} schema.
#'
#' @param path Path to a single EudraVigilance CSV file or a directory
#'   containing CSV files (searched recursively).
#' @param eea_only Logical; keep only \code{"European Economic Area"} cases.
#'   Default \code{TRUE}.
#' @param spontaneous_only Logical; keep only \code{"Spontaneous"} reports.
#'   Default \code{TRUE}.
#' @param dedup_cases Logical; deduplicate repeated \code{EU Local Number}
#'   cases across multiple substance CSVs. Default \code{TRUE}.
#' @param out_dir Optional directory to write \code{ev_clean.parquet} and
#'   \code{clean_summary.tsv}.
#'
#' @return A harmonized \code{data.frame} with \code{primaryid}, \code{year},
#'   \code{quarter}, \code{fda_dt}, \code{drugname}, \code{role_cod},
#'   \code{route}, \code{pt}, \code{indi_pt}, \code{sex}, \code{age_group},
#'   \code{severity}, \code{outcome}, \code{region = "Europe"}, and
#'   \code{source_db = "EudraVigilance"}, plus attribute
#'   \code{"clean_summary"}.
#' @export
eudravigilance_clean_database <- function(path, eea_only = TRUE,
                                          spontaneous_only = TRUE,
                                          dedup_cases = TRUE,
                                          out_dir = NULL) {
  files <- if (dir.exists(path)) {
    list.files(path, pattern = "\\.csv$", full.names = TRUE,
               recursive = TRUE, ignore.case = TRUE)
  } else if (file.exists(path)) {
    path
  } else {
    character(0)
  }
  if (length(files) == 0) {
    stop("No EudraVigilance CSV files found at: ", path, call. = FALSE)
  }

  read_ev_csv <- function(f) {
    df <- utils::read.csv(f, stringsAsFactors = FALSE, colClasses = "character",
                          fileEncoding = "UTF-8-BOM", check.names = FALSE)
    df
  }

  raw_list <- lapply(files, read_ev_csv)
  raw <- as.data.frame(dplyr::bind_rows(raw_list))
  n_raw_rows <- nrow(raw)

  find_col <- function(pattern) {
    hit <- grep(pattern, names(raw), ignore.case = TRUE, value = TRUE)
    if (length(hit) > 0) hit[1] else NA_character_
  }

  id_col <- find_col("^EU Local Number")
  ctry_col <- find_col("^Primary Source Country")
  rt_col <- find_col("^Report Type")
  dt_col <- find_col("^EV Gateway Receipt Date")
  sex_col <- find_col("^Patient Sex")
  age_col <- find_col("^Patient Age Group")
  reac_col <- find_col("^Reaction List")
  susp_col <- find_col("^Suspect/interacting")

  if (is.na(id_col) || is.na(reac_col) || is.na(susp_col)) {
    stop("Input CSV does not match EudraVigilance Level 1 line-listing columns.",
         call. = FALSE)
  }

  if (isTRUE(eea_only) && !is.na(ctry_col)) {
    raw <- raw[trimws(raw[[ctry_col]]) == "European Economic Area", , drop = FALSE]
  }
  if (isTRUE(spontaneous_only) && !is.na(rt_col)) {
    raw <- raw[trimws(raw[[rt_col]]) == "Spontaneous", , drop = FALSE]
  }
  if (isTRUE(dedup_cases)) {
    raw <- raw[!duplicated(trimws(raw[[id_col]])), , drop = FALSE]
  }
  n_retained <- nrow(raw)
  if (n_retained == 0) {
    out <- data.frame(
      primaryid = character(), year = integer(), quarter = character(),
      fda_dt = character(), drugname = character(), role_cod = character(),
      route = character(), pt = character(), indi_pt = character(),
      sex = character(), age_group = character(), severity = character(),
      outcome = character(), region = character(), source_db = character(),
      stringsAsFactors = FALSE
    )
    attr(out, "clean_summary") <- data.frame(
      database = "EudraVigilance", raw_rows = n_raw_rows,
      retained_cases = 0L, output_rows = 0L, stringsAsFactors = FALSE
    )
    return(out)
  }

  parse_ev_drug_entry <- function(entry) {
    e <- trimws(sub(",$", "", trimws(entry)))
    if (!nzchar(e)) return(NULL)
    # Format: PRODUCT [SUBSTANCE] (S - indication - action - [duration - dose - route])
    dname <- trimws(sub("\\s*\\((S|I)\\s*-.*$", "", e))
    role <- if (grepl("\\(I\\s*-", e)) "I" else "PS"
    indi <- NA_character_
    m_in <- regmatches(e, regexec("\\((?:S|I)\\s*-\\s*([^-\\]]+?)(?:\\s*-|\\))", e, perl = TRUE))[[1]]
    if (length(m_in) >= 2 && nzchar(trimws(m_in[2])) && trimws(m_in[2]) != "n/a") {
      indi <- trimws(m_in[2])
    }
    route <- NA_character_
    m_rt <- regmatches(e, regexec("\\[([^\\[\\]]+)\\]\\)?$", e, perl = TRUE))[[1]]
    if (length(m_rt) >= 2) {
      parts <- trimws(strsplit(m_rt[2], " - ", fixed = TRUE)[[1]])
      if (length(parts) >= 3 && nzchar(parts[3]) && parts[3] != "n/a") {
        route <- parts[3]
      }
    }
    list(drugname = dname, role_cod = role, indi_pt = indi, route = route)
  }

  parse_ev_reac_entry <- function(entry) {
    e <- trimws(sub(",$", "", trimws(entry)))
    if (!nzchar(e)) return(NULL)
    # Format: Preferred Term (duration - outcome - seriousness)
    pt <- trimws(sub("\\s*\\(.*$", "", e))
    inside <- ""
    m_in <- regmatches(e, regexec("\\(([^)]+)\\)$", e))[[1]]
    if (length(m_in) >= 2) inside <- m_in[2]
    parts <- trimws(strsplit(inside, " - ", fixed = TRUE)[[1]])
    outcome <- if (length(parts) >= 2 && nzchar(parts[2])) parts[2] else "Other"
    ser_txt <- if (length(parts) >= 3) parts[3] else ""
    serious <- nzchar(gsub("[- )]", "", ser_txt)) && !grepl("^non-serious$", ser_txt, ignore.case = TRUE)
    list(pt = pt, outcome = outcome, serious = serious)
  }

  expanded <- vector("list", n_retained)
  for (i in seq_len(n_retained)) {
    pid <- trimws(raw[[id_col]][i])
    dt_str <- if (!is.na(dt_col)) trimws(raw[[dt_col]][i]) else ""
    rdate <- suppressWarnings(as.Date(substr(dt_str, 1, 10)))
    if (is.na(rdate) && grepl("^[0-9]{2}/[0-9]{2}/[0-9]{4}", dt_str)) {
      rdate <- suppressWarnings(as.Date(substr(dt_str, 1, 10), format = "%d/%m/%Y"))
    }
    yr <- suppressWarnings(as.integer(format(rdate, "%Y")))
    qtr <- if (is.na(rdate)) NA_character_ else paste0("q", ((as.integer(format(rdate, "%m")) - 1L) %/% 3L) + 1L)
    fdt <- if (is.na(rdate)) NA_character_ else format(rdate, "%Y%m%d")

    sx <- if (!is.na(sex_col)) trimws(raw[[sex_col]][i]) else NA_character_
    sx <- ifelse(grepl("^male$", sx, ignore.case = TRUE), "Male",
          ifelse(grepl("^female$", sx, ignore.case = TRUE), "Female", NA_character_))
    ag <- if (!is.na(age_col) && nzchar(trimws(raw[[age_col]][i]))) trimws(raw[[age_col]][i]) else NA_character_

    d_entries <- Filter(Negate(is.null), lapply(
      strsplit(raw[[susp_col]][i], "<BR><BR>", fixed = TRUE)[[1]], parse_ev_drug_entry
    ))
    r_entries <- Filter(Negate(is.null), lapply(
      strsplit(raw[[reac_col]][i], "<BR><BR>", fixed = TRUE)[[1]], parse_ev_reac_entry
    ))
    if (length(d_entries) == 0 || length(r_entries) == 0) next

    case_serious <- any(vapply(r_entries, function(x) isTRUE(x$serious), logical(1)))
    grid <- expand.grid(di = seq_along(d_entries), ri = seq_along(r_entries))
    expanded[[i]] <- data.frame(
      primaryid = rep(pid, nrow(grid)),
      year = rep(yr, nrow(grid)),
      quarter = rep(qtr, nrow(grid)),
      fda_dt = rep(fdt, nrow(grid)),
      drugname = vapply(grid$di, function(k) d_entries[[k]]$drugname, character(1)),
      prod_ai = rep(NA_character_, nrow(grid)),
      role_cod = vapply(grid$di, function(k) d_entries[[k]]$role_cod, character(1)),
      route = vapply(grid$di, function(k) d_entries[[k]]$route, character(1)),
      pt = vapply(grid$ri, function(k) r_entries[[k]]$pt, character(1)),
      indi_pt = vapply(grid$di, function(k) d_entries[[k]]$indi_pt, character(1)),
      sex = rep(sx, nrow(grid)),
      age_group = rep(ag, nrow(grid)),
      severity = rep(if (case_serious) "Serious" else "Non-serious", nrow(grid)),
      outcome = vapply(grid$ri, function(k) r_entries[[k]]$outcome, character(1)),
      region = rep("Europe", nrow(grid)),
      source_db = rep("EudraVigilance", nrow(grid)),
      stringsAsFactors = FALSE
    )
  }

  expanded <- Filter(Negate(is.null), expanded)
  res <- if (length(expanded) > 0) do.call(rbind, expanded) else data.frame()
  rownames(res) <- NULL

  summary_df <- data.frame(
    database = "EudraVigilance",
    raw_rows = n_raw_rows,
    retained_cases = n_retained,
    output_rows = nrow(res),
    stringsAsFactors = FALSE
  )
  attr(res, "clean_summary") <- summary_df

  if (!is.null(out_dir)) {
    if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
    utils::write.table(summary_df, file = file.path(out_dir, "clean_summary.tsv"),
                       sep = "\t", row.names = FALSE, quote = FALSE)
    if (requireNamespace("arrow", quietly = TRUE) && nrow(res) > 0) {
      arrow::write_parquet(res, file.path(out_dir, "ev_clean.parquet"))
    }
  }
  res
}

# =========================================================================
# 4. Unified multi-database dispatchers
# =========================================================================

#' Download (or print portal instructions for) a pharmacovigilance database
#'
#' Unified entry point across all four spontaneous-reporting databases:
#' \itemize{
#'   \item \code{"faers"}: automated FDA FAERS ASCII download
#'         (\code{\link{faers_download_ascii}}).
#'   \item \code{"canada"}: automated Health Canada CVARD download
#'         (\code{\link{canada_download}}).
#'   \item \code{"jader"}: PMDA JADER manual download checklist and URLs
#'         (\code{\link{jader_download_instructions}}).
#'   \item \code{"eudravigilance"}: EMA EudraVigilance Level 1 export checklist
#'         and URLs (\code{\link{eudravigilance_download_instructions}}).
#' }
#'
#' @param db One of \code{"faers"}, \code{"canada"}, \code{"jader"},
#'   \code{"eudravigilance"}.
#' @param dir Destination directory.
#' @param ... Additional arguments forwarded to the database-specific helper.
#'
#' @return The return value of the underlying download/instruction helper.
#' @export
pv_download_database <- function(db = c("faers", "canada", "jader", "eudravigilance"),
                                 dir = ".", ...) {
  db <- match.arg(db)
  switch(
    db,
    faers = faers_download_ascii(dir = dir, ...),
    canada = canada_download(dir = dir, ...),
    jader = jader_download_instructions(dir = dir, ...),
    eudravigilance = eudravigilance_download_instructions(dir = dir, ...)
  )
}

#' Clean and harmonize a pharmacovigilance database into the adrReport schema
#'
#' Unified cleaner across FDA FAERS (\code{\link{faers_clean_database}}),
#' Canada Vigilance (\code{\link{canada_clean_database}}), Japan PMDA JADER
#' (\code{\link{jader_clean_database}}), and EMA EudraVigilance
#' (\code{\link{eudravigilance_clean_database}}).
#'
#' @param db One of \code{"faers"}, \code{"canada"}, \code{"jader"},
#'   \code{"eudravigilance"}.
#' @param ... Arguments forwarded to the database-specific cleaner.
#'
#' @return Cleaned output from the database-specific cleaner.
#' @export
pv_clean_database <- function(db = c("faers", "canada", "jader", "eudravigilance"),
                              ...) {
  db <- match.arg(db)
  switch(
    db,
    faers = faers_clean_database(...),
    canada = canada_clean_database(...),
    jader = jader_clean_database(...),
    eudravigilance = eudravigilance_clean_database(...)
  )
}

#' Available spontaneous-reporting pharmacovigilance databases
#'
#' Returns the supported database identifiers with human-readable labels for
#' use in \code{\link{pv_load_databases}}, \code{\link{phv_analysis}},
#' \code{\link{generate_report}}, and the Shiny dashboard.
#'
#' @return A named character vector (\code{label = key}).
#' @export
#'
#' @examples
#' pv_databases()
pv_databases <- function() {
  c(
    "FDA FAERS" = "faers",
    "Canada Vigilance (CVARD)" = "canada",
    "Japan PMDA JADER" = "jader",
    "Europe EMA EudraVigilance" = "eudravigilance"
  )
}

# Build a multi-database demo slice from the bundled demo CSV so users can
# explore multi-database selection and cross-DB comparisons out of the box
# when local raw archives for a given registry are not yet present.
.demo_slice_for_db <- function(db, year = NULL, quarters = NULL) {
  demo_path <- system.file("extdata", "faers_demo.csv", package = "adrReport")
  if (!nzchar(demo_path)) {
    stop("No bundled demo dataset found; install adrReport from source.", call. = FALSE)
  }
  d <- utils::read.csv(demo_path, stringsAsFactors = FALSE)
  if (!is.null(year) && "year" %in% names(d)) {
    sub_y <- d[d$year %in% year, , drop = FALSE]
    if (nrow(sub_y) > 0) d <- sub_y
  }
  if (!is.null(quarters) && "quarter" %in% names(d)) {
    sub_q <- d[tolower(d$quarter) %in% tolower(quarters), , drop = FALSE]
    if (nrow(sub_q) > 0) d <- sub_q
  }
  db_label <- switch(
    db,
    faers = "FAERS",
    canada = "CVARD",
    jader = "JADER",
    eudravigilance = "EudraVigilance",
    toupper(db)
  )
  # Partition by region where possible so each database has realistic
  # regional composition while preserving enough cases for signal detection
  reg <- if ("region" %in% names(d)) tolower(as.character(d$region)) else rep("", nrow(d))
  keep <- switch(
    db,
    faers = rep(TRUE, nrow(d)),
    canada = reg == "americas" | (seq_len(nrow(d)) %% 3L == 0L),
    jader = reg == "asia" | (seq_len(nrow(d)) %% 4L == 0L),
    eudravigilance = reg == "europe" | (seq_len(nrow(d)) %% 3L == 1L),
    rep(TRUE, nrow(d))
  )
  out <- d[keep, , drop = FALSE]
  if (nrow(out) == 0) out <- d
  out$source_db <- db_label
  out
}

#' Automatically detect local database directories or archives
#'
#' Scans \code{root} (and optional \code{options("adrReport.data_dir")} or
#' environment variable \code{ADRREPORT_DATA_DIR}) to locate raw or pre-cleaned
#' data for FDA FAERS, Canada Vigilance (CVARD), Japan PMDA JADER, and EMA
#' EudraVigilance without manually specifying \code{db_dirs}.
#'
#' Detection rules (checked in order per database):
#' \itemize{
#'   \item \code{faers}: directory containing \code{faers_demo_dedup.parquet}
#'         or \code{faers_demo.parquet} (with \code{faers_drug.parquet}), or
#'         \code{faers_ascii_YYYYqN.zip} files.
#'   \item \code{canada}: \code{extract_extrait.zip}, \code{cvard_clean.parquet},
#'         or a directory containing \code{reports.txt} and
#'         \code{report_drug.txt}.
#'   \item \code{jader}: \code{jader_clean.parquet}, a directory containing
#'         \code{demo*.csv} and \code{drug*.csv}, or a \code{*jader*.zip}
#'         archive.
#'   \item \code{eudravigilance}: \code{ev_clean.parquet} or a directory
#'         containing EudraVigilance \code{*_gateway*.csv} files (or CSVs under
#'         a folder named \code{eudravigilance*} / \code{ev*}).
#' }
#'
#' @param root Character vector of root directory path(s) to scan (defaults to
#'   \code{"."}). Also checks \code{getOption("adrReport.data_dir")} and
#'   \code{Sys.getenv("ADRREPORT_DATA_DIR")} when non-empty.
#' @param databases Character vector of database keys or \code{"all"}.
#'
#' @return A named list mapping each requested database key to the detected
#'   directory/file path, or \code{NULL} when not found locally.
#' @export
#'
#' @examples
#' pv_detect_dirs(".")
pv_detect_dirs <- function(root = ".", databases = "all") {
  valid <- unname(pv_databases())
  dbs <- tolower(trimws(as.character(databases)))
  if (length(dbs) == 0 || any(dbs == "all")) {
    dbs <- valid
  } else {
    dbs <- intersect(unique(dbs), valid)
  }

  opt_dir <- getOption("adrReport.data_dir", default = NULL)
  env_dir <- Sys.getenv("ADRREPORT_DATA_DIR", unset = "")
  roots <- unique(c(
    as.character(root),
    if (!is.null(opt_dir) && nzchar(opt_dir)) as.character(opt_dir) else character(0),
    if (nzchar(env_dir)) env_dir else character(0)
  ))
  roots <- roots[!is.na(roots) & nzchar(roots) & dir.exists(roots)]

  # Gather candidate directories up to depth 2 under each root
  cand_dirs <- character(0)
  for (r in roots) {
    r_norm <- normalizePath(r, winslash = "/", mustWork = FALSE)
    sub1 <- list.dirs(r_norm, full.names = TRUE, recursive = FALSE)
    # skip hidden/git/docs/man/tests/R folders when scanning a repo root
    skip_pat <- "/(\\.git|\\.claude|docs|man|R|tests|vignettes|inst|node_modules)$"
    sub1 <- sub1[!grepl(skip_pat, sub1, ignore.case = TRUE)]
    sub2 <- unlist(lapply(sub1, list.dirs, full.names = TRUE, recursive = FALSE),
                   use.names = FALSE)
    sub2 <- sub2[!grepl(skip_pat, sub2, ignore.case = TRUE)]
    cand_dirs <- c(cand_dirs, r_norm, sub1, sub2)
  }
  cand_dirs <- unique(cand_dirs[dir.exists(cand_dirs)])

  detect_faers <- function() {
    # Prefer cleaned Parquet directory first, then ASCII zips
    for (d in cand_dirs) {
      has_pq <- (file.exists(file.path(d, "faers_demo_dedup.parquet")) ||
                 file.exists(file.path(d, "faers_demo.parquet"))) &&
                file.exists(file.path(d, "faers_drug.parquet")) &&
                file.exists(file.path(d, "faers_reac.parquet"))
      if (has_pq) return(d)
    }
    for (d in cand_dirs) {
      zips <- list.files(d, pattern = "^faers_ascii_[0-9]{4}q[1-4]\\.zip$",
                         ignore.case = TRUE)
      if (length(zips) > 0) return(d)
    }
    NULL
  }

  detect_canada <- function() {
    for (d in cand_dirs) {
      pq <- file.path(d, "cvard_clean.parquet")
      if (file.exists(pq)) return(pq)
      z <- file.path(d, "extract_extrait.zip")
      if (file.exists(z)) return(z)
      if (file.exists(file.path(d, "reports.txt")) &&
          file.exists(file.path(d, "report_drug.txt"))) return(d)
    }
    NULL
  }

  detect_jader <- function() {
    for (d in cand_dirs) {
      pq <- file.path(d, "jader_clean.parquet")
      if (file.exists(pq)) return(pq)
      csvs <- list.files(d, pattern = "\\.csv$", ignore.case = TRUE)
      if (any(grepl("^demo", csvs, ignore.case = TRUE)) &&
          any(grepl("^drug", csvs, ignore.case = TRUE)) &&
          any(grepl("^reac", csvs, ignore.case = TRUE))) return(d)
      zips <- list.files(d, pattern = "jader.*\\.zip$", full.names = TRUE,
                         ignore.case = TRUE)
      if (length(zips) > 0) return(zips[1])
    }
    NULL
  }

  detect_ev <- function() {
    for (d in cand_dirs) {
      pq <- file.path(d, "ev_clean.parquet")
      if (file.exists(pq)) return(pq)
    }
    # Check explicitly named EudraVigilance / EV directories first
    ev_named <- cand_dirs[grepl("eudra|^ev($|_)", basename(cand_dirs), ignore.case = TRUE)]
    for (d in ev_named) {
      csvs <- list.files(d, pattern = "\\.csv$", recursive = TRUE, ignore.case = TRUE)
      if (length(csvs) > 0) return(d)
    }
    # Fallback: any directory directly containing *_gatewayYYYY.csv
    for (d in cand_dirs) {
      gw <- list.files(d, pattern = "_gateway[0-9]{4}\\.csv$",
                       recursive = FALSE, ignore.case = TRUE)
      if (length(gw) > 0) return(d)
    }
    NULL
  }

  out <- stats::setNames(vector("list", length(dbs)), dbs)
  for (db in dbs) {
    out[[db]] <- switch(
      db,
      faers = detect_faers(),
      canada = detect_canada(),
      jader = detect_jader(),
      eudravigilance = detect_ev()
    )
  }
  out
}

#' Load and harmonize one, several, or all pharmacovigilance databases
#'
#' Loads any subset of \code{c("faers", "canada", "jader", "eudravigilance")}
#' (or \code{"all"}) and harmonizes them into one case-level
#' \code{data.frame} with a \code{source_db} column (\code{"FAERS"},
#' \code{"CVARD"}, \code{"JADER"}, \code{"EudraVigilance"}). When \code{dirs}
#' is \code{NULL} (or a single root directory path), local raw or cleaned
#' database files are discovered automatically via
#' \code{\link{pv_detect_dirs}}; any database without local files falls back
#' to a labeled multi-database demo slice so cross-database workflows run out
#' of the box.
#'
#' @param databases Character vector of database keys (any subset of
#'   \code{\link{pv_databases}}) or \code{"all"}.
#' @param dirs Optional: \code{NULL} (auto-detect via
#'   \code{\link{pv_detect_dirs}} under \code{"."}), a single root directory
#'   path to scan automatically, or a named list mapping database keys
#'   (\code{faers}, \code{canada}, \code{jader}, \code{eudravigilance}) to
#'   local directories or archive paths.
#' @param year,quarters Period passed to \code{\link{faers_load_data}} (and
#'   optional year/quarter filter for demo fallback).
#' @param role_codes Role codes for FAERS ingestion (default \code{"PS"}).
#' @param download Logical; if \code{TRUE}, attempt automated download for
#'   databases that support it (\code{"faers"} and \code{"canada"}) when local
#'   files are absent. Default \code{FALSE}.
#' @param derive_covariates Logical; derive covariates for FAERS (default
#'   \code{TRUE}).
#'
#' @return A harmonized \code{data.frame} with a \code{source_db} column.
#'   When more than one database is combined, \code{primaryid} is prefixed
#'   with \code{source_db} (\code{"FAERS:..."}, \code{"CVARD:..."}) so case
#'   identifiers never collide across registries.
#' @export
#'
#' @examples
#' d_all <- pv_load_databases("all", year = 2021)
#' table(d_all$source_db)
pv_load_databases <- function(databases = "all", dirs = NULL,
                              year = 2021, quarters = NULL,
                              role_codes = "PS", download = FALSE,
                              derive_covariates = TRUE) {
  valid <- unname(pv_databases())
  dbs <- tolower(trimws(as.character(databases)))
  if (length(dbs) == 0 || any(dbs == "all")) {
    dbs <- valid
  } else {
    bad <- setdiff(dbs, valid)
    if (length(bad) > 0) {
      stop("Unknown database(s): ", paste(bad, collapse = ", "),
           ". Expected 'all' or a subset of: ", paste(valid, collapse = ", "),
           call. = FALSE)
    }
    dbs <- unique(dbs)
  }

  # Auto-detect directories when dirs is NULL or a single root folder path
  if (is.null(dirs)) {
    dirs <- pv_detect_dirs(".", databases = dbs)
  } else if (is.character(dirs) && length(dirs) == 1L) {
    dirs <- pv_detect_dirs(dirs, databases = dbs)
  } else if (is.list(dirs)) {
    detected <- pv_detect_dirs(".", databases = dbs)
    for (k in dbs) {
      if (is.null(dirs[[k]]) && !is.null(detected[[k]])) {
        dirs[[k]] <- detected[[k]]
      }
    }
  }

  get_dir <- function(key) {
    if (is.list(dirs) && !is.null(dirs[[key]])) dirs[[key]] else NULL
  }

  read_clean_pq <- function(p) {
    if (!is.null(p) && !dir.exists(p) && grepl("\\.parquet$", p, ignore.case = TRUE) &&
        file.exists(p) && requireNamespace("arrow", quietly = TRUE)) {
      return(as.data.frame(arrow::read_parquet(p)))
    }
    NULL
  }

  parts <- lapply(dbs, function(db) {
    p <- get_dir(db)
    if (db == "faers") {
      d <- faers_load_data(
        year = year, quarters = quarters,
        dir = if (!is.null(p)) p else tempdir(),
        derive_covariates = derive_covariates,
        role_codes = role_codes, download = download
      )
      d$source_db <- "FAERS"
      return(d)
    }
    if (db == "canada") {
      pq_df <- read_clean_pq(p)
      if (!is.null(pq_df)) return(pq_df)
      if (!is.null(p) && (file.exists(p) || dir.exists(p))) {
        z <- if (dir.exists(p)) file.path(p, "extract_extrait.zip") else p
        if (isTRUE(download) && dir.exists(p) && !file.exists(z)) {
          canada_download(dir = p)
        }
        has_cv <- file.exists(z) ||
          (dir.exists(p) && length(list.files(p, pattern = "reports\\.txt$",
                                              recursive = TRUE, ignore.case = TRUE)) > 0)
        if (has_cv) return(canada_clean_database(if (file.exists(z)) z else p))
      }
      message("adrReport: no local Canada Vigilance archive provided - using demo CVARD slice.")
      return(.demo_slice_for_db("canada", year = year, quarters = quarters))
    }
    if (db == "jader") {
      pq_df <- read_clean_pq(p)
      if (!is.null(pq_df)) return(pq_df)
      if (!is.null(p) && (file.exists(p) || dir.exists(p))) {
        has_jd <- (!dir.exists(p) && grepl("\\.zip$", p, ignore.case = TRUE)) ||
          (dir.exists(p) && length(list.files(p, pattern = "^demo.*\\.csv$",
                                              recursive = TRUE, ignore.case = TRUE)) > 0)
        if (has_jd) return(jader_clean_database(p))
      }
      message("adrReport: no local JADER files provided - using demo JADER slice.")
      return(.demo_slice_for_db("jader", year = year, quarters = quarters))
    }
    if (db == "eudravigilance") {
      pq_df <- read_clean_pq(p)
      if (!is.null(pq_df)) return(pq_df)
      if (!is.null(p) && (file.exists(p) || dir.exists(p))) {
        has_ev <- (!dir.exists(p) && grepl("\\.csv$", p, ignore.case = TRUE)) ||
          (dir.exists(p) && length(list.files(p, pattern = "\\.csv$",
                                              recursive = TRUE, ignore.case = TRUE)) > 0)
        if (has_ev) return(eudravigilance_clean_database(p))
      }
      message("adrReport: no local EudraVigilance CSVs provided - using demo EudraVigilance slice.")
      return(.demo_slice_for_db("eudravigilance", year = year, quarters = quarters))
    }
    NULL
  })

  parts <- Filter(function(x) !is.null(x) && nrow(x) > 0, parts)
  if (length(parts) == 0) stop("No data loaded for requested databases.", call. = FALSE)

  if (length(parts) == 1) return(parts[[1]])

  # Prefix primaryid with source_db to prevent cross-registry ID collisions
  parts <- lapply(parts, function(df) {
    if ("primaryid" %in% names(df)) {
      df$primaryid <- paste0(df$source_db, ":", as.character(df$primaryid))
    }
    df
  })
  as.data.frame(dplyr::bind_rows(parts))
}

#' Cross-database disproportionality signal detection and concordance
#'
#' Runs signal detection separately within each database present in
#' \code{data[[db_col]]} (e.g. \code{FAERS}, \code{CVARD}, \code{JADER},
#' \code{EudraVigilance}) and summarizes cross-database concordance per
#' drug-event pair.
#'
#' @param data Combined multi-database \code{data.frame} (e.g. from
#'   \code{\link{pv_load_databases}}).
#' @param drugs Character vector of target drugs.
#' @param events Character vector of preferred terms (used when
#'   \code{event_groups} is \code{NULL}).
#' @param event_groups Optional clinical event group dictionary passed to
#'   \code{\link{signal_detection_groups}}.
#' @param db_col Column name identifying the source database (default
#'   \code{"source_db"}).
#' @param min_cases Minimum count \code{a} required to compute metrics.
#' @param drug_col,event_col Column names for drug and event.
#' @param methods Disproportionality methods.
#' @param drug_dictionary Optional drug dictionary passed to
#'   \code{\link{match_drug_names}}.
#' @param comparator Optional comparator/background.
#'
#' @return A list with:
#'   \item{signals}{Per-database signal \code{data.frame} with leading
#'     \code{database} column.}
#'   \item{concordance}{Cross-database summary \code{data.frame} with
#'     \code{drug}, \code{event}, \code{n_databases}, \code{n_signaling},
#'     \code{databases_signaling}, \code{concordance} (\code{"All"},
#'     \code{"Partial"}, \code{"None"}), and \code{median_ror}.}
#' @export
#'
#' @examples
#' d_all <- pv_load_databases("all", year = 2021)
#' xdb <- cross_database_signals(d_all, c("aspirin", "warfarin"),
#'                               "Gastrointestinal haemorrhage")
#' xdb$concordance
cross_database_signals <- function(data, drugs, events = NULL,
                                   event_groups = NULL,
                                   db_col = "source_db",
                                   min_cases = 3,
                                   drug_col = "drugname", event_col = "pt",
                                   methods = c("ROR", "PRR", "BCPNN", "EBGM"),
                                   drug_dictionary = NULL, comparator = NULL) {
  if (!db_col %in% names(data)) {
    stop("Database column '", db_col, "' not found in data.", call. = FALSE)
  }
  if (is.null(events) && is.null(event_groups)) {
    stop("Provide either `events` or `event_groups`.", call. = FALSE)
  }

  dbs <- unique(as.character(data[[db_col]]))
  dbs <- dbs[!is.na(dbs) & nzchar(dbs)]
  out <- list()
  for (db in dbs) {
    idx <- as.character(data[[db_col]]) == db
    sub <- data[idx, , drop = FALSE]
    cmp_sub <- if (is.logical(comparator) && length(comparator) == nrow(data)) {
      comparator[idx]
    } else {
      comparator
    }
    sig <- tryCatch({
      if (!is.null(event_groups)) {
        signal_detection_groups(
          sub, drugs = drugs, event_groups = event_groups,
          min_cases = min_cases, drug_col = drug_col, event_col = event_col,
          methods = methods, drug_dictionary = drug_dictionary,
          comparator = cmp_sub
        )
      } else {
        signal_detection(
          sub, drugs = drugs, events = events,
          min_cases = min_cases, drug_col = drug_col, event_col = event_col,
          methods = methods, drug_dictionary = drug_dictionary,
          comparator = cmp_sub
        )
      }
    }, error = function(e) NULL)
    if (!is.null(sig) && nrow(sig) > 0) {
      sig$database <- db
      out[[length(out) + 1]] <- sig
    }
  }

  if (length(out) == 0) {
    return(list(signals = data.frame(), concordance = data.frame()))
  }
  per_db <- do.call(rbind, out)
  rownames(per_db) <- NULL
  front <- c("database", "drug", "event")
  per_db <- per_db[, c(front, setdiff(names(per_db), front)), drop = FALSE]

  # Build concordance summary per drug x event
  pairs <- unique(per_db[, c("drug", "event"), drop = FALSE])
  conc_rows <- lapply(seq_len(nrow(pairs)), function(i) {
    dr <- pairs$drug[i]; ev <- pairs$event[i]
    sub <- per_db[per_db$drug == dr & per_db$event == ev, , drop = FALSE]
    n_db <- nrow(sub)
    sig_dbs <- sub$database[isTRUE_vec(sub$signal)]
    n_sig <- length(sig_dbs)
    conc <- if (n_sig == 0L) "None" else if (n_sig == n_db) "All" else "Partial"
    med_ror <- if ("ror" %in% names(sub) && any(!is.na(sub$ror))) {
      stats::median(sub$ror, na.rm = TRUE)
    } else NA_real_
    data.frame(
      drug = dr,
      event = ev,
      n_databases = n_db,
      n_signaling = n_sig,
      databases_signaling = if (n_sig > 0) paste(sig_dbs, collapse = ", ") else "None",
      concordance = conc,
      median_ror = round(med_ror, 2),
      stringsAsFactors = FALSE
    )
  })
  conc_df <- do.call(rbind, conc_rows)
  rownames(conc_df) <- NULL

  list(signals = per_db, concordance = conc_df)
}
