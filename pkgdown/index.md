<div class="adr-hero">
  <h1>adrReport</h1>
  <p class="adr-lead">
    Self-contained R toolkit for multi-database spontaneous-reporting
    pharmacovigilance: raw data download and cleaning, drug-name and
    MedDRA-domain harmonization, classical and active-comparator
    disproportionality (ROR, PRR, BCPNN, EBGM), covariate adjustment,
    30+ publication-grade figures, automated HTML reports, and an
    interactive Shiny dashboard.
  </p>
  <div class="adr-db-pills">
    <span class="adr-pill adr-pill-faers">FDA FAERS (US)</span>
    <span class="adr-pill adr-pill-ev">EMA EudraVigilance (EEA)</span>
    <span class="adr-pill adr-pill-cvard">Canada Vigilance (CVARD)</span>
    <span class="adr-pill adr-pill-jader">PMDA JADER (Japan)</span>
  </div>
  <div class="adr-cta-row">
    <a class="adr-btn adr-btn-primary" href="articles/adrReport.html">Get Started &amp; Plot Gallery</a>
    <a class="adr-btn adr-btn-ghost" href="reference/index.html">Function Reference</a>
    <a class="adr-btn adr-btn-ghost" href="https://github.com/vanhungtran/adrReport">GitHub Repository</a>
  </div>
</div>

<div class="adr-kpi-grid">
  <div class="adr-kpi">
    <div class="adr-kpi-num">4 Registries</div>
    <div class="adr-kpi-lbl">FAERS, EudraVigilance, CVARD &amp; JADER with auto directory detection</div>
  </div>
  <div class="adr-kpi">
    <div class="adr-kpi-num">4 Metrics</div>
    <div class="adr-kpi-lbl">ROR, PRR, BCPNN (IC) &amp; EBGM with classical, comparator &amp; adjusted modes</div>
  </div>
  <div class="adr-kpi">
    <div class="adr-kpi-num">18 Domains &middot; 25 Classes</div>
    <div class="adr-kpi-lbl">Curated MedDRA safety domains and 130+ cataloged drugs</div>
  </div>
  <div class="adr-kpi">
    <div class="adr-kpi-num">30+ Figures</div>
    <div class="adr-kpi-lbl">Click any plot below or in Articles for curtain-lightbox zoom</div>
  </div>
</div>

## Publication figure showcase (click any figure to zoom)

<div class="adr-fig-grid">
  <figure class="adr-fig-card">
    <img src="articles/adrReport_files/figure-html/multidb-paper-figs-1.png" alt="Four-database study design and harmonization flow diagram" />
    <figcaption>Four-database study design &amp; harmonization flow</figcaption>
  </figure>
  <figure class="adr-fig-card">
    <img src="articles/adrReport_files/figure-html/gallery-demo-10.png" alt="World geographic case-reporting choropleth map" />
    <figcaption>Global case-reporting map (log10 RdYlBu)</figcaption>
  </figure>
  <figure class="adr-fig-card">
    <img src="articles/adrReport_files/figure-html/baseline-dashboard-demo-1.png" alt="Six-panel baseline characteristics dashboard" />
    <figcaption>6-panel baseline characteristics dashboard</figcaption>
  </figure>
  <figure class="adr-fig-card">
    <img src="articles/adrReport_files/figure-html/multidb-paper-figs-5.png" alt="Domain-stratified disproportionality forest grid" />
    <figcaption>Domain-stratified ROR forest grid</figcaption>
  </figure>
  <figure class="adr-fig-card">
    <img src="articles/adrReport_files/figure-html/gallery-demo-22.png" alt="Circular drug by adverse event domain reporting atlas" />
    <figcaption>Circular drug &times; domain reporting atlas</figcaption>
  </figure>
  <figure class="adr-fig-card">
    <img src="articles/adrReport_files/figure-html/multidb-paper-figs-7.png" alt="Domain-conditional local-route fraction heatmap" />
    <figcaption>Domain-conditional local-route fraction heatmap</figcaption>
  </figure>
</div>

## Core capabilities

<div class="adr-card-grid">
  <div class="adr-card">
    <h3>Multi-database ETL &amp; deduplication</h3>
    <p>Download and clean FDA FAERS (removing FDA-deleted case IDs and deduplicating versions into Parquet), Canada Vigilance (union-find duplicate linking), PMDA JADER, and EMA EudraVigilance into one harmonized schema.</p>
  </div>
  <div class="adr-card">
    <h3>Classical vs. active comparator &amp; adjustment</h3>
    <p>Compute disproportionality against all drugs in each registry, against a clinical active comparator, or side-by-side (<code>ror_mode = "both"</code>), with case-level Table 1 and logistic or Mantel-Haenszel covariate adjustment.</p>
  </div>
  <div class="adr-card">
    <h3>Sensitivity, temporal &amp; route analyses</h3>
    <p>Run strict/expanded indication restriction, seriousness and role-code sensitivity cascades, calendar-year and warning-period trends, exact calendar-day time-to-onset, and route-of-administration contamination diagnostics.</p>
  </div>
  <div class="adr-card">
    <h3>One-call reports &amp; Shiny dashboard</h3>
    <p>Render a standalone HTML report via <code>generate_report()</code>, build all applicable figures via <code>phv_plot_gallery()</code>, or explore signals interactively with <code>run_dashboard()</code>.</p>
  </div>
</div>

## Installation &amp; quick start

```r
# Install from GitHub
install.packages("devtools")
devtools::install_github("vanhungtran/adrReport")

library(adrReport)

# List all selectable databases, 18 AE domains, 25 drug categories, and 130+ drugs
opts <- pv_list_options()

# Run a multi-database analysis with classical + comparator ROR and covariate adjustment
res <- phv_analysis(
  ae_domain      = c("gastrointestinal", "cardiovascular", "hematologic"),
  drug_category  = "NSAIDs",
  databases      = "all",
  comparator     = c("atorvastatin", "metformin"),
  ror_mode       = "both",
  describe_by    = "drug",
  adjust_by      = c("sex", "age_group"),
  adjust_method  = "logistic"
)

# Generate all applicable publication figures or launch the Shiny dashboard
plots <- phv_plot_gallery(res)
run_dashboard()
```

## Signal detection methods

| Method | Metric | Signal criterion |
|:-------|:-------|:-----------------|
| **ROR** | Reporting Odds Ratio | Lower 95% CI &gt; 1 |
| **PRR** | Proportional Reporting Ratio | PRR &ge; 2, &chi;&sup2; &ge; 4, a &ge; 3 |
| **BCPNN** | Information Component (IC) | IC025 &gt; 0 |
| **EBGM** | Empirical Bayes Geometric Mean | EB05 &gt; 1 |
