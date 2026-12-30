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

# internal: drug -> category lookup
.drug_category_map <- function() {
  cat <- drug_catalog()
  stats::setNames(cat$category, cat$drug)
}
