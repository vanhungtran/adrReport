#' Build official FDA FAERS ASCII quarterly download URLs
#'
#' Returns the FDA FAERS Quarterly Data Extract ASCII zip URLs
#' (\code{faers_ascii_YYYYqN.zip}) for the requested years and quarters.
#'
#' @param year Integer vector of years (e.g. \code{2020:2024}).
#' @param quarters Character vector of quarters (\code{"q1"}..\code{"q4"}).
#' @param base_url Base URL for FDA FAERS ASCII exports. Defaults to
#'   \code{"https://fis.fda.gov/content/Exports"}.
#'
#' @return A \code{data.frame} with columns \code{year}, \code{quarter},
#'   \code{filename}, and \code{url}.
#' @export
#'
#' @examples
#' faers_ascii_urls(2024, c("q1", "q2"))
faers_ascii_urls <- function(year, quarters = c("q1", "q2", "q3", "q4"),
                             base_url = "https://fis.fda.gov/content/Exports") {
  quarters <- tolower(quarters)
  bad_q <- setdiff(quarters, paste0("q", 1:4))
  if (length(bad_q) > 0) {
    stop("Invalid quarter(s): ", paste(bad_q, collapse = ", "),
         ". Expected values in q1..q4.", call. = FALSE)
  }
  combos <- expand.grid(year = as.integer(year), quarter = quarters,
                        stringsAsFactors = FALSE)
  combos <- combos[order(combos$year, combos$quarter), , drop = FALSE]
  rownames(combos) <- NULL
  base_clean <- sub("/+$", "", base_url)
  combos$filename <- sprintf("faers_ascii_%04d%s.zip", combos$year, combos$quarter)
  combos$url <- paste0(base_clean, "/", combos$filename)
  combos
}

#' Download FDA FAERS ASCII quarterly zip archives
#'
#' Downloads raw FDA FAERS ASCII quarterly zip files directly from FDA's
#' public archive into \code{dir}, skipping already-downloaded non-empty
#' archives unless \code{overwrite = TRUE}. Optionally writes a
#' \code{source_manifest.tsv} log recording download status, file sizes, and
#' timestamps for reproducibility.
#'
#' @param year Integer vector of years (e.g. \code{2021:2024}).
#' @param quarters Character vector of quarters (\code{"q1"}..\code{"q4"}).
#' @param dir Destination directory for zip archives (created if missing).
#' @param overwrite Logical; re-download files that already exist locally.
#'   Default \code{FALSE}.
#' @param write_manifest Logical; write \code{source_manifest.tsv} in
#'   \code{dir}. Default \code{TRUE}.
#' @param quiet Logical; suppress download progress messages. Default
#'   \code{FALSE}.
#' @param timeout Numeric; download timeout in seconds (temporarily overrides
#'   \code{options(timeout = ...)}). Default \code{300}.
#' @param base_url Base URL for FDA FAERS ASCII exports.
#'
#' @return A \code{data.frame} manifest with columns \code{year},
#'   \code{quarter}, \code{filename}, \code{url}, \code{destfile},
#'   \code{status} (\code{"downloaded"}, \code{"cached"}, or \code{"failed"}),
#'   \code{size_bytes}, \code{timestamp}, and \code{error}.
#' @export
#'
#' @examples
#' \dontrun{
#' faers_download_ascii(2024, c("q1", "q2"), dir = "./faers_raw")
#' }
faers_download_ascii <- function(year, quarters = c("q1", "q2", "q3", "q4"),
                                 dir = ".", overwrite = FALSE,
                                 write_manifest = TRUE, quiet = FALSE,
                                 timeout = 300,
                                 base_url = "https://fis.fda.gov/content/Exports") {
  if (!dir.exists(dir)) dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  urls <- faers_ascii_urls(year, quarters, base_url = base_url)

  old_timeout <- getOption("timeout")
  on.exit(options(timeout = old_timeout), add = TRUE)
  if (is.numeric(timeout) && timeout > 0) {
    options(timeout = max(as.numeric(old_timeout %||% 60), timeout))
  }

  n <- nrow(urls)
  status <- character(n)
  size_bytes <- numeric(n)
  err_msg <- rep("", n)
  ts <- rep(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), n)
  destfiles <- file.path(dir, urls$filename)

  for (i in seq_len(n)) {
    dest <- destfiles[i]
    if (!isTRUE(overwrite) && file.exists(dest) && file.info(dest)$size > 0) {
      status[i] <- "cached"
      size_bytes[i] <- file.info(dest)$size
      next
    }
    res <- tryCatch({
      code <- utils::download.file(urls$url[i], destfile = dest, mode = "wb",
                                   quiet = quiet)
      if (!identical(as.integer(code), 0L) || !file.exists(dest) ||
          is.na(file.info(dest)$size) || file.info(dest)$size <= 0) {
        if (file.exists(dest)) unlink(dest)
        stop("Download returned non-zero status or empty file.")
      }
      list(ok = TRUE, err = "")
    }, error = function(e) {
      if (file.exists(dest)) unlink(dest)
      list(ok = FALSE, err = conditionMessage(e))
    })
    if (res$ok) {
      status[i] <- "downloaded"
      size_bytes[i] <- file.info(dest)$size
    } else {
      status[i] <- "failed"
      size_bytes[i] <- 0
      err_msg[i] <- res$err
      if (!quiet) {
        warning("Failed to download ", urls$filename[i], ": ", res$err,
                call. = FALSE)
      }
    }
  }

  manifest <- data.frame(
    year = urls$year,
    quarter = urls$quarter,
    filename = urls$filename,
    url = urls$url,
    destfile = destfiles,
    status = status,
    size_bytes = size_bytes,
    timestamp = ts,
    error = err_msg,
    stringsAsFactors = FALSE
  )

  if (isTRUE(write_manifest)) {
    manifest_path <- file.path(dir, "source_manifest.tsv")
    utils::write.table(manifest, file = manifest_path, sep = "\t",
                       row.names = FALSE, quote = FALSE)
  }
  manifest
}

#' Check whether a year is available in local FAERS ASCII data
#'
#' The FDA publishes FAERS ASCII quarterly zips named like
#' \code{faers_ascii_2018q1.zip}. This helper scans a local directory for
#' zips covering a given year (optionally limited to specific quarters).
#'
#' @param year Integer year(s) to check (e.g. \code{2020} or \code{c(2020, 2021)}).
#' @param quarters Character vector of quarters, one of \code{"q1"}..\code{"q4"}.
#'   If \code{NULL} (default) all four quarters are considered available when
#'   any file for the year exists.
#' @param dir Directory containing the \code{faers_ascii_YYYYqN.zip} files.
#'
#' @return A named logical vector: \code{TRUE} when every requested quarter of
#'   the year is present locally, otherwise \code{FALSE}.
#' @export
#'
#' @examples
#' \dontrun{
#' faers_available_local(2020, dir = "~/faers_data")
#' }
faers_available_local <- function(year, quarters = NULL, dir = ".") {
  zips <- list.files(dir, pattern = "faers_ascii_[0-9]{4}q[1-4]\\.zip$",
                     full.names = TRUE, ignore.case = TRUE)
  if (length(zips) == 0) {
    return(stats::setNames(rep(FALSE, length(year)), year))
  }
  yrs <- sub(".*faers_ascii_([0-9]{4})q([1-4])\\.zip$", "\\1", basename(zips))
  qrs <- sub(".*faers_ascii_([0-9]{4})q([1-4])\\.zip$", "\\2", basename(zips))
  have <- data.frame(year = yrs, q = qrs, stringsAsFactors = FALSE)

  quarters <- quarters %||% paste0("q", 1:4)
  quarters <- tolower(quarters)
  qnum <- sub("q", "", quarters)

  out <- vapply(year, function(y) {
    sub <- have[have$year == as.character(y), "q", drop = TRUE]
    all(qnum %in% sub)
  }, logical(1))
  stats::setNames(out, year)
}

#' Load and parse FAERS data
#'
#' This is the primary data-loading entry point. It uses four strategies, in
#' order of preference:
#' \enumerate{
#'   \item If \code{dir} contains pre-parsed FAERS Parquet tables
#'         (\code{faers_demo_dedup.parquet} or \code{faers_demo.parquet} plus
#'         \code{faers_drug.parquet}) and the \pkg{arrow} package is installed,
#'         loads them with \code{\link{load_faers_parquet}}.
#'   \item If the Bioconductor \pkg{faers} package is installed, calls
#'         \code{faers::faers(year, quarters, dir = dir)} to download and parse
#'         quarterly data (ASCII or XML as supported by the package).
#'   \item Otherwise, if \code{dir} contains local FDA \code{faers_ascii_*}
#'         zips covering the requested period (or if \code{download = TRUE},
#'         after downloading them with \code{\link{faers_download_ascii}}),
#'         parses them with \code{\link{load_faers_ascii}}.
#'   \item Otherwise returns the bundled demo dataset
#'         (\code{system.file("extdata", "faers_demo.csv", package = "faersReport")})
#'         so downstream code always runs.
#' }
#'
#' @param year Integer vector of years (e.g. \code{2020:2022}).
#' @param quarters Character vector of quarters (\code{"q1"}..\code{"q4"}).
#'   Defaults to all four quarters.
#' @param dir Directory where FAERS files live / will be downloaded to.
#' @param format Passed to \code{faers::faers} when the Bioconductor package
#'   is used (\code{"ascii"} or \code{"xml"}).
#' @param derive_covariates Logical; derive \code{sex}/\code{age_group}/
#'   \code{region}/\code{reporter_type}/\code{severity}/\code{outcome} from
#'   the raw DEMO/OUTC tables and deduplicate FAERS case versions (see
#'   \code{\link{faers_derive_covariates}}). Default \code{TRUE}. Applies to
#'   Parquet, Bioconductor \code{faers}, and local-ASCII strategies; has no
#'   effect on the bundled demo dataset (already case-level). Set \code{FALSE}
#'   to reproduce pre-covariate-derivation behavior.
#' @param role_codes Optional character vector of FAERS drug role codes to keep
#'   (e.g. \code{"PS"} or \code{c("PS", "SS")}). Defaults to \code{"PS"} for
#'   local ASCII and Parquet ingestion; pass \code{NULL} to keep all roles.
#' @param download Logical; if \code{TRUE} and local ASCII zips are missing
#'   for the requested \code{year}/\code{quarters}, download them from FDA via
#'   \code{\link{faers_download_ascii}} before parsing. Default \code{FALSE}.
#' @param ... Extra arguments passed to \code{faers::faers} (e.g.
#'   \code{file = "demo"}).
#'
#' @return A \code{data.frame} with at least the columns \code{primaryid},
#'   \code{year}, \code{quarter}, \code{drugname}, \code{role_cod},
#'   \code{route} (when present in DRUG; otherwise \code{NA}),
#'   \code{pt} (preferred term / adverse event) and \code{indi_pt}
#'   (indication preferred term), ready for signal detection. When loaded from
#'   raw ASCII or Parquet tables, also preserves \code{prod_ai}, \code{fda_dt},
#'   \code{event_dt}, and \code{start_dt} (earliest therapy start date from
#'   THER) when present. When \code{derive_covariates = TRUE} and DEMO data is
#'   available, also includes the six covariate columns from
#'   \code{\link{faers_derive_covariates}}, and reports the number of
#'   duplicate case-versions removed via \code{message()}.
#' @export
#'
#' @examples
#' \dontrun{
#' d <- faers_load_data(2021, c("q1", "q2"), dir = "./faers_data")
#' }
faers_load_data <- function(year = 2021, quarters = NULL,
                            dir = tempdir(), format = "ascii",
                            derive_covariates = TRUE,
                            role_codes = "PS",
                            download = FALSE, ...) {
  quarters <- quarters %||% paste0("q", 1:4)
  quarters <- tolower(quarters)

  # Strategy 0: pre-parsed FAERS Parquet directory ------------------------
  has_pq <- (file.exists(file.path(dir, "faers_demo_dedup.parquet")) ||
             file.exists(file.path(dir, "faers_demo.parquet"))) &&
            file.exists(file.path(dir, "faers_drug.parquet")) &&
            file.exists(file.path(dir, "faers_reac.parquet"))
  if (has_pq && requireNamespace("arrow", quietly = TRUE)) {
    message("faersReport: loading pre-parsed FAERS Parquet files from ", dir)
    df <- load_faers_parquet(dir, role_codes = role_codes,
                             derive_covariates = derive_covariates)
    if (!is.null(df) && nrow(df) > 0) {
      .message_dedup_summary(df)
      return(df)
    }
  }

  # Strategy 1: Bioconductor faers package -------------------------------
  if (.faers_available()) {
    message("faersReport: using Bioconductor 'faers' to load data.")
    tryCatch({
      obj <- faers::faers(year, quarters, dir = dir, format = format, ...)
      df <- .faers_to_dataframe(obj, derive_covariates = derive_covariates)
      if (!is.null(df) && nrow(df) > 0) {
        .message_dedup_summary(df)
        return(df)
      }
    }, error = function(e) {
      message("faersReport: faers::faers() failed (", conditionMessage(e),
              "); trying local ASCII.")
    })
  }

  # Strategy 2: local FDA ASCII zips (with optional auto-download) --------
  if (isTRUE(download) && !all(faers_available_local(year, quarters, dir = dir))) {
    message("faersReport: downloading missing FDA FAERS ASCII zips to ", dir)
    faers_download_ascii(year, quarters, dir = dir)
  }
  if (all(faers_available_local(year, quarters, dir = dir))) {
    message("faersReport: parsing local FAERS ASCII files in ", dir)
    df <- load_faers_ascii(year, quarters, dir = dir,
                           clean_reactions = !is.null(role_codes),
                           role_codes = role_codes,
                           derive_covariates = derive_covariates)
    if (!is.null(df) && nrow(df) > 0) {
      .message_dedup_summary(df)
      return(df)
    }
  }

  # Strategy 3: bundled demo data ------------------------------------------
  demo <- system.file("extdata", "faers_demo.csv", package = "faersReport")
  if (demo == "") {
    stop("No demo data found; install faersReport from source to bundle it.")
  }
  message("faersReport: no live data found - using bundled demo dataset.")
  d <- utils::read.csv(demo, stringsAsFactors = FALSE)
  # respect the requested period when the demo data carries year/quarter cols
  if ("year" %in% names(d) && "quarter" %in% names(d)) {
    d <- d[d$year %in% year & tolower(d$quarter) %in% quarters, , drop = FALSE]
  }
  d
}

# Convert a faers object (FAERS/FAERSascii S4) into a tidy data.frame ----
.faers_to_dataframe <- function(obj, derive_covariates = TRUE) {
  if (is.null(obj)) return(NULL)
  tryCatch({
    # faers stores per-field data accessible via faers_get()
    demo <- tryCatch(faers::faers_get(obj, "demo"), error = function(e) NULL)
    drug <- tryCatch(faers::faers_get(obj, "drug"), error = function(e) NULL)
    reac <- tryCatch(faers::faers_get(obj, "reac"), error = function(e) NULL)
    indi <- tryCatch(faers::faers_get(obj, "indi"), error = function(e) NULL)
    outc <- tryCatch(faers::faers_get(obj, "outc"), error = function(e) NULL)

    if (is.null(drug) || is.null(reac)) return(NULL)

    # "seq" vs "drug_seq" naming has varied across raw FAERS DRUG.txt
    # vintages; .pick_col() resolves whichever the faers package returns.
    seq_col <- .pick_col(drug, c("seq", "drug_seq"))
    route_col <- .pick_col(drug, c("route", "route_cod"))
    keep_drug <- c("primaryid", seq_col, "role_cod", "drugname")
    if (!is.na(route_col)) keep_drug <- c(keep_drug, route_col)
    dcols <- drug[, keep_drug, drop = FALSE]
    names(dcols)[names(dcols) == seq_col] <- "seq"
    if (!is.na(route_col) && route_col != "route") {
      names(dcols)[names(dcols) == route_col] <- "route"
    }
    if (!"route" %in% names(dcols)) dcols$route <- NA_character_
    # data.table's merge() (via S3 dispatch on its inputs) scales to real
    # multi-million-row FAERS quarters far better than base merge();
    # converting straight back to a plain data.frame keeps everything below
    # identical to before this performance fix.
    df <- as.data.frame(merge(
      data.table::as.data.table(dcols),
      data.table::as.data.table(reac[, c("primaryid", "pt"), drop = FALSE]),
      by = "primaryid", all = TRUE, allow.cartesian = TRUE
    ))
    if (!is.null(indi)) {
      ind <- unique(indi[, c("primaryid", "indi_pt"), drop = FALSE])
      df <- as.data.frame(merge(
        data.table::as.data.table(df), data.table::as.data.table(ind),
        by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
      ))
    }
    df$year <- tryCatch(faers::faers_year(obj), error = function(e) NA)
    df$quarter <- tryCatch(faers::faers_quarter(obj), error = function(e) NA)

    if (isTRUE(derive_covariates) && !is.null(demo) && nrow(demo) > 0) {
      df$primaryid <- as.character(df$primaryid)
      cov <- faers_derive_covariates(demo, outc)
      df <- df[df$primaryid %in% cov$data$primaryid, , drop = FALSE]
      df <- as.data.frame(merge(
        data.table::as.data.table(df), data.table::as.data.table(cov$data),
        by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
      ))
      attr(df, "dedup_summary") <- cov$dedup_summary
    }
    df
  }, error = function(e) NULL)
}

# Message the dedup_summary attribute (if any) left by faers_derive_covariates
.message_dedup_summary <- function(df) {
  ds <- attr(df, "dedup_summary")
  if (!is.null(ds)) {
    message(sprintf(
      "faersReport: deduplicated %d raw DEMO rows to %d retained cases (%d duplicate case-versions removed).",
      ds$raw_rows, ds$retained_rows, ds$removed_rows
    ))
  }
}

#' Parse raw FDA FAERS ASCII quarterly zip files into a tidy data.frame
#'
#' FDA ASCII quarterly zips (\code{faers_ascii_YYYYqN.zip}) contain space- or
#' dollar-delimited text files (DEMO, DRUG, REAC, INDI, OUTC, ...). This
#' function unzips the requested quarters in memory, reads DEMO/DRUG/REAC/INDI
#' and merges them into one case-level table suitable for signal detection.
#'
#' @param year Integer vector of years.
#' @param quarters Character vector of quarters (\code{"q1"}..\code{"q4"}).
#' @param dir Directory containing the zips.
#' @param clean_reactions Logical; when \code{TRUE} and \code{role_codes} is
#'   \code{NULL}, keep only primary suspect (\code{PS}) role drugs (FDA's
#'   standard for signal detection). Default \code{TRUE}.
#' @param role_codes Optional character vector of FAERS drug role codes to keep
#'   (e.g. \code{"PS"} or \code{c("PS", "SS")}). Overrides
#'   \code{clean_reactions} when non-\code{NULL}.
#' @param derive_covariates Logical; derive covariate columns from DEMO/OUTC
#'   and deduplicate FAERS case versions across the whole requested period
#'   (see \code{\link{faers_derive_covariates}}). Default \code{TRUE}.
#'
#' @return A \code{data.frame} with columns \code{primaryid}, \code{year},
#'   \code{quarter}, \code{drugname}, \code{prod_ai}, \code{role_cod},
#'   \code{route} (when present in DRUG; otherwise \code{NA}), \code{pt},
#'   \code{indi_pt}, \code{fda_dt}, \code{event_dt}, and \code{start_dt}
#'   (earliest therapy start date per case when THER is present), plus (when
#'   \code{derive_covariates = TRUE} and DEMO data is found) \code{sex},
#'   \code{age}, \code{age_group}, \code{region}, \code{reporter_type},
#'   \code{severity}, \code{outcome}.
#' @export
#'
#' @examples
#' \dontrun{
#' d <- load_faers_ascii(2020:2021, c("q1", "q2"), dir = "~/faers_data")
#' }
load_faers_ascii <- function(year, quarters = c("q1", "q2", "q3", "q4"),
                            dir = ".", clean_reactions = TRUE,
                            derive_covariates = TRUE,
                            role_codes = NULL) {
  quarters <- tolower(quarters)
  combos <- expand.grid(year = as.integer(year), q = quarters, stringsAsFactors = FALSE)
  out <- vector("list", nrow(combos))
  demo_list <- vector("list", nrow(combos))
  outc_list <- vector("list", nrow(combos))
  ther_list <- vector("list", nrow(combos))
  names(out) <- paste0(combos$year, combos$q)

  keep_roles <- if (!is.null(role_codes)) {
    toupper(trimws(as.character(role_codes)))
  } else if (isTRUE(clean_reactions)) {
    "PS"
  } else {
    NULL
  }

  for (i in seq_len(nrow(combos))) {
    y <- combos$year[i]
    q <- combos$q[i]
    zf <- file.path(dir, sprintf("faers_ascii_%04d%s.zip", y, q))
    if (!file.exists(zf)) next

    tmp <- tempfile()
    dir.create(tmp)
    on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
    external_unzip <- Sys.which("unzip")
    utils::unzip(zf, exdir = tmp,
                unzip = if (nzchar(external_unzip)) unname(external_unzip) else "internal")

    read_txt <- function(prefix) {
      f <- list.files(tmp, pattern = paste0("^", prefix, ".*\\.txt$"),
                      full.names = TRUE, ignore.case = TRUE, recursive = TRUE)
      if (length(f) == 0) return(NULL)
      for (sep in c("|", "$", "\t")) {
        d <- tryCatch(
          as.data.frame(data.table::fread(
            f[1], sep = sep, header = TRUE, fill = TRUE, quote = "",
            colClasses = "character", showProgress = FALSE
          )),
          error = function(e) NULL)
        if (!is.null(d) && ncol(d) > 1) break
      }
      d
    }

    demo <- read_txt("DEMO")
    drug <- read_txt("DRUG")
    reac <- read_txt("REAC")
    indi <- read_txt("INDI")
    outc <- read_txt("OUTC")
    ther <- read_txt("THER")

    if (is.null(drug) || is.null(reac)) next

    names(drug) <- tolower(names(drug))
    names(reac) <- tolower(names(reac))
    if (!is.null(indi)) names(indi) <- tolower(names(indi))
    if (!is.null(demo)) names(demo) <- tolower(names(demo))
    if (!is.null(outc)) names(outc) <- tolower(names(outc))
    if (!is.null(ther)) names(ther) <- tolower(names(ther))

    seq_col <- .pick_col(drug, c("seq", "drug_seq"))
    route_col <- .pick_col(drug, c("route", "route_cod"))
    ai_col <- .pick_col(drug, c("prod_ai"))
    keep_drug <- c("primaryid", seq_col, "role_cod", "drugname")
    if (!is.na(route_col)) keep_drug <- c(keep_drug, route_col)
    if (!is.na(ai_col)) keep_drug <- c(keep_drug, ai_col)
    d <- drug[, keep_drug, drop = FALSE]
    names(d)[names(d) == seq_col] <- "seq"
    if (!is.na(route_col) && route_col != "route") {
      names(d)[names(d) == route_col] <- "route"
    }
    if (!"route" %in% names(d)) d$route <- NA_character_
    if (!"prod_ai" %in% names(d)) d$prod_ai <- NA_character_
    r <- reac[, c("primaryid", "pt"), drop = FALSE]

    m <- as.data.frame(merge(
      data.table::as.data.table(d), data.table::as.data.table(r),
      by = "primaryid", all = TRUE, allow.cartesian = TRUE
    ))

    if (!is.null(indi) && "indi_pt" %in% names(indi)) {
      ind <- unique(indi[, c("primaryid", "indi_pt"), drop = FALSE])
      m <- as.data.frame(merge(
        data.table::as.data.table(m), data.table::as.data.table(ind),
        by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
      ))
    } else {
      m$indi_pt <- NA_character_
    }
    if (!is.null(keep_roles) && "role_cod" %in% names(m)) {
      m <- m[is.na(m$role_cod) | toupper(m$role_cod) %in% keep_roles, , drop = FALSE]
    }
    m$year <- y
    m$quarter <- q
    out[[i]] <- m
    demo_list[[i]] <- demo
    outc_list[[i]] <- outc
    ther_list[[i]] <- ther
  }

  out <- Filter(Negate(is.null), out)
  if (length(out) == 0) {
    stop("No FAERS ASCII files could be parsed from ", dir)
  }
  res <- do.call(rbind, out)
  rownames(res) <- NULL
  res$primaryid <- as.character(res$primaryid)

  demo_all <- as.data.frame(dplyr::bind_rows(Filter(Negate(is.null), demo_list)))
  outc_all <- as.data.frame(dplyr::bind_rows(Filter(Negate(is.null), outc_list)))
  ther_all <- as.data.frame(dplyr::bind_rows(Filter(Negate(is.null), ther_list)))

  dedup_summary <- NULL
  if (isTRUE(derive_covariates) && nrow(demo_all) > 0) {
    cov <- faers_derive_covariates(demo_all, outc_all)
    res <- res[res$primaryid %in% cov$data$primaryid, , drop = FALSE]
    res <- as.data.frame(merge(
      data.table::as.data.table(res), data.table::as.data.table(cov$data),
      by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
    ))
    dedup_summary <- cov$dedup_summary
  }

  # Attach case-level dates (fda_dt, event_dt) and earliest therapy start_dt
  if (nrow(demo_all) > 0) {
    dt_dates <- .extract_demo_dates(demo_all)
    res <- as.data.frame(merge(
      data.table::as.data.table(res), data.table::as.data.table(dt_dates),
      by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
    ))
  }
  if (nrow(ther_all) > 0) {
    ther_min <- .extract_ther_start_dt(ther_all)
    if (nrow(ther_min) > 0) {
      res <- as.data.frame(merge(
        data.table::as.data.table(res), data.table::as.data.table(ther_min),
        by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
      ))
    }
  }

  if (!is.null(dedup_summary)) attr(res, "dedup_summary") <- dedup_summary
  res
}

#' Load pre-parsed FAERS Parquet tables into a tidy data.frame
#'
#' Fast Parquet ingestion modeled on the reference analysis pipeline
#' (\code{paper1_faers_r/R/ingest_parquet.R}). Reads
#' \code{faers_demo_dedup.parquet} (falling back to \code{faers_demo.parquet}),
#' \code{faers_drug.parquet}, \code{faers_reac.parquet}, and optional
#' \code{faers_indi.parquet}, \code{faers_outc.parquet}, and
#' \code{faers_ther.parquet} from \code{parquet_dir} using \pkg{arrow} and
#' \pkg{data.table}.
#'
#' @param parquet_dir Directory containing the FAERS \code{.parquet} files.
#' @param role_codes Optional character vector of FAERS drug role codes to keep
#'   (default \code{"PS"}). Pass \code{c("PS", "SS")} for secondary-suspect
#'   sensitivity or \code{NULL} to retain all roles.
#' @param derive_covariates Logical; derive standard covariates from DEMO/OUTC.
#'   Default \code{TRUE}.
#'
#' @return A \code{data.frame} with the same schema as
#'   \code{\link{load_faers_ascii}}.
#' @export
#'
#' @examples
#' \dontrun{
#' d <- load_faers_parquet("path/to/intermediate")
#' }
load_faers_parquet <- function(parquet_dir, role_codes = "PS",
                               derive_covariates = TRUE) {
  if (!requireNamespace("arrow", quietly = TRUE)) {
    stop("The 'arrow' package is required for load_faers_parquet(). ",
         "Install it with install.packages('arrow').", call. = FALSE)
  }
  root <- normalizePath(parquet_dir, winslash = "/", mustWork = TRUE)
  demo_dedup_path <- file.path(root, "faers_demo_dedup.parquet")
  demo_raw_path <- file.path(root, "faers_demo.parquet")
  is_dedup <- file.exists(demo_dedup_path)
  demo_path <- if (is_dedup) demo_dedup_path else demo_raw_path
  if (!file.exists(demo_path)) {
    stop("No faers_demo_dedup.parquet or faers_demo.parquet found in ", root,
         call. = FALSE)
  }

  demo <- as.data.frame(arrow::read_parquet(demo_path))
  names(demo) <- tolower(names(demo))
  pid_col <- .pick_col(demo, c("primaryid", "isr"))
  if (is.na(pid_col)) stop("DEMO parquet has no primaryid/isr column.", call. = FALSE)
  demo$primaryid <- as.character(demo[[pid_col]])
  keep_ids <- unique(demo$primaryid)

  filter_ids <- function(df) {
    if (is.null(df) || nrow(df) == 0) return(df)
    if ("primaryid" %in% names(df)) {
      df$primaryid <- as.character(df$primaryid)
      df <- df[df$primaryid %in% keep_ids, , drop = FALSE]
    }
    df
  }

  read_pq_df <- function(fname, required = TRUE) {
    p <- file.path(root, fname)
    if (!file.exists(p)) {
      if (required) stop("Missing required Parquet file: ", p, call. = FALSE)
      return(NULL)
    }
    df <- as.data.frame(arrow::read_parquet(p))
    names(df) <- tolower(names(df))
    df
  }

  drug <- filter_ids(read_pq_df("faers_drug.parquet", required = TRUE))
  reac <- filter_ids(read_pq_df("faers_reac.parquet", required = TRUE))
  indi <- filter_ids(read_pq_df("faers_indi.parquet", required = FALSE))
  outc <- filter_ids(read_pq_df("faers_outc.parquet", required = FALSE))
  ther <- filter_ids(read_pq_df("faers_ther.parquet", required = FALSE))

  if (!is.null(role_codes) && "role_cod" %in% names(drug)) {
    rc <- toupper(trimws(as.character(role_codes)))
    drug <- drug[is.na(drug$role_cod) | toupper(trimws(as.character(drug$role_cod))) %in% rc, , drop = FALSE]
  }

  seq_col <- .pick_col(drug, c("seq", "drug_seq"))
  route_col <- .pick_col(drug, c("route", "route_cod"))
  ai_col <- .pick_col(drug, c("prod_ai"))
  keep_drug <- intersect(c("primaryid", seq_col, "role_cod", "drugname",
                           route_col, ai_col), names(drug))
  d <- drug[, keep_drug, drop = FALSE]
  if (!is.na(seq_col) && seq_col != "seq") names(d)[names(d) == seq_col] <- "seq"
  if (!is.na(route_col) && route_col != "route") names(d)[names(d) == route_col] <- "route"
  if (!"route" %in% names(d)) d$route <- NA_character_
  if (!"prod_ai" %in% names(d)) d$prod_ai <- NA_character_

  r <- reac[, c("primaryid", "pt"), drop = FALSE]
  m <- as.data.frame(merge(
    data.table::as.data.table(d), data.table::as.data.table(r),
    by = "primaryid", all = TRUE, allow.cartesian = TRUE
  ))

  if (!is.null(indi) && "indi_pt" %in% names(indi)) {
    ind <- unique(indi[, c("primaryid", "indi_pt"), drop = FALSE])
    m <- as.data.frame(merge(
      data.table::as.data.table(m), data.table::as.data.table(ind),
      by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
    ))
  } else {
    m$indi_pt <- NA_character_
  }

  res <- m
  dedup_summary <- NULL
  if (isTRUE(derive_covariates) && nrow(demo) > 0) {
    cov <- faers_derive_covariates(demo, outc, dedup = !is_dedup)
    res <- res[res$primaryid %in% cov$data$primaryid, , drop = FALSE]
    res <- as.data.frame(merge(
      data.table::as.data.table(res), data.table::as.data.table(cov$data),
      by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
    ))
    dedup_summary <- cov$dedup_summary
  }

  dt_dates <- .extract_demo_dates(demo)
  res <- as.data.frame(merge(
    data.table::as.data.table(res), data.table::as.data.table(dt_dates),
    by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
  ))
  if (!"year" %in% names(res)) {
    ref_dt <- ifelse(!is.na(res$fda_dt) & nzchar(res$fda_dt), res$fda_dt, res$event_dt)
    yr_str <- substr(gsub("[^0-9]", "", as.character(ref_dt)), 1, 4)
    res$year <- suppressWarnings(as.integer(yr_str))
  }
  if (!"quarter" %in% names(res)) res$quarter <- NA_character_

  if (!is.null(ther) && nrow(ther) > 0) {
    ther_min <- .extract_ther_start_dt(ther)
    if (nrow(ther_min) > 0) {
      res <- as.data.frame(merge(
        data.table::as.data.table(res), data.table::as.data.table(ther_min),
        by = "primaryid", all.x = TRUE, allow.cartesian = TRUE
      ))
    }
  }
  if (!is.null(dedup_summary)) attr(res, "dedup_summary") <- dedup_summary
  res
}

# Extract per-case fda_dt and event_dt (one row per primaryid)
.extract_demo_dates <- function(demo) {
  names(demo) <- tolower(names(demo))
  pid_col <- .pick_col(demo, c("primaryid", "isr"))
  if (is.na(pid_col)) {
    return(data.frame(primaryid = character(), fda_dt = character(),
                      event_dt = character(), stringsAsFactors = FALSE))
  }
  out <- data.frame(
    primaryid = as.character(demo[[pid_col]]),
    fda_dt = as.character(.col_or_na(demo, .pick_col(demo, c("fda_dt")))),
    event_dt = as.character(.col_or_na(demo, .pick_col(demo, c("event_dt")))),
    stringsAsFactors = FALSE
  )
  out[!duplicated(out$primaryid), , drop = FALSE]
}

# Extract earliest therapy start_dt per primaryid from THER
.extract_ther_start_dt <- function(ther) {
  names(ther) <- tolower(names(ther))
  pid_col <- .pick_col(ther, c("primaryid", "isr"))
  sd_col <- .pick_col(ther, c("start_dt"))
  if (is.na(pid_col) || is.na(sd_col)) {
    return(data.frame(primaryid = character(), start_dt = character(),
                      stringsAsFactors = FALSE))
  }
  raw <- gsub("[^0-9]", "", as.character(ther[[sd_col]]))
  ok <- !is.na(raw) & nchar(raw) == 8L
  if (!any(ok)) {
    return(data.frame(primaryid = character(), start_dt = character(),
                      stringsAsFactors = FALSE))
  }
  sint <- suppressWarnings(as.integer(raw[ok]))
  valid <- !is.na(sint) & sint >= 19000101L
  if (!any(valid)) {
    return(data.frame(primaryid = character(), start_dt = character(),
                      stringsAsFactors = FALSE))
  }
  pids <- as.character(ther[[pid_col]])[ok][valid]
  svals <- sint[valid]
  ord <- order(pids, svals)
  pids <- pids[ord]; svals <- svals[ord]
  first <- !duplicated(pids)
  data.frame(
    primaryid = pids[first],
    start_dt = as.character(svals[first]),
    stringsAsFactors = FALSE
  )
}

#' Build and clean a persistent FAERS database from raw ASCII quarterly zips
#'
#' Processes raw FDA FAERS ASCII quarterly zips across one or more years:
#' \enumerate{
#'   \item Optionally downloads missing quarterly zips via
#'         \code{\link{faers_download_ascii}} when \code{download = TRUE}.
#'   \item Reads \code{DEMO}, \code{DRUG}, \code{REAC}, \code{INDI},
#'         \code{OUTC}, and \code{THER} across all requested quarters.
#'   \item Reads FDA deleted-case lists (\code{*dele*.txt}, present from
#'         2019Q1 onward) and removes all deleted \code{caseid}s when
#'         \code{remove_deleted = TRUE}.
#'   \item Deduplicates \code{DEMO} once across the full period (keeping the
#'         latest \code{caseversion}/\code{fda_dt}/\code{init_fda_dt}/\code{primaryid})
#'         and filters all child tables to the retained \code{primaryid}s.
#'   \item Writes clean Parquet tables (\code{faers_demo_dedup.parquet},
#'         \code{faers_drug.parquet}, \code{faers_reac.parquet},
#'         \code{faers_indi.parquet}, \code{faers_outc.parquet},
#'         \code{faers_ther.parquet}) and \code{clean_summary.tsv} to
#'         \code{out_dir} when \code{write_parquet = TRUE}.
#' }
#'
#' @param year Integer vector of years.
#' @param quarters Character vector of quarters (\code{"q1"}..\code{"q4"}).
#' @param raw_dir Directory containing (or to download) raw FDA ASCII zips.
#' @param out_dir Output directory for cleaned Parquet tables and summary.
#' @param remove_deleted Logical; exclude case IDs listed in FDA
#'   \code{*dele*.txt} files inside quarterly zips. Default \code{TRUE}.
#' @param write_parquet Logical; write cleaned Parquet files via \pkg{arrow}.
#'   Default \code{TRUE}. Set \code{FALSE} to return cleaned tables in memory.
#' @param download Logical; download missing quarterly zips before cleaning.
#'   Default \code{FALSE}.
#'
#' @return A list with \code{summary} (one-row data.frame of cleaning counts),
#'   \code{deleted_caseids} (character vector of removed case IDs),
#'   \code{files} (named character vector of written Parquet paths when
#'   \code{write_parquet = TRUE}), and \code{tables} (cleaned data.frames when
#'   \code{write_parquet = FALSE}).
#' @export
faers_clean_database <- function(year, quarters = c("q1", "q2", "q3", "q4"),
                                 raw_dir = ".", out_dir = NULL,
                                 remove_deleted = TRUE,
                                 write_parquet = TRUE,
                                 download = FALSE) {
  if (isTRUE(download)) {
    faers_download_ascii(year, quarters, dir = raw_dir)
  }
  if (isTRUE(write_parquet)) {
    if (!requireNamespace("arrow", quietly = TRUE)) {
      stop("The 'arrow' package is required when write_parquet = TRUE.",
           call. = FALSE)
    }
    if (is.null(out_dir)) out_dir <- file.path(raw_dir, "cleaned_parquet")
    if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  }

  quarters <- tolower(quarters)
  combos <- expand.grid(year = as.integer(year), q = quarters, stringsAsFactors = FALSE)
  tables <- list(demo = list(), drug = list(), reac = list(),
                 indi = list(), outc = list(), ther = list())
  deleted_ids <- character(0)

  read_txt_file <- function(f) {
    for (sep in c("|", "$", "\t")) {
      d <- tryCatch(
        as.data.frame(data.table::fread(
          f, sep = sep, header = TRUE, fill = TRUE, quote = "",
          colClasses = "character", showProgress = FALSE
        )),
        error = function(e) NULL
      )
      if (!is.null(d) && ncol(d) > 1) {
        names(d) <- tolower(names(d))
        return(d)
      }
    }
    NULL
  }

  for (i in seq_len(nrow(combos))) {
    zf <- file.path(raw_dir, sprintf("faers_ascii_%04d%s.zip", combos$year[i], combos$q[i]))
    if (!file.exists(zf)) next

    tmp <- tempfile("faers_clean_")
    dir.create(tmp)
    on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
    external_unzip <- Sys.which("unzip")
    utils::unzip(zf, exdir = tmp,
                 unzip = if (nzchar(external_unzip)) unname(external_unzip) else "internal")

    all_txt <- list.files(tmp, pattern = "\\.txt$", full.names = TRUE,
                          ignore.case = TRUE, recursive = TRUE)
    for (nm in names(tables)) {
      hit <- all_txt[grepl(paste0("^", nm), basename(all_txt), ignore.case = TRUE)]
      if (length(hit) > 0) {
        d <- read_txt_file(hit[1])
        if (!is.null(d)) tables[[nm]][[length(tables[[nm]]) + 1]] <- d
      }
    }
    if (isTRUE(remove_deleted)) {
      del_files <- all_txt[grepl("dele", all_txt, ignore.case = TRUE)]
      for (df in del_files) {
        lines <- trimws(readLines(df, warn = FALSE))
        lines <- lines[grepl("^[0-9]+$", lines)]
        if (length(lines) > 0) deleted_ids <- c(deleted_ids, lines)
      }
    }
  }

  deleted_ids <- unique(deleted_ids)
  bind_safe <- function(lst) {
    lst <- Filter(Negate(is.null), lst)
    if (length(lst) == 0) return(data.frame())
    as.data.frame(dplyr::bind_rows(lst))
  }

  demo <- bind_safe(tables$demo)
  if (nrow(demo) == 0) stop("No FAERS DEMO tables found in ", raw_dir, call. = FALSE)
  pid_col <- .pick_col(demo, c("primaryid", "isr"))
  cid_col <- .pick_col(demo, c("caseid", "case"))
  demo$primaryid <- as.character(demo[[pid_col]])
  if (!is.na(cid_col)) demo$caseid <- as.character(demo[[cid_col]])

  raw_demo_rows <- nrow(demo)
  n_deleted_removed <- 0L
  if (isTRUE(remove_deleted) && length(deleted_ids) > 0 && "caseid" %in% names(demo)) {
    is_del <- demo$caseid %in% deleted_ids
    n_deleted_removed <- sum(is_del)
    demo <- demo[!is_del, , drop = FALSE]
  }

  dd <- .dedup_demo(demo)
  demo_dedup <- dd$data
  keep_ids <- unique(as.character(demo_dedup$primaryid))

  filter_child <- function(df) {
    if (nrow(df) == 0) return(df)
    pcol <- .pick_col(df, c("primaryid", "isr"))
    if (is.na(pcol)) return(df)
    df$primaryid <- as.character(df[[pcol]])
    df[df$primaryid %in% keep_ids, , drop = FALSE]
  }

  cleaned <- list(
    demo_dedup = demo_dedup,
    drug = filter_child(bind_safe(tables$drug)),
    reac = filter_child(bind_safe(tables$reac)),
    indi = filter_child(bind_safe(tables$indi)),
    outc = filter_child(bind_safe(tables$outc)),
    ther = filter_child(bind_safe(tables$ther))
  )

  summary_df <- data.frame(
    database = "FAERS",
    raw_demo_rows = raw_demo_rows,
    deleted_caseids_listed = length(deleted_ids),
    deleted_rows_removed = n_deleted_removed,
    duplicate_versions_removed = dd$summary$removed_rows,
    retained_cases = nrow(demo_dedup),
    drug_rows = nrow(cleaned$drug),
    reac_rows = nrow(cleaned$reac),
    indi_rows = nrow(cleaned$indi),
    outc_rows = nrow(cleaned$outc),
    ther_rows = nrow(cleaned$ther),
    stringsAsFactors = FALSE
  )

  written <- character(0)
  if (isTRUE(write_parquet)) {
    map_names <- c(
      demo_dedup = "faers_demo_dedup.parquet",
      drug = "faers_drug.parquet",
      reac = "faers_reac.parquet",
      indi = "faers_indi.parquet",
      outc = "faers_outc.parquet",
      ther = "faers_ther.parquet"
    )
    for (nm in names(map_names)) {
      if (nrow(cleaned[[nm]]) > 0) {
        p <- file.path(out_dir, map_names[[nm]])
        arrow::write_parquet(cleaned[[nm]], p)
        written[[nm]] <- p
      }
    }
    utils::write.table(summary_df, file = file.path(out_dir, "clean_summary.tsv"),
                       sep = "\t", row.names = FALSE, quote = FALSE)
  }

  list(
    summary = summary_df,
    deleted_caseids = deleted_ids,
    files = written,
    tables = if (!isTRUE(write_parquet)) cleaned else NULL
  )
}

#' Standard MedDRA preferred terms / reaction terms for the demo dataset
#'
#' A small, curated lookup of common adverse-event preferred terms that can be
#' used to select the "disease" of interest in the dashboard and reports.
#'
#' @return A character vector of standard MedDRA PT-style reaction terms.
#' @export
#'
#' @examples
#' standard_meddra_terms()[1:5]
standard_meddra_terms <- function() {
  c(
    "Nausea", "Vomiting", "Diarrhoea", "Constipation", "Abdominal pain",
    "Headache", "Dizziness", "Fatigue", "Pyrexia", "Pain",
    "Rash", "Pruritus", "Urticaria", "Erythema", "Alopecia",
    "Eczema", "Atopic dermatitis", "Dermatitis atopic", "Eczema aggravated", "Acne",
    "Dyspnoea", "Cough", "Bronchospasm", "Pneumonitis",
    "Arthralgia", "Myalgia", "Back pain",
    "Hypertension", "Hypotension", "Tachycardia", "Palpitations",
    "Myocardial infarction", "Cardiac failure", "Atrial fibrillation",
    "Anaemia", "Neutropenia", "Thrombocytopenia", "Leukopenia",
    "Renal failure", "Acute kidney injury", "Hepatitis", "Liver injury",
    "Anaphylactic reaction", "Hypersensitivity", "Angioedema",
    "Depression", "Anxiety", "Insomnia", "Confusional state",
    "Seizure", "Neuropathy peripheral", "Paraesthesia"
  )
}
