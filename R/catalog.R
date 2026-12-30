# Drug catalog with therapeutic categories ---------------------------------

#' Drug catalog grouped by therapeutic category
#'
#' A curated catalogue of drugs (generic names) mapped to therapeutic
#' categories (roughly following ATC level-2/3 groupings). Used by the
#' dashboard to let users first pick a category and then the drugs within it,
#' and by the report/analysis to annotate results with drug class.
#'
#' @return A \code{data.frame} with columns \code{drug} and \code{category}.
#' @export
#'
#' @examples
#' drug_catalog()
drug_catalog <- function() {
  groups <- list(
    "NSAIDs" = c("aspirin", "ibuprofen", "naproxen", "diclofenac", "celecoxib",
                 "indomethacin", "ketorolac", "meloxicam"),
    "Analgesics" = c("acetaminophen", "tramadol", "oxycodone", "morphine"),
    "Antidiabetics" = c("metformin", "insulin", "glipizide", "sitagliptin",
                        "empagliflozin", "dapagliflozin", "semaglutide"),
    "Statins" = c("atorvastatin", "simvastatin", "rosuvastatin", "pravastatin",
                  "ezetimibe"),
    "Antihypertensives" = c("amlodipine", "lisinopril", "metoprolol", "losartan",
                            "valsartan", "hydrochlorothiazide", "atenolol"),
    "Diuretics" = c("furosemide", "spironolactone", "bumetanide"),
    "Anticoagulants" = c("warfarin", "rivaroxaban", "apixaban", "dabigatran",
                         "enoxaparin", "heparin"),
    "Antiplatelets" = c("clopidogrel", "ticagrelor", "prasugrel", "dipyridamole"),
    "Proton pump inhibitors" = c("omeprazole", "pantoprazole", "esomeprazole",
                                 "lansoprazole"),
    "Corticosteroids" = c("prednisone", "dexamethasone", "methylprednisolone",
                          "hydrocortisone"),
    "DMARDs/Immunosuppressants" = c("methotrexate", "azathioprine", "cyclosporine",
                                    "mycophenolate", "leflunomide",
                                    "hydroxychloroquine"),
    "Anti-TNF biologics" = c("adalimumab", "infliximab", "etanercept",
                             "certolizumab", "golimumab"),
    "Interleukin inhibitors" = c("dupilumab", "tralokinumab", "lebrikizumab",
                                 "nemolizumab", "secukinumab", "ustekinumab",
                                 "tocilizumab", "brodalumab", "ixekizumab",
                                 "risankizumab"),
    "JAK inhibitors" = c("upadacitinib", "abrocitinib", "tofacitinib",
                         "baricitinib", "ruxolitinib", "filgotinib"),
    "Checkpoint inhibitors" = c("pembrolizumab", "nivolumab", "ipilimumab",
                                "atezolizumab", "durvalumab"),
    "Oncology monoclonal antibodies" = c("trastuzumab", "rituximab", "bevacizumab",
                                         "cetuximab", "pertuzumab"),
    "Antibiotics" = c("vancomycin", "ciprofloxacin", "levofloxacin", "amoxicillin",
                      "penicillin", "azithromycin", "ceftriaxone", "meropenem"),
    "Antivirals" = c("oseltamivir", "remdesivir", "acyclovir", "nirmatrelvir"),
    "Antidepressants" = c("sertraline", "fluoxetine", "escitalopram", "venlafaxine",
                          "duloxetine", "bupropion", "citalopram"),
    "Antipsychotics" = c("quetiapine", "olanzapine", "risperidone", "aripiprazole"),
    "Anxiolytics/Sedatives" = c("alprazolam", "diazepam", "lorazepam", "zolpidem"),
    "Anticonvulsants" = c("gabapentin", "pregabalin", "carbamazepine",
                          "levetiracetam", "lamotrigine", "valproic acid"),
    "Antihistamines" = c("cetirizine", "loratadine", "diphenhydramine",
                         "fexofenadine"),
    "Asthma/COPD" = c("albuterol", "salmeterol", "montelukast", "ipratropium",
                      "fluticasone", "budesonide"),
    "Thyroid" = c("levothyroxine", "methimazole", "propylthiouracil")
  )

  df <- data.frame(
    drug = unlist(groups, use.names = FALSE),
    category = rep(names(groups), lengths(groups)),
    stringsAsFactors = FALSE
  )
  rownames(df) <- NULL
  df
}

#' Available drug categories
#'
#' Unique therapeutic categories present in \code{\link{drug_catalog}}.
#'
#' @return A sorted character vector of categories.
#' @export
#'
#' @examples
#' drug_categories()
drug_categories <- function() {
  sort(unique(drug_catalog()$category))
}

#' Available drug names, optionally filtered by therapeutic category
#'
#' Lists generic drug names from \code{\link{drug_catalog}}. Pass one or more
#' category names (or \code{"all"}) to retrieve the drugs belonging to those
#' categories.
#'
#' @param category Optional character vector of therapeutic categories (from
#'   \code{\link{drug_categories}}), or \code{"all"}/\code{NULL} to return all
#'   drugs. Matching is case-insensitive.
#'
#' @return A character vector of lowercase generic drug names.
#' @export
#'
#' @examples
#' drug_names("JAK inhibitors")
#' length(drug_names())
drug_names <- function(category = NULL) {
  cat_df <- drug_catalog()
  if (is.null(category) || length(category) == 0 ||
      any(tolower(trimws(category)) == "all")) {
    return(cat_df$drug)
  }
  wanted <- tolower(trimws(as.character(category)))
  hit <- tolower(cat_df$category) %in% wanted
  if (!any(hit)) {
    stop("Unknown drug category: ", paste(category, collapse = ", "),
         ". See drug_categories() for valid names.", call. = FALSE)
  }
  unique(cat_df$drug[hit])
}

#' Curated adverse event domain / category catalog
#'
#' Maps MedDRA-style preferred terms to clinically grouped adverse event
#' domains (including the safety domains used in atopic dermatitis
#' pharmacovigilance as well as general organ-system domains). Used by
#' \code{\link{ae_domains}}, \code{\link{ae_domain_terms}},
#' \code{\link{phv_analysis}}, and \code{\link{generate_report}}.
#'
#' @return A \code{data.frame} with columns \code{domain},
#'   \code{domain_label}, and \code{pt}.
#' @export
#'
#' @examples
#' head(ae_domain_catalog())
ae_domain_catalog <- function() {
  labels <- c(
    herpesvirus            = "Herpesvirus / viral infection",
    serious_infection      = "Serious infection",
    thromboembolism        = "Thromboembolism",
    cardiovascular         = "Cardiovascular",
    malignancy             = "Malignancy",
    gastrointestinal       = "Gastrointestinal",
    ocular                 = "Ocular inflammation",
    injection_site         = "Injection site reaction",
    acne                   = "Acne / folliculitis",
    laboratory_abnormality = "Metabolic / laboratory abnormality",
    hepatic                = "Hepatic injury",
    renal                  = "Renal injury",
    hematologic            = "Hematologic",
    dermatologic           = "Dermatologic",
    respiratory            = "Respiratory",
    neurologic             = "Neurologic",
    psychiatric            = "Psychiatric",
    hypersensitivity       = "Hypersensitivity / anaphylaxis"
  )

  terms <- list(
    herpesvirus = c(
      "Herpes zoster", "Herpes simplex", "Eczema herpeticum",
      "Herpes virus infection", "Disseminated herpes zoster",
      "Herpes zoster ophthalmicus", "Herpes simplex ophthalmic",
      "Herpes simplex virus infection"
    ),
    serious_infection = c(
      "Sepsis", "Septic shock", "Bacteremia", "Pneumonia",
      "Bacterial infection", "Opportunistic infection",
      "Systemic infection", "Fungal infection", "Tuberculosis"
    ),
    thromboembolism = c(
      "Pulmonary embolism", "Deep vein thrombosis", "Venous thrombosis",
      "Venous embolism", "Arterial thrombosis", "Thrombosis"
    ),
    cardiovascular = c(
      "Myocardial infarction", "Acute myocardial infarction", "Stroke",
      "Ischaemic stroke", "Cerebrovascular accident", "Cardiac arrest",
      "Cardiac failure", "Heart failure", "Atrial fibrillation",
      "Hypertension", "Hypotension", "Tachycardia", "Palpitations"
    ),
    malignancy = c(
      "Malignant neoplasm", "Lymphoma", "Leukaemia", "Melanoma",
      "Skin cancer", "Non-melanoma skin cancer"
    ),
    gastrointestinal = c(
      "Gastrointestinal haemorrhage", "Gastrointestinal perforation",
      "Intestinal perforation", "Diverticulitis", "Diverticular perforation",
      "Nausea", "Vomiting", "Diarrhoea", "Constipation", "Abdominal pain"
    ),
    ocular = c(
      "Conjunctivitis", "Dry eye", "Blepharitis", "Keratitis",
      "Eye pruritus", "Ocular hyperaemia", "Eye irritation"
    ),
    injection_site = c(
      "Injection site reaction", "Injection site erythema",
      "Injection site pain", "Injection site swelling"
    ),
    acne = c("Acne", "Folliculitis"),
    laboratory_abnormality = c(
      "Blood cholesterol increased", "Blood triglycerides increased",
      "Alanine aminotransferase increased", "Aspartate aminotransferase increased"
    ),
    hepatic = c("Hepatitis", "Liver injury", "Hepatotoxicity", "Jaundice"),
    renal = c("Renal failure", "Acute kidney injury", "Nephritis"),
    hematologic = c("Anaemia", "Neutropenia", "Thrombocytopenia", "Leukopenia", "Pancytopenia"),
    dermatologic = c("Rash", "Pruritus", "Urticaria", "Erythema", "Alopecia",
                     "Eczema", "Atopic dermatitis", "Dermatitis atopic", "Eczema aggravated"),
    respiratory = c("Dyspnoea", "Cough", "Bronchospasm", "Pneumonitis",
                    "Interstitial lung disease"),
    neurologic = c("Headache", "Dizziness", "Seizure", "Neuropathy peripheral",
                   "Paraesthesia"),
    psychiatric = c("Depression", "Anxiety", "Insomnia", "Confusional state"),
    hypersensitivity = c("Anaphylactic reaction", "Hypersensitivity", "Angioedema")
  )

  rows <- lapply(names(terms), function(dom) {
    data.frame(
      domain = dom,
      domain_label = unname(labels[dom]),
      pt = terms[[dom]],
      stringsAsFactors = FALSE
    )
  })
  df <- do.call(rbind, rows)
  rownames(df) <- NULL
  df
}

#' Available adverse event domains / categories
#'
#' Lists all adverse event domains present in \code{\link{ae_domain_catalog}}.
#'
#' @param labeled Logical; if \code{TRUE}, return a named vector
#'   (\code{label = domain_key}) suitable for UI dropdowns. Default
#'   \code{FALSE} returns a character vector of domain keys.
#'
#' @return A character vector of adverse event domain keys (optionally named
#'   with human-readable labels).
#' @export
#'
#' @examples
#' ae_domains()
#' ae_domains(labeled = TRUE)
ae_domains <- function(labeled = FALSE) {
  cat_df <- unique(ae_domain_catalog()[, c("domain", "domain_label"), drop = FALSE])
  cat_df <- cat_df[order(cat_df$domain), , drop = FALSE]
  if (isTRUE(labeled)) {
    return(stats::setNames(cat_df$domain, cat_df$domain_label))
  }
  cat_df$domain
}

#' Retrieve preferred terms for one, several, or all adverse event domains
#'
#' Returns a named list mapping each requested adverse event domain to its
#' MedDRA preferred terms, ready to pass directly as \code{event_groups} to
#' \code{\link{signal_detection_groups}}, \code{\link{active_comparator_signals}},
#' or \code{\link{phv_analysis}}.
#'
#' @param domains Character vector of domain keys (from \code{\link{ae_domains}}),
#'   or \code{"all"}/\code{NULL} for every domain.
#'
#' @return A named list of character vectors (domain -> preferred terms).
#' @export
#'
#' @examples
#' ae_domain_terms(c("ocular", "herpesvirus"))
ae_domain_terms <- function(domains = "all") {
  cat_df <- ae_domain_catalog()
  if (is.null(domains) || length(domains) == 0 ||
      any(tolower(trimws(domains)) == "all")) {
    sel <- unique(cat_df$domain)
  } else {
    wanted <- tolower(trimws(as.character(domains)))
    bad <- setdiff(wanted, unique(cat_df$domain))
    if (length(bad) > 0) {
      stop("Unknown adverse event domain(s): ", paste(bad, collapse = ", "),
           ". See ae_domains() for valid keys.", call. = FALSE)
    }
    sel <- unique(wanted)
  }
  out <- lapply(sel, function(dom) cat_df$pt[cat_df$domain == dom])
  stats::setNames(out, sel)
}

#' List all selectable databases, adverse event domains, drug categories, drugs,
#' covariates, methods, role codes, routes, sensitivity modes, and adjustment options
#'
#' Convenience overview of every built-in option accepted by
#' \code{\link{phv_analysis}} and \code{\link{generate_report}}.
#'
#' @return A named list with elements \code{databases}, \code{ae_domains},
#'   \code{ae_catalog}, \code{drug_categories}, \code{drug_names},
#'   \code{drug_catalog}, \code{methods}, \code{covariates},
#'   \code{role_codes}, \code{routes}, \code{sensitivity_modes}, and
#'   \code{adjustment_methods}.
#' @export
#'
#' @examples
#' opts <- pv_list_options()
#' names(opts)
pv_list_options <- function() {
  list(
    databases = pv_databases(),
    ae_domains = ae_domains(labeled = TRUE),
    ae_catalog = ae_domain_catalog(),
    drug_categories = drug_categories(),
    drug_names = drug_names(),
    drug_catalog = drug_catalog(),
    methods = c("ROR", "PRR", "BCPNN", "EBGM"),
    covariates = faers_covariates(),
    role_codes = c(
      "Primary suspect" = "PS",
      "Secondary suspect" = "SS",
      "Concomitant" = "C",
      "Interacting" = "I"
    ),
    routes = faers_route_buckets(),
    sensitivity_modes = c(
      "primary", "indication_strict", "indication_expanded",
      "serious_only", "hospitalization_or_death",
      "role_ps_only", "role_ps_or_ss"
    ),
    adjustment_methods = c(
      "Multivariable logistic regression (adjusted ROR)" = "logistic",
      "Mantel-Haenszel stratified ROR" = "mh"
    ),
    ror_modes = c(
      "Classical (all drugs in database)" = "classical",
      "Active comparator" = "comparator",
      "Both (classical vs. active comparator)" = "both"
    )
  )
}

# internal: drug -> category lookup
.drug_category_map <- function() {
  cat <- drug_catalog()
  stats::setNames(cat$category, cat$drug)
}
