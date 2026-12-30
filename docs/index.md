# adrReport

Self-contained R toolkit for multi-database spontaneous-reporting
pharmacovigilance: raw data download and cleaning, drug-name and
MedDRA-domain harmonization, classical and active-comparator
disproportionality (ROR, PRR, BCPNN, EBGM), covariate adjustment, 30+
publication-grade figures, automated HTML reports, and an interactive
Shiny dashboard.

``` R
<span class="adr-pill adr-pill-faers">FDA FAERS (US)</span>
<span class="adr-pill adr-pill-ev">EMA EudraVigilance (EEA)</span>
<span class="adr-pill adr-pill-cvard">Canada Vigilance (CVARD)</span>
<span class="adr-pill adr-pill-jader">PMDA JADER (Japan)</span>
```

``` R
<a class="adr-btn adr-btn-primary" href="articles/adrReport.html">Get Started &amp; Plot Gallery</a>
<a class="adr-btn adr-btn-ghost" href="reference/index.html">Function Reference</a>
<a class="adr-btn adr-btn-ghost" href="https://github.com/vanhungtran/adrReport">GitHub Repository</a>
```

``` R
<div class="adr-kpi-num">4 Registries</div>
<div class="adr-kpi-lbl">FAERS, EudraVigilance, CVARD &amp; JADER with auto directory detection</div>
```

``` R
<div class="adr-kpi-num">4 Metrics</div>
<div class="adr-kpi-lbl">ROR, PRR, BCPNN (IC) &amp; EBGM with classical, comparator &amp; adjusted modes</div>
```

``` R
<div class="adr-kpi-num">18 Domains &middot; 25 Classes</div>
<div class="adr-kpi-lbl">Curated MedDRA safety domains and 130+ cataloged drugs</div>
```

``` R
<div class="adr-kpi-num">30+ Figures</div>
<div class="adr-kpi-lbl">Click any plot below or in Articles for curtain-lightbox zoom</div>
```

## Publication figure showcase (click any figure to zoom)

![Four-database study design and harmonization flow
diagram](articles/adrReport_files/figure-html/multidb-paper-figs-1.png)

Four-database study design & harmonization flow

![World geographic case-reporting choropleth
map](articles/adrReport_files/figure-html/gallery-demo-10.png)

Global case-reporting map (log10 RdYlBu)

![Six-panel baseline characteristics
dashboard](articles/adrReport_files/figure-html/baseline-dashboard-demo-1.png)

6-panel baseline characteristics dashboard

![Domain-stratified disproportionality forest
grid](articles/adrReport_files/figure-html/multidb-paper-figs-5.png)

Domain-stratified ROR forest grid

![Circular drug by adverse event domain reporting
atlas](articles/adrReport_files/figure-html/gallery-demo-22.png)

Circular drug × domain reporting atlas

![Domain-conditional local-route fraction
heatmap](articles/adrReport_files/figure-html/multidb-paper-figs-7.png)

Domain-conditional local-route fraction heatmap

## Core capabilities

``` R
<h3>Multi-database ETL &amp; deduplication</h3>
<p>Download and clean FDA FAERS (removing FDA-deleted case IDs and deduplicating versions into Parquet), Canada Vigilance (union-find duplicate linking), PMDA JADER, and EMA EudraVigilance into one harmonized schema.</p>
```

``` R
<h3>Classical vs. active comparator &amp; adjustment</h3>
<p>Compute disproportionality against all drugs in each registry, against a clinical active comparator, or side-by-side (<code>ror_mode = "both"</code>), with case-level Table 1 and logistic or Mantel-Haenszel covariate adjustment.</p>
```

``` R
<h3>Sensitivity, temporal &amp; route analyses</h3>
<p>Run strict/expanded indication restriction, seriousness and role-code sensitivity cascades, calendar-year and warning-period trends, exact calendar-day time-to-onset, and route-of-administration contamination diagnostics.</p>
```

``` R
<h3>One-call reports &amp; Shiny dashboard</h3>
<p>Render a standalone HTML report via <code>generate_report()</code>, build all applicable figures via <code>phv_plot_gallery()</code>, or explore signals interactively with <code>run_dashboard()</code>.</p>
```

## Installation & quick start

``` r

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

| Method    | Metric                         | Signal criterion       |
|:----------|:-------------------------------|:-----------------------|
| **ROR**   | Reporting Odds Ratio           | Lower 95% CI \> 1      |
| **PRR**   | Proportional Reporting Ratio   | PRR ≥ 2, χ² ≥ 4, a ≥ 3 |
| **BCPNN** | Information Component (IC)     | IC025 \> 0             |
| **EBGM**  | Empirical Bayes Geometric Mean | EB05 \> 1              |
