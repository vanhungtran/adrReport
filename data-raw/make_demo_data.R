# Generate the bundled demo FAERS-like case dataset.
# Produces inst/extdata/faers_demo.csv
# Simulates case-level FAERS records: one row per drug-event per case.

set.seed(2026)
library(dplyr)
# load the package so we can reuse the drug catalogue
suppressMessages(pkgload::load_all(".."))

n_cases <- 4000

cat <- drug_catalog()
drugs <- cat$drug

drug_category_map <- stats::setNames(cat$category, cat$drug)

# Typical FAERS route by therapeutic class (demo only) --------------------
.route_for_drug <- function(dr) {
  catg <- unname(drug_category_map[[dr]])
  if (is.null(catg) || is.na(catg)) return("")
  if (catg %in% c("JAK inhibitors", "NSAIDs", "Analgesics", "Antidiabetics",
                  "Statins", "Antihypertensives", "Diuretics", "Anticoagulants",
                  "Antiplatelets", "Proton pump inhibitors", "Corticosteroids",
                  "Antibiotics", "Antivirals", "Antidepressants",
                  "Antipsychotics", "Anxiolytics/Sedatives", "Anticonvulsants",
                  "Antihistamines", "Asthma/COPD", "Thyroid")) {
    sample(c("Oral", "Oral", "Oral", "", "Unknown"), 1)
  } else if (catg %in% c("Interleukin inhibitors", "Anti-TNF biologics",
                         "Oncology monoclonal antibodies")) {
    if (dr %in% c("infliximab", "rituximab", "tocilizumab")) {
      sample(c("Intravenous", "Intravenous", ""), 1)
    } else {
      sample(c("Subcutaneous", "Subcutaneous", "Subcutaneous", ""), 1)
    }
  } else if (catg == "DMARDs/Immunosuppressants") {
    if (dr == "cyclosporine") {
      sample(c("Oral", "Ophthalmic", "Ophthalmic", "", "Topical"), 1)
    } else if (dr == "methotrexate") {
      sample(c("Oral", "Oral", "Subcutaneous", "Intravenous", ""), 1)
    } else {
      sample(c("Oral", "", "Unknown", "Oral"), 1)
    }
  } else if (catg == "Checkpoint inhibitors") {
    sample(c("Intravenous", "Intravenous", ""), 1)
  } else {
    sample(c("Oral", "", "Unknown"), 1)
  }
}

# drugs whose safety profile biases certain events -------------------------
risk_tbl <- data.frame(
  drug = c("aspirin", "aspirin", "aspirin", "ibuprofen", "ibuprofen",
           "warfarin", "warfarin", "clopidogrel", "clopidogrel", "rivaroxaban",
           "rivaroxaban", "metformin", "insulin", "insulin", "atorvastatin",
           "atorvastatin", "pembrolizumab", "pembrolizumab", "vancomycin",
           "vancomycin", "methotrexate", "prednisone", "amoxicillin",
           "amoxicillin", "trastuzumab",
           "dupilumab", "dupilumab", "dupilumab",
           "tralokinumab", "tralokinumab",
           "upadacitinib", "upadacitinib",
           "abrocitinib", "abrocitinib",
           "adalimumab", "adalimumab",
           "infliximab", "infliximab",
           "pembrolizumab", "nivolumab"),
  event = c("Gastrointestinal haemorrhage", "Dizziness", "Nausea",
            "Gastrointestinal haemorrhage", "Rash",
            "Gastrointestinal haemorrhage", "Intracranial haemorrhage",
            "Gastrointestinal haemorrhage", "Myocardial infarction",
            "Gastrointestinal haemorrhage", "Intracranial haemorrhage",
            "Lactic acidosis", "Hypoglycaemia", "Weight increased",
            "Myalgia", "Rhabdomyolysis",
            "Pneumonitis", "Hypothyroidism",
            "Acute kidney injury", "Rash",
            "Hepatitis", "Hyperglycaemia", "Rash", "Anaphylactic reaction",
            "Cardiac failure",
            "Atopic dermatitis", "Eczema", "Pruritus",
            "Atopic dermatitis", "Eczema",
            "Atopic dermatitis", "Eczema",
            "Atopic dermatitis", "Nausea",
            "Eczema", "Injection site reaction",
            "Eczema", "Hypersensitivity",
            "Eczema", "Eczema"),
  or = c(6.0, 2.5, 2.2, 4.0, 3.0, 8.0, 9.0, 5.0, 2.5, 6.5, 7.0,
         5.5, 9.0, 3.0, 4.5, 6.0, 8.0, 5.0, 5.0, 4.0, 6.5, 3.0, 4.0, 5.5, 3.5,
         7.5, 8.0, 4.0, 6.5, 5.5, 5.0, 4.5, 4.5, 2.5, 4.0, 6.0, 3.5, 5.0,
         6.0, 6.5),
  stringsAsFactors = FALSE
)

all_events <- c("Gastrointestinal haemorrhage", "Nausea", "Vomiting", "Diarrhoea",
                "Constipation", "Abdominal pain", "Headache", "Dizziness",
                "Fatigue", "Pyrexia", "Pain", "Rash", "Pruritus", "Urticaria",
                "Alopecia", "Dyspnoea", "Cough", "Bronchospasm", "Pneumonitis",
                "Arthralgia", "Myalgia", "Back pain", "Hypertension",
                "Hypotension", "Tachycardia", "Palpitations",
                "Myocardial infarction", "Cardiac failure", "Atrial fibrillation",
                "Anaemia", "Neutropenia", "Thrombocytopenia", "Leukopenia",
                "Renal failure", "Acute kidney injury", "Hepatitis", "Liver injury",
                "Anaphylactic reaction", "Hypersensitivity", "Angioedema",
                "Depression", "Anxiety", "Insomnia", "Confusional state",
                "Seizure", "Neuropathy peripheral", "Paraesthesia",
                "Intracranial haemorrhage", "Hypoglycaemia", "Weight increased",
                "Lactic acidosis", "Rhabdomyolysis", "Hypothyroidism",
                "Hyperglycaemia", "Eczema", "Atopic dermatitis", "Dermatitis atopic",
                "Eczema aggravated", "Acne", "Injection site reaction")

rows <- list()
case_meta <- vector("list", n_cases)  # one row of covariates per case

for (i in seq_len(n_cases)) {
  ndrugs <- sample(1:3, 1, prob = c(0.6, 0.3, 0.1))
  drugs_i <- sample(drugs, ndrugs)
  n_events <- sample(1:3, 1, prob = c(0.7, 0.25, 0.05))

  # --- case-level covariates ---------------------------------------------
  age <- round(runif(1, 1, 92))
  age_group <- cut(age, breaks = c(0, 17, 44, 64, 74, 120),
                   labels = c("0-17", "18-44", "45-64", "65-74", "75+"))
  sex <- sample(c("Female", "Male"), 1, prob = c(0.55, 0.45))
  severity <- sample(c("Serious", "Non-serious"), 1, prob = c(0.65, 0.35))
  outcome <- sample(c("Hospitalization", "Other", "Life-threatening",
                      "Death", "Disability"),
                    1, prob = c(0.40, 0.25, 0.15, 0.12, 0.08))
  region <- sample(c("Americas", "Europe", "Asia", "Other"),
                   1, prob = c(0.45, 0.30, 0.18, 0.07))
  reporter_type <- sample(c("Physician", "Pharmacist", "Consumer", "Other HCP"),
                          1, prob = c(0.45, 0.25, 0.20, 0.10))

  # events: mix of background events + drug-specific risk events
  events_i <- character(0)
  for (dr in drugs_i) {
    rt <- risk_tbl[risk_tbl$drug == dr, , drop = FALSE]
    if (nrow(rt) > 0 && runif(1) < 0.8) {
      # primary (first listed) risk event is the signature event
      r <- rt[1, ]
      p_eff <- min(0.50, 0.12 + 0.05 * r$or)   # ~20-50% of risk-drug cases
      if (runif(1) < p_eff) events_i <- c(events_i, r$event)
    }
  }
  # background events (exclude the risk events we already forced)
  forced <- unique(events_i)
  bg <- setdiff(all_events, forced)
  n_bg <- max(0, n_events - length(forced))
  events_i <- unique(c(events_i, sample(bg, min(n_bg, length(bg)))))
  events_i <- head(unique(events_i), n_events)

  indi <- sample(c("Rheumatoid arthritis", "Hypertension", "Diabetes mellitus",
                   "Atrial fibrillation", "Infection", "Pain", "Cancer",
                   "Asthma", "Depression", "Migraine"), 1)

  case_meta[[i]] <- data.frame(
    primaryid = i,
    age = age,
    age_group = as.character(age_group),
    sex = sex,
    severity = severity,
    outcome = outcome,
    region = region,
    reporter_type = reporter_type,
    stringsAsFactors = FALSE
  )

  for (dr in drugs_i) {
    route_i <- .route_for_drug(dr)
    for (ev in events_i) {
      rows[[length(rows) + 1]] <- data.frame(
        primaryid = i,
        seq = 1L,
        role_cod = "PS",
        drugname = dr,
        drug_category = unname(drug_category_map[[dr]]),
        route = route_i,
        pt = ev,
        indi_pt = indi,
        stringsAsFactors = FALSE
      )
    }
  }
}

meta <- do.call(rbind, case_meta)

demo <- bind_rows(rows) %>%
  left_join(meta, by = "primaryid") %>%
  mutate(year = sample(2020:2022, n(), replace = TRUE),
         quarter = sample(c("q1", "q2", "q3", "q4"), n(), replace = TRUE)) %>%
  arrange(primaryid, drugname, pt)

dir.create("../inst/extdata", showWarnings = FALSE, recursive = TRUE)
write.csv(demo, "../inst/extdata/faers_demo.csv", row.names = FALSE)

cat("Demo dataset written:", nrow(demo), "rows,", length(unique(demo$primaryid)),
    "cases,", length(unique(demo$drugname)), "drugs,", length(unique(demo$pt)), "events.\n")
