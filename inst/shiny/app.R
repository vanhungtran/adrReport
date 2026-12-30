# FAERS Pharmacovigilance Dashboard -----------------------------------------
# Part of the adrReport package. Launched via adrReport::run_dashboard().

suppressPackageStartupMessages({
  library(shiny)
  library(bslib)
  library(DT)
  library(plotly)
  library(ggplot2)
  library(dplyr)
  library(adrReport)
})

# --- helpers --------------------------------------------------------------
.disease_choices <- function() {
  c(
    "Gastrointestinal haemorrhage", "Nausea", "Vomiting", "Diarrhoea",
    "Myocardial infarction", "Cardiac failure", "Stroke", "Headache",
    "Dizziness", "Pyrexia", "Rash", "Pruritus", "Urticaria", "Anaphylactic reaction",
    "Eczema", "Atopic dermatitis", "Dermatitis atopic", "Eczema aggravated",
    "Dyspnoea", "Pneumonitis", "Acute kidney injury", "Renal failure",
    "Hepatitis", "Liver injury", "Anaemia", "Neutropenia", "Thrombocytopenia",
    "Depression", "Anxiety", "Seizure", "Hypertension", "Tachycardia"
  )
}

.drug_choices <- function() {
  drug_catalog()$drug
}

.demo_data <- function() {
  system.file("extdata", "faers_demo.csv", package = "adrReport")
}

# --- UI -------------------------------------------------------------------
ui <- page_sidebar(
  title = tags$span(
    tags$strong("adrReport Multi-Database Pharmacovigilance Dashboard"),
    tags$span("FAERS · Canada Vigilance · JADER · EudraVigilance", style = "font-size:0.8em; color:#888;")
  ),
  theme = bs_theme(version = 5, bootswatch = "flatly", primary = "#2c3e50"),
  sidebar = sidebar(
    width = 350,
    accordion(
      open = c("Databases", "Analysis", "Options"),
      accordion_panel(
        "Databases",
        checkboxInput("all_databases", "Select all databases", value = TRUE),
        checkboxGroupInput(
          "databases", "Pharmacovigilance registries",
          choices = pv_databases(),
          selected = unname(pv_databases())
        )
      ),
      accordion_panel(
        "Analysis",
        selectizeInput("ae_domains", "Adverse event domain(s) (optional)",
                       choices = ae_domains(labeled = TRUE),
                       selected = NULL, multiple = TRUE),
        selectInput("disease", "Disease / adverse event (MedDRA PT)",
                    choices = .disease_choices(), selected = "Gastrointestinal haemorrhage"),
        selectInput("drug_category", "Drug category",
                    choices = c("All categories", drug_categories()),
                    selected = "All categories"),
        selectizeInput("drugs", "Drugs (multi-select)", choices = .drug_choices(),
                       selected = c("aspirin", "ibuprofen", "clopidogrel", "warfarin"),
                       multiple = TRUE, options = list(create = TRUE)),
        selectInput("ror_mode", "ROR background mode",
                    choices = pv_list_options()$ror_modes,
                    selected = "classical"),
        conditionalPanel(
          "input.ror_mode != 'classical'",
          selectizeInput("comparator_drugs", "Comparator drug(s)",
                         choices = .drug_choices(),
                         selected = c("atorvastatin", "metformin"),
                         multiple = TRUE, options = list(create = TRUE))
        ),
        selectInput("stratify", "Stratify by covariate",
                    choices = c("None", names(faers_covariates())),
                    selected = "None"),
        checkboxGroupInput("methods", "Signal detection methods",
                           choices = c("ROR", "PRR", "BCPNN", "EBGM"),
                           selected = c("ROR", "PRR", "BCPNN", "EBGM"),
                           inline = TRUE),
        numericInput("min_cases", "Minimum cases (a)", value = 3, min = 1, step = 1),
        actionButton("run", "Run analysis", class = "btn-primary", width = "100%",
                     icon = icon("play"))
      ),
      accordion_panel(
        "Options",
        selectInput("period_mode", "Period",
                    choices = c("Quarter(s)", "Single year", "Multiple years"),
                    selected = "Single year"),
        conditionalPanel(
          "input.period_mode == 'Quarter(s)' || input.period_mode == 'Single year'",
          selectInput("year_single", "Year", choices = as.character(2018:2024),
                      selected = "2021")
        ),
        conditionalPanel(
          "input.period_mode == 'Quarter(s)'",
          checkboxGroupInput("quarters", "Quarters", choices = c("q1", "q2", "q3", "q4"),
                             selected = c("q1", "q2", "q3", "q4"), inline = TRUE)
        ),
        conditionalPanel(
          "input.period_mode == 'Multiple years'",
          selectInput("year_multi", "Years (multi-select)",
                      choices = as.character(2018:2024),
                      selected = c("2020", "2021", "2022"), multiple = TRUE)
        ),
        p(style = "font-size:0.85em; color:#888; margin-top:4px;",
          "Quarter(s): pick specific quarters of one year. Single year: all four
          quarters of one year. Multiple years: all quarters of several years."),
        fileInput("csv", "Optional: upload case-level CSV
                  (columns: primaryid, drugname, pt)",
                  accept = c(".csv", "text/csv")),
        p(style = "font-size:0.85em; color:#888; margin-top:8px;",
          "If no CSV is uploaded, data is loaded from the selected period
          (Parquet tables or local ASCII zips), falling back to the bundled demo set.")
      )
    ),
    hr(),
    downloadButton("dl_report", "Download pre-analysed report", class = "btn-secondary", width = "100%"),
    br(), br(),
    actionButton("gen_report", "Generate fresh HTML report", class = "btn-info", width = "100%",
                 icon = icon("file-medical"))
  ),
  navset_pill(
    nav_panel(
      "Overview",
      layout_columns(
        value_box(title = "Total cases", value = textOutput("vb_cases"),
                  showcase = icon("database")),
        value_box(title = "Disease reports", value = textOutput("vb_disease"),
                  showcase = icon("file-medical")),
        value_box(title = "Pairs screened", value = textOutput("vb_pairs"),
                  showcase = icon("th")),
        value_box(title = "Signals detected", value = textOutput("vb_signals"),
                  showcase = icon("exclamation-triangle"),
                  theme = value_box_theme(bg = "#e74c3c", fg = "#fff"))
      ),
      card(card_header("Case counts by drug"),
           plotlyOutput("count_plot", height = 320))
    ),
    nav_panel(
      "Signal table",
      card(card_header("Disproportionality analysis"),
           DTOutput("signal_table"))
    ),
    nav_panel(
      "Forest plots",
      layout_columns(
        card(card_header("ROR"), plotOutput("forest_ror")),
        card(card_header("PRR"), plotOutput("forest_prr"))
      ),
      layout_columns(
        card(card_header("EBGM"), plotOutput("forest_ebgm")),
        card(card_header("BCPNN (IC)"), plotOutput("forest_ic"))
      )
    ),
    nav_panel(
      "Cross-Database",
      card(card_header("Cross-database ROR comparison"),
           plotOutput("crossdb_plot", height = 420)),
      card(card_header("Cross-database concordance"),
           DTOutput("crossdb_concordance")),
      card(card_header("Per-database signals"),
           DTOutput("crossdb_table"))
    ),
    nav_panel(
      "Stratified",
      card(card_header("Stacked bar plots by covariate"),
           plotlyOutput("stacked_plot", height = 420)),
      card(card_header("Stratified signal detection"),
           DTOutput("strat_table"))
    ),
    nav_panel(
      "Route mix",
      card(
        card_header("Case-level route composition"),
        p(style = "font-size:0.9em; color:#555;",
          "100% stacked bars for the selected drugs (or the selected drug category). ",
          "Requires a ", tags$code("route"), " column (present in live FAERS loads and the demo)."),
        plotOutput("route_plot", height = 460)
      )
    ),
    nav_panel(
      "Report",
      card(card_header("Generated report"),
           uiOutput("report_link"),
           htmlOutput("report_preview"))
    )
  )
)

# --- server ---------------------------------------------------------------
server <- function(input, output, session) {

  # reactive data: either uploaded CSV or loaded per period
  data_rv <- reactiveVal(NULL)
  analysis <- reactiveVal(NULL)
  report_html <- reactiveVal(NULL)
  report_url <- reactiveVal(NULL)

  # serve generated reports over HTTP so the iframe preview works
  report_res_path <- file.path(tempdir(), "adrReport_www")
  dir.create(report_res_path, showWarnings = FALSE, recursive = TRUE)
  shiny::addResourcePath("faers_report_www", report_res_path)
  onStop(function() shiny::removeResourcePath("faers_report_www"))

  # resolve the selected period into (year, quarters) -----------------------
  period <- reactive({
    mode <- input$period_mode
    if (is.null(mode)) mode <- "Single year"
    if (mode == "Multiple years") {
      list(year = as.integer(input$year_multi), quarters = paste0("q", 1:4))
    } else if (mode == "Quarter(s)") {
      qs <- input$quarters
      if (is.null(qs) || length(qs) == 0) qs <- "q1"
      list(year = as.integer(input$year_single), quarters = qs)
    } else { # Single year -> all four quarters
      list(year = as.integer(input$year_single), quarters = paste0("q", 1:4))
    }
  })

  observeEvent(input$all_databases, {
    if (isTRUE(input$all_databases)) {
      updateCheckboxGroupInput(session, "databases", selected = unname(pv_databases()))
    }
  }, ignoreInit = TRUE)

  load_data <- function() {
    if (!is.null(input$csv)) {
      d <- read.csv(input$csv$datapath, stringsAsFactors = FALSE)
      return(d)
    }
    pd <- period()
    dbs <- input$databases
    if (is.null(dbs) || length(dbs) == 0) dbs <- "faers"
    pv_load_databases(
      databases = dbs,
      dirs = NULL,
      year = pd$year,
      quarters = pd$quarters
    )
  }

  # pre-load multi-database demo data on start (so UI shows numbers immediately)
  observe({
    if (is.null(data_rv())) {
      demo <- pv_load_databases("all", year = 2021)
      data_rv(demo)
    }
  })

  run_analysis <- function() {
    req(input$disease, input$drugs)
    res <- tryCatch(
      cmp_arg <- if (!identical(input$ror_mode, "classical") &&
                     length(input$comparator_drugs) > 0) {
        input$comparator_drugs
      } else NULL
      phv_analysis(
        disease = input$disease,
        drugs = input$drugs,
        data = data_rv(),
        methods = input$methods,
        min_cases = input$min_cases,
        comparator = cmp_arg,
        ror_mode = input$ror_mode,
        ae_domain = if (length(input$ae_domains)) input$ae_domains else NULL
      ),
      error = function(e) {
        showNotification(paste("Analysis failed:", conditionMessage(e)),
                         type = "error", duration = 10)
        NULL
      }
    )
    if (!is.null(res)) analysis(res)
    res
  }

  # filter the drugs dropdown by the selected category
  observeEvent(input$drug_category, {
    cat_sel <- input$drug_category
    if (is.null(cat_sel) || cat_sel == "All categories") {
      choices <- .drug_choices()
    } else {
      choices <- drug_catalog()$drug[drug_catalog()$category == cat_sel]
    }
    updateSelectizeInput(session, "drugs", choices = choices,
                         server = FALSE, selected = character(0))
  })

  observeEvent(input$run, {
    d <- tryCatch(load_data(), error = function(e) {
      showNotification(paste("Data load failed:", conditionMessage(e)),
                       type = "error", duration = 10)
      NULL
    })
    if (!is.null(d)) {
      data_rv(d)
      showNotification("Data loaded. Running analysis...", type = "message")
      run_analysis()
    }
  })

  # reload analysis whenever the underlying data changes
  observeEvent(data_rv(), {
    if (!is.null(data_rv()) && !is.null(input$disease)) run_analysis()
  })

  # value boxes
  output$vb_cases <- renderText({
    a <- analysis(); if (is.null(a)) return("0"); format(a$n_cases_total, big.mark = ",")
  })
  output$vb_disease <- renderText({
    a <- analysis(); if (is.null(a)) return("0"); format(a$n_cases_disease, big.mark = ",")
  })
  output$vb_pairs <- renderText({
    a <- analysis(); if (is.null(a)) return("0"); nrow(a$signals)
  })
  output$vb_signals <- renderText({
    a <- analysis(); if (is.null(a)) return("0"); sum(a$signals$signal, na.rm = TRUE)
  })

  # count plot
  output$count_plot <- renderPlotly({
    a <- analysis()
    if (is.null(a)) return(NULL)
    p <- phv_count_ggplot(a$summary, disease = a$disease)
    ggplotly(p, height = 320) %>% layout(showlegend = TRUE)
  })

  # signal table
  output$signal_table <- renderDT({
    a <- analysis()
    if (is.null(a)) return(NULL)
    s <- a$signals
    keep <- intersect(c("drug", "drug_category", "event", "a", "b", "c", "d", "signal",
                        "ror", "ror_lower", "ror_upper", "ror_p", "ror_q",
                        "prr", "prr_lower", "prr_upper", "prr_chisq", "prr_q",
                        "ic", "ic025", "ic975", "ebgm", "eb05", "eb95"), names(s))
    s <- s[, keep, drop = FALSE]
    s[] <- lapply(s, function(x) if (is.numeric(x)) round(x, 2) else x)
    datatable(s, extensions = "Buttons",
              options = list(pageLength = 15, dom = "Bfrtip",
                             buttons = c("copy", "csv", "excel", "pdf"))) %>%
      formatStyle("signal", target = "row",
                  backgroundColor = styleEqual(TRUE, "#ffe9e9"))
  })

  forest <- function(metric, title) {
    a <- analysis()
    if (is.null(a)) return(NULL)
    col <- switch(metric, ror = "ror", prr = "prr", ebgm = "ebgm", ic = "ic")
    if (!col %in% names(a$signals)) return(NULL)
    if (sum(!is.na(a$signals[[col]])) == 0) return(NULL)
    phv_report_ggplot(a$signals, metric, title = title)
  }

  output$forest_ror <- renderPlot(forest("ror", "Reporting Odds Ratio (ROR)"))
  output$forest_prr <- renderPlot(forest("prr", "Proportional Reporting Ratio (PRR)"))
  output$forest_ebgm <- renderPlot(forest("ebgm", "Empirical Bayes Geometric Mean (EBGM)"))
  output$forest_ic <- renderPlot(forest("ic", "BCPNN Information Component (IC)"))

  output$crossdb_plot <- renderPlot({
    a <- analysis()
    if (is.null(a) || is.null(a$cross_database) || nrow(a$cross_database$signals) == 0) {
      plot.new()
      title("Select 2 or more databases to compare across registries")
      return(invisible(NULL))
    }
    tryCatch(
      phv_crossdb_ggplot(a$cross_database, metric = "ror"),
      error = function(e) { plot.new(); title(conditionMessage(e)); NULL }
    )
  })

  output$crossdb_concordance <- renderDT({
    a <- analysis()
    if (is.null(a) || is.null(a$cross_database)) return(NULL)
    datatable(a$cross_database$concordance, options = list(pageLength = 10))
  })

  output$crossdb_table <- renderDT({
    a <- analysis()
    if (is.null(a) || is.null(a$cross_database)) return(NULL)
    s <- a$cross_database$signals
    keep <- intersect(c("database", "drug", "event", "a", "b", "c", "d",
                        "ror", "ror_lower", "ror_upper", "ror_q", "signal"), names(s))
    s <- s[, keep, drop = FALSE]
    s[] <- lapply(s, function(x) if (is.numeric(x)) round(x, 2) else x)
    datatable(s, options = list(pageLength = 15))
  })

  # stacked bar plot stratified by the selected covariate -------------------
  selected_covariate <- reactive({
    if (is.null(input$stratify) || input$stratify == "None") return(NULL)
    faers_covariates()[input$stratify]
  })

  output$stacked_plot <- renderPlotly({
    a <- analysis()
    cv <- selected_covariate()
    if (is.null(a) || is.null(cv)) return(NULL)
    strat <- a$stratified
    if (is.null(strat)) return(NULL)
    sub <- strat[strat$covariate == cv, , drop = FALSE]
    if (nrow(sub) == 0) return(NULL)
    p <- phv_stacked_ggplot(sub, disease = a$disease, metric = "disease")
    ggplotly(p, height = 420)
  })

  output$route_plot <- renderPlot({
    d <- data_rv()
    req(d)
    if (!"route" %in% names(d)) {
      plot.new()
      title("No `route` column in the loaded data")
      return(invisible(NULL))
    }
    drugs <- input$drugs
    cat_sel <- input$drug_category
    use_cat <- !is.null(cat_sel) && !identical(cat_sel, "All categories") &&
      (is.null(drugs) || length(drugs) == 0)
    p <- tryCatch({
      if (use_cat) {
        phv_route_ggplot(d, category = cat_sel)
      } else {
        req(drugs)
        phv_route_ggplot(d, drugs = drugs)
      }
    }, error = function(e) {
      plot.new()
      title(conditionMessage(e))
      NULL
    })
    p
  })

  # stratified signal detection table ---------------------------------------
  output$strat_table <- renderDT({
    req(input$disease, input$drugs)
    cv <- selected_covariate()
    if (is.null(cv)) {
      return(datatable(data.frame(Note = "Choose a covariate above to stratify signals.")))
    }
    d <- data_rv()
    if (is.null(d)) return(NULL)
    s <- tryCatch(
      stratified_signal(d, input$drugs, input$disease, cv,
                        min_cases = input$min_cases, methods = input$methods),
      error = function(e) {
        showNotification(paste("Stratified analysis failed:", conditionMessage(e)),
                         type = "error", duration = 10)
        NULL
      }
    )
    if (is.null(s) || nrow(s) == 0) return(NULL)
    keep <- intersect(c("level", "drug", "drug_category", "event", "a", "b", "c", "d",
                        "signal", "ror", "ror_lower", "ror_upper", "ror_q",
                        "prr", "prr_lower", "prr_upper", "prr_q",
                        "ic", "ic025", "ic975", "ebgm", "eb05", "eb95"), names(s))
    s <- s[, keep, drop = FALSE]
    s[] <- lapply(s, function(x) if (is.numeric(x)) round(x, 2) else x)
    datatable(s, extensions = "Buttons",
              options = list(pageLength = 15, dom = "Bfrtip",
                             buttons = c("copy", "csv", "excel", "pdf"))) %>%
      formatStyle("signal", target = "row",
                  backgroundColor = styleEqual(TRUE, "#ffe9e9"))
  })

  # report generation ------------------------------------------------------
  observeEvent(input$gen_report, {
    req(input$disease, input$drugs)
    pd <- period()
    showNotification("Generating report...", type = "message")
    out <- tryCatch(
      cmp_arg <- if (!identical(input$ror_mode, "classical") &&
                     length(input$comparator_drugs) > 0) {
        input$comparator_drugs
      } else NULL
      generate_report(
        disease = input$disease, drugs = input$drugs,
        year = pd$year, quarters = pd$quarters,
        data = data_rv(), methods = input$methods,
        min_cases = input$min_cases,
        comparator = cmp_arg,
        ror_mode = input$ror_mode,
        databases = if (length(input$databases)) input$databases else "all",
        ae_domain = if (length(input$ae_domains)) input$ae_domains else NULL,
        output_dir = tempdir(), quiet = TRUE
      ),
      error = function(e) {
        showNotification(paste("Report failed:", conditionMessage(e)),
                         type = "error", duration = 12)
        NULL
      }
    )
    if (!is.null(out)) {
      report_html(out)
      fname <- basename(out)
      file.copy(out, file.path(report_res_path, fname), overwrite = TRUE)
      report_url(paste0("/faers_report_www/", fname))
      showNotification("Report generated.", type = "message")
    }
  })

  output$report_link <- renderUI({
    url <- report_url()
    pth <- report_html()
    if (is.null(url)) return(tags$p("No report generated yet."))
    tags$a(href = url, target = "_blank", icon("external-link"),
           paste("Open generated report:", basename(pth)))
  })

  output$report_preview <- renderUI({
    url <- report_url()
    if (is.null(url)) return(NULL)
    tags$iframe(src = url, height = "600px", width = "100%",
                style = "border:1px solid #ccc; border-radius:4px;")
  })

  # pre-analysed report download ------------------------------------------
  output$dl_report <- downloadHandler(
    filename = function() {
      paste0("faers_signal_report_", format(Sys.time(), "%Y%m%d-%H%M%S"), ".csv")
    },
    content = function(file) {
      a <- analysis()
      if (is.null(a)) {
        writeLines("Run an analysis first.", file)
        return()
      }
      write.csv(a$signals, file, row.names = FALSE)
    }
  )
}

shinyApp(ui, server)
